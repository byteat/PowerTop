import AppKit
import SwiftUI

/// Where the explanation tooltip was placed and at what width.
struct TooltipPlacement: Equatable {
    /// Final window frame in screen coordinates (origin bottom-left).
    let frame: NSRect
    /// Tooltip width used to lay out the text.
    let width: CGFloat
    /// Full text height at that width (including inner padding).
    let bodyHeight: CGFloat
    /// True only in the extreme fallback: the frame is shorter than the full
    /// text, which is then kept complete inside a scroll view (never truncated).
    var needsScroll: Bool { frame.height + 0.5 < bodyHeight }
}

/// Custom hover explanation for the exclamation-mark badges in the hover panel.
///
/// The native `.help` tooltip never appeared inside the borderless,
/// non-activating `NSPanel` on macOS 27, so the explanation is rendered in its
/// own borderless, non-activating, click-through panel. It floats one level
/// above the hover panel, never becomes key and ignores mouse events, so the
/// pointer stays over the badge (and the parent panel's hover tracking keeps
/// working) while the full text is shown.
///
/// Placement is strictly non-overlapping: the tooltip is kept fully inside the
/// visible screen frame and must not intersect the hover panel or the popover
/// that opened it. It prefers the panel's left side, then right, then above,
/// then below; when space is tight it first narrows itself (down to
/// `minWidth`) and re-measures the text height at the final width. There is no
/// "clamp into the panel" fallback: if nothing fits, it moves to the largest
/// free rectangle on a screen (scrollable as a last resort) or is not shown.
@MainActor
final class HelpTooltipController {
    static let shared = HelpTooltipController()

    /// Default (widest) tooltip width.
    static let panelWidth: CGFloat = 312
    /// Narrowest width the tooltip will shrink to before changing direction.
    static let minWidth: CGFloat = 220
    /// Widths tried in order: widest first, narrower only when space is tight.
    static let candidateWidths: [CGFloat] = [312, 280, 252, 228, 220]
    private static let screenMargin: CGFloat = 8
    private static let pointerGap: CGFloat = 10
    /// Shift left from the pointer so the card sits under the badge rather
    /// than being centred on the pointer (free-rectangle placement only).
    private static let pointerInsetX: CGFloat = 24
    /// Smallest useful height for the scrollable last-resort fallback.
    private static let minFallbackHeight: CGFloat = 60

    private var panel: NSPanel?
    private(set) var visible = false
    private(set) var currentText: String?
    private(set) var currentFrame: NSRect = .zero
    /// Frame of the hover panel the current tooltip was placed beside.
    private(set) var currentHostFrame: NSRect?
    /// Frame of the popover that opened the hover panel (also avoided).
    private(set) var currentSourceFrame: NSRect?
    private var currentAnchor: NSPoint = .zero

    private init() {}

