import SwiftUI

/// Hover panel for the power rows: hardware telemetry breakdown plus the top
/// software power users.
///
/// Hardware: IOReport energy counters (AppleCLPC on macOS 27+, Energy Model
/// otherwise) — measured watts per rail and the SoC package total.
///
/// Software: kernel per-process energy counters (`ri_energy_nj`), measured for
/// the current user's processes only; system and other users' processes need
/// root and are excluded. When those counters are unavailable the list falls
/// back to the old estimate (CPU share × system power) and says so. Neither
/// mode is official per-app wattage from Apple, and the measured figure covers
/// CPU energy only (no GPU attribution).
struct TopAppsView: View {
    let monitor: PowerMonitor
    @ObservedObject private var sampler: ProcessPowerSampler

    init(monitor: PowerMonitor) {
        self.monitor = monitor
        self.sampler = monitor.processSampler
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let hardware = monitor.hardwarePower, hardware.hasAnyValue {
                hardwareSection(hardware)
            }
            softwareSection
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .focusEffectDisabled()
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

            if let difference = differencePowerW(hardware) {
                HStack(spacing: 8) {
                    Text(String(localized: "Difference Power"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Spacer(minLength: 6)
                    Text(String(format: "%.1f W", difference))
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                        .frame(minWidth: 58, alignment: .trailing)
                }
                .padding(.vertical, 4)
                .padding(.horizontal, 6)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color.purple.opacity(0.12)))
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
            return String(localized: "Measured · IOReport Energy Model.")
        }
    }

    /// Hardware minus software (measured figures only). nil when either side
    /// is unavailable, so the panel never shows a fabricated 0 W.
    private func differencePowerW(_ hardware: HardwarePowerReading) -> Double? {
        PowerAttribution.differenceW(hardwareW: hardware.totalW, software: sampler.softwarePower)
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
        return String(localized: "Estimated from CPU share × system power. Not official per-app watts.")
    }

    // MARK: - Building blocks

    private func sectionHeader(icon: String, color: Color, title: String) -> some View {
        HStack(spacing: PowerLayout.sectionIconSpacing) {
            CenterAlignedSymbol(name: icon, color: color, columnWidth: PowerLayout.sectionIconColumn)
                .frame(width: PowerLayout.sectionIconColumn, alignment: .leading)
            Text(title)
                .font(.system(size: 13, weight: .semibold))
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
