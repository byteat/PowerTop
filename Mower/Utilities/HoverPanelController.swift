import AppKit
import SwiftUI

/// Which panel a hovered region opens.
enum HoverPanelContent: Equatable {
    case details
    case topApps
    case settings
}

/// A non-activating side panel that follows the pointer from a hovered region.
///
/// The panel is placed on whichever side of the source window has room, never
/// off-screen. Its height follows the content but is clamped to the visible
/// screen. A single state machine decides when to close: a delayed close is
/// cancelled while the pointer is in either the source region or the panel.
@MainActor
final class HoverPanelController: ObservableObject {
    static let shared = HoverPanelController()

    @Published private(set) var visible = false
    @Published private(set) var content: HoverPanelContent?

    private var panel: NSPanel?
    private var hideWork: DispatchWorkItem?
    private var monitor: PowerMonitor?

    private var pointerInSource = false
    private var pointerInPanel = false
    private var currentContent: HoverPanelContent?
    /// Screen Y captured once when a hovered region is entered. The panel is
    /// centred on this Y so it follows the hovered row instead of the popover's
    /// bottom edge; it is not re-read while the pointer moves into the panel.
    private var hoverAnchorY: CGFloat?

    /// Screen frame of the currently shown hover panel. The explanation
    /// tooltip reads it so it can sit beside the panel instead of covering it.
    var panelFrame: NSRect? { panel?.frame }
    /// Screen frame of the popover that opened the hover panel. The
    /// explanation tooltip avoids it as well as the hover panel itself.
    private(set) var sourceFrame: NSRect?

    // Compact width shared by all three panels so none has empty side space.
    // Height stays content-driven (see position(nextTo:)); only width is fixed.
    fileprivate static func width(for _: HoverPanelContent) -> CGFloat {
        368
    }

    // Hard ceiling; actual height is measured from the hosted content and clamped
    // to the visible screen (see position(nextTo:)). No fixed panel height.
    private static let panelMinHeight: CGFloat = 160
    private static let screenMargin: CGFloat = 40
    private static let hideDelay: TimeInterval = 0.4

    func configure(monitor: PowerMonitor) {
        self.monitor = monitor
    }

    // MARK: - Source hover

    func show(_ content: HoverPanelContent, nextTo source: NSWindow?) {
        cancelHide()
        pointerInSource = true
        // onHover fires as the pointer enters the row, so mouseLocation is the
        // screen Y of that row. Anchor it once here; later pointer movement
        // (including entering the panel) must not move the panel.
        hoverAnchorY = NSEvent.mouseLocation.y
        if currentContent != content {
            HelpTooltipController.shared.hide()
            currentContent = content
            self.content = content
            rebuildPanel()
        }
        sourceFrame = source?.frame
        if let source { position(nextTo: source) }
        panel?.orderFront(nil)
        visible = true
        // The panel may have moved next to its source: re-place a visible
        // explanation tooltip so it keeps clear of both frames.
        HelpTooltipController.shared.hostDidMove(hostFrame: panel?.frame, sourceFrame: sourceFrame)
    }

    /// A hovered region was left. Close only if the pointer is not in the panel.
    func sourceExited() {
        pointerInSource = false
        scheduleHide()
    }

    // MARK: - Panel hover

    func panelEntered() {
        cancelHide()
        pointerInPanel = true
    }

    func panelExited() {
        pointerInPanel = false
        // Only schedule a close once the panel has actually been shown; a
        // hosting view can emit a spurious exit while it is being built.
        if visible { scheduleHide() }
    }

    // MARK: - Close scheduling

