import SwiftUI

/// Hover panel opened from the Whole-Machine Load row.
///
/// Restrained list layout (no filled colour blocks): the parent row is
/// Whole-Machine Load (blue icon / label / larger value); Hardware Power
/// (green), Software Power (indigo) and Difference Power (purple) are indented
/// one level as its subordinate items, each with one short 10 pt note. The
/// hardware rails follow as a compact secondary list. Full definitions and
/// limits are not shown inline: each title carries a small exclamation-mark
/// badge whose native tooltip (.help) reveals the complete explanation on hover.
///
/// Hardware: IOReport energy counters (AppleCLPC on macOS 27+, Energy Model
/// otherwise) — measured watts per rail. With the experimental root mode on,
/// the hardware figures come from `powermetrics` (root measured, experimental);
/// powermetrics has no DRAM/DCS power and no per-cluster E/P watts on this Mac,
/// so DRAM/DCS are always listed from rootless telemetry and labelled as such
/// (in root mode the powermetrics total excludes them; the title tooltip says so).
///
/// Software: kernel per-process energy counters (`ri_energy_nj`), measured for
/// the current user's processes only; system and other users' processes need
/// root and are excluded. When those counters are unavailable the list falls
/// back to the estimate (CPU share × whole-machine load) and labels it so.
/// Measured software watts cover CPU energy only (no GPU attribution). The root
/// mode adds a separate `powermetrics tasks` Energy Impact list; Energy Impact
/// is a composite score (CPU, GPU time, wakeups) — not watts — and its watt
/// column is an estimate by share of SoC combined power.
struct TopAppsView: View {
    let monitor: PowerMonitor
    @ObservedObject private var sampler: ProcessPowerSampler

    init(monitor: PowerMonitor) {
        self.monitor = monitor
        self.sampler = monitor.processSampler
    }

    private var hardware: HardwarePowerReading? {
        monitor.effectiveHardwarePower
    }

    private var software: SoftwarePowerReading? {
        sampler.softwarePower
    }

    private var differencePowerW: Double? {
        PowerAttribution.differenceW(hardware: hardware, software: software)
    }

    var body: some View {
        panelContent
            .focusEffectDisabled()
    }

