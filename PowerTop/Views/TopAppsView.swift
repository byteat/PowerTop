import SwiftUI

/// Hover panel opened from the Whole-Machine Load row.
///
/// Hierarchy: the parent row is Whole-Machine Load (battery-side telemetry,
/// blue). Hardware Power (green), Software Power (indigo) and Difference Power
/// (purple) are its subordinate breakdown, indented under a connector line.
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
/// back to the old estimate (CPU share × whole-machine load) and says so.
/// Neither mode is official per-app wattage from Apple, and the measured
/// figure covers CPU energy only (no GPU attribution). The root mode adds a
/// separate `powermetrics tasks` list whose Energy Impact covers CPU, GPU time
/// and wakeups; it is a composite score, not watts, and the watt column shown
/// there is an estimate by share of SoC combined power.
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

    private var hardware: HardwarePowerReading? {
        monitor.effectiveHardwarePower
    }

    private var differencePowerW: Double? {
        PowerAttribution.differenceW(hardwareW: hardware?.totalW, software: sampler.softwarePower)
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
        VStack(alignment: .leading, spacing: 14) {
            loadSection
            if let root = monitor.rootReading, monitor.rootReadingFresh, !root.tasks.isEmpty {
                rootTasksSection(root)
            }
            softwareTopSection
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Whole-Machine Load and its breakdown

    @ViewBuilder
    private var loadSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Parent: whole-machine load, battery-side telemetry (blue).
            PowerRowView(
                icon: "desktopcomputer",
                iconColor: PowerAccent.system.tint,
                label: String(localized: "Whole-Machine Load"),
                value: String(format: "%.1f W", monitor.currentData.systemPowerW),
                note: String(localized: "Battery-side telemetry of the whole machine. The gap to Hardware Power is a measurement-point difference: display, storage, peripherals and board/power-conversion losses sit outside the SoC package."),
                emphasized: true,
                accent: .system,
                noteLineLimit: nil
            )
            .padding(.vertical, 7)
            .padding(.horizontal, 10)
            .background(Capsule().fill(PowerAccent.system.fill))

            // Subordinate breakdown: indented one level with a thin vertical
            // connector, so the three rows read as parts of the load above.
            VStack(alignment: .leading, spacing: 8) {
                Text(String(localized: "Composition"))
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .padding(.leading, 2)

                if let hardware, let total = hardware.totalW {
                    childCapsule(
                        icon: "cpu",
                        accent: .hardware,
                        label: String(localized: "Hardware Power"),
                        value: String(format: "%.1f W", total),
                        note: hardwareNote(hardware)
                    )
                    hardwareDetails(hardware)
                }

                softwareChild

                if let difference = differencePowerW {
                    childCapsule(
                        icon: "plus.forwardslash.minus",
                        accent: .difference,
                        label: String(localized: "Difference Power"),
                        value: String(format: "%.1f W", difference),
                        note: String(localized: "Hardware Power − Software Power: hardware power not attributed to the current user's processes — kernel and system daemons, other users' processes, GPU/ANE/DRAM/DCS units not attributed per process, and sampling-window differences.")
                    )
                }
            }
            .padding(.leading, 16)
            .overlay(alignment: .topLeading) {
                Capsule()
                    .fill(Color.secondary.opacity(0.30))
                    .frame(width: 1.5)
            }
        }
    }

    private func childCapsule(icon: String, accent: PowerAccent, label: String, value: String, note: String) -> some View {
        PowerRowView(
            icon: icon,
            iconColor: accent.tint,
            label: label,
            value: value,
            note: note,
            emphasized: true,
            accent: accent,
            noteLineLimit: nil
        )
        .padding(.vertical, 7)
        .padding(.horizontal, 10)
        .background(Capsule().fill(accent.fill))
    }

    private func hardwareNote(_ hardware: HardwarePowerReading) -> String {
        switch hardware.source {
        case .clpc:
            return String(localized: "Measured · AppleCLPC energy counters (IOReport, rootless): SoC package CPU / GPU / ANE / DRAM / DCS.")
        case .energyModel:
            return String(localized: "Measured · IOReport Energy Model (older macOS fallback): SoC package CPU / GPU / ANE / DRAM / DCS.")
        case .powermetricsRoot:
            return String(localized: "root measured · powermetrics (experimental; CPU/GPU/ANE, no DRAM/DCS)")
        }
    }

    @ViewBuilder
    private func hardwareDetails(_ hardware: HardwarePowerReading) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if let cpu = hardware.cpuW {
                railRow("CPU", cpu)
                if let efficiency = hardware.efficiencyW {
                    railRow(String(localized: "Efficiency cores"), efficiency)
                }
                if let performance = hardware.performanceW {
                    railRow(String(localized: "Performance cores"), performance)
                }
            }
            if let gpu = hardware.gpuW { railRow("GPU", gpu) }
            if let ane = hardware.aneW { railRow("ANE", ane) }
            if let dram = hardware.dramW { railRow("DRAM", dram) }
            if let dcs = hardware.dcsW { railRow(String(localized: "DCS (memory controller)"), dcs) }
        }
        .padding(.leading, 52)
        .padding(.trailing, 10)

        if hardware.source == .powermetricsRoot, let root = monitor.rootReading, monitor.rootReadingFresh {
            VStack(alignment: .leading, spacing: 3) {
                ForEach(root.clusters) { cluster in
                    infoRow(clusterTitle(cluster), clusterValue(cluster))
                }
                Text(String(localized: "powermetrics does not report DRAM / DCS power or per-cluster E/P watts on this Mac."))
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
                if let rootless = monitor.hardwarePower, rootless.source != .powermetricsRoot {
                    let parts = rootlessDramParts(rootless)
                    if !parts.isEmpty {
                        Text(String(format: String(localized: "Rootless telemetry: %@."), parts.joined(separator: " · ")))
                            .font(.system(size: 10))
                            .foregroundStyle(.tertiary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(.leading, 52)
            .padding(.trailing, 8)
        }
    }

    private func rootlessDramParts(_ reading: HardwarePowerReading) -> [String] {
        var parts: [String] = []
        if let dram = reading.dramW { parts.append(String(format: "DRAM %.1f W", dram)) }
        if let dcs = reading.dcsW { parts.append(String(format: "DCS %.1f W", dcs)) }
        return parts
    }

    @ViewBuilder
    private var softwareChild: some View {
        if let reading = sampler.softwarePower {
            if reading.source == .measured, let watts = reading.watts {
                childCapsule(
                    icon: "square.stack.3d.up.fill",
                    accent: .software,
                    label: String(localized: "Software Power"),
                    value: String(format: "%.1f W", watts),
                    note: String(localized: "Measured · kernel per-process energy counters: CPU energy of the current user's processes only; GPU is not attributed per process, and system / other users' processes need root and are excluded.")
                )
            } else {
                childCapsule(
                    icon: "square.stack.3d.up.fill",
                    accent: .software,
                    label: String(localized: "Software Power"),
                    value: String(localized: "Estimated"),
                    note: String(localized: "Measured counters unavailable — estimated from CPU share × whole-machine load. Not official per-app watts.")
                )
            }
        }
    }

    private func railRow(_ name: String, _ watts: Double) -> some View {
        HStack(spacing: 8) {
            Text(name)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer(minLength: 6)
            Text(String(format: "%.1f W", watts))
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(minWidth: 58, alignment: .trailing)
        }
        .padding(.vertical, 2)
    }

    private func infoRow(_ name: String, _ value: String) -> some View {
        HStack(spacing: 8) {
            Text(name)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.9)
            Spacer(minLength: 6)
            Text(value)
                .font(.system(size: 11))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .layoutPriority(1)
        }
        .padding(.vertical, 2)
    }

    private func clusterTitle(_ cluster: RootClusterInfo) -> String {
        // Raw powermetrics cluster names (E-Cluster / P-Cluster): concise and
        // never truncated in the indented detail rows.
        cluster.name
    }

    private func clusterValue(_ cluster: RootClusterInfo) -> String {
        var parts: [String] = []
        if let freq = cluster.freqMHz { parts.append(String(format: "%.0f MHz", freq)) }
        if let active = cluster.activeRatio { parts.append(String(format: String(localized: "%.0f%% active"), active * 100)) }
        return parts.isEmpty ? "—" : parts.joined(separator: " · ")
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

    // MARK: - Software Power Top 5

    @ViewBuilder
    private var softwareTopSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader(icon: "bolt.fill", color: PowerAccent.software.tint, title: String(localized: "Software Power Top 5"))

            Text(softwareTopNote)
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
                            .foregroundStyle(PowerAccent.software.tint)
                            .frame(width: 58, alignment: .trailing)
                    }
                    .padding(.vertical, 3)
                    .padding(.leading, PowerLayout.sectionTextIndent)
                }
            }
        }
    }

    private var softwareTopNote: String {
        if let reading = sampler.softwarePower, reading.source == .measured {
            if let watts = reading.watts {
                return String(
                    format: String(localized: "Measured · kernel per-process CPU energy (current-user processes only; no GPU) — total %.1f W."),
                    watts
                )
            }
            return String(localized: "Measured · kernel per-process CPU energy (current-user processes only; no GPU).")
        }
        return String(localized: "Estimated · CPU share × whole-machine load (not official per-app watts).")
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
}
