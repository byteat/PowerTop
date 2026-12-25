import SwiftUI

struct DetailWindowView: View {
    static let preferredWidth: CGFloat = 480

    let monitor: PowerMonitor

    /// When embedded in the hover panel, the panel owns the width and the
    /// internal ScrollView owns the height; drop the standalone minHeight so it
    /// cannot force the panel to 500+ pt. Standalone windows keep 480 × 640.
    var compactInPanel: Bool = false

    private var data: PowerData { monitor.currentData }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if monitor.isDataAvailable {
                    currentPowerSection
                    batteryHealthSection
                    if hasCellData { cellDataSection }
                    if hasLifetimeData { lifetimeSection }
                    if hasDeviceInfo { deviceInfoSection }
                    footerTimestamp
                } else {
                    unavailableState
                }
            }
            // Compact mode keeps 12 pt on three sides and 20 pt on the trailing
            // side so the scroller does not crowd the right edge of the text.
            .padding(.top, compactInPanel ? 12 : 20)
            .padding(.leading, compactInPanel ? 12 : 20)
            .padding(.bottom, compactInPanel ? 12 : 20)
            .padding(.trailing, 20)
        }
        // Standalone windows keep 480; inside the compact hover panel match its
        // 368 width so the content fills the panel without horizontal slack.
        .frame(width: compactInPanel ? 368 : Self.preferredWidth)
        // In the panel the width comes from the panel body and the height is
        // bounded there; a minHeight here would expand the panel past the screen.
        .frame(minHeight: compactInPanel ? nil : 500)
        // The hover panel already has a glass surface; a second opaque window
        // background here would cover it and create a nested frame.
        .background {
            if !compactInPanel {
                Rectangle().fill(.windowBackground)
            }
        }
        .tint(monitor.lowPowerModeEnabled ? .orange : Color.accentColor)
        .focusEffectDisabled()
        .onAppear {
            DispatchQueue.main.async {
                NSApp.keyWindow?.makeFirstResponder(nil)
            }
        }
    }

    // MARK: - Current Power (merged power + contextual charging)

    private var currentPowerSection: some View {
        DetailSection(title: String(localized: "Current Power"), icon: "bolt.fill", color: .green, compact: compactInPanel) {
            DetailRow(label: String(localized: "Power Source"), value: data.powerSourceDescription)
            DetailRow(
                label: String(localized: "System Power"),
                value: String(format: "%.1f W", data.systemPowerW),
                highlight: true
            )

            if data.effectiveIsOnAC && !data.isConnectingAC {
                DetailRow(
                    label: String(localized: "AC Adapter Output"),
                    value: String(format: "%.1f W", data.effectiveACOutputW)
                )
            }

            if data.isBatteryCharging {
                DetailRow(
                    label: String(localized: "Battery Charging"),
                    value: String(format: "%.1f W", data.batteryChargeRateW)
                )
            } else if data.isSupplementalDischarge {
                DetailRow(
                    label: String(localized: "Battery Supplement"),
                    value: String(format: "%.1f W", data.batterySupplementalW)
                )
            } else if !data.effectiveIsOnAC, data.batteryPowerW > 0.3 {
                DetailRow(
                    label: String(localized: "Battery Discharging Power"),
                    value: String(format: "%.1f W", data.batteryPowerW)
                )
            } else if data.effectiveIsOnAC, data.batteryPowerW < -0.3 {
                DetailRow(
                    label: String(localized: "Battery Charging Power"),
                    value: String(format: "%.1f W", abs(data.batteryPowerW))
                )
            }

            if data.effectiveIsOnAC && !data.isConnectingAC && data.acAdapterWattage > 0 {
                DetailRow(
                    label: String(localized: "Charger Spec"),
                    value: "\(data.acAdapterWattage) W" + (data.adapterDescription.map { " (\($0))" } ?? "")
                )
                let usage = data.effectiveACOutputW / Double(data.acAdapterWattage) * 100
                OverviewMetricRow(
                    label: String(localized: "Charger Load Rate"),
                    value: String(format: "%.0f%%", usage),
                    barValue: min(usage, 100),
                    barTotal: 100,
                    barTint: usage > 90 ? .orange : .green
                )
            }

            if let timeText = data.estimatedTimeRemainingText {
                DetailRow(label: data.estimatedTimeRemainingLabel, value: timeText)
                if let footnote = data.estimatedTimeFootnote {
                    Text(footnote)
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                }
            }

            if data.effectiveIsOnAC && !data.isConnectingAC {
                DetailSubheading(String(localized: "Charging Status"))
                DetailRow(
                    label: String(localized: "Charging Status"),
                    value: data.isBatteryCharging ? String(localized: "Charging") : String(localized: "Not Charging")
                )
                if data.fullyCharged {
                    DetailRow(label: String(localized: "Fully Charged"), value: String(localized: "Yes"))
                }
                if let reason = data.notChargingReasonDescription {
                    DetailRow(label: String(localized: "Not Charging Reason"), value: reason)
                }
                if let cv = data.chargingVoltageMV {
                    DetailRow(
                        label: String(localized: "Cell Charging Voltage"),
                        value: String(format: "%.3f V", Double(cv) / 1000.0)
                    )
                }
                if let cc = data.chargingCurrentMA {
                    DetailRow(label: String(localized: "Charging Current"), value: String(format: "%d mA", cc))
                }
                if let vac = data.vacVoltageLimit {
                    DetailRow(
                        label: String(localized: "Max Charging Voltage Limit"),
                        value: String(format: "%.3f V", Double(vac) / 1000.0)
                    )
                }
            }

            // Hardware telemetry (IOReport): measured per-rail power and the
            // SoC package total, shown alongside the battery-side System Power
            // above with a note explaining why the two figures differ.
            if let hardware = monitor.hardwarePower, hardware.hasAnyValue {
                DetailSubheading(String(localized: "Hardware Power (measured)"))
                if let total = hardware.totalW {
                    DetailRow(
                        label: hardware.packageW != nil
                            ? String(localized: "SoC Package")
                            : String(localized: "Hardware Telemetry Total"),
                        value: String(format: "%.1f W", total),
                        highlight: true
                    )
                }
                if let cpu = hardware.cpuW {
                    DetailRow(label: "CPU", value: String(format: "%.1f W", cpu))
                }
                if let efficiency = hardware.efficiencyW {
                    DetailRow(label: String(localized: "Efficiency cores"), value: String(format: "%.1f W", efficiency))
                }
                if let performance = hardware.performanceW {
                    DetailRow(label: String(localized: "Performance cores"), value: String(format: "%.1f W", performance))
                }
                if let gpu = hardware.gpuW {
                    DetailRow(label: "GPU", value: String(format: "%.1f W", gpu))
                }
                if let ane = hardware.aneW {
                    DetailRow(label: "ANE", value: String(format: "%.1f W", ane))
                }
                if let dram = hardware.dramW {
                    DetailRow(label: "DRAM", value: String(format: "%.1f W", dram))
                }
                if let dcs = hardware.dcsW {
                    DetailRow(label: String(localized: "DCS (memory controller)"), value: String(format: "%.1f W", dcs))
                }
                DetailRow(
                    label: String(localized: "Telemetry Source"),
                    value: hardware.source == .clpc
                        ? String(localized: "AppleCLPC energy counters (IOReport)")
                        : String(localized: "IOReport Energy Model")
                )
                Text(String(localized: "Hardware telemetry is measured from IOReport energy counters. The battery-side System Power above comes from AppleSmartBattery telemetry; the two measure at different points, so System Power − Hardware Power includes display, storage, peripherals and board/power-conversion losses that are not inside the SoC package."))
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // Software power: kernel per-process energy counters when readable
            // (current user's processes only), otherwise the CPU-share estimate.
            if let software = monitor.softwarePower {
                DetailSubheading(String(localized: "Software Power"))
                if software.source == .measured, let watts = software.watts {
                    DetailRow(
                        label: String(localized: "Attributed Software Power"),
                        value: String(format: "%.1f W", watts),
                        highlight: true
                    )
                }
                DetailRow(
                    label: String(localized: "Software Power Source"),
                    value: software.source == .measured
                        ? String(localized: "Measured (per-process energy counters)")
                        : String(localized: "Estimated (CPU share × system power)")
                )
                Text(software.source == .measured
                    ? String(localized: "Measured from the kernel's per-process CPU energy counters. Only processes owned by the current user are readable without root; system and other users' processes are not included. GPU energy is not attributed per process.")
                    : String(localized: "Estimated from each process's CPU share of system power. Not official per-app watts."))
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // Difference Power = Hardware Power − Software Power (measured
            // figures only). Shown only when both sides are live measurements.
            if let difference = PowerAttribution.differenceW(
                hardwareW: monitor.hardwarePower?.totalW,
                software: monitor.softwarePower
            ) {
                DetailSubheading(String(localized: "Difference Power"))
                DetailRow(
                    label: String(localized: "Difference Power"),
                    value: String(format: "%.1f W", difference),
                    highlight: true
                )
                Text(String(localized: "Difference Power = Hardware Power − Software Power: the part of the SoC package not attributed to the current user's processes — kernel and system daemons, other users' processes (not readable without root), GPU/ANE/DRAM/DCS units that per-process CPU counters do not attribute, and sampling-window differences."))
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if data.wallPowerW != nil || data.adapterEfficiencyLossW != nil || data.averageSystemPowerW != nil {
                DetailSubheading(String(localized: "Historical Averages"))
                if let avg = data.averageSystemPowerW, avg > 0.5 {
                    DetailRow(
                        label: String(localized: "Average System Power"),
                        value: String(format: "%.1f W", avg)
                    )
                }
                if let wall = data.wallPowerW {
                    DetailRow(
                        label: String(localized: "Avg Wall Outlet Power"),
                        value: String(format: "%.1f W", wall)
                    )
                }
                if let loss = data.adapterEfficiencyLossW {
                    DetailRow(
                        label: String(localized: "Avg Adapter Loss"),
                        value: String(format: "%.1f W", loss)
                    )
                }
            }

            if data.effectiveIsOnAC && !data.isConnectingAC {
                if let sv = data.systemVoltageMV {
                    DetailRow(
                        label: String(localized: "Charger Output Voltage"),
                        value: String(format: "%.2f V", Double(sv) / 1000.0)
                    )
                }
                if let sc = data.systemCurrentMA {
                    DetailRow(
                        label: String(localized: "Charger Output Current"),
                        value: String(format: "%.3f A", Double(sc) / 1000.0)
                    )
                }
            }

            if data.dataSource == .legacy {
                DetailRow(
                    label: String(localized: "Data Source"),
                    value: String(localized: "Estimation Mode — telemetry unavailable")
                )
            }
        }
    }

    // MARK: - Battery Health

    private var batteryHealthSection: some View {
        DetailSection(title: String(localized: "Battery Health"), icon: "heart.fill", color: healthColor, compact: compactInPanel) {
            DetailSubheading(String(localized: "At a Glance"))
            OverviewMetricRow(
                label: String(localized: "Battery Level"),
                value: "\(batteryLevelPercent)%",
                barValue: Double(batteryLevelPercent),
                barTotal: 100,
                barTint: batteryLevelBarTint
            )
            OverviewMetricRow(
                label: String(localized: "Health"),
                value: data.batteryHealthPercent.map { "\($0)%" } ?? unavailableValue,
                highlight: data.batteryHealthPercent != nil,
                barValue: data.batteryHealthPercent.map(Double.init),
                barTotal: 100,
                barTint: healthColor
            )
            OverviewMetricRow(
                label: String(localized: "Cycle / Design Life"),
                value: cycleCountText,
                barValue: cycleCountBar?.0,
                barTotal: cycleCountBar?.1 ?? 100,
                barTint: .secondary
            )

            // Capacity and energy paired on one row: capacity first, energy
            // after a divider, with a column header to distinguish the units.
            CapacityEnergyHeader()
            CapacityEnergyRow(
                label: String(localized: "Design Capacity"),
                capacity: formatCapacityMAH(data.designCapacityMAH),
                energy: formatWh(data.designEnergyWh)
            )
            CapacityEnergyRow(
                label: String(localized: "Current Full Charge"),
                capacity: formatCapacityMAH(data.fullChargeCapacityMAH ?? data.rawMaxCapacityMAH),
                energy: formatWh(data.fullChargeEnergyWh)
            )
            CapacityEnergyRow(
                label: String(localized: "Remaining Charge"),
                capacity: formatCapacityMAH(data.remainingCapacityMAH),
                energy: formatWh(data.currentEnergyWh)
            )
            DetailRow(
                label: String(localized: "Calibrated Full Charge"),
                value: formatCapacityMAH(data.nominalChargeCapacityMAH)
            )

            if hasChargingCareDetails {
                DetailSubheading(String(localized: "Charging & Care"))
                if data.chargeLimitPercent < 100 {
                    DetailRow(
                        label: String(localized: "Charge Limit"),
                        value: chargeLimitText
                    )
                }
                if let minSoc = data.dailyMinSoc, let maxSoc = data.dailyMaxSoc {
                    DetailRow(
                        label: String(localized: "Optimized Charging Range"),
                        value: "\(minSoc)% – \(maxSoc)%"
                    )
                }
                if let temp = data.batteryTemperatureC {
                    DetailRow(
                        label: String(localized: "Battery Temp"),
                        value: String(format: "%.1f °C", temp)
                    )
                }
            }

            if hasElectricalReadings {
                DetailSubheading(String(localized: "Live Readings"))
                if let voltage = data.batteryVoltageMV {
                    DetailRow(
                        label: String(localized: "Battery Voltage"),
                        value: String(format: "%.2f V", Double(voltage) / 1000.0)
                    )
                }
                if let amp = data.batteryAmperageMA {
                    let sign = amp > 0
                        ? String(localized: "Discharging")
                        : (amp < 0 ? String(localized: "Charging") : String(localized: "Idle"))
                    DetailRow(
                        label: String(localized: "Battery Current"),
                        value: String(format: "%d mA (%@)", abs(amp), sign)
                    )
                }
                if let instant = data.instantAmperageMA {
                    DetailRow(
                        label: String(localized: "Battery Instant Current"),
                        value: String(format: "%d mA", instant)
                    )
                }
            }

            if hasStatusAlerts {
                DetailSubheading(String(localized: "Status & Alerts"))
                if let critical = data.atCriticalLevel {
                    DetailRow(
                        label: String(localized: "Critical Low Battery"),
                        value: critical ? String(localized: "Yes") : String(localized: "No")
                    )
                }
                if let failure = data.permanentFailureStatus {
                    DetailRow(
                        label: String(localized: "Permanent Failure Status"),
                        value: failure == 0
                            ? String(localized: "Normal")
                            : String(format: String(localized: "Abnormal (%d)"), failure)
                    )
                }
            }
        }
    }

    // MARK: - Additional sections

    private var cellDataSection: some View {
        DetailSection(title: String(localized: "Cell Data"), icon: "battery.100", color: .cyan, compact: compactInPanel) {
            if let topology = cellTopologyDescription {
                Text(topology)
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
                    .padding(.bottom, 2)
            }

            if let cells = data.cellVoltagesMV, let balance = seriesVoltageBalanceSummary(cells) {
                DetailRow(label: String(localized: "Series Voltage Balance"), value: balance)
            }
            if usesSeriesParallelLayout,
               let currents = data.batteryParallelCellCurrents,
               let balance = parallelCurrentBalanceSummary(currents) {
                DetailRow(label: String(localized: "Parallel Current Balance"), value: balance)
            }

            if usesSeriesParallelLayout {
                DetailSubheading(String(localized: "Series Groups"))
                Text(String(localized: "Series group Qmax is the parallel pair's estimated full-charge capacity (mAh), not derived from cell currents."))
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                    .padding(.bottom, 2)
                ForEach(Array(seriesGroupEntries.enumerated()), id: \.offset) { idx, entry in
                    DetailRow(
                        label: String(format: String(localized: "Series Group %d"), idx + 1),
                        value: seriesGroupSummary(voltageMV: entry.voltageMV, qmaxMAH: entry.qmaxMAH)
                    )
                }
                if let currents = data.batteryParallelCellCurrents, !currents.isEmpty {
                    DetailSubheading(String(localized: "Parallel Cell Currents"))
                    Text(String(localized: "Instantaneous current per parallel cell; unequal split within a group is normal."))
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                        .padding(.bottom, 2)
                    ForEach(Array(currents.enumerated()), id: \.offset) { _, cell in
                        DetailRow(
                            label: parallelCellLabel(bankID: cell.bankID, cellID: cell.cellID),
                            value: "\(cell.currentMA) mA"
                        )
                    }
                }
            } else {
                ForEach(Array(cellDisplayEntries.enumerated()), id: \.offset) { idx, entry in
                    DetailRow(
                        label: String(format: String(localized: "Cell %d"), idx + 1),
                        value: cellSummary(voltageMV: entry.voltageMV, qmaxMAH: entry.qmaxMAH)
                    )
                }
            }
        }
    }

    private var lifetimeSection: some View {
        DetailSection(title: String(localized: "Lifetime Statistics"), icon: "clock.arrow.circlepath", color: .purple, compact: compactInPanel) {
            DetailSubheading(String(localized: "Since First Use"))
            if let total = data.totalOperatingTimeMin {
                let hours = total / 60
                DetailRow(
                    label: String(localized: "Total Operating Time"),
                    value: "\(hours) \(String(localized: "hours"))"
                )
            }
            if let maxT = data.lifetimeMaxTempC {
                let c = TemperatureUnits.lifetimeCelsius(fromWholeDegrees: maxT)
                DetailRow(label: String(localized: "Battery Max Temperature"), value: "\(c) °C")
            }
            if let minT = data.lifetimeMinTempC {
                let c = TemperatureUnits.lifetimeCelsius(fromWholeDegrees: minT)
                DetailRow(label: String(localized: "Battery Min Temperature"), value: "\(c) °C")
            }
            if let avgT = data.lifetimeAvgTempC {
                DetailRow(
                    label: String(localized: "Battery Avg Temperature"),
                    value: String(format: "%.1f °C", TemperatureUnits.lifetimeAvgCelsius(fromDecidegrees: avgT))
                )
            }
            if let maxV = data.lifetimeMaxPackVoltageMV {
                DetailRow(
                    label: String(localized: "Max Pack Voltage"),
                    value: String(format: "%.3f V", Double(maxV) / 1000.0)
                )
            }
            if let minV = data.lifetimeMinPackVoltageMV {
                DetailRow(
                    label: String(localized: "Min Pack Voltage"),
                    value: String(format: "%.3f V", Double(minV) / 1000.0)
                )
            }
            if let maxCharge = data.lifetimeMaxChargeCurrentMA, maxCharge < 100_000 {
                DetailRow(label: String(localized: "Max Charging Current"), value: "\(maxCharge) mA")
            }
            if let maxDischarge = data.lifetimeMaxDischargeCurrentMA, maxDischarge < 100_000 {
                DetailRow(label: String(localized: "Max Discharging Current"), value: "\(maxDischarge) mA")
            }
            if let discCount = data.batteryCellDisconnectCount {
                DetailRow(
                    label: String(localized: "Protection Trigger Count"),
                    value: protectionTriggerLabel(count: discCount)
                )
            }
        }
    }

    private var deviceInfoSection: some View {
        DetailSection(title: String(localized: "Device Information"), icon: "info.circle", color: .blue, compact: compactInPanel) {
            if let serial = data.batterySerial {
                DetailRow(label: String(localized: "Battery Serial Number"), value: serial)
            }
            if let name = data.deviceName {
                DetailRow(label: String(localized: "Battery Management Chip"), value: name)
            }
            if let mfg = data.batteryManufactureDate {
                DetailRow(label: String(localized: "Manufacture Date"), value: mfg)
            }
        }
    }

    private var footerTimestamp: some View {
        HStack {
            Spacer()
            Text(
                String(
                    format: String(localized: "Updated at %@"),
                    data.timestamp.formatted(date: .omitted, time: .standard)
                )
            )
            .font(.system(size: 10))
            .foregroundStyle(.tertiary)
            .monospacedDigit()
        }
    }

    private var unavailableState: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.largeTitle)
                .foregroundStyle(.orange)
            Text(String(localized: "Built-in battery not detected. PowerTop requires a MacBook."))
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    // MARK: - Helpers

    private var hasCellData: Bool {
        !cellDisplayEntries.isEmpty
            || !(data.batteryParallelCellCurrents?.isEmpty ?? true)
    }

    private var usesSeriesParallelLayout: Bool {
        if case .seriesParallel = data.batteryCellLayout { return true }
        return false
    }

    private var cellTopologyDescription: String? {
        switch data.batteryCellLayout {
        case .seriesParallel(let seriesCount, let parallelCount, let parallelCountKnown):
            if parallelCountKnown, parallelCount > 1 {
                return String(
                    format: String(localized: "Battery topology: %dS%dP (%d cells)"),
                    seriesCount,
                    parallelCount,
                    seriesCount * parallelCount
                )
            }
            return String(
                format: String(localized: "Battery topology: %d series groups"),
                seriesCount
            )
        case .perCellArrays:
            if let count = data.cellVoltagesMV?.count, count > 0 {
                return String(format: String(localized: "Battery topology: %d cells"), count)
            }
            return nil
        case nil:
            return nil
        }
    }

    private var seriesGroupEntries: [(voltageMV: Int?, qmaxMAH: Int?)] {
        cellDisplayEntries
    }

    private var cellDisplayEntries: [(voltageMV: Int?, qmaxMAH: Int?)] {
        let voltages = data.cellVoltagesMV ?? []
        let capacities = data.qmaxMAH ?? []
        let count = max(voltages.count, capacities.count)
        guard count > 0 else { return [] }
        return (0..<count).map { index in
            (
                voltageMV: index < voltages.count ? voltages[index] : nil,
                qmaxMAH: index < capacities.count ? capacities[index] : nil
            )
        }
    }

    private func parallelCellLabel(bankID: Int, cellID: Int) -> String {
        String(
            format: String(localized: "Series Group %d · Cell %d"),
            bankID + 1,
            cellID + 1
        )
    }

    private func seriesGroupSummary(voltageMV: Int?, qmaxMAH: Int?) -> String {
        var parts: [String] = []
        if let voltageMV {
            parts.append(String(format: "%.3f V", Double(voltageMV) / 1000.0))
        }
        if let qmaxMAH {
            parts.append(String(format: String(localized: "Qmax %d mAh"), qmaxMAH))
        }
        return parts.isEmpty ? String(localized: "—") : parts.joined(separator: " · ")
    }

    private func cellSummary(voltageMV: Int?, qmaxMAH: Int?) -> String {
        var parts: [String] = []
        if let voltageMV {
            parts.append(String(format: "%.3f V", Double(voltageMV) / 1000.0))
        }
        if let qmaxMAH {
            parts.append("\(qmaxMAH) mAh")
        }
        return parts.isEmpty ? String(localized: "—") : parts.joined(separator: " · ")
    }

    private var hasLifetimeData: Bool {
        data.totalOperatingTimeMin != nil
            || data.lifetimeMaxTempC != nil
            || data.lifetimeMinTempC != nil
            || data.lifetimeAvgTempC != nil
            || data.lifetimeMaxPackVoltageMV != nil
            || data.lifetimeMinPackVoltageMV != nil
            || data.lifetimeMaxChargeCurrentMA != nil
            || data.lifetimeMaxDischargeCurrentMA != nil
            || data.batteryCellDisconnectCount != nil
    }

    private var hasDeviceInfo: Bool {
        data.batterySerial != nil || data.deviceName != nil || data.batteryManufactureDate != nil
    }

    private var unavailableValue: String {
        String(localized: "—")
    }

    private var hasChargingCareDetails: Bool {
        data.chargeLimitPercent < 100
            || (data.dailyMinSoc != nil && data.dailyMaxSoc != nil)
            || data.batteryTemperatureC != nil
    }

    private var chargeLimitText: String {
        if let source = chargeLimitSourceLabel(data.chargeLimitSource) {
            return "\(data.chargeLimitPercent)% (\(source))"
        }
        return "\(data.chargeLimitPercent)%"
    }

    private var cycleCountText: String {
        guard let cycles = data.cycleCount else { return unavailableValue }
        if let designCycles = data.designCycleCount {
            return "\(cycles) / \(designCycles)"
        }
        return "\(cycles)"
    }

    private var batteryLevelPercent: Int {
        data.stateOfCharge ?? data.batteryPercent
    }

    private var batteryLevelBarTint: Color {
        let level = batteryLevelPercent
        if level <= 20 { return .red }
        if level <= 50 { return .orange }
        return .green
    }

    private var cycleCountBar: (Double, Double)? {
        guard let cycles = data.cycleCount, let designCycles = data.designCycleCount, designCycles > 0 else {
            return nil
        }
        return (Double(cycles), Double(designCycles))
    }

    private func formatCapacityMAH(_ value: Int?) -> String {
        value.map { "\($0) mAh" } ?? unavailableValue
    }

    private func formatWh(_ value: Double?) -> String {
        guard let value else { return unavailableValue }
        return String(format: "%.1f Wh", value)
    }

    private var hasElectricalReadings: Bool {
        data.batteryVoltageMV != nil
            || data.batteryAmperageMA != nil
            || data.instantAmperageMA != nil
    }

    private var hasStatusAlerts: Bool {
        data.atCriticalLevel != nil || data.permanentFailureStatus != nil
    }

    private var healthColor: Color {
        guard let h = data.batteryHealthPercent else { return .secondary }
        if h >= 80 { return .green }
        if h >= 60 { return .orange }
        return .red
    }

    private func seriesVoltageBalanceSummary(_ voltagesMV: [Int]) -> String? {
        guard voltagesMV.count >= 2, let minMV = voltagesMV.min(), let maxMV = voltagesMV.max() else { return nil }
        let delta = maxMV - minMV
        return String(format: String(localized: "%d mV spread — %@"), delta, balanceStatus(forMillivoltSpread: delta))
    }

    private func parallelCurrentBalanceSummary(_ currents: [BatteryParallelCellCurrent]) -> String? {
        let grouped = Dictionary(grouping: currents, by: \.bankID)
        let spreads = grouped.values.compactMap { cells -> Int? in
            guard cells.count >= 2 else { return nil }
            let values = cells.map(\.currentMA)
            guard let minMA = values.min(), let maxMA = values.max() else { return nil }
            return maxMA - minMA
        }
        guard let worstSpread = spreads.max() else { return nil }
        return String(
            format: String(localized: "%d mA max within-group spread — %@"),
            worstSpread,
            balanceStatus(forMilliampSpread: worstSpread)
        )
    }

    private func balanceStatus(forMillivoltSpread delta: Int) -> String {
        if delta <= 50 { return String(localized: "Normal") }
        if delta <= 100 { return String(localized: "Fair") }
        return String(localized: "Worth Checking")
    }

    private func balanceStatus(forMilliampSpread delta: Int) -> String {
        if delta <= 80 { return String(localized: "Normal") }
        if delta <= 150 { return String(localized: "Fair") }
        return String(localized: "Worth Checking")
    }

    private func protectionTriggerLabel(count: Int) -> String {
        if count == 0 {
            return String(localized: "0 (normal)")
        }
        return "\(count)"
    }

}

// MARK: - Helper Views

/// Shared column geometry so EN/ZH label length does not shift bars or values.
private enum DetailLayout {
    // Title icon sits in a leading gutter; title text, subheadings and data
    // labels all start at sectionTextIndent so hierarchy reads as alignment.
    static let labelWidth: CGFloat = 104
    static let barWidth: CGFloat = 80
    static let hSpacing: CGFloat = 10
    // Capacity uses a fixed right-aligned column; energy is pushed to the right
    // edge by symmetric flexible spacers around the divider, matching DetailRow.
    static let pairedCapacityWidth: CGFloat = 110
}

private struct DetailSection<Content: View>: View {
    let title: String
    let icon: String
    let color: Color
    /// Compact mode is used inside the glass hover panel: drop the inner card
    /// padding/background so sections do not nest inside additional frames.
    var compact: Bool = false
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: PowerLayout.sectionIconSpacing) {
                CenterAlignedSymbol(name: icon, color: color, columnWidth: PowerLayout.sectionIconColumn)
                    .frame(width: PowerLayout.sectionIconColumn, alignment: .leading)
                Text(title).font(.system(size: 13, weight: .semibold))
            }
            .padding(.bottom, 2)

            if compact { Divider() }

            content
                .padding(.leading, PowerLayout.sectionTextIndent)
        }
        .padding(compact ? 0 : 12)
        .background {
            if !compact {
                RoundedRectangle(cornerRadius: 8).fill(.background.secondary)
            }
        }
    }
}