    private var panelContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            loadSection
            // While root mode is on this section is always present at a fixed
            // position: placeholder before the first sample, sticky cached rows
            // afterwards (with a small stale hint if the helper is slow).
            if monitor.rootPrecisionEnabled {
                rootTasksSection
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Whole-Machine Load and its breakdown

    private var loadSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            parentRow

            VStack(alignment: .leading, spacing: 9) {
                if let hardware, let total = hardware.totalW {
                    VStack(alignment: .leading, spacing: 5) {
                        childRow(
                            icon: "cpu",
                            accent: .hardware,
                            label: String(localized: "Hardware Power"),
                            value: String(format: "%.1f W", total),
                            note: hardwareNote(hardware),
                            help: hardwareHelp
                        )
                        hardwareDetails(hardware)
                    }
                }
                if let software {
                    VStack(alignment: .leading, spacing: 5) {
                        softwareChild(software)
                        // Root off: the measured current-user Top 5 sits here.
                        // Root on: the single per-process list is the root
                        // All-Process Energy section below, so no second list
                        // with a different basis is shown here.
                        if !monitor.rootPrecisionEnabled {
                            softwareTopList
                        }
                    }
                }
                if let difference = differencePowerW {
                    childRow(
                        icon: "plus.forwardslash.minus",
                        accent: .difference,
                        label: String(localized: "Difference Power"),
                        value: String(format: "%.1f W", difference),
                        note: String(localized: "Hardware − Software − listed GPU/ANE/DRAM/DCS rails"),
                        help: differenceHelp
                    )
                }
            }
            .padding(.leading, 16)
            .padding(.top, 8)

        }
    }

    /// Parent row: whole-machine load, battery-side telemetry. Blue icon,
    /// 13 pt semibold label and a 15 pt bold rounded value; compact height.
    private var parentRow: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 8) {
                CenterAlignedSymbol(
                    name: "desktopcomputer",
                    size: 13,
                    weight: .medium,
                    color: PowerAccent.system.tint,
                    columnWidth: 16
                )
                .frame(width: 16, alignment: .leading)
                Text(String(localized: "Whole-Machine Load"))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(PowerAccent.system.tint)
                    .lineLimit(1)
                HelpBadge(text: wholeMachineLoadHelp)
                Spacer(minLength: 8)
                Text(String(format: "%.1f W", monitor.currentData.systemPowerW))
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(PowerAccent.system.tint)
                    .fixedSize(horizontal: true, vertical: false)
                    .layoutPriority(1)
            }
            Text(String(localized: "Battery-side telemetry · whole-machine draw"))
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, 24)
        }
    }

    /// One subordinate item: 12 pt accent icon, 12 pt medium accent label,
    /// 13 pt semibold rounded accent value right-aligned to the panel edge and
    /// one short 10 pt secondary note (at most two lines).
    private func childRow(icon: String, accent: PowerAccent, label: String, value: String, note: String, help: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                CenterAlignedSymbol(
                    name: icon,
                    size: 12,
                    weight: .medium,
                    color: accent.tint,
                    columnWidth: 12
                )
                .frame(width: 12, alignment: .leading)
                Text(label)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(accent.tint)
                    .lineLimit(1)
                if let help {
                    HelpBadge(text: help)
                }
                Spacer(minLength: 6)
                Text(value)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(accent.tint)
                    .fixedSize(horizontal: true, vertical: false)
                    .layoutPriority(1)
            }
            Text(note)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, 18)
        }
    }

    private func hardwareNote(_ hardware: HardwarePowerReading) -> String {
        switch hardware.source {
        case .clpc:
            return String(localized: "AppleCLPC measured (IOReport, rootless) · SoC package")
        case .energyModel:
            return String(localized: "IOReport Energy Model measured · SoC package (older macOS)")
        case .powermetricsRoot:
            return String(localized: "root measured · powermetrics (experimental)")
        }
    }

    @ViewBuilder
    private func hardwareDetails(_ hardware: HardwarePowerReading) -> some View {
        // Compact secondary list aligned with the child label text (18 pt from
        // the child's left edge); values share the child's right edge.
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

            // Root mode: cluster frequency / active residency from powermetrics
            // (it publishes no per-cluster E/P watts on this Mac).
            if hardware.source == .powermetricsRoot, let root = monitor.rootReading, !root.clusters.isEmpty {
                ForEach(root.clusters) { cluster in
                    infoRow(cluster.name, clusterValue(cluster))
                }
            }

            // DRAM / DCS always come from rootless telemetry (IOReport AppleCLPC
            // or Energy Model) and are labelled as such in both modes. In root
            // mode the powermetrics Hardware Power total is CPU + GPU + ANE and
            // excludes these two rows (the footnote says so).
            let rootless: HardwarePowerReading? = hardware.source == .powermetricsRoot ? monitor.hardwarePower : hardware
            if let rootless, rootless.source != .powermetricsRoot {
                if let dram = rootless.dramW {
                    railRow(String(localized: "DRAM (rootless telemetry)"), dram)
                }
                if let dcs = rootless.dcsW {
                    railRow(String(localized: "DCS (rootless telemetry)"), dcs)
                }
            }

            // AppleCLPC only: Package counter − five listed rails, shown as a
            // derived row so the package total adds up. Root mode and Energy
            // Model never show it (no package counter / different basis).
            if let residual = PowerAttribution.packageResidualW(hardware) {
                railRow(String(localized: "Other package items (Package − rails, derived)"), residual)
            }
        }
        .padding(.leading, 18)
    }

    private func railRow(_ name: String, _ watts: Double) -> some View {
        HStack(spacing: 8) {
            Text(name)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer(minLength: 6)
            Text(String(format: "%.1f W", watts))
                .font(.system(size: 11))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: true, vertical: false)
                .layoutPriority(1)
        }
        .padding(.vertical, 2)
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
                .fixedSize(horizontal: true, vertical: false)
                .layoutPriority(1)
        }
        .padding(.vertical, 2)
    }

    private func clusterValue(_ cluster: RootClusterInfo) -> String {
        var parts: [String] = []
        if let freq = cluster.freqMHz { parts.append(String(format: "%.0f MHz", freq)) }
        if let active = cluster.activeRatio { parts.append(String(format: String(localized: "%.0f%% active"), active * 100)) }
        return parts.isEmpty ? "—" : parts.joined(separator: " · ")
    }

    private func softwareChild(_ reading: SoftwarePowerReading) -> some View {
        if reading.source == .measured, let watts = reading.watts {
            return childRow(
                icon: "square.stack.3d.up.fill",
                accent: .software,
                label: String(localized: "Software Power"),
                value: String(format: "%.1f W", watts),
                note: monitor.rootPrecisionEnabled
                    ? String(localized: "Measured in kernel · current-user CPU energy only; per-process estimates below in All-Process Energy")
                    : String(localized: "Measured in kernel · current-user CPU energy only, no GPU"),
                help: softwareHelp
            )
        }
        return childRow(
            icon: "square.stack.3d.up.fill",
            accent: .software,
            label: String(localized: "Software Power"),
            value: String(localized: "Estimated"),
            note: String(localized: "Estimated · CPU share × whole-machine load"),
            help: softwareHelp
        )
    }

    /// Per-process list shown directly under the Software Power child row, in
    /// the same compact secondary style as the hardware rails: 11 pt secondary
    /// text, 2 pt row padding, left edge aligned with the child label text,
    /// single-line truncated names, right-aligned percent and indigo watt
    /// columns. No separate section header or paragraph.
    @ViewBuilder
    private var softwareTopList: some View {
        if sampler.topApps.isEmpty {
            Text(String(localized: "Sampling…"))
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .padding(.leading, 18)
                .padding(.vertical, 2)
        } else {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(sampler.topApps) { app in
                    HStack(spacing: 8) {
                        Text(app.name)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                        Spacer(minLength: 6)
                        Text(String(format: "%.0f%%", app.cpuPercent))
                            .font(.system(size: 11))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .frame(width: 38, alignment: .trailing)
                        Text(String(format: "%.1f W", app.estimatedWatts))
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(PowerAccent.software.tint)
                            .frame(width: 50, alignment: .trailing)
                    }
                    .padding(.vertical, 2)
                }
            }
            .padding(.leading, 18)
        }
    }

    // MARK: - Full explanations (tooltips on the title badges)

    private var wholeMachineLoadHelp: String {
        String(localized: "Battery-side telemetry of the whole machine. Outside the package and other (Whole-Machine Load − Hardware Power) = combined total of display, keyboard backlight, storage, peripherals, board and power-conversion losses etc. — not measured item by item and cannot be split.")
    }

    private var hardwareHelp: String {
        String(localized: "Telemetry source: AppleCLPC IOReport energy counters on this Mac; Energy Model on older macOS; root mode uses powermetrics CPU + GPU + ANE. DRAM/DCS always come from rootless telemetry and are not part of the root hardware total when root mode is on. CLPC Other package items = derived remainder of Package − listed rails. Root hardware total = CPU + GPU + ANE; no DRAM/DCS or per-cluster E/P watts.")
    }

    private var softwareHelp: String {
        String(localized: "Kernel-measured CPU energy total of the current user's processes (sum of each process's ri_energy_nj delta), no GPU; system and other users' processes are unreadable and excluded. When the counters are unavailable it falls back to CPU share × whole-machine load and is labelled Estimated. With root mode on, per-process estimates are in All-Process Energy below.")
    }

    private var differenceHelp: String {
        String(localized: "Difference = Hardware Power − Software Power − the listed GPU / ANE / DRAM / DCS rails present in the hardware total. Only the CPU portion not attributed to the current user's processes (kernel/system daemons, other users' processes, sampling-window differences) plus, for CLPC, the unlisted remainder of Package above the listed rails. DRAM/DCS/GPU/ANE are listed separately and not counted again. In root mode the hardware total is CPU + GPU + ANE, so only root GPU/ANE are deducted; rootless DRAM/DCS are not part of it and not deducted.")
    }

    private var rootEnergyHelp: String {
        String(localized: "Based on the powermetrics tasks Energy Impact composite score (CPU time, GPU time and wakeups weighted) — a score, not watts. ≈W is an estimate by each process's score share × hardware CPU + GPU + ANE total, covering all root-visible processes (system daemons, other users' processes, GPU activity). Software Power is the kernel-measured CPU energy total of the current user's processes; different basis, not additive or directly comparable — the list is only for seeing who draws power.")
    }

    // MARK: - Per-process energy (root, experimental)

    @ViewBuilder
    private var rootTasksSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            sectionHeader(icon: "lock.open.fill", color: .orange, title: String(localized: "All-Process Energy · root estimate (experimental)"), help: rootEnergyHelp)

            if let root = monitor.rootReading {
                if monitor.isRootReadingStale {
                    Text(String(localized: "Data may be stale · waiting for an update"))
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .padding(.leading, PowerLayout.sectionTextIndent)
                        .padding(.vertical, 2)
                }
                ForEach(root.tasks.prefix(5)) { task in
                    HStack(spacing: 8) {
                        Text(task.name)
                            .font(.system(size: 12))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        Spacer(minLength: 6)
                        Text(String(format: String(localized: "Score %.0f"), task.energyImpact))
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
            } else {
                Text(String(localized: "Waiting for the first sample…"))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .padding(.leading, PowerLayout.sectionTextIndent)
                    .padding(.vertical, 4)
            }
        }
    }

    private func taskHelp(_ task: RootTaskSample) -> String {
        var parts = [String(format: String(localized: "Energy Impact %.1f"), task.energyImpact)]
        if let cpu = task.cpuMsPerS { parts.append(String(format: String(localized: "CPU %.1f ms/s"), cpu)) }
        if let gpu = task.gpuMsPerS { parts.append(String(format: String(localized: "GPU %.1f ms/s"), gpu)) }
        return parts.joined(separator: " · ")
    }

    // MARK: - Building blocks

    private func sectionHeader(icon: String, color: Color, title: String, help: String? = nil) -> some View {
        HStack(alignment: .top, spacing: PowerLayout.sectionIconSpacing) {
            CenterAlignedSymbol(name: icon, color: color, columnWidth: PowerLayout.sectionIconColumn)
                .frame(width: PowerLayout.sectionIconColumn, alignment: .leading)
                .padding(.top, 2)
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            if let help {
                HelpBadge(text: help)
            }
        }
    }
}

/// Small secondary exclamation-mark badge placed next to a title. The full
/// explanation is attached with the native macOS `.help` tooltip (and used as
/// the accessibility label), so it only appears while the pointer rests on the
/// badge and never adds visible paragraph text to the panel. The 18×18 frame
/// gives the badge a comfortable hover target without drawing a background.
private struct HelpBadge: View {
    let text: String

    var body: some View {
        Image(systemName: "exclamationmark.circle")
            .font(.system(size: 12, weight: .regular))
            .foregroundStyle(.secondary)
            .frame(width: 18, height: 18)
            .contentShape(Rectangle())
            .help(text)
            .accessibilityLabel(text)
    }
}
