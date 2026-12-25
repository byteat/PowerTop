import SwiftUI

/// All PowerTop preferences in one place. The popover keeps only quick actions.
struct SettingsView: View {
    let monitor: PowerMonitor

    @State private var lowPowerModeError: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: PowerLayout.sectionIconSpacing) {
                    CenterAlignedSymbol(name: "gearshape", color: .secondary, columnWidth: PowerLayout.sectionIconColumn)
                        .frame(width: PowerLayout.sectionIconColumn, alignment: .leading)
                    Text(String(localized: "Settings"))
                        .font(.system(size: 13, weight: .semibold))
                }

                SettingsGroup(
                    title: String(localized: "Menu Bar"),
                    icon: "switch.2",
                    color: .secondary
                ) {
                    VStack(alignment: .leading, spacing: 8) {
                        Toggle(String(localized: "Show Power in Menu Bar"), isOn: Binding(
                            get: { monitor.showPowerInMenuBar },
                            set: { monitor.showPowerInMenuBar = $0 }
                        ))
                        Toggle(String(localized: "Show Battery Percentage"), isOn: Binding(
                            get: { monitor.showBatteryPercentInMenuBar },
                            set: { monitor.showBatteryPercentInMenuBar = $0 }
                        ))
                    }
                    .font(.system(size: 12))
                }

                SettingsGroup(
                    title: String(localized: "Power"),
                    icon: "bolt.fill",
                    color: .green
                ) {
                    VStack(alignment: .leading, spacing: 8) {
                        Toggle(String(localized: "Low Power Mode"), isOn: Binding(
                            get: { monitor.lowPowerModeEnabled },
                            set: { newValue in
                                switch LowPowerMode.setEnabled(newValue) {
                                case .success:
                                    monitor.lowPowerModeEnabled = newValue
                                    lowPowerModeError = nil
                                case .failure(let error):
                                    lowPowerModeError = error.localizedDescription
                                }
                            }
                        ))
                        .tint(monitor.lowPowerModeEnabled ? .orange : .accentColor)
                        if let error = lowPowerModeError {
                            Text(error)
                                .font(.system(size: 10))
                                .foregroundStyle(.red)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Text(String(localized: "Low Power Mode can only be changed in System Settings. PowerTop follows the system state and turns amber while it is on."))
                            .font(.system(size: 10))
                            .foregroundStyle(.tertiary)
                            .fixedSize(horizontal: false, vertical: true)
                        Button(String(localized: "Open Battery Settings…")) {
                            if let url = URL(string: "x-apple.systempreferences:com.apple.Battery-Settings.extension") {
                                NSWorkspace.shared.open(url)
                            }
                        }
                        .font(.system(size: 11))
                        .buttonStyle(.plain)
                        .foregroundStyle(Color.accentColor)
                    }
                }

                SettingsGroup(
                    title: String(localized: "General"),
                    icon: "slider.horizontal.3",
                    color: .secondary
                ) {
                    VStack(alignment: .leading, spacing: 8) {
                        Toggle(String(localized: "Launch at Login"), isOn: Binding(
                            get: { monitor.launchAtLogin },
                            set: { monitor.launchAtLogin = $0 }
                        ))
                        if let error = monitor.launchAtLoginError {
                            Text(error)
                                .font(.system(size: 10))
                                .foregroundStyle(.red)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }

                SettingsGroup(
                    title: String(localized: "High-Precision Energy (Experimental)"),
                    icon: "lock.open.fill",
                    color: .orange
                ) {
                    VStack(alignment: .leading, spacing: 8) {
                        Toggle(String(localized: "High-Precision Energy (root, experimental)"), isOn: Binding(
                            get: { monitor.rootPrecisionEnabled },
                            set: { newValue in monitor.setRootPrecisionEnabled(newValue) }
                        ))
                        .disabled(monitor.rootPrecisionBusy)
                        .tint(.orange)

                        if monitor.rootPrecisionBusy {
                            Text(monitor.rootPrecisionEnabled
                                ? String(localized: "Removing the helper… Enter your administrator password in the system dialog.")
                                : String(localized: "Installing the helper… Enter your administrator password in the system dialog."))
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        } else if let error = monitor.rootPrecisionError {
                            Text(error)
                                .font(.system(size: 10))
                                .foregroundStyle(.red)
                                .fixedSize(horizontal: false, vertical: true)
                        } else if monitor.rootPrecisionEnabled {
                            Text(monitor.isRootPrecisionActive
                                ? String(localized: "Running · root powermetrics (experimental). Turn off to remove the helper and return to rootless readings.")
                                : String(localized: "Enabled · waiting for the first root sample…"))
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Text(String(localized: "When on, PowerTop installs a small root LaunchDaemon that runs powermetrics every second and writes only to /Library/Application Support/PowerTop. It adds CPU / GPU / ANE / combined power and per-process Energy Impact (including GPU time and wakeups). powermetrics does not expose DRAM/DCS power or per-cluster E/P watts on this Mac, and Energy Impact is a composite score, not watts. Turning off removes the daemon and its files and returns to rootless readings. The helper stops when PowerTop quits."))
                            .font(.system(size: 10))
                            .foregroundStyle(.tertiary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                HStack {
                    Spacer()
                    Button(String(localized: "Quit")) {
                        NSApplication.shared.terminate(nil)
                    }
                    .font(.system(size: 11))
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(width: 368)
        .focusEffectDisabled()
    }
}

/// Section header with the same icon gutter and text indent as the detail panel.
private struct SettingsGroup<Content: View>: View {
    let title: String
    let icon: String
    let color: Color
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: PowerLayout.sectionIconSpacing) {
                CenterAlignedSymbol(name: icon, color: color, columnWidth: PowerLayout.sectionIconColumn)
                    .frame(width: PowerLayout.sectionIconColumn, alignment: .leading)
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
            }
            Divider()
            content
                .font(.system(size: 12))
                .padding(.leading, PowerLayout.sectionTextIndent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
