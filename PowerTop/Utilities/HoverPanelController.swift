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
/// Behaviour: hovering a region opens the panel next to the popover; moving the
/// pointer into the panel cancels the pending close; leaving both schedules a
/// short delayed close so the gap between the two windows is not a dead zone.
@MainActor
final class HoverPanelController: ObservableObject {
    static let shared = HoverPanelController()

    @Published private(set) var visible = false
    @Published private(set) var content: HoverPanelContent?

    private var panel: NSPanel?
    private var hideWork: DispatchWorkItem?
    private var monitor: PowerMonitor?

    private static let panelWidth: CGFloat = 360
    private static let panelHeight: CGFloat = 460
    /// Long enough to cross the gap between popover and panel, short enough to feel immediate.
    private static let hideDelay: TimeInterval = 0.35

    func configure(monitor: PowerMonitor) {
        self.monitor = monitor
    }

    func show(_ content: HoverPanelContent, nextTo source: NSWindow?) {
        cancelHide()
        if self.content != content {
            self.content = content
            rebuildPanel()
        }
        if let source {
            position(nextTo: source)
        }
        panel?.orderFront(nil)
        visible = true
    }

    func scheduleHide() {
        cancelHide()
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                self?.hide()
            }
        }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.hideDelay, execute: work)
    }

    func cancelHide() {
        hideWork?.cancel()
        hideWork = nil
    }

    func hide() {
        cancelHide()
        panel?.orderOut(nil)
        visible = false
    }

    func invalidate() {
        hide()
        panel?.close()
        panel = nil
        content = nil
    }

    // MARK: - Panel construction

    private func rebuildPanel() {
        panel?.close()
        guard let content, let monitor else { return }
        let body = HoverPanelBody(content: content, controller: self, monitor: monitor)
        let hosting = NSHostingController(rootView: AnyView(body))
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: Self.panelWidth, height: Self.panelHeight),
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

    private func position(nextTo source: NSWindow) {
        guard let panel else { return }
        let gap: CGFloat = 10
        let x = source.frame.maxX + gap
        let y = min(source.frame.minY, screenVisibleMaxY() - Self.panelHeight - 20)
        panel.setFrame(
            NSRect(x: x, y: max(y, 20), width: Self.panelWidth, height: Self.panelHeight),
            display: true
        )
    }

    private func screenVisibleMaxY() -> CGFloat {
        NSScreen.main?.visibleFrame.maxY ?? 0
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
                DetailWindowView(monitor: monitor)
                    .frame(width: 360)
            case .topApps:
                TopAppsView(monitor: monitor)
                    .frame(width: 360)
            case .settings:
                SettingsView(monitor: monitor)
                    .frame(width: 360)
            }
        }
        .frame(width: 360, height: 460, alignment: .topLeading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .onHover { inside in
            if inside { controller.cancelHide() } else { controller.scheduleHide() }
        }
    }
}