    /// Show the complete explanation outside the hover panel and outside the
    /// popover that opened it. Called on mouse-enter of a badge; a different
    /// text replaces the current one. If the same text is already showing for
    /// the same host/source frames nothing is rebuilt (no flicker); if either
    /// frame moved the tooltip is placed again.
    func show(_ text: String, anchor: NSPoint? = nil, hostFrame: NSRect? = nil, sourceFrame: NSRect? = nil) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            hide()
            return
        }
        if visible, currentText == trimmed, currentHostFrame == hostFrame, currentSourceFrame == sourceFrame { return }
        let point = anchor ?? NSEvent.mouseLocation

        // A new hover replaces the previous tooltip: close the old panel first
        // so only one explanation window can ever be on screen.
        panel?.orderOut(nil)
        panel?.close()
        panel = nil
        visible = false

        let screens = NSScreen.screens.map { $0.visibleFrame }
        guard let placement = Self.place(text: trimmed, anchor: point, hostFrame: hostFrame, sourceFrame: sourceFrame, screens: screens) else {
            // No non-overlapping place exists on any screen: show nothing
            // rather than covering the hover panel or the popover.
            currentText = nil
            currentFrame = .zero
            currentHostFrame = nil
            currentSourceFrame = nil
            return
        }

        let body = HelpTooltipBody(
            text: trimmed,
            width: placement.width,
            scrollableHeight: placement.needsScroll ? placement.frame.height : nil
        )
        let hosting = NSHostingController(rootView: AnyView(body))
        let panel = makePanel()
        panel.contentViewController = hosting
        panel.setFrame(placement.frame, display: true)
        panel.orderFrontRegardless()

        self.panel = panel
        currentText = trimmed
        currentFrame = panel.frame
        currentHostFrame = hostFrame
        currentSourceFrame = sourceFrame
        currentAnchor = point
        visible = true
    }

    /// The hover panel moved or was re-positioned (e.g. `HoverPanelController`
    /// re-ran its layout next to the popover): place the visible tooltip again
    /// so it keeps clear of both panels.
    func hostDidMove(hostFrame: NSRect?, sourceFrame: NSRect?) {
        guard visible, let text = currentText else { return }
        if currentHostFrame == hostFrame, currentSourceFrame == sourceFrame { return }
        show(text, anchor: currentAnchor, hostFrame: hostFrame, sourceFrame: sourceFrame)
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
        currentHostFrame = nil
        currentSourceFrame = nil
    }

    // MARK: - Placement (pure, unit-testable)

    /// Full text height for `text` laid out at `width` (including padding).
    static func measuredHeight(_ text: String, width: CGFloat) -> CGFloat {
        let hosting = NSHostingView(rootView: HelpTooltipBody(text: text, width: width, scrollableHeight: nil))
        hosting.layoutSubtreeIfNeeded()
        let height = hosting.fittingSize.height
        return height.isFinite && height > 0 ? ceil(height) : 0
    }

    /// Pick a non-overlapping placement for `text`.
    ///
    /// Invariants for the returned placement: `frame` lies inside one of
    /// `screens` (inset by `screenMargin`) and has zero intersection area with
    /// `hostFrame` and with `sourceFrame`. Returns nil when no such rectangle
    /// exists on any screen.
    ///
    /// Order: (1) left of the host, then right, widest width first, narrowing
    /// only when the wider width does not fit; (2) above the host, then below;
    /// (3) any maximal empty rectangle on the primary screen, then other
    /// screens, widest width first; (4) the largest empty rectangle with the
    /// narrowest readable width and a scrollable body (text still complete).
    static func place(
        text: String,
        anchor: NSPoint,
        hostFrame: NSRect?,
        sourceFrame: NSRect?,
        screens: [NSRect]
    ) -> TooltipPlacement? {
        let visibleScreens = screens.filter { $0.width > 1 && $0.height > 1 }
        guard !visibleScreens.isEmpty else { return nil }
        func valid(_ rect: NSRect?) -> NSRect? {
            guard let rect, rect.width > 1, rect.height > 1, rect.minX.isFinite, rect.minY.isFinite else { return nil }
            return rect
        }
        let host = valid(hostFrame)
        let source = valid(sourceFrame)
        let primaryCenter = host.map { NSPoint(x: $0.midX, y: $0.midY) } ?? anchor
        let primary = visibleScreens.first { NSMouseInRect(primaryCenter, $0, false) } ?? visibleScreens[0]
        let ordered = [primary] + visibleScreens.filter { $0 != primary }

        var heightCache: [CGFloat: CGFloat] = [:]
        func height(_ width: CGFloat) -> CGFloat {
            if let cached = heightCache[width] { return cached }
            let measured = measuredHeight(text, width: width)
            heightCache[width] = measured
            return measured
        }

        if let host {
            let obstacles = [host, source].compactMap { $0 }
            let vis = primary.insetBy(dx: screenMargin, dy: screenMargin)
            // 1. Beside the hover panel: left, then right.
            for width in candidateWidths {
                let h = height(width)
                guard h > 0, h <= vis.height else { continue }
                for rect in sideCandidates(host: host, anchor: anchor, size: NSSize(width: width, height: h), vis: vis, vertical: false)
                where isFree(rect, obstacles: obstacles, within: vis) {
                    return TooltipPlacement(frame: rect, width: width, bodyHeight: h)
                }
            }
            // 2. Above, then below the hover panel.
            for width in candidateWidths {
                let h = height(width)
                guard h > 0, h <= vis.height else { continue }
                for rect in sideCandidates(host: host, anchor: anchor, size: NSSize(width: width, height: h), vis: vis, vertical: true)
                where isFree(rect, obstacles: obstacles, within: vis) {
                    return TooltipPlacement(frame: rect, width: width, bodyHeight: h)
                }
            }
        }

        // 3. Any maximal empty rectangle on the primary screen, then others.
        for screen in ordered {
            let vis = screen.insetBy(dx: screenMargin, dy: screenMargin)
            let obstacles = [host, source].compactMap { $0 }.filter { intersectionArea($0, vis) > 0 }
            let freeRects = maximalEmptyRects(within: vis, obstacles: obstacles)
            for width in candidateWidths {
                let h = height(width)
                guard h > 0, h <= vis.height else { continue }
                for free in freeRects where free.width >= width - 0.01 && free.height >= h - 0.01 {
                    let x = min(max(anchor.x - pointerInsetX, free.minX), free.maxX - width)
                    let y = min(max(anchor.y + pointerGap - h, free.minY), free.maxY - h)
                    return TooltipPlacement(frame: NSRect(x: x, y: y, width: width, height: h), width: width, bodyHeight: h)
                }
            }
        }

        // 4. Last resort: the largest free rectangle with a readable width and
        // a scrollable body — never overlapping, never truncating the text.
        for screen in ordered {
            let vis = screen.insetBy(dx: screenMargin, dy: screenMargin)
            let obstacles = [host, source].compactMap { $0 }.filter { intersectionArea($0, vis) > 0 }
            let freeRects = maximalEmptyRects(within: vis, obstacles: obstacles)
            for free in freeRects {
                let width = min(panelWidth, free.width)
                guard width >= minWidth - 0.01 else { continue }
                let h = height(width)
                let frameHeight = min(h, free.height)
                guard h > 0, frameHeight >= minFallbackHeight else { continue }
                return TooltipPlacement(
                    frame: NSRect(x: free.minX, y: free.minY, width: width, height: frameHeight),
                    width: width,
                    bodyHeight: h
                )
            }
        }
        return nil
    }

    /// Candidate rectangles beside (`vertical == false`: left, right) or above /
    /// below (`vertical == true`: above, below) the hover panel, inside `vis`.
    private static func sideCandidates(host: NSRect, anchor: NSPoint, size: NSSize, vis: NSRect, vertical: Bool) -> [NSRect] {
        let w = size.width
        let h = size.height
        guard w <= vis.width, h <= vis.height else { return [] }
        let alignedY = min(max(anchor.y + pointerGap - h, vis.minY), vis.maxY - h)
        let centredX = min(max(host.midX - w / 2, vis.minX), vis.maxX - w)
        var result: [NSRect] = []
        if !vertical {
            let leftX = host.minX - pointerGap - w
            if leftX >= vis.minX - 0.01 { result.append(NSRect(x: leftX, y: alignedY, width: w, height: h)) }
            let rightX = host.maxX + pointerGap
            if rightX + w <= vis.maxX + 0.01 { result.append(NSRect(x: rightX, y: alignedY, width: w, height: h)) }
        } else {
            let aboveY = host.maxY + pointerGap
            if aboveY + h <= vis.maxY + 0.01 { result.append(NSRect(x: centredX, y: aboveY, width: w, height: h)) }
            let belowY = host.minY - pointerGap - h
            if belowY >= vis.minY - 0.01 { result.append(NSRect(x: centredX, y: belowY, width: w, height: h)) }
        }
        return result
    }

    /// Positive-area overlap of two rectangles (0 when disjoint or touching).
    static func intersectionArea(_ a: NSRect, _ b: NSRect) -> CGFloat {
        let x = max(0, min(a.maxX, b.maxX) - max(a.minX, b.minX))
        let y = max(0, min(a.maxY, b.maxY) - max(a.minY, b.minY))
        return x * y
    }

    /// True when `rect` lies inside `bounds` and has no positive-area overlap
    /// with any obstacle.
    static func isFree(_ rect: NSRect, obstacles: [NSRect], within bounds: NSRect) -> Bool {
        guard rect.width > 0, rect.height > 0 else { return false }
        guard rect.minX >= bounds.minX - 0.01, rect.maxX <= bounds.maxX + 0.01,
              rect.minY >= bounds.minY - 0.01, rect.maxY <= bounds.maxY + 0.01 else { return false }
        return !obstacles.contains { intersectionArea(rect, $0) > 0.01 }
    }

    /// All maximal axis-aligned rectangles inside `bounds` that do not overlap
    /// any obstacle, largest area first.
    static func maximalEmptyRects(within bounds: NSRect, obstacles: [NSRect]) -> [NSRect] {
        let clipped = obstacles.map { $0.intersection(bounds) }.filter { !$0.isNull && $0.width > 0.01 && $0.height > 0.01 }
        var xs: [CGFloat] = [bounds.minX, bounds.maxX]
        var ys: [CGFloat] = [bounds.minY, bounds.maxY]
        for obstacle in clipped {
            xs.append(obstacle.minX)
            xs.append(obstacle.maxX)
            ys.append(obstacle.minY)
            ys.append(obstacle.maxY)
        }
        xs = Array(Set(xs.map { $0 })).sorted()
        ys = Array(Set(ys.map { $0 })).sorted()
        var rects: [NSRect] = []
        for i in 0..<max(0, xs.count - 1) {
            for j in (i + 1)..<xs.count {
                let minX = xs[i], maxX = xs[j]
                guard maxX - minX > 0.5 else { continue }
                for k in 0..<max(0, ys.count - 1) {
                    for l in (k + 1)..<ys.count {
                        let minY = ys[k], maxY = ys[l]
                        guard maxY - minY > 0.5 else { continue }
                        let rect = NSRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
                        if !clipped.contains(where: { intersectionArea($0, rect) > 0.01 }) {
                            rects.append(rect)
                        }
                    }
                }
            }
        }
        let maximal = rects.filter { rect in
            !rects.contains { other in
                guard other != rect else { return false }
                return other.minX <= rect.minX + 0.01 && other.maxX >= rect.maxX - 0.01
                    && other.minY <= rect.minY + 0.01 && other.maxY >= rect.maxY - 0.01
                    && other.width * other.height > rect.width * rect.height + 0.01
            }
        }
        return maximal.sorted { $0.width * $0.height > $1.width * $1.height }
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
}

