import AppKit
import SwiftUI
import QuartzCore

/// Fake-data screenshot renderer for README screenshots.
///
/// Uses ONLY synthetic values below — it never calls `monitor.start()`,
/// `monitor.refreshNow()`, or `ProcessPowerSampler.refresh()`, so no real
/// battery telemetry, serial number, device name or running process list is
/// ever read into a view. Run via `scripts/render-screenshots.sh`.

private let fakeTopApps: [AppPowerSample] = [
    AppPowerSample(pid: 101, name: "ExampleStudio Render Helper (Demo)", cpuPercent: 42.0, estimatedWatts: 0.62),
    AppPowerSample(pid: 102, name: "BrowserHelper", cpuPercent: 28.0, estimatedWatts: 0.28),
    AppPowerSample(pid: 103, name: "MusicPlayer", cpuPercent: 14.0, estimatedWatts: 0.21),
    AppPowerSample(pid: 104, name: "DesignTool", cpuPercent: 9.0, estimatedWatts: 0.14),
    AppPowerSample(pid: 105, name: "MailSync", cpuPercent: 5.0, estimatedWatts: 0.09),
]

/// Synthetic hardware telemetry for screenshots only (never read from IOReport here).
private let fakeHardwareIdle = HardwarePowerReading(
    source: .clpc, cpuW: 2.90, gpuW: 2.10, aneW: 0.00, dramW: 1.30, dcsW: 1.50,
    packageW: 9.14, efficiencyW: nil, performanceW: nil,
    sampledAt: Date(timeIntervalSince1970: 1_800_000_000)
)
private func makeFakeData(
    systemPowerW: Double,
    batteryPowerW: Double,
    acInputW: Double,
    isOnAC: Bool,
    isCharging: Bool,
    batteryPercent: Int
) -> PowerData {
    PowerData(
        systemPowerW: systemPowerW,
        batteryPowerW: batteryPowerW,
        acInputW: acInputW,
        acAdapterWattage: isOnAC ? 15 : 0,
        batteryPercent: batteryPercent,
        isOnAC: isOnAC,
        isCharging: isCharging,
        fullyCharged: false,
        wallPowerW: isOnAC ? acInputW * 1.06 : nil,
        adapterEfficiencyLossW: isOnAC ? acInputW * 0.06 : nil,
        systemVoltageMV: isOnAC ? 4_034 : nil,
        systemCurrentMA: isOnAC ? 2_920 : nil,
        batteryVoltageMV: 15_840,
        // Raw IOKit Amperage sign: <0 = discharge, >0 = charge.
        batteryAmperageMA: Int(-batteryPowerW * 1000.0 / 15.84),
        batteryTemperatureC: 31.4,
        cycleCount: 142,
        adapterDescription: nil,
        dataSource: .telemetry,
        timestamp: Date(timeIntervalSince1970: 1_800_000_000),
        connectionPhase: isOnAC ? .onAC : .onBattery,
        batteryHealthPercent: 95,
        designCapacityMAH: 6_950,
        rawMaxCapacityMAH: 6_602,
        nominalChargeCapacityMAH: 6_540,
        designCycleCount: 1_000,
        chargingVoltageMV: isCharging ? 16_200 : nil,
        chargingCurrentMA: isCharging ? 2_360 : nil,
        notChargingReason: nil,
        vacVoltageLimit: isOnAC ? 20_500 : nil,
        cellVoltagesMV: [4_124, 4_118, 4_121, 4_115],
        stateOfCharge: batteryPercent,
        qmaxMAH: [4_820, 4_815, 4_818, 4_812],
        batteryCellLayout: .perCellArrays,
        batteryParallelCellCurrents: nil,
        dailyMinSoc: 35,
        dailyMaxSoc: 80,
        chargeLimitPercent: 80,
        chargeLimitSource: .optimizedCharging,
        totalOperatingTimeMin: 12_840,
        lifetimeMaxTempC: 44,
        lifetimeMinTempC: 12,
        lifetimeAvgTempC: 28,
        lifetimeMaxPackVoltageMV: 16_950,
        lifetimeMinPackVoltageMV: 14_820,
        lifetimeMaxChargeCurrentMA: 5_400,
        lifetimeMaxDischargeCurrentMA: 6_200,
        batterySerial: "DEMO-BAT-000001",
        deviceName: "Demo Controller X1",
        instantAmperageMA: Int(abs(batteryPowerW) * 1000.0 / 15.84),
        atCriticalLevel: false,
        permanentFailureStatus: 0,
        batteryCellDisconnectCount: 0,
        avgTimeToEmptyMinutes: isOnAC ? nil : 284,
        avgTimeToFullMinutes: isCharging ? 78 : nil,
        remainingCapacityMAH: Int(Double(6_602) * Double(batteryPercent) / 100.0),
        fullChargeCapacityMAH: 6_602,
        averageSystemPowerW: systemPowerW * 0.9,
        batteryManufactureDate: "2024-03",
        smoothedDischargePowerW: batteryPowerW > 0 ? batteryPowerW : nil,
        smoothedChargePowerW: batteryPowerW < 0 ? abs(batteryPowerW) : nil
    )
}

