import SwiftUI

/// Hover panel opened from the Whole-Machine Load row.
///
/// Restrained list layout (no filled colour blocks, no connector lines):
/// three levels told by indentation alone. Level 1: Whole-Machine Load (blue
/// parent row). Level 2 (+16 pt): Hardware Power (green) and, closing the list
/// at the same indent, Outside the Package & Other (teal) — the two add up to
/// the parent. Level 3 (+32 pt, inside Hardware's subtree): Software Power
/// (indigo) and Difference Power (purple), because Hardware = Software +
/// Difference — the difference is the whole remainder (DRAM/DCS and other
/// package items in root mode; listed GPU/ANE/DRAM/DCS and unattributed CPU
/// with root off), so Software + Difference adds up to Hardware. The hardware rails
/// and the per-process list follow as compact secondary lists aligned with
/// their parent label text; each title has one short 10 pt note. Full definitions and limits are not shown inline: each title
/// carries a small exclamation-mark badge whose custom hover tooltip reveals
/// the complete explanation outside the panel.
///
/// Hardware: IOReport energy counters (AppleCLPC on macOS 27+, Energy Model
/// otherwise) — measured watts per rail. With the experimental root mode on,
/// Hardware Power is a mixed-source total: root `powermetrics` CPU + GPU + ANE
/// (root measured, experimental) plus rootless-telemetry DRAM + DCS plus the
/// rootless-derived "other package items" (CLPC package above its listed
/// rails). powermetrics has no DRAM/DCS power and no per-cluster E/P watts on
/// this Mac, so those rows come from rootless telemetry, are labelled with
/// their source and are included in the total; cluster frequency / residency is
/// a 10 pt tertiary footnote.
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

    /// Whole-machine load with the measured hardware total as a lower bound
    /// when battery-side telemetry is lagging below it.
    private var wholeMachineLoadW: Double {
        PowerAttribution.wholeMachineLoadW(systemPowerW: monitor.currentData.systemPowerW, hardware: hardware)
    }

    private var usesHardwareFloor: Bool {
        PowerAttribution.isUsingHardwareFloor(systemPowerW: monitor.currentData.systemPowerW, hardware: hardware)
    }

    /// Outside the Package & Other = Whole-Machine Load − Hardware Power.
    /// `.unavailable` hides the row (no hardware or no whole-machine figure);
    /// `.telemetryLag` keeps it visible with "—" rather than a fake 0.0 W.
    private var outsidePackageState: PowerAttribution.OutsidePackageState {
        PowerAttribution.outsidePackageState(systemPowerW: monitor.currentData.systemPowerW, hardware: hardware)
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

            // Three levels, told only by indentation, weight and colour (no
            // capsules, no connector lines):
            //   level 1 (0 pt)   Whole-Machine Load — the parent row
            //   level 2 (+16)    Hardware Power (with its watt rails and
            //                    cluster footnote) and Outside the Package &
            //                    Other, which closes the list as Hardware's
            //                    sibling
            //   level 3 (+32)    Software Power (with its process list) and
            //                    Difference Power — Hardware's own children:
            //                    Hardware = Software + Difference (the whole
            //                    remainder, no second deduction of rails).
            // If Hardware Power is unavailable its subtree (Software and
            // Difference) is not shown; Outside still depends only on its own
            // data (Whole − Hardware).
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

                    // Hardware's subtree: one more level of indentation.
                    VStack(alignment: .leading, spacing: 9) {
                        if let software {
                            VStack(alignment: .leading, spacing: 5) {
                                softwareChild(software)
                                // Root off: the measured current-user Top 5
                                // (CPU watts). Root on: first the visible
                                // kernel-measured reference row ("of which …"),
                                // then the root Energy Impact Top 5 (score + ≈W
                                // estimate) — the single per-process list. Both
                                // share the same +18 pt inner indent and the
                                // same 56 pt right-aligned value column, so they
                                // read as one compact list.
                                if monitor.rootPrecisionEnabled {
                                    VStack(alignment: .leading, spacing: 0) {
                                        kernelMeasuredReferenceRow
                                        rootSoftwareList
                                    }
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
                                    ? String(localized: "Hardware − root estimate (includes DRAM/DCS and Other package items)")
                                    : String(localized: "Hardware − Software (includes listed GPU/ANE/DRAM/DCS)"),
                                help: differenceHelp
                            )
                        }
                    }
                    .padding(.leading, 16)
                }

                // Outside the Package & Other: Hardware Power's sibling (same
                // level-2 indent), closing the list and pairing with the parent:
                // Whole-Machine Load = Hardware Power + Outside.
                outsidePackageRow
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
                Text(String(format: "%.1f W", wholeMachineLoadW))
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(PowerAccent.system.tint)
                    .fixedSize(horizontal: true, vertical: false)
                    .layoutPriority(1)
            }
            Text(usesHardwareFloor
                 ? String(localized: "Hardware-measured lower bound · battery-side telemetry lagging")
                 : String(localized: "Battery-side telemetry · whole-machine draw"))
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, 24)
        }
    }

    @ViewBuilder
    private var outsidePackageRow: some View {
        switch outsidePackageState {
        case .measured(let outside):
            childRow(
                icon: "display",
                accent: .outside,
                label: String(localized: "Outside the Package & Other"),
                value: String(format: "%.1f W", outside),
                note: String(localized: "Whole machine − hardware · display, backlight, storage, peripherals etc. combined, not itemised"),
                help: outsideHelp
            )
        case .telemetryLag:
            childRow(
                icon: "display",
                accent: .outside,
                label: String(localized: "Outside the Package & Other"),
                value: String(localized: "—"),
                note: String(localized: "Battery-side telemetry lagging · cannot split yet (not 0.0)"),
                help: outsideLagHelp
            )
        case .unavailable:
            EmptyView()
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
            return String(localized: "AppleCLPC measured · SoC package")
        case .energyModel:
            return String(localized: "Energy Model measured · SoC package (older macOS)")
        case .powermetricsRoot:
            return String(localized: "root measured + rootless telemetry · includes DRAM/DCS")
        }
    }

    @ViewBuilder
    private func hardwareDetails(_ hardware: HardwarePowerReading) -> some View {
        // Compact secondary list aligned with the child label text (18 pt from
        // the child's left edge); values share the child's right edge. Only
        // watts live in this column: CPU / GPU / ANE (plus E/P rails when the
        // Energy Model exposes them), DRAM / DCS, other package items. In root
        // mode the reading is a mixed-source total: CPU / GPU / ANE are root
        // measured, DRAM / DCS and the rootless-derived other package items
        // come from rootless telemetry and are included in the total, so each
        // row names its source. Cluster frequency / residency stays a 10 pt
        // tertiary footnote after all watt rows.
        let rootMode = hardware.source == .powermetricsRoot
        VStack(alignment: .leading, spacing: 0) {
            if let cpu = hardware.cpuW {
                railRow(rootMode ? String(localized: "CPU (root measured)") : "CPU", cpu)
                if let efficiency = hardware.efficiencyW {
                    railRow(String(localized: "Efficiency cores"), efficiency)
                }
                if let performance = hardware.performanceW {
                    railRow(String(localized: "Performance cores"), performance)
                }
            }
            if let gpu = hardware.gpuW { railRow(rootMode ? String(localized: "GPU (root measured)") : "GPU", gpu) }
            if let ane = hardware.aneW { railRow(rootMode ? String(localized: "ANE (root measured)") : "ANE", ane) }

            if rootMode {
                // DRAM / DCS come from rootless telemetry (powermetrics reports
                // no DRAM/DCS watts) and ARE part of the mixed-source total.
                if let dram = hardware.dramW {
                    railRow(String(localized: "DRAM (rootless telemetry · included in total)"), dram)
                }
                if let dcs = hardware.dcsW {
                    railRow(String(localized: "DCS (rootless telemetry · included in total)"), dcs)
                }
                if hardware.dramW == nil && hardware.dcsW == nil {
                    Text(String(localized: "Rootless telemetry unavailable · total includes root rails only"))
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 3)
                }
            } else {
                // Root off: DRAM / DCS are part of the hardware total and keep
                // the normal rail style with their rootless-telemetry label.
                if let dram = hardware.dramW {
                    railRow(String(localized: "DRAM (rootless telemetry)"), dram)
                }
                if let dcs = hardware.dcsW {
                    railRow(String(localized: "DCS (rootless telemetry)"), dcs)
                }
            }

            // Rootless CLPC only: Package counter − five listed rails, shown as
            // a derived row so the package total adds up. Root mode: the same
            // rootless-derived remainder is included in the mixed-source total
            // (labelled as such). Energy Model never has it.
            if let residual = PowerAttribution.packageResidualW(hardware) {
                railRow(
                    rootMode
                        ? String(localized: "Other package items (derived · in total)")
                        : String(localized: "Other package items (Package − rails, derived)"),
                    residual
                )
            }

            // Root mode: cluster frequency / active residency from powermetrics
            // (it publishes no per-cluster E/P watts on this Mac). Kept out of
            // the watt column as a compact 10 pt tertiary footnote; clusters
            // wrap between whole items, never inside "1642 MHz·17%".
            if rootMode, let root = monitor.rootReading, !root.clusters.isEmpty {
                ClusterFootnote(items: clusterItems(root.clusters))
                    .padding(.top, 5)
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

    /// Per-cluster footnote tokens, e.g. ["E 1848 MHz·82% ·", "P0 2718 MHz·65% ·", "P1 1642 MHz·17%"].
    /// The separator trails its cluster so a wrap never starts a line with "·".
    private func clusterItems(_ clusters: [RootClusterInfo]) -> [String] {
        let raw = clusters.map { cluster -> String in
            var name = cluster.name
            if name.hasSuffix("-Cluster") { name = String(name.dropLast("-Cluster".count)) }
            var item = name
            if let freq = cluster.freqMHz { item += String(format: " %.0f MHz", freq) }
            if let active = cluster.activeRatio {
                item += cluster.freqMHz != nil
                    ? String(format: "·%.0f%%", active * 100)
                    : String(format: " %.0f%%", active * 100)
            }
            return item
        }
        return raw.enumerated().map { index, item in
            index < raw.count - 1 ? item + " ·" : item
        }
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
                note: String(localized: "root estimate · apportioned by Energy Impact share\n(CPU/GPU/ANE)"),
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

    /// Text for the kernel-measured reference row under Software Power in
    /// root mode: the measured watts (one decimal) when the kernel counters
    /// were readable; otherwise "Estimated" (estimate fallback, or a measured
    /// source without a finite value); "—" when there is no reading at all.
    /// Never a fake 0 W. Pure so the harness can verify every case.
    static func kernelReferenceText(for reading: SoftwarePowerReading?) -> String {
        guard let reading else { return "—" }
        if reading.source == .measured, let watts = reading.watts, watts.isFinite {
            return String(format: "%.1f W", watts)
        }
        return String(localized: "Estimated")
    }

    /// Root mode only: the kernel-measured current-user CPU energy — the
    /// reference figure that is no longer the displayed Software Power value —
    /// shown as a visible row between the Software Power note and the root
    /// process list. Styled like the process rows below: 11 pt secondary label
    /// at +18 pt (aligned with the process names), value right-aligned in the
    /// same 56 pt column as the ≈W values, indigo medium rounded tabular,
    /// 2 pt vertical padding, no capsule, border or icon. Root off: Software
    /// Power itself is this measured value, so the row is not repeated.
    private var kernelMeasuredReferenceRow: some View {
        HStack(spacing: 8) {
            Text(String(localized: "of which kernel-measured user CPU energy"))
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.9)
                .truncationMode(.tail)
            Spacer(minLength: 6)
            Text(Self.kernelReferenceText(for: monitor.softwarePower))
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(PowerAccent.software.tint)
                .frame(width: 56, alignment: .trailing)
        }
        .padding(.vertical, 2)
        .padding(.leading, 18)
    }

    /// Root mode on: the single per-process list, directly under Software
    /// Power. Same compact secondary style as the measured list above: 11 pt
    /// secondary single-line truncated names and score column, 11 pt medium
    /// rounded indigo ≈W column right-aligned, 2 pt rows, left edge aligned
    /// with the child label text. Sticky: placeholder until the first sample,
    /// cached rows afterwards even if the helper is slow (no stale hint).
    @ViewBuilder
    private var rootSoftwareList: some View {
        if let root = monitor.rootReading {
            VStack(alignment: .leading, spacing: 0) {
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
        if usesHardwareFloor {
            return String(localized: "Battery-side telemetry is currently below the measured hardware power, so Whole-Machine Load temporarily uses the hardware measurement as a lower bound (max of battery-side telemetry and Hardware Power). Hardware Power = Software Power + Difference Power. Outside the Package & Other cannot be split while battery-side telemetry lags below hardware and is shown as —; it returns to Whole-Machine Load − Hardware Power once telemetry updates.")
        }
        return String(localized: "Battery-side telemetry of the whole machine's draw. Whole-Machine Load = Hardware Power + Outside the Package & Other. Outside the Package & Other covers display, keyboard backlight, storage, peripherals, Wi-Fi, board and power-conversion losses etc. It is not measured item by item and cannot be split.")
    }

    private var outsideHelp: String {
        String(localized: "Outside the Package & Other = Whole-Machine Load − Hardware Power. It is the combined total of display, keyboard backlight, storage, peripherals, Wi-Fi, board and power-conversion losses etc. — not measured item by item and cannot be split. It is not part of SoC package hardware power, and it is not lost power.")
    }

    private var outsideLagHelp: String {
        String(localized: "Battery-side telemetry is currently below the measured hardware power, which means it has not refreshed yet. Whole-Machine Load temporarily uses the hardware measurement as a lower bound, so Outside the Package & Other cannot be split yet and is shown as — instead of a fake 0.0 W. It returns to Whole-Machine Load − Hardware Power once battery-side telemetry updates.")
    }

    private var hardwareHelp: String {
        if monitor.rootPrecisionEnabled {
            return String(localized: "Hardware Power is the parent: Hardware Power = Software Power + Difference Power. Software Power is the root estimate (CPU + GPU + ANE only); Difference Power holds DRAM, DCS and Other package items. A mixed-source total: root powermetrics gives CPU, GPU and ANE; rootless IOReport gives DRAM, DCS and Other package items (AppleCLPC; Energy Model on older macOS). The two sources are sampled at slightly different moments. powermetrics reports no DRAM/DCS or per-cluster E/P watts; clusters show frequency and active residency only. Missing items are left out — nothing is filled with zeros.")
        }
        return String(localized: "Hardware Power is the parent: Hardware Power = Software Power + Difference Power. Software Power is the kernel-measured CPU energy of the current user's processes (no GPU); Difference Power covers the remaining hardware total — the listed GPU, ANE, DRAM and DCS rails plus unattributed CPU. From IOReport energy counters: AppleCLPC on this Mac, Energy Model on older macOS. The SoC package total = CPU + GPU + ANE + DRAM + DCS + Other package items (Package minus the listed rails, derived). DRAM and DCS come from the same telemetry. No per-cluster E/P watts.")
    }

    private var softwareHelp: String {
        guard monitor.rootPrecisionEnabled else {
            return String(localized: "A child of Hardware Power. Measured in kernel: the sum of CPU energy for the current user's processes (no GPU). System and other users' processes cannot be read and are excluded. When the counters are unavailable it falls back to CPU share × whole-machine load and is labelled Estimated.")
        }
        return String(localized: "A child of Hardware Power. With root mode on, Software Power is the estimated total over all root-visible processes. powermetrics scores processes by Energy Impact (CPU time, GPU time, wakeups) — a score, not watts. Each process's ≈W = its score ÷ all positive scores × hardware CPU + GPU + ANE total; covers daemons, other users and GPU activity. Only CPU + GPU + ANE is apportioned, not DRAM/DCS. An estimate, not a kernel measurement; the kernel-measured current-user CPU energy (no GPU) is in the \"of which\" row below for reference only — a different basis, not directly additive.")
    }

    private var differenceHelp: String {
        if monitor.rootPrecisionEnabled {
            return String(localized: "A child of Hardware Power. Difference = Hardware Power − Software Power. It includes the DRAM, DCS and Other package items that are not apportioned to processes, plus sampling-window differences between the two telemetry sources; these items are visible rail by rail in Hardware Power above. Hardware Power = Software Power + Difference Power. The gap between the whole machine and hardware is shown in Outside the Package & Other.")
        }
        return String(localized: "A child of Hardware Power. Difference = Hardware Power − Software Power. It includes the listed GPU, ANE, DRAM and DCS rails (visible in Hardware Power above), the CPU portion not attributed to the current user's processes (kernel and system daemons, other users' processes, sampling-window differences), and for CLPC the package remainder above the listed rails. Hardware Power = Software Power + Difference Power.")
    }
}

/// 10 pt tertiary footnote listing root-mode CPU clusters, e.g.
/// "Clusters E 1848 MHz·82% · P0 2718 MHz·65% · P1 1642 MHz·17%".
/// Tokens wrap between whole clusters (never inside "1642 MHz·17%"), so the
/// reader always sees each cluster's frequency and active share together.
private struct ClusterFootnote: View {
    let items: [String]

    var body: some View {
        FootnoteFlowLayout(horizontalSpacing: 4, verticalSpacing: 2) {
            Text(String(localized: "Clusters"))
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                Text(item)
                    .font(.system(size: 10))
                    .monospacedDigit()
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Minimal wrapping layout: places children left to right and moves to a new
/// line when the next child would exceed the proposed width.
private struct FootnoteFlowLayout: Layout {
    let horizontalSpacing: CGFloat
    let verticalSpacing: CGFloat

    private struct Line {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func lines(for sizes: [CGSize], maxWidth: CGFloat) -> [Line] {
        var result: [Line] = []
        var current = Line()
        for (index, size) in sizes.enumerated() {
            let needed = current.indices.isEmpty ? size.width : current.width + horizontalSpacing + size.width
            if !current.indices.isEmpty, needed > maxWidth {
                result.append(current)
                current = Line(indices: [index], width: size.width, height: size.height)
            } else {
                current.indices.append(index)
                current.width = needed
                current.height = max(current.height, size.height)
            }
        }
        if !current.indices.isEmpty { result.append(current) }
        return result
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let wrapped = lines(for: sizes, maxWidth: maxWidth)
        let width = wrapped.map(\.width).max() ?? 0
        let height = wrapped.reduce(0) { $0 + $1.height } + verticalSpacing * CGFloat(max(0, wrapped.count - 1))
        return CGSize(width: min(width, maxWidth == .infinity ? width : maxWidth), height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let wrapped = lines(for: sizes, maxWidth: bounds.width)
        var y = bounds.minY
        for line in wrapped {
            var x = bounds.minX
            for index in line.indices {
                let size = sizes[index]
                subviews[index].place(
                    at: CGPoint(x: x, y: y + (line.height - size.height) / 2),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(size)
                )
                x += size.width + horizontalSpacing
            }
            y += line.height + verticalSpacing
        }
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
