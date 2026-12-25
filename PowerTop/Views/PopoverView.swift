import SwiftUI

struct PopoverView: View {
    static let preferredWidth: CGFloat = 280

    let monitor: PowerMonitor
    var openDetails: (() -> Void)? = nil
    /// Supplies the popover's own window so the hover panel can sit beside it.
    var hoverSourceWindow: (() -> NSWindow?)? = nil

    private var data: PowerData { monitor.currentData }
    private var hoverPanel: HoverPanelController { .shared }

    private func hoverShow(_ content: HoverPanelContent) {
        hoverPanel.show(content, nextTo: hoverSourceWindow?())
    }

    var body: some View {
        contentSections
            .frame(width: Self.preferredWidth, alignment: .topLeading)
            .fixedSize(horizontal: false, vertical: true)
            .tint(monitor.lowPowerModeEnabled ? .orange : Color.accentColor)
            .onAppear {
                DispatchQueue.main.async {
                    NSApp.keyWindow?.makeFirstResponder(nil)
                }
            }
    }

    // The actual stacked sections (no extra frame/fixed/background here).
    private var contentSections: some View {
        VStack(spacing: 0) {
            if !monitor.isDataAvailable {
                unavailableBanner
            }
            headerSection
            Divider().padding(.horizontal, PowerLayout.popoverInset)
            powerFlowDiagram
                .padding(.vertical, 8)
            Divider().padding(.horizontal, PowerLayout.popoverInset)
            metricsSection
                .padding(.horizontal, PowerLayout.popoverInset)
                .padding(.vertical, 8)
                .onHover { inside in hoverChanged(inside, panel: .topApps) }
            Divider().padding(.horizontal, PowerLayout.popoverInset)
            batterySection
                .padding(.horizontal, PowerLayout.popoverInset)
                .padding(.vertical, 8)
                .onHover { inside in hoverChanged(inside, panel: .details) }
            Divider().padding(.horizontal, PowerLayout.popoverInset)
            footerSection
                .padding(.horizontal, PowerLayout.popoverInset)
                .padding(.vertical, 8)
                .onHover { inside in hoverChanged(inside, panel: .settings) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Capsule background widens beyond the row without indenting its icon or
    /// text, so primary and secondary rows share one left-alignment column.
    private func capsuleRowBackground() -> some View {
        Capsule()
            .fill(.quaternary)
            .padding(.horizontal, -PowerLayout.capsuleInset)
    }

    private func hoverChanged(_ inside: Bool, panel: HoverPanelContent) {
        if inside { hoverShow(panel) } else { hoverPanel.sourceExited() }
    }

    private var unavailableBanner: some View {
        HStack(spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            Text(String(localized: "Built-in battery not detected. PowerTop requires a MacBook."))
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.orange.opacity(0.08))
    }

    private var headerIconColor: Color {
        if data.isConnectingAC { return .secondary }
        return data.effectiveIsOnAC ? .green : .orange
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(spacing: PowerLayout.iconSpacing) {
            CenterAlignedSymbol(
                name: data.effectiveIsOnAC ? "powerplug.fill" : "battery.50",
                size: 19,
                color: headerIconColor
            )
            .frame(width: PowerLayout.iconColumn, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                Text(data.powerSourceDescription)
                    .font(.system(size: 13, weight: .semibold))
                Text(String(format: "%.1f W", data.headerPowerW))
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
            }

            Spacer()
        }
        .padding(.horizontal, PowerLayout.popoverInset)
        .padding(.top, 12)
        .padding(.bottom, 8)
    }

    // MARK: - Power Flow Diagram

    @ViewBuilder
    private var powerFlowDiagram: some View {
        Group {
            if data.isConnectingAC {
                connectingACDiagram
            } else if data.isSupplementalDischarge {
                supplementalDischargeDiagram
            } else if data.effectiveIsOnAC {
                acPoweredDiagram
            } else {
                batteryPoweredDiagram
            }
        }
        .padding(.horizontal, PowerLayout.popoverInset)
    }

    private var connectingACDiagram: some View {
        VStack(spacing: 6) {
            sourceBox(
                title: String(localized: "AC Connecting"),
                value: "—",
                color: .secondary,
                icon: "powerplug.fill"
            )
            Image(systemName: "arrowtriangle.down.fill")
                .font(.system(size: 8))
                .foregroundStyle(.secondary)
            destBox(
                title: String(localized: "System"),
                value: String(format: "%.1f W", data.systemPowerW),
                color: .primary,
                icon: "desktopcomputer"
            )
        }
    }

    private var acPoweredDiagram: some View {
        VStack(spacing: 6) {
            sourceBox(
                title: String(localized: "AC Powered"),
                value: String(format: "%.1f W", data.effectiveACOutputW),
                color: .green,
                icon: "powerplug.fill"
            )
            Image(systemName: "arrowtriangle.down.fill")
                .font(.system(size: 8))
                .foregroundStyle(.secondary)

            if data.isBatteryCharging {
                HStack(spacing: 10) {
                    destBox(
                        title: String(localized: "Battery Charging"),
                        value: String(format: "%.1f W", data.batteryChargeRateW),
                        color: .blue,
                        icon: "battery.100.bolt"
                    )
                    destBox(
                        title: String(localized: "System"),
                        value: String(format: "%.1f W", data.systemPowerW),
                        color: .primary,
                        icon: "desktopcomputer"
                    )
                }
            } else {
                destBox(
                    title: String(localized: "System"),
                    value: String(format: "%.1f W", data.systemPowerW),
                    color: .primary,
                    icon: "desktopcomputer"
                )
            }
        }
    }

    private var supplementalDischargeDiagram: some View {
        VStack(spacing: 6) {
            HStack(spacing: 10) {
                sourceBox(
                    title: String(localized: "AC Powered"),
                    value: String(format: "%.1f W", data.effectiveACOutputW),
                    color: .green,
                    icon: "powerplug.fill"
                )
                sourceBox(
                    title: String(localized: "Battery Discharge"),
                    value: String(format: "%.1f W", data.batterySupplementalW),
                    color: .orange,
                    icon: "battery.50"
                )
            }

            Image(systemName: "arrowtriangle.down.fill")
                .font(.system(size: 8))
                .foregroundStyle(.secondary)

            destBox(
                title: String(localized: "System"),
                value: String(format: "%.1f W", data.systemPowerW),
                color: .primary,
                icon: "desktopcomputer"
            )
        }
    }

    private var batteryPoweredDiagram: some View {
        VStack(spacing: 6) {
            sourceBox(
                title: String(localized: "Battery Discharge"),
                value: String(format: "%.1f W", data.systemPowerW),
                color: .orange,
                icon: "battery.50"
            )
            Image(systemName: "arrowtriangle.down.fill")
                .font(.system(size: 8))
                .foregroundStyle(.secondary)
            destBox(
                title: String(localized: "System"),
                value: String(format: "%.1f W", data.systemPowerW),
                color: .primary,
                icon: "desktopcomputer"
            )
        }
    }

    private func sourceBox(title: String, value: String, color: Color, icon: String) -> some View {
        VStack(spacing: 3) {
            HStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 10))
                Text(title).font(.system(size: 10))
            }
            .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(color)
        }
        .padding(.horizontal, 10).padding(.vertical, 5)
        .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 6))
    }

    private func destBox(title: String, value: String, color: Color, icon: String) -> some View {
        VStack(spacing: 3) {
            HStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 10))
                Text(title).font(.system(size: 10))
            }
            .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(color)
        }
        .padding(.horizontal, 10).padding(.vertical, 5)
        .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 6))
    }

    // MARK: - Metrics

    /// Hardware minus software (measured figures only): the part of the SoC
    /// package power that is NOT attributed to the current user's processes —
    /// kernel / system daemons, other users' processes (`proc_pid_rusage` is
    /// refused without root), GPU / ANE / DRAM / DCS which the per-process CPU
    /// energy counters do not attribute, plus sampling-window differences.
    /// nil when either side is unavailable, so no fake 0 W is ever shown.
    private var differencePowerW: Double? {
        PowerAttribution.differenceW(
            hardwareW: monitor.effectiveHardwarePower?.totalW,
            software: monitor.softwarePower
        )
    }

    /// Tinted capsule behind an emphasised power row. Same shape and horizontal
    /// bleed as `capsuleRowBackground()` so every row background lines up.
    private func tintedCapsule(_ accent: PowerAccent) -> some View {
        Capsule()
            .fill(accent.fill)
            .padding(.horizontal, -PowerLayout.capsuleInset)
    }

    private var metricsSection: some View {
        VStack(spacing: 6) {
            // The four power rows are the highlighted figures: each has its own
            // accent colour on icon, label and bold 13 pt rounded value, with a
            // matching tinted capsule (blue / green / indigo / purple). Secondary
            // rows below stay neutral.
            //
            // System Power (battery side) is whole-machine load; its note states
            // that the gap to Hardware Power is what sits outside the SoC
            // package (display, storage, peripherals, board / conversion losses).
            HStack(spacing: 8) {
                PowerRowView(
                    icon: "desktopcomputer",
                    iconColor: PowerAccent.system.tint,
                    label: String(localized: "System Power"),
                    value: String(format: "%.1f W", data.systemPowerW),
                    note: String(localized: "Whole-machine load; above hardware by display, storage, peripherals, etc."),
                    emphasized: true,
                    accent: .system
                )
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.vertical, 7)
            .background { tintedCapsule(.system) }

            // Hardware telemetry total (IOReport, measured), the software total
            // attributed to this user's processes (kernel energy counters,
            // measured) and the difference (hardware not attributed to those
            // processes). Rows appear only when a live reading exists — no
            // placeholder and never NaN.
            if let hardware = monitor.effectiveHardwarePower, let total = hardware.totalW {
                PowerRowView(
                    icon: "cpu",
                    iconColor: PowerAccent.hardware.tint,
                    label: String(localized: "Hardware Power"),
                    value: String(format: "%.1f W", total),
                    note: hardware.source == .powermetricsRoot
                        ? String(localized: "root measured · powermetrics (experimental; CPU/GPU/ANE, no DRAM/DCS)")
                        : String(localized: "Measured SoC package (CPU/GPU/ANE/DRAM, etc.)"),
                    emphasized: true,
                    accent: .hardware
                )
                .padding(.vertical, 7)
                .background { tintedCapsule(.hardware) }
            }

            if let software = monitor.softwarePower, software.source == .measured, let watts = software.watts {
                PowerRowView(
                    icon: "square.stack.3d.up.fill",
                    iconColor: PowerAccent.software.tint,
                    label: String(localized: "Software Power"),
                    value: String(format: "%.1f W", watts),
                    note: String(localized: "CPU energy attributed to the current user's processes"),
                    emphasized: true,
                    accent: .software
                )
                .padding(.vertical, 7)
                .background { tintedCapsule(.software) }
            }

            if let difference = differencePowerW {
                PowerRowView(
                    icon: "plus.forwardslash.minus",
                    iconColor: PowerAccent.difference.tint,
                    label: String(localized: "Difference Power"),
                    value: String(format: "%.1f W", difference),
                    note: String(localized: "Hardware not attributed to processes (kernel, other users, GPU, etc.)"),
                    emphasized: true,
                    accent: .difference
                )
                .padding(.vertical, 7)
                .background { tintedCapsule(.difference) }
            }

            if monitor.isRootPrecisionActive {
                HStack(spacing: 6) {
                    Image(systemName: "lock.open.fill")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: PowerLayout.iconColumn, alignment: .leading)
                    Text(String(localized: "High-Precision mode · root measured (powermetrics, experimental)"))
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.leading, 2)
                .padding(.vertical, 1)
            }

            if data.effectiveIsOnAC && !data.isConnectingAC {
                PowerRowView(icon: "powerplug.fill", iconColor: .green, label: String(localized: "AC Adapter Output"), value: String(format: "%.1f W", data.effectiveACOutputW))
            }

            if data.isBatteryCharging {
                PowerRowView(
                    icon: "arrow.down.to.line",
                    iconColor: .blue,
                    label: String(localized: "Battery Charging"),
                    value: String(format: "%.1f W", data.batteryChargeRateW)
                )
            } else if data.isSupplementalDischarge {
                PowerRowView(
                    icon: "arrow.up.right.and.arrow.down.left",
                    iconColor: .orange,
                    label: String(localized: "Battery Supplement"),
                    value: String(format: "%.1f W", data.batterySupplementalW)
                )
            }

            if data.effectiveIsOnAC && data.acAdapterWattage > 0 {
                PowerRowView(
                    icon: "bolt.fill",
                    iconColor: .green,
                    label: String(localized: "Charger Spec"),
                    value: "\(data.acAdapterWattage) W" + (data.adapterDescription.map { " (\($0))" } ?? "")
                )
            }

            if data.dataSource == .legacy {
                PowerRowView(
                    icon: "exclamationmark.triangle.fill",
                    iconColor: .yellow,
                    label: String(localized: "Data Source"),
                    value: String(localized: "Estimation Mode"),
                    wrapsValue: true
                )
            }
        }
    }

    // MARK: - Battery

    private var batterySection: some View {
        VStack(spacing: 6) {
            // Details is a display-only row placed first in this group.
            // Hovering still opens the .details panel via batterySection's
            // onHover; clicking does nothing.
            HStack(spacing: PowerLayout.iconSpacing) {
                CenterAlignedSymbol(name: "chart.bar.doc.horizontal", color: .primary)
                    .frame(width: PowerLayout.iconColumn, alignment: .leading)
                Text(String(localized: "Details"))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.tertiary)
            }
            .font(.system(size: 12))
            .padding(.vertical, 8)
            .background { capsuleRowBackground() }

            let levelTint: Color = data.batteryPercent <= 20
                ? .red
                : (data.batteryPercent <= 50 ? .orange : .green)
            PopoverMetricBarRow(
                icon: "battery.100",
                iconColor: levelTint,
                label: String(localized: "Battery Level"),
                progress: Double(data.batteryPercent),
                valueText: "\(data.batteryPercent)%",
                barTint: levelTint
            )

            if let timeText = data.estimatedTimeRemainingText {
                PowerRowView(
                    icon: "clock",
                    iconColor: data.isBatteryCharging ? .blue : .orange,
                    label: data.estimatedTimeRemainingLabel,
                    value: timeText
                )
            }

            if let health = data.batteryHealthPercent {
                let healthTint: Color = health >= 80 ? .green : (health >= 60 ? .orange : .red)
                PopoverMetricBarRow(
                    icon: "heart.fill",
                    iconColor: healthTint,
                    label: String(localized: "Health"),
                    progress: Double(health),
                    valueText: "\(health)%",
                    barTint: healthTint,
                    valueColor: healthTint
                )
            }

            if let temp = data.batteryTemperatureC {
                PowerRowView(icon: "thermometer.medium", iconColor: temp > 40 ? .red : .secondary, label: String(localized: "Battery Temp"), value: String(format: "%.1f °C", temp))
            }
            if let cycles = data.cycleCount {
                PowerRowView(icon: "arrow.triangle.2.circlepath", iconColor: .secondary, label: String(localized: "Cycle Count"), value: "\(cycles)" + (data.designCycleCount.map { "/\($0)" } ?? ""))
            }
            if let voltage = data.batteryVoltageMV {
                PowerRowView(icon: "waveform.path", iconColor: .secondary, label: String(localized: "Battery Voltage"), value: String(format: "%.2f V", Double(voltage) / 1000.0))
            }
            if let reason = data.notChargingReasonDescription,
               data.effectiveIsOnAC && !data.isConnectingAC && !data.isBatteryCharging {
                PowerRowView(
                    icon: "info.circle",
                    iconColor: .blue,
                    label: String(localized: "Not Charging Reason"),
                    value: reason,
                    wrapsValue: true
                )
            }
        }
    }

    // MARK: - Footer

    private var footerSection: some View {
        VStack(spacing: 6) {
            // Settings is a display-only row. Hovering footerSection opens the
            // .settings panel (onHover below), so the panel is the entry point;
            // its toggles and buttons stay fully operable.
            HStack(spacing: PowerLayout.iconSpacing) {
                CenterAlignedSymbol(name: "gearshape", color: .primary)
                    .frame(width: PowerLayout.iconColumn, alignment: .leading)
                Text(String(localized: "Settings"))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.tertiary)
            }
            .font(.system(size: 12))
            .padding(.vertical, 8)
            .background { capsuleRowBackground() }

            HStack {
                Spacer()

                Text(AppInfo.versionLabel)
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                    .monospacedDigit()

                Button(String(localized: "Quit")) {
                    NSApplication.shared.terminate(nil)
                }
                .font(.system(size: 11))
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }
        }
    }

}

