import SwiftUI

/// Hover panel for the power rows: hardware telemetry breakdown, the root
/// experimental Energy Impact list (when enabled) and the top software power
/// users.
///
/// Hardware: IOReport energy counters (AppleCLPC on macOS 27+, Energy Model
/// otherwise) — measured watts per rail and the SoC package total. With the
/// experimental root mode on, the hardware figures come from `powermetrics`
/// (root measured, experimental) instead; DRAM/DCS are not in that output and
/// stay available from the rootless telemetry as a footnote.
///
/// Software: kernel per-process energy counters (`ri_energy_nj`), measured for
/// the current user's processes only; system and other users' processes need
/// root and are excluded. When those counters are unavailable the list falls
/// back to the old estimate (CPU share × system power) and says so. Neither
/// mode is official per-app wattage from Apple, and the measured figure covers
/// CPU energy only (no GPU attribution). The root mode adds a separate
/// `powermetrics tasks` list whose Energy Impact covers CPU, GPU time and
/// wakeups; it is a composite score, not watts, and the watt column shown there
/// is an estimate by share of SoC combined power.
struct TopAppsView: View {
    let monitor: PowerMonitor
    @ObservedObject private var sampler: ProcessPowerSampler

    init(monitor: PowerMonitor) {
        self.monitor = monitor
        self.sampler = monitor.processSampler
    }

    private var hasRootTasks: Bool {
        if let root = monitor.rootReading, monitor.rootReadingFresh, !root.tasks.isEmpty { return true }
        return false
    }

    var body: some View {
        Group {
            if hasRootTasks {
                // Root mode adds the Energy Impact list, so the panel can be
                // taller than the screen: let it scroll inside the panel's
                // screen-bounded height. Rootless panels keep sizing to fit.
                ScrollView { panelContent }
            } else {
                panelContent
            }
        }
        .focusEffectDisabled()
    }

    private var panelContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let hardware = monitor.effectiveHardwarePower, hardware.hasAnyValue {
                hardwareSection(hardware)
            }
            if let root = monitor.rootReading, monitor.rootReadingFresh, !root.tasks.isEmpty {
                rootTasksSection(root)
            }
            softwareSection
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Hardware

    @ViewBuilder
    private func hardwareSection(_ hardware: HardwarePowerReading) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            sectionHeader(icon: "cpu", color: .green, title: String(localized: "Hardware Power"))