/// The card shown inside the tooltip panel: 11 pt primary text, full wrap,
/// never truncated, on the same system glass material and rounded corners as
/// the hover panel. Width is chosen by `HelpTooltipController.place`; in the
/// extreme scrollable fallback the complete text sits inside a scroll view.
struct HelpTooltipBody: View {
    let text: String
    var width: CGFloat = HelpTooltipController.panelWidth
    var scrollableHeight: CGFloat? = nil

    private var card: some View {
        Text(text)
            .font(.system(size: 11))
            .foregroundStyle(.primary)
            .multilineTextAlignment(.leading)
            .lineSpacing(2)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(width: width, alignment: .leading)
    }

    var body: some View {
        Group {
            if let scrollableHeight {
                ScrollView(.vertical, showsIndicators: false) {
                    card
                }
                .frame(width: width, height: scrollableHeight, alignment: .topLeading)
            } else {
                card
            }
        }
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

    /// Present (or reposition) the explanation beside the hover panel and
    /// clear of the popover that opened it.
    func presentTooltip() {
        HelpTooltipController.shared.show(
            text,
            anchor: NSEvent.mouseLocation,
            hostFrame: HoverPanelController.shared.panelFrame,
            sourceFrame: HoverPanelController.shared.sourceFrame
        )
    }

    override func mouseEntered(with event: NSEvent) {
        isHovered = true
        presentTooltip()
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
            nsView.presentTooltip()
        }
    }
}