    private func scheduleHide() {
        cancelHide()
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                guard let self, !self.pointerInSource, !self.pointerInPanel else { return }
                self.hide()
            }
        }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.hideDelay, execute: work)
    }

    private func cancelHide() {
        hideWork?.cancel()
        hideWork = nil
    }

    private func hide() {
        cancelHide()
        // The explanation tooltip is a separate floating panel; it must never
        // outlive the hover panel that owns its badge.
        HelpTooltipController.shared.hide()
        panel?.orderOut(nil)
        visible = false
    }

    func invalidate() {
        hide()
        HelpTooltipController.shared.hide()
        panel?.close()
        panel = nil
        content = nil
        currentContent = nil
        pointerInSource = false
        pointerInPanel = false
        hoverAnchorY = nil
        sourceFrame = nil
    }

    // MARK: - Panel construction

    private func rebuildPanel() {
        HelpTooltipController.shared.hide()
        panel?.close()
        guard let content, let monitor else { return }
        let body = HoverPanelBody(content: content, controller: self, monitor: monitor)
        let hosting = NSHostingController(rootView: AnyView(body))
        // Start with a provisional width; position() fits width/height to content.
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: Self.width(for: content), height: Self.panelMinHeight),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.contentViewController = hosting
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isMovableByWindowBackground = false
        self.panel = panel
    }

    /// Pick a side with room and clamp both axes to the screen the source is on.
    private func position(nextTo source: NSWindow) {
        guard let panel else { return }
        let screen = (source.screen ?? NSScreen.main)?.visibleFrame ?? .zero
        let gap: CGFloat = 10
        let upperHeight = max(screen.height - Self.screenMargin, Self.panelMinHeight)

        // Measure the hosted content under a bounded proposal, then clamp to the
        // visible screen. .frame(maxHeight:) on the body keeps a long ScrollView
        // from expanding to its full intrinsic height (the 1200pt overflow bug).
        // Width comes from the tier (body fixes its own width to this value);
        // fittingSize.width includes padding, so it would add a 16pt slack.
        let width = Self.width(for: currentContent ?? .details)
        let height: CGFloat
        if let hosting = panel.contentViewController as? NSHostingController<AnyView> {
            hosting.view.layoutSubtreeIfNeeded()
            let fitting = hosting.view.fittingSize
            height = min(max(fitting.height, Self.panelMinHeight), upperHeight)
        } else {
            height = upperHeight
        }

        // Prefer the right side; fall back to the left when it does not fit.
        let rightX = source.frame.maxX + gap
        let leftX = source.frame.minX - gap - width
        var x = rightX + width <= screen.maxX ? rightX : leftX
        x = max(screen.minX + 8, min(x, screen.maxX - width - 8))

        // Centre the panel on the anchored hover row, then clamp to the screen.
        // Fall back to the source bottom edge if no anchor was captured.
        var y = hoverAnchorY.map { $0 - height / 2 } ?? source.frame.minY
        y = max(screen.minY + 8, min(y, screen.maxY - height - 8))

        panel.setFrame(NSRect(x: x, y: y, width: width, height: height), display: true)
    }
}

/// Panel contents. Every variant tracks hover so the panel never closes under the pointer.
private struct HoverPanelBody: View {
    let content: HoverPanelContent
    @ObservedObject var controller: HoverPanelController
    let monitor: PowerMonitor

    var body: some View {
        Group {
            switch content {
            case .details:
                DetailWindowView(monitor: monitor, compactInPanel: true)
            case .topApps:
                TopAppsView(monitor: monitor)
            case .settings:
                SettingsView(monitor: monitor)
            }
        }
        .frame(width: HoverPanelController.width(for: content), alignment: .topLeading)
        // Bound the proposal so ScrollView scrolls instead of expanding to full
        // content height. Position() measures this bounded size via fittingSize.
        .frame(maxHeight: HoverPanelController.bodyMaxHeight, alignment: .topLeading)
        .padding(8)
        .modifier(GlassPanelBackground())
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .onHover { inside in
            if inside { controller.panelEntered() } else { controller.panelExited() }
        }
    }
}

extension HoverPanelController {
    static var bodyMaxHeight: CGFloat {
        max((NSScreen.main?.visibleFrame.height ?? 800) - screenMargin, panelMinHeight)
    }
}

/// Functional-layer panel uses the system Liquid Glass material on macOS 26+;
/// older systems fall back to a translucent material. Shape is unchanged so
/// the panel's measured size (position()) stays the same.
private struct GlassPanelBackground: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 12)
        if #available(macOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content.background(.ultraThinMaterial, in: shape)
        }
    }
}