/// Label | fixed bar column | trailing value — used for at-a-glance metrics and charger load.
private struct OverviewMetricRow: View {
    let label: String
    let value: String
    var highlight: Bool = false
    var barValue: Double?
    var barTotal: Double = 100
    var barTint: Color = .accentColor

    var body: some View {
        HStack(alignment: .center, spacing: DetailLayout.hSpacing) {
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .frame(width: DetailLayout.labelWidth, alignment: .leading)
                .lineLimit(2)
                .minimumScaleFactor(0.85)

            // Always reserve bar width so rows stay aligned when a value is missing.
            Group {
                if barValue != nil {
                    ProgressView(value: progressValue, total: max(barTotal, 1))
                        .progressViewStyle(.linear)
                        .tint(barTint)
                } else {
                    ProgressView(value: 0, total: 1)
                        .progressViewStyle(.linear)
                        .tint(.clear)
                        .opacity(0)
                }
            }
            .frame(width: DetailLayout.barWidth)

            Spacer(minLength: 8)

            Text(value)
                .font(.system(size: 12, weight: highlight ? .bold : .regular, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(highlight ? .primary : .secondary)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var progressValue: Double {
        guard let barValue, barTotal > 0 else { return 0 }
        return min(max(barValue, 0), barTotal)
    }
}

private struct DetailSubheading: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.tertiary)
            .padding(.top, 6)
            .padding(.bottom, 2)
    }
}

/// Key–value row with the same fixed label column as overview metrics (no bar).
private struct DetailRow: View {
    let label: String
    let value: String
    var highlight: Bool = false

