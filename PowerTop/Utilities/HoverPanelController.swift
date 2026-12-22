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

    private static let panelWidth: CGFloat = 360
    private static let panelHeight: CGFloat = 440
    private static let hideDelay: TimeInterval = 0.4

    func configure(monitor: PowerMonitor) {
        self.monitor = monitor
    }

    // MARK: - Source hover

    func show(_ content: HoverPanelContent, nextTo source: NSWindow?) {
        cancelHide()
        pointerInSource = true
        if currentContent != content {
            currentContent = content
            self.content = content
            rebuildPanel()
        }
        if let source { position(nextTo: source) }
        panel?.orderFront(nil)
        visible = true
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
        panel?.orderOut(nil)
        visible = false
    }

    func invalidate() {
        hide()
        panel?.close()
        panel = nil
        content = nil
        currentContent = nil
        pointerInSource = false
        pointerInPanel = false
    }

    // MARK: - Panel construction

    private func rebuildPanel() {
        panel?.close()
        guard let content, let monitor else { return }
        let body = HoverPanelBody(content: content, controller: self, monitor: monitor)
        let hosting = NSHostingController(rootView: AnyView(body))
        // Start with a generous height; position() fits it to the content.
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: Self.panelWidth, height: 460),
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
        let width = Self.panelWidth

        // Fixed safe height: every panel body scrolls internally, so a long detail
        // view can never push the panel off-screen or stretch it to 1200+ pt.
        let height = min(Self.panelHeight, max(screen.height - 40, 200))

        // Prefer the right side; fall back to the left when it does not fit.
        let rightX = source.frame.maxX + gap
        let leftX = source.frame.minX - gap - width
        var x = rightX + width <= screen.maxX ? rightX : leftX
        x = max(screen.minX + 8, min(x, screen.maxX - width - 8))

        // Keep the panel vertically aligned with the source but fully on screen.
        var y = source.frame.minY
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
                ScrollView { DetailWindowView(monitor: monitor) }
            case .topApps:
                ScrollView { TopAppsView(monitor: monitor) }
            case .settings:
                ScrollView { SettingsView(monitor: monitor) }
            }
        }
        .frame(width: HoverPanelController.panelWidthForBody, alignment: .topLeading)
        .frame(height: HoverPanelController.panelHeightForBody)
        .padding(8)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .onHover { inside in
            if inside { controller.panelEntered() } else { controller.panelExited() }
        }
    }
}

extension HoverPanelController {
    static var panelWidthForBody: CGFloat { panelWidth }
    static var panelHeightForBody: CGFloat { panelHeight }
}