            Text(hardwareSourceNote(hardware))
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, PowerLayout.sectionTextIndent)

            VStack(alignment: .leading, spacing: 0) {
                if let total = hardware.totalW {
                    metricRow(
                        hardware.packageW != nil
                            ? String(localized: "SoC Package")
                            : String(localized: "Hardware Telemetry Total"),
                        total,
                        emphasis: true
                    )
                }
                if let cpu = hardware.cpuW {
                    metricRow("CPU", cpu)
                    if let efficiency = hardware.efficiencyW {
                        metricRow(String(localized: "Efficiency cores"), efficiency)
                    }
                    if let performance = hardware.performanceW {
                        metricRow(String(localized: "Performance cores"), performance)
                    }
                }
                if let gpu = hardware.gpuW { metricRow("GPU", gpu) }
                if let ane = hardware.aneW { metricRow("ANE", ane) }
                if let dram = hardware.dramW { metricRow("DRAM", dram) }
                if let dcs = hardware.dcsW { metricRow(String(localized: "DCS (memory controller)"), dcs) }
            }

            if hardware.source == .powermetricsRoot, let root = monitor.rootReading, monitor.rootReadingFresh {
                ForEach(root.clusters) { cluster in
                    infoRow(clusterTitle(cluster), clusterValue(cluster))
                }
                Text(String(localized: "powermetrics does not report DRAM / DCS power or per-cluster E/P watts on this Mac."))
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, PowerLayout.sectionTextIndent)
                if let rootless = monitor.hardwarePower, rootless.source != .powermetricsRoot {
                    let parts = rootlessDramParts(rootless)
                    if !parts.isEmpty {
                        Text(String(format: String(localized: "Rootless telemetry: %@."), parts.joined(separator: " · ")))
                            .font(.system(size: 10))
                            .foregroundStyle(.tertiary)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.leading, PowerLayout.sectionTextIndent)
                    }
                }
            }

            if let difference = differencePowerW(hardware) {
                HStack(spacing: 8) {
                    Text(String(localized: "Difference Power"))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(PowerAccent.difference.tint)
                        .lineLimit(1)
                    Spacer(minLength: 6)
                    Text(String(format: "%.1f W", difference))
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(PowerAccent.difference.tint)
                        .frame(minWidth: 58, alignment: .trailing)
                }
                .padding(.vertical, 4)
                .padding(.horizontal, 6)
                .background(RoundedRectangle(cornerRadius: 6).fill(PowerAccent.difference.fill))
                .padding(.leading, PowerLayout.sectionTextIndent - 6)

                Text(String(localized: "Difference Power is the part of hardware power not attributed to the current user's processes: kernel and system daemons, other users' processes (not readable without root), GPU/ANE/DRAM/DCS units that per-process CPU counters do not attribute, and sampling-window differences."))
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, PowerLayout.sectionTextIndent)
            }

            if let total = hardware.totalW, monitor.isDataAvailable {
                let battery = monitor.currentData.systemPowerW
                Text(String(
                    format: String(localized: "Battery side reports %.1f W, hardware telemetry %.1f W (gap %.1f W): different measurement points — the battery side is whole-system load, the telemetry total is the SoC package only, so display, storage, peripherals and board/power-conversion losses are outside it."),
                    battery,
                    total,
                    abs(battery - total)
                ))
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, PowerLayout.sectionTextIndent)
            }
        }
    }

    private func hardwareSourceNote(_ hardware: HardwarePowerReading) -> String {
        switch hardware.source {
        case .clpc:
            return String(localized: "Measured · AppleCLPC energy counters (IOReport, rootless).")
        case .energyModel:
            return String(localized: "Measured · IOReport Energy Model (used when AppleCLPC is unavailable).")
        case .powermetricsRoot:
            return String(localized: "Measured · root powermetrics (experimental). Combined power = CPU + GPU + ANE.")
        }
    }

    private func rootlessDramParts(_ reading: HardwarePowerReading) -> [String] {
        var parts: [String] = []
        if let dram = reading.dramW { parts.append(String(format: "DRAM %.1f W", dram)) }
        if let dcs = reading.dcsW { parts.append(String(format: "DCS %.1f W", dcs)) }
        return parts
    }

    private func clusterTitle(_ cluster: RootClusterInfo) -> String {
        if cluster.isEfficiency {
            return String(format: String(localized: "Efficiency cluster (%@)"), cluster.name)
        }
        if cluster.isPerformance {
            return String(format: String(localized: "Performance cluster (%@)"), cluster.name)
        }
        return cluster.name
    }

    private func clusterValue(_ cluster: RootClusterInfo) -> String {
        var parts: [String] = []
        if let freq = cluster.freqMHz { parts.append(String(format: "%.0f MHz", freq)) }
        if let active = cluster.activeRatio { parts.append(String(format: String(localized: "%.0f%% active"), active * 100)) }
        return parts.isEmpty ? "—" : parts.joined(separator: " · ")
    }

    private func infoRow(_ name: String, _ value: String) -> some View {
        HStack(spacing: 8) {
            Text(name)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer(minLength: 6)
            Text(value)
                .font(.system(size: 11))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(.vertical, 2)
        .padding(.leading, PowerLayout.sectionTextIndent)
    }

    /// Hardware minus software (measured figures only). nil when either side
    /// is unavailable, so the panel never shows a fabricated 0 W.
    private func differencePowerW(_ hardware: HardwarePowerReading) -> Double? {
        PowerAttribution.differenceW(hardwareW: hardware.totalW, software: sampler.softwarePower)
    }

    // MARK: - Root Energy Impact (experimental)

    @ViewBuilder
    private func rootTasksSection(_ root: RootPowermetricsReading) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader(icon: "lock.open.fill", color: .orange, title: String(localized: "Root Energy Impact Top 5 (experimental)"))

            Text(rootTasksNote)
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, PowerLayout.sectionTextIndent)

            ForEach(root.tasks.prefix(5)) { task in
                HStack(spacing: 8) {
                    Text(task.name)
                        .font(.system(size: 12))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Spacer(minLength: 6)
                    Text(String(format: "EI %.0f", task.energyImpact))
                        .font(.system(size: 11))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 56, alignment: .trailing)
                    Text(task.estimatedWatts.map { String(format: "≈%.1f W", $0) } ?? "—")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.orange)
                        .frame(width: 58, alignment: .trailing)
                }
                .padding(.vertical, 3)
                .padding(.leading, PowerLayout.sectionTextIndent)
                .help(taskHelp(task))
            }
        }
    }

    private var rootTasksNote: String {
        var text = String(localized: "root measured (powermetrics tasks, experimental): EI = Energy Impact, a composite score covering CPU, GPU time and wakeups — not watts. The watt figure is an estimate: each task's share of Energy Impact × SoC combined power, covering every process root can see.")
        if let reading = sampler.softwarePower, reading.source == .measured, let watts = reading.watts {
            text += " " + String(format: String(localized: "Current-user CPU energy measured by kernel counters: %.1f W."), watts)
        }
        return text
    }

    private func taskHelp(_ task: RootTaskSample) -> String {
        var parts = [String(format: "Energy Impact %.1f", task.energyImpact)]
        if let cpu = task.cpuMsPerS { parts.append(String(format: "CPU %.1f ms/s", cpu)) }
        if let gpu = task.gpuMsPerS { parts.append(String(format: "GPU %.1f ms/s", gpu)) }
        return parts.joined(separator: " · ")
    }

    // MARK: - Software

    @ViewBuilder
    private var softwareSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader(icon: "bolt.fill", color: .orange, title: String(localized: "Software Power Top 5"))

            Text(softwareNote)
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, PowerLayout.sectionTextIndent)

            if sampler.topApps.isEmpty {
                Text(String(localized: "Sampling…"))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
            } else {
                ForEach(sampler.topApps) { app in
                    HStack(spacing: 8) {
                        Text(app.name)
                            .font(.system(size: 12))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        Spacer(minLength: 6)
                        Text(String(format: "%.0f%%", app.cpuPercent))
                            .font(.system(size: 11))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .frame(width: 38, alignment: .trailing)
                        Text(String(format: "%.1f W", app.estimatedWatts))
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.orange)
                            .frame(width: 58, alignment: .trailing)
                    }
                    .padding(.vertical, 3)
                    .padding(.leading, PowerLayout.sectionTextIndent)
                }
            }
        }
    }

    private var softwareNote: String {
        if let reading = sampler.softwarePower, reading.source == .measured {
            if let watts = reading.watts {
                return String(
                    format: String(localized: "Measured: kernel per-process energy counters — %.1f W attributed (current user's processes only; system and other users' processes need root and are excluded; GPU energy is not attributed per process)."),
                    watts
                )
            }
            return String(localized: "Measured: kernel per-process energy counters (current user's processes only; system and other users' processes need root and are excluded; GPU energy is not attributed per process).")
        }
        return String(localized: "Measured counters unavailable — estimated from CPU share × system power. Not official per-app watts.")
    }

    // MARK: - Building blocks

    private func sectionHeader(icon: String, color: Color, title: String) -> some View {
        HStack(spacing: PowerLayout.sectionIconSpacing) {
            CenterAlignedSymbol(name: icon, color: color, columnWidth: PowerLayout.sectionIconColumn)
                .frame(width: PowerLayout.sectionIconColumn, alignment: .leading)
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func metricRow(_ name: String, _ watts: Double, emphasis: Bool = false) -> some View {
        HStack(spacing: 8) {
            Text(name)
                .font(.system(size: 12))
                .foregroundStyle(emphasis ? .primary : .secondary)
                .lineLimit(1)
            Spacer(minLength: 6)
            Text(String(format: "%.1f W", watts))
                .font(.system(size: 12, weight: emphasis ? .semibold : .medium, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(emphasis ? .primary : .secondary)
                .frame(minWidth: 58, alignment: .trailing)
        }
        .padding(.vertical, 3)
        .padding(.leading, PowerLayout.sectionTextIndent)
    }
}