// MARK: - Popover metric bar row

/// Icon + fixed label + flexible bar + trailing value — bar starts align in EN/ZH.
/// Font matches `PowerRowView` (12pt system, no scale-down, no rounded digits).
private struct PopoverMetricBarRow: View {
    /// Fits English "Battery Level" at full 12pt without shrinking the label.
    static let labelWidth: CGFloat = 96
    static let valueMinWidth: CGFloat = 40

    let icon: String
    let iconColor: Color
    let label: String
    let progress: Double
    var total: Double = 100
    let valueText: String
    let barTint: Color
    var valueColor: Color = .primary

    var body: some View {
        HStack(alignment: .center, spacing: PowerLayout.iconSpacing) {
            CenterAlignedSymbol(name: icon, color: iconColor)
                .frame(width: PowerRowView.iconWidth, alignment: .leading)

            Text(label)
                .foregroundStyle(.secondary)
                .frame(width: Self.labelWidth, alignment: .leading)
                .lineLimit(1)

            ProgressView(value: min(max(progress, 0), total), total: max(total, 1))
                .progressViewStyle(.linear)
                .tint(barTint)

            Text(valueText)
                .fontWeight(.medium)
                .monospacedDigit()
                .foregroundStyle(valueColor)
                .frame(minWidth: Self.valueMinWidth, alignment: .trailing)
        }
        .font(.system(size: 12))
    }
}
