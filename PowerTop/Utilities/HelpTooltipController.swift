import AppKit
import SwiftUI

/// Custom hover explanation for the exclamation-mark badges in the hover panel.
///
/// The native `.help` tooltip never appeared inside the borderless,
/// non-activating `NSPanel` on macOS 27, so the explanation is rendered in its
/// own borderless, non-activating, click-through panel. It floats one level
/// above the hover panel, never becomes key and ignores mouse events, so the
/// pointer stays over the badge (and the parent panel's hover tracking keeps
/// working) while the full text is shown.
@MainActor
final class HelpTooltipController {
    static let shared = HelpTooltipController()

    /// Total width of the tooltip panel (text + horizontal padding).
    static let panelWidth: CGFloat = 312
    private static let screenMargin: CGFloat = 8
    private static let pointerGap: CGFloat = 10
    /// Shift left from the pointer so the card sits under the badge rather
    /// than being centred on the pointer.
    private static let pointerInsetX: CGFloat = 24

    private var panel: NSPanel?
    private(set) var visible = false
    private(set) var currentText: String?
    private(set) var currentFrame: NSRect = .zero

    private init() {}

    /// Show the complete explanation near `anchor` (screen coordinates,
    /// origin bottom-left). Called on mouse-enter of a badge; a different text
    /// replaces the current one. The panel is placed below the pointer when
    /// there is room, otherwise above, and is always clamped to the visible
    /// screen frame.
    func show(_ text: String, anchor: NSPoint? = nil) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            hide()
            return
        }
        // Same explanation already showing (e.g. a view refresh while the
        // pointer rests on the badge): keep the existing panel, no flicker.
        if visible, currentText == trimmed { return }
        let point = anchor ?? NSEvent.mouseLocation

        // A new hover replaces the previous tooltip: close the old panel first
        // so only one explanation window can ever be on screen.
        panel?.orderOut(nil)
        panel?.close()
        panel = nil
        visible = false

        let hosting = NSHostingController(rootView: AnyView(HelpTooltipBody(text: trimmed)))
        let width = Self.panelWidth
        let screen = Self.screen(containing: point)?.visibleFrame ?? NSScreen.main?.visibleFrame ?? .zero

        let panel = makePanel()
        panel.contentViewController = hosting
        hosting.view.layoutSubtreeIfNeeded()
        let fitting = hosting.view.fittingSize
        let maxHeight = max(1, screen.height - Self.screenMargin * 2)
        let height = min(max(1, fitting.height), maxHeight)

        var x = point.x - Self.pointerInsetX
        x = max(screen.minX + Self.screenMargin, min(x, screen.maxX - width - Self.screenMargin))
        // Prefer below the badge; flip above when the bottom would clip.
        var y = point.y - Self.pointerGap - height
        if y < screen.minY + Self.screenMargin {
            y = point.y + Self.pointerGap
        }
        y = max(screen.minY + Self.screenMargin, min(y, screen.maxY - height - Self.screenMargin))

        panel.setFrame(NSRect(x: x, y: y, width: width, height: height), display: true)
        panel.orderFrontRegardless()

        self.panel = panel
        currentText = trimmed
        currentFrame = panel.frame
        visible = true
    }

    /// Hide only when the tooltip still shows `text`: a badge that loses hover
    /// after another badge already took over must not hide the new tooltip.
    func hide(ifShowing text: String) {
        guard currentText == text.trimmingCharacters(in: .whitespacesAndNewlines) else { return }
        hide()
    }

    func hide() {
        panel?.orderOut(nil)
        panel?.close()
        panel = nil
        visible = false
        currentText = nil
        currentFrame = .zero
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: Self.panelWidth, height: 40),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        // One level above HoverPanelController's .floating panel.
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 1)
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = false
        // Click-through: never intercepts the pointer, so the badge's tracking
        // area and the parent panel's onHover keep their state.
        panel.ignoresMouseEvents = true
        panel.becomesKeyOnlyIfNeeded = true
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .none
        return panel
    }

    private static func screen(containing point: NSPoint) -> NSScreen? {
        NSScreen.screens.first { NSMouseInRect(point, $0.frame, false) } ?? NSScreen.main
    }
}

/// The card shown inside the tooltip panel: 11 pt primary text, full wrap,
/// never truncated, on the same system glass material and rounded corners as
/// the hover panel.
struct HelpTooltipBody: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 11))
            .foregroundStyle(.primary)
            .multilineTextAlignment(.leading)
            .lineSpacing(2)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(width: HelpTooltipController.panelWidth, alignment: .leading)
            .modifier(HelpTooltipGlassBackground())
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .accessibilityElement(children: .combine)
    }
}

private struct HelpTooltipGlassBackground: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        if #available(macOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content.background(.ultraThinMaterial, in: shape)
        }
    }
}

/// AppKit hover target behind `HelpBadge`. An explicit `NSTrackingArea` with
/// `.activeAlways` works inside the non-activating hover panel, where the
/// native `.help` tooltip did not appear.
final class HelpBadgeView: NSView {
    var text: String = "" {
        didSet {
            setAccessibilityLabel(text)
            setAccessibilityHelp(text)
        }
    }
    private(set) var isHovered = false
    private var trackingArea: NSTrackingArea?
    private let iconView = NSImageView()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        let configuration = NSImage.SymbolConfiguration(pointSize: 12, weight: .regular)
        iconView.image = NSImage(systemSymbolName: "exclamationmark.circle", accessibilityDescription: nil)?
            .withSymbolConfiguration(configuration)
        iconView.contentTintColor = .secondaryLabelColor
        iconView.imageScaling = .scaleNone
        iconView.imageAlignment = .alignCenter
        iconView.isEditable = false
        addSubview(iconView)

        setAccessibilityElement(true)
        setAccessibilityRole(.image)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isFlipped: Bool { true }

    override func layout() {
        super.layout()
        iconView.frame = bounds
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingArea { removeTrackingArea(trackingArea) }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        isHovered = true
        HelpTooltipController.shared.show(text, anchor: NSEvent.mouseLocation)
    }

    override func mouseExited(with event: NSEvent) {
        isHovered = false
        HelpTooltipController.shared.hide(ifShowing: text)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil {
            isHovered = false
            HelpTooltipController.shared.hide(ifShowing: text)
        }
    }

    /// Never intercepts clicks; the tracking area still receives mouse moves.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

/// SwiftUI wrapper used by `HelpBadge`.
struct HelpBadgeRepresentable: NSViewRepresentable {
    let text: String

    func makeNSView(context: Context) -> HelpBadgeView {
        let view = HelpBadgeView()
        view.text = text
        return view
    }

    func updateNSView(_ nsView: HelpBadgeView, context: Context) {
        let changed = nsView.text != text
        nsView.text = text
        // Live text (e.g. the measured reference watts in the Software Power
        // explanation) refreshes in place while the pointer still rests on it.
        if changed, nsView.isHovered {
            HelpTooltipController.shared.show(text, anchor: NSEvent.mouseLocation)
        }
    }
}