@MainActor
private func makeMonitor(data: PowerData, showPowerInMenuBar: Bool = true, hardware: HardwarePowerReading = fakeHardwareIdle) -> PowerMonitor {
    let monitor = PowerMonitor()
    monitor.currentData = data
    monitor.isDataAvailable = true
    monitor.lowPowerModeEnabled = false
    monitor.showPowerInMenuBar = showPowerInMenuBar
    monitor.showBatteryPercentInMenuBar = true
    monitor.hardwarePower = hardware
    monitor.processSampler.setSamplesForPreview(
        fakeTopApps,
        measured: true,
        totalWatts: 1.34,
        readableCount: 612,
        deniedCount: 284
    )
    monitor.softwarePower = monitor.processSampler.softwarePower
    return monitor
}

@MainActor
private func renderPNG<V: View>(
    name: String,
    outputDir: URL,
    windowSize: NSSize,
    prepare: ((NSView) -> Void)? = nil,
    @ViewBuilder viewBuilder: () -> V
) -> Bool {
    let hosting = NSHostingView(rootView: viewBuilder())
    hosting.frame = NSRect(origin: .zero, size: windowSize)
    hosting.wantsLayer = true

    let window = NSWindow(
        contentRect: NSRect(x: 80, y: 80, width: windowSize.width, height: windowSize.height),
        styleMask: [.borderless],
        backing: .buffered,
        defer: false
    )
    window.appearance = NSAppearance(named: .aqua)
    window.isOpaque = true
    window.backgroundColor = NSColor(calibratedWhite: 0.95, alpha: 1.0)
    window.hasShadow = false
    window.contentView = hosting
    window.setFrame(NSRect(x: 80, y: 80, width: windowSize.width, height: windowSize.height), display: true)
    window.orderFrontRegardless()
    NSApp.activate(ignoringOtherApps: true)
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    hosting.layoutSubtreeIfNeeded()
    window.displayIfNeeded()
    CATransaction.commit()
    CATransaction.flush()
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
    if let prepare {
        prepare(hosting)
    }
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    hosting.layoutSubtreeIfNeeded()
    window.displayIfNeeded()
    CATransaction.commit()
    CATransaction.flush()

    // Render the AppKit view tree directly into a bitmap (independent of
    // WindowServer focus or occlusion state).
    var pngData: Data?
    if let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: Int(windowSize.width * 2),
        pixelsHigh: Int(windowSize.height * 2),
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) {
        rep.size = NSSize(width: windowSize.width, height: windowSize.height)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        hosting.displayIgnoringOpacity(hosting.bounds, in: NSGraphicsContext.current!)
        NSGraphicsContext.restoreGraphicsState()
        pngData = rep.representation(using: .png, properties: [:])
    }
    window.orderOut(nil)
    window.close()

    guard let data = pngData else {
        print("ERROR: failed to capture \(name)")
        return false
    }
    let url = outputDir.appendingPathComponent(name)
    do {
        try data.write(to: url)
        print("Wrote \(name) (\(data.count) bytes, \(Int(windowSize.width))x\(Int(windowSize.height)))")
        return true
    } catch {
        print("ERROR: cannot write \(url.path): \(error)")
        return false
    }
}

