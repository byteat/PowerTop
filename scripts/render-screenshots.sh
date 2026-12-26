#!/usr/bin/env bash
# Regenerate README screenshots from real SwiftUI views and synthetic data only.
# Usage: bash scripts/render-screenshots.sh [output-dir]  (default: screenshot/)
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUT_DIR="${1:-$PROJECT_DIR/screenshot}"
TMP_DIR="$(mktemp -d /tmp/powertop-shots.XXXXXX)"
trap 'rm -rf "$TMP_DIR"' EXIT

APP_DIR="$TMP_DIR/PowerTopShot.app"
BIN_DIR="$APP_DIR/Contents/MacOS"
RES_DIR="$APP_DIR/Contents/Resources"
mkdir -p "$BIN_DIR" "$RES_DIR" "$TMP_DIR/home"
# Isolated HOME so UserDefaults.standard writes stay in the temp folder.
export HOME="$TMP_DIR/home"
export CFFIXED_USER_HOME="$TMP_DIR/home"

SDK="/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk"
SWIFTC="/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swiftc"
if [ ! -d "$SDK" ]; then
  SDK="$(xcrun --show-sdk-path)"
  SWIFTC="swiftc"
fi

# Every app source except the App entry point and status bar controller.
SOURCES=(
  "$PROJECT_DIR/PowerTop/Utilities/AppInfo.swift"
  "$PROJECT_DIR/PowerTop/Utilities/IOKitHelpers.swift"
  "$PROJECT_DIR/PowerTop/Utilities/BatteryTimeEstimator.swift"
  "$PROJECT_DIR/PowerTop/Utilities/BatteryChargeLimit.swift"
  "$PROJECT_DIR/PowerTop/Utilities/TemperatureUnits.swift"
  "$PROJECT_DIR/PowerTop/Utilities/LowPowerMode.swift"
  "$PROJECT_DIR/PowerTop/Utilities/SystemBatteryHealth.swift"
  "$PROJECT_DIR/PowerTop/Utilities/ProcessPowerSampler.swift"
  "$PROJECT_DIR/PowerTop/Services/HardwarePowerSampler.swift"
  "$PROJECT_DIR/PowerTop/Services/RootPowermetrics.swift"
  "$PROJECT_DIR/PowerTop/Utilities/HoverPanelController.swift"
  "$PROJECT_DIR/PowerTop/Utilities/HelpTooltipController.swift"
  "$PROJECT_DIR/PowerTop/Models/PowerConnectionPhase.swift"
  "$PROJECT_DIR/PowerTop/Models/PowerData.swift"
  "$PROJECT_DIR/PowerTop/Services/PowerMonitor.swift"
  "$PROJECT_DIR/PowerTop/Views/CenterAlignedSymbol.swift"
  "$PROJECT_DIR/PowerTop/Views/PowerRowView.swift"
  "$PROJECT_DIR/PowerTop/Views/MetricBar.swift"
  "$PROJECT_DIR/PowerTop/Views/MenuBarLabelView.swift"
  "$PROJECT_DIR/PowerTop/Views/PopoverView.swift"
  "$PROJECT_DIR/PowerTop/Views/DetailWindowView.swift"
  "$PROJECT_DIR/PowerTop/Views/TopAppsView.swift"
  "$PROJECT_DIR/PowerTop/Views/SettingsView.swift"
  "$PROJECT_DIR/scripts/render-screenshots.swift"
)

echo "Compiling screenshot renderer..."
"$SWIFTC" \
  -target arm64-apple-macosx14.0 \
  -sdk "$SDK" \
  -framework SwiftUI -framework IOKit -framework CoreFoundation -framework AppKit \
  -framework Foundation -framework ServiceManagement \
  -parse-as-library -O \
  -o "$BIN_DIR/PowerTopShot" \
  "${SOURCES[@]}"

# Minimal Info.plist: its OWN bundle identifier so UserDefaults never touches
# the real Mower app's preferences.
cat > "$APP_DIR/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>PowerTopShot</string>
    <key>CFBundleIdentifier</key><string>com.byteat.PowerTopShotRenderer</string>
    <key>CFBundleName</key><string>Mower</string>
    <key>CFBundleDisplayName</key><string>Mower</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleDevelopmentRegion</key><string>en</string>
    <key>CFBundleShortVersionString</key><string>1.1.2</string>
    <key>CFBundleVersion</key><string>6</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
</dict>
</plist>
PLIST

for lproj in en.lproj zh-Hans.lproj; do
  if [ -d "$PROJECT_DIR/PowerTop/$lproj" ]; then
    mkdir -p "$RES_DIR/$lproj"
    cp "$PROJECT_DIR/PowerTop/$lproj/"*.strings "$RES_DIR/$lproj/"
  fi
done

mkdir -p "$OUT_DIR"
echo "Rendering screenshots into $OUT_DIR..."
"$BIN_DIR/PowerTopShot" "$OUT_DIR"
