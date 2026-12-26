import SwiftUI

/// Hover panel opened from the Whole-Machine Load row.
///
/// Restrained list layout (no filled colour blocks): the parent row is
/// Whole-Machine Load (blue icon / label / larger value); Hardware Power
/// (green), Software Power (indigo) and Difference Power (purple) are indented
/// one level as its subordinate items, each with one short 10 pt note. The
/// hardware rails follow as a compact secondary list. Full definitions and
/// limits are not shown inline: each title carries a small exclamation-mark
/// badge whose custom hover tooltip reveals the complete explanation.
///
/// Hardware: IOReport energy counters (AppleCLPC on macOS 27+, Energy Model
/// otherwise) — measured watts per rail. With the experimental root mode on,
/// the hardware figures come from `powermetrics` (root measured, experimental);
/// powermetrics has no DRAM/DCS power and no per-cluster E/P watts on this Mac,
/// so DRAM/DCS are always listed from rootless telemetry and labelled as such
/// (in root mode the powermetrics total excludes them; the title tooltip says so).
///
/// Software: with root mode off, kernel per-process energy counters
/// (`ri_energy_nj`), measured for the current user's processes only; system and
/// other users' processes need root and are excluded. When those counters are
/// unavailable the list falls back to the estimate (CPU share × whole-machine
/// load) and labels it so. With root mode on, Software Power is the apportioned
/// estimate total over all root-visible processes: `powermetrics tasks` Energy
/// Impact is a composite score (CPU, GPU time, wakeups) — not watts — and each
/// process's ≈W is its share of the SoC combined (CPU + GPU + ANE) power. The
/// root per-process list sits directly under the Software Power row, like the
/// hardware rails under Hardware Power; there is no separate root section.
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

    /// Root off: kernel-measured current-user CPU energy (or its estimate).
    /// Root on: the all-process root estimate total (nil watts until a valid
    /// sample arrives — never a fake 0 W).
    private var software: SoftwarePowerReading? {
        monitor.effectiveSoftwarePower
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
                        // Root off: the measured current-user Top 5 (CPU watts).
                        // Root on: the root Energy Impact Top 5 (score + ≈W
                        // estimate) is the single per-process list and lives
                        // right here under Software Power.
                        if monitor.rootPrecisionEnabled {
                            rootSoftwareList
                        } else {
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
                        note: monitor.rootPrecisionEnabled
                            ? String(localized: "Hardware − Software (all-process root estimate)")
                            : String(localized: "Hardware − Software − listed GPU/ANE/DRAM/DCS rails"),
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
            // excludes these two rows (the tooltip says so).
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

    @ViewBuilder
    private func softwareChild(_ reading: SoftwarePowerReading) -> some View {
        switch reading.source {
        case .rootEstimate:
            childRow(
                icon: "square.stack.3d.up.fill",
                accent: .software,
                label: String(localized: "Software Power"),
                value: reading.watts.map { String(format: "%.1f W", $0) } ?? "—",
                note: String(localized: "root estimate · apportioned by Energy Impact share"),
                help: softwareHelp
            )
        case .measured:
            if let watts = reading.watts {
                childRow(
                    icon: "square.stack.3d.up.fill",
                    accent: .software,
                    label: String(localized: "Software Power"),
                    value: String(format: "%.1f W", watts),
                    note: String(localized: "Measured in kernel · current-user CPU energy only, no GPU"),
                    help: softwareHelp
                )
            } else {
                estimatedSoftwareRow
            }
        case .estimated:
            estimatedSoftwareRow
        }
    }

    private var estimatedSoftwareRow: some View {
        childRow(
            icon: "square.stack.3d.up.fill",
            accent: .software,
            label: String(localized: "Software Power"),
            value: String(localized: "Estimated"),
            note: String(localized: "Estimated · CPU share × whole-machine load"),
            help: softwareHelp
        )
    }

    /// Per-process list shown directly under the Software Power child row when
    /// root mode is off, in the same compact secondary style as the hardware
    /// rails: 11 pt secondary text, 2 pt row padding, left edge aligned with
    /// the child label text, single-line truncated names, right-aligned percent
    /// and indigo watt columns. No separate section header or paragraph.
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

    /// Root mode on: the single per-process list, directly under Software
    /// Power. Same compact secondary style as the measured list above: 11 pt
    /// secondary single-line truncated names and score column, 11 pt medium
    /// rounded indigo ≈W column right-aligned, 2 pt rows, left edge aligned
    /// with the child label text. Sticky: placeholder until the first sample,
    /// cached rows afterwards with a small stale hint when the helper is slow.
    @ViewBuilder
    private var rootSoftwareList: some View {
        if let root = monitor.rootReading {
            VStack(alignment: .leading, spacing: 0) {
                if monitor.isRootReadingStale {
                    Text(String(localized: "Data may be stale · waiting for an update"))
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 2)
                }
                if root.estimatedTotalW == nil {
                    Text(String(localized: "No usable sample yet · waiting for an update"))
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 2)
                } else {
                    ForEach(root.tasks.prefix(5)) { task in
                        HStack(spacing: 8) {
                            Text(task.name)
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.tail)
                            Spacer(minLength: 6)
                            Text(String(format: String(localized: "Score %.0f"), task.energyImpact))
                                .font(.system(size: 11))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 56, alignment: .trailing)
                            Text(task.estimatedWatts.map { String(format: "≈%.1f W", $0) } ?? "—")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(PowerAccent.software.tint)
                                .frame(width: 56, alignment: .trailing)
                        }
                        .padding(.vertical, 2)
                        .help(taskHelp(task))
                    }
                }
            }
            .padding(.leading, 18)
        } else {
            Text(String(localized: "Waiting for the first sample…"))
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .padding(.leading, 18)
                .padding(.vertical, 2)
        }
    }

    private func taskHelp(_ task: RootTaskSample) -> String {
        var parts = [String(format: String(localized: "Energy Impact %.1f"), task.energyImpact)]
        if let cpu = task.cpuMsPerS { parts.append(String(format: String(localized: "CPU %.1f ms/s"), cpu)) }
        if let gpu = task.gpuMsPerS { parts.append(String(format: String(localized: "GPU %.1f ms/s"), gpu)) }
        return parts.joined(separator: " · ")
    }

    // MARK: - Full explanations (custom hover tooltips on the title badges)

    private var wholeMachineLoadHelp: String {
        String(localized: "Battery-side telemetry of the whole machine. Outside the package and other (Whole-Machine Load − Hardware Power) = combined total of display, keyboard backlight, storage, peripherals, board and power-conversion losses etc. — not measured item by item and cannot be split.")
    }

    private var hardwareHelp: String {
        String(localized: "Telemetry source: AppleCLPC IOReport energy counters on this Mac; Energy Model on older macOS; root mode uses powermetrics CPU + GPU + ANE. DRAM/DCS always come from rootless telemetry and are not part of the root hardware total when root mode is on. CLPC Other package items = derived remainder of Package − listed rails. Root hardware total = CPU + GPU + ANE; no DRAM/DCS or per-cluster E/P watts.")
    }

    private var softwareHelp: String {
        guard monitor.rootPrecisionEnabled else {
            return String(localized: "Kernel-measured CPU energy total of the current user's processes (sum of each process's ri_energy_nj delta), no GPU; system and other users' processes are unreadable and excluded. When the counters are unavailable it falls back to CPU share × whole-machine load and is labelled Estimated.")
        }
        var text = String(localized: "Root mode: Software Power is the apportioned Energy Impact estimate total over all root-visible processes. Energy Impact is a composite score (CPU time, GPU time and wakeups weighted) — a score, not watts; each process's ≈W = its share of all positive scores × hardware CPU + GPU + ANE total, covering system daemons, other users' processes and GPU activity. It is an estimate, not a kernel measurement.")
        if let measured = sampler.softwarePower, measured.source == .measured, let watts = measured.watts {
            text += " " + String(format: String(localized: "Reference: kernel-measured current-user CPU energy ≈%.1f W (no GPU), no longer the Software Power value in root mode."), watts)
        } else {
            text += " " + String(localized: "The kernel per-process counter still measures the current user's CPU energy (no GPU) as a reference, and is no longer the Software Power value in root mode.")
        }
        return text
    }

    private var differenceHelp: String {
        if monitor.rootPrecisionEnabled {
            return String(localized: "Root mode: Difference = Hardware Power − Software Power only. Software Power is already the all-process estimate total apportioned over CPU + GPU + ANE, so GPU/ANE are not deducted again (that would double-count); rootless DRAM/DCS are not part of the root hardware total and are not deducted. The result is normally near 0, leaving only rounding or sampling-window differences between the estimate total and the hardware total.")
        }
        return String(localized: "Difference = Hardware Power − Software Power − the listed GPU / ANE / DRAM / DCS rails present in the hardware total. Only the CPU portion not attributed to the current user's processes (kernel/system daemons, other users' processes, sampling-window differences) plus, for CLPC, the unlisted remainder of Package above the listed rails. DRAM/DCS/GPU/ANE are listed separately and not counted again.")
    }
}

/// Small secondary exclamation-mark badge placed next to a title. The full
/// explanation appears in a custom hover tooltip (`HelpTooltipController`)
/// when the pointer rests on the badge and disappears when it leaves; nothing
/// is added to the visible panel. The 18×18 frame gives the badge a comfortable
/// hover target without drawing a background.
private struct HelpBadge: View {
    let text: String

    var body: some View {
        HelpBadgeRepresentable(text: text)
            .frame(width: 18, height: 18)
    }
}