private func scrollScrollView(_ view: NSView, toY y: CGFloat) {
    if let scroll = view as? NSScrollView, let doc = scroll.documentView {
        let maxY = max(0, doc.frame.height - scroll.contentView.bounds.height)
        let target = min(max(0, y), maxY)
        scroll.contentView.scroll(to: NSPoint(x: 0, y: target))
        scroll.reflectScrolledClipView(scroll.contentView)
        return
    }
    for sub in view.subviews {
        scrollScrollView(sub, toY: y)
    }
}

private func popoverCard<V: View>(_ content: V) -> some View {
    content
        .frame(width: PopoverView.preferredWidth)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.black.opacity(0.08), lineWidth: 1)
        )
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(12)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.89, green: 0.92, blue: 0.97),
                    Color(red: 0.94, green: 0.95, blue: 0.98),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
}

private func hoverPanelCard<V: View>(_ content: V) -> some View {
    content
        .frame(width: 368, alignment: .topLeading)
        .padding(8)
        .modifier(ScreenshotGlassPanel())
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .padding(24)
        .frame(alignment: .topLeading)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.82, green: 0.88, blue: 0.95),
                    Color(red: 0.92, green: 0.94, blue: 0.97),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
}

private struct ScreenshotGlassPanel: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 12)
        if #available(macOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content.background(.ultraThinMaterial, in: shape)
        }
    }
}

@main
struct ScreenshotRendererMain {
    @MainActor
    static func main() {
        UserDefaults.standard.set(["en"], forKey: "AppleLanguages")
        UserDefaults.standard.set(true, forKey: "ApplePersistenceIgnoreState")
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)

        guard let outputPath = CommandLine.arguments.dropFirst().first else {
            print("Usage: render-screenshots <output-dir>")
            exit(2)
        }
        let outputDir = URL(fileURLWithPath: outputPath, isDirectory: true)
        try? FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

        let onBattery = makeFakeData(
            systemPowerW: 10.7, batteryPowerW: 10.7, acInputW: 0,
            isOnAC: false, isCharging: false, batteryPercent: 68
        )
        let onAC = makeFakeData(
            // Fictional supplemental discharge: AC 11.9 W + battery 15.0 W = system 26.9 W.
            // isCharging stays true (as on a real 15 W adapter) to prove it does not override
            // the measured current direction.
            systemPowerW: 26.9, batteryPowerW: 15.0, acInputW: 11.9,
            isOnAC: true, isCharging: true, batteryPercent: 76
        )
        let richMonitor = makeMonitor(data: onAC, hardware: fakeHardwareIdle)

        var ok = true

        ok = renderPNG(
            name: "popover-main-battery.png", outputDir: outputDir,
            windowSize: NSSize(width: 344, height: 552)
        ) { popoverCard(PopoverView(monitor: makeMonitor(data: onBattery))) } && ok

        ok = renderPNG(
            name: "popover-main-ac-charging.png", outputDir: outputDir,
            windowSize: NSSize(width: 344, height: 604)
        ) { popoverCard(PopoverView(monitor: makeMonitor(data: onAC, hardware: fakeHardwareIdle))) } && ok

        // Details hover panel split: upper part (Current Power + Battery
        // Health) and lower part scrolled so its bottom sits at the document's
        // natural end (never cuts a row in half).
        ok = renderPNG(
            name: "panel-details-power.png", outputDir: outputDir,
            windowSize: NSSize(width: 416, height: 1800)
        ) { hoverPanelCard(DetailWindowView(monitor: richMonitor, compactInPanel: true)) } && ok

        ok = renderPNG(
            name: "panel-details-cells.png", outputDir: outputDir,
            windowSize: NSSize(width: 416, height: 870),
            prepare: { root in scrollScrollView(root, toY: 100_000) }
        ) { hoverPanelCard(DetailWindowView(monitor: richMonitor, compactInPanel: true)) } && ok

        ok = renderPNG(
            name: "panel-top-processes.png", outputDir: outputDir,
            windowSize: NSSize(width: 416, height: 528)
        ) { hoverPanelCard(TopAppsView(monitor: richMonitor)) } && ok

        ok = renderPNG(
            name: "panel-settings.png", outputDir: outputDir,
            windowSize: NSSize(width: 416, height: 544)
        ) { hoverPanelCard(SettingsView(monitor: makeMonitor(data: onBattery))) } && ok

        print("Done. ok=\(ok)")
        exit(ok ? 0 : 1)
    }
}
