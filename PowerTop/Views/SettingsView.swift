import SwiftUI

/// All PowerTop preferences in one place. The popover keeps only quick actions.
struct SettingsView: View {
    let monitor: PowerMonitor

    @State private var lowPowerModeError: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(String(localized: "Settings"))
                    .font(.system(size: 15, weight: .semibold))

                GroupBox(String(localized: "Menu Bar")) {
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
                    .padding(.vertical, 4)
                }

                GroupBox(String(localized: "Power")) {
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
                    .padding(.vertical, 4)
                }

                GroupBox(String(localized: "General")) {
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
                    .font(.system(size: 12))
                    .padding(.vertical, 4)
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
        .frame(width: 360)
        .focusEffectDisabled()
    }
}
