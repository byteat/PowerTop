import SwiftUI

/// The five processes using the most CPU right now, with an estimated wattage.
///
/// macOS has no public per-process watt API. The numbers here are an estimate:
/// system watts × each process's share of total CPU. They ignore GPU, memory,
/// disk and network energy, so they must never be presented as official figures.
struct TopAppsView: View {
    let monitor: PowerMonitor
    @ObservedObject private var sampler: ProcessPowerSampler

    init(monitor: PowerMonitor) {
        self.monitor = monitor
        self.sampler = monitor.processSampler
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: PowerLayout.sectionIconSpacing) {
                CenterAlignedSymbol(name: "bolt.fill", color: .orange, columnWidth: PowerLayout.sectionIconColumn)
                    .frame(width: PowerLayout.sectionIconColumn, alignment: .leading)
                Text(String(localized: "Top 5 Power Users"))
                    .font(.system(size: 13, weight: .semibold))
            }

            // Key must match Localizable.strings; the previous long key fell
            // back to English because no matching entry existed.
            Text(String(localized: "Estimated from CPU share × system power. Not official per-app watts."))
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

            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .focusEffectDisabled()
    }
}