    var body: some View {
        HStack(alignment: .top, spacing: DetailLayout.hSpacing) {
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .frame(width: DetailLayout.labelWidth, alignment: .leading)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 8)

            Text(value)
                .font(.system(size: 12, weight: highlight ? .bold : .regular, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(highlight ? .primary : .secondary)
                .multilineTextAlignment(.trailing)
                .lineLimit(3)
                .minimumScaleFactor(0.85)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Column header for the paired capacity / energy rows.
private struct CapacityEnergyHeader: View {
    var body: some View {
        HStack(alignment: .center, spacing: 0) {
            Color.clear.frame(width: DetailLayout.labelWidth)
            Spacer(minLength: DetailLayout.hSpacing).frame(width: DetailLayout.hSpacing)
            Text(String(localized: "Capacity (mAh)"))
                .frame(width: DetailLayout.pairedCapacityWidth, alignment: .trailing)
            Spacer(minLength: DetailLayout.hSpacing)
            Divider().frame(height: 12)
            Spacer(minLength: DetailLayout.hSpacing)
            Text(String(localized: "Energy (Wh)"))
                .multilineTextAlignment(.trailing)
        }
        .font(.system(size: 10, weight: .semibold))
        .foregroundStyle(.tertiary)
        .padding(.top, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Capacity (mAh) on the left, energy (Wh) on the right, separated by a hairline.
/// Symmetric spacers around the divider centre it between the capacity value's
/// right edge and the energy value's left edge; the trailing spacer pushes the
/// energy value to the same right edge as DetailRow.value.
private struct CapacityEnergyRow: View {
    let label: String
    let capacity: String
    let energy: String

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .frame(width: DetailLayout.labelWidth, alignment: .leading)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: DetailLayout.hSpacing).frame(width: DetailLayout.hSpacing)

            Text(capacity)
                .font(.system(size: 12))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: DetailLayout.pairedCapacityWidth, alignment: .trailing)
                .lineLimit(1)
                .minimumScaleFactor(0.85)

            Spacer(minLength: DetailLayout.hSpacing)

            Divider().frame(height: 12)

            Spacer(minLength: DetailLayout.hSpacing)

            Text(energy)
                .font(.system(size: 12))
                .monospacedDigit()
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .multilineTextAlignment(.trailing)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
