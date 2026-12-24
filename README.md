# PowerTop

**English** | **[简体中文](README.zh-CN.md)**

A clean, lightweight menu bar app that shows you exactly how much power your MacBook is using.

<p align="center">
  <img src="https://img.shields.io/badge/version-1.4.8-blue" />
  <img src="https://img.shields.io/badge/platform-macOS%2014%2B-blue" />
  <img src="https://img.shields.io/badge/architecture-Apple%20Silicon-green" />
  <img src="https://img.shields.io/badge/license-MIT-orange" />
</p>

> **MacBook only** — Requires a Mac with a built-in battery (Apple Silicon MacBook).

## Finally Know How Much Power You're Using

macOS never tells you the actual watts your MacBook is consuming right now. PowerTop changes that.

It gives you clear, real-time power information directly in the menu bar and a simple popover — so you can see exactly what's happening with power on your machine.

## Key Features

- **Optional menu bar wattage** — Show live power like `23W` right in the menu bar when you want it.
- **Power flow diagram** — See at a glance whether power is coming from the charger, the battery, or both at the same time.
- **Instant power numbers** — System power, charger output, and battery charge or discharge rate.
- **Charger load** — Know your adapter's wattage and how much of it is being used.
- **Battery overview** — Quick view of battery level, health, temperature, and cycle count.
- **Estimated battery time** — Time to empty or full in the popover and detail view; respects macOS charge limits (80/85/90/95%) and third-party apps like AlDente.
- **Detailed information** — Auto-detected cell topology (e.g. 3S2P), series-group voltage, parallel cell currents, charging status, and lifetime stats.
- **System battery icon with percentage** — Menu bar icon follows the system's filled battery symbols by charge level and can show the charge percentage.
- **Low Power Mode aware** — Follows the system Low Power Mode and turns amber while it is on.
- **Capacity and energy side by side** — Design, full-charge and current capacity in mAh paired with design, full-charge and current energy in Wh on the same row.
- **Top 5 power users** — The five processes using the most CPU, with an estimated wattage (CPU share × system power, GPU excluded; macOS has no public per-process GPU API without root, so these are not official per-app watts).
- **Settings panel** — Menu bar, Low Power Mode and General preferences in one place; hover the Settings row to open it.
- **Hover side panels** — Hover a region in the popover to open its panel to the side, vertically aligned with the hovered row and clamped to the visible screen; the panel stays while the pointer is over it.
- **Liquid Glass** — Functional-layer controls use Apple's system Liquid Glass on macOS 26 and later, falling back to a translucent material on older systems.

Everything updates live and stays accurate even when you plug in or unplug your charger.

## Why People Use PowerTop

- Curious about real power consumption on their MacBook
- Want to know if their charger is powerful enough during heavy work
- Like seeing when the battery is helping supply power
- Want a simple, beautiful way to monitor battery health and charging behavior

It's a small, native app that does one thing well — no bloat, no subscriptions.

## Installation

### Download (Recommended)

Download the latest `PowerTop.zip` from the [Releases](https://github.com/byteat/PowerTop/releases) page:

1. Unzip the file
2. Drag `PowerTop.app` into your `/Applications` folder
3. First launch: right-click the app → **Open** (the app is not signed)

### Build from Source

```bash
git clone https://github.com/byteat/PowerTop.git
cd PowerTop
bash build.sh
open build/PowerTop.app
```

## Requirements

- Apple Silicon MacBook (M-series)
- macOS 14 (Sonoma) or later

## How to Use

1. Open PowerTop — the icon appears in your menu bar.
2. Click the icon to open the popover with the power flow diagram and current readings.
3. Turn on **Show Power in Menu Bar** at the bottom if you want the wattage always visible.
4. Hover **Details** for the full breakdown of power and battery information; hover **Settings** for preferences.

## Screenshots

All screenshots below are rendered from the real SwiftUI views with **fictional test data only** (placeholder battery values, fake serial/chip identifiers, and made-up process names such as `ExampleStudio` and `BrowserHelper`). No real battery serial number, device identifier, personal account, or running process list is shown.

### Main Popover

| **Main UI — Battery Discharging** | **Main UI — AC Charging** |
|----------------------------------|---------------------------|
| <a href="screenshot/popover-main-battery.png" target="_blank"><img src="screenshot/popover-main-battery.png" width="260" alt="Main popover on battery power (fictional data)"></a> | <a href="screenshot/popover-main-ac-charging.png" target="_blank"><img src="screenshot/popover-main-ac-charging.png" width="260" alt="Main popover on AC charging (fictional data)"></a> |

### Hover Side Panels

Hovering a section of the popover opens a compact Liquid Glass side panel: **System Power / Metrics** → Top 5 Power Users, **Details / Battery** → full power, health, cell and lifetime breakdown, and **Settings** → preferences.

| **Details Panel — Power & Health** | **Details Panel — Cells & Lifetime** |
|------------------------------------|--------------------------------------|
| <a href="screenshot/panel-details-power.png" target="_blank"><img src="screenshot/panel-details-power.png" width="340" alt="Details hover panel: current power and battery health (fictional data)"></a> | <a href="screenshot/panel-details-cells.png" target="_blank"><img src="screenshot/panel-details-cells.png" width="340" alt="Details hover panel: cell data, lifetime stats and device info (fictional data)"></a> |

| **Top 5 Power Users Panel** | **Settings Panel** |
|----------------------------|--------------------|
| <a href="screenshot/panel-top-processes.png" target="_blank"><img src="screenshot/panel-top-processes.png" width="340" alt="Top 5 power users hover panel (fictional process names)"></a> | <a href="screenshot/panel-settings.png" target="_blank"><img src="screenshot/panel-settings.png" width="340" alt="Settings hover panel"></a> |

To regenerate these images locally with fake data only, run `scripts/render-screenshots.sh` (compiles a temporary renderer in `/tmp`, never reads live battery or process data, and cleans up after itself).

## What's New

### v1.4.8

- **Centred icon column** — Every row icon's painted midpoint shares one centre line; label text stays left-aligned.

See [RELEASE_NOTES.md](RELEASE_NOTES.md) for the full version archive.

### v1.4.7

- **Strict icon left alignment** — All row icons trim their SF Symbol left bearing so the drawn glyph starts at one exact left edge across the popover, detail, settings and top-apps panels.

See [RELEASE_NOTES.md](RELEASE_NOTES.md) for the full version archive.

### v1.4.6

- **Aligned titles and icons** — Primary and metric rows share one icon and text column; section titles, subheadings and data labels align across the popover, detail, settings and top-apps panels.

See [RELEASE_NOTES.md](RELEASE_NOTES.md) for the full version archive.

### v1.4.5

- **Apple-style UI** — System battery symbols, Low Power Mode amber state, and Liquid Glass on macOS 26+ (translucent material fallback on older systems).
- **Settings panel** — Menu bar, Low Power Mode and General preferences moved into a hover panel; the Details and Settings rows are display-only.
- **Top 5 power users** — Estimated wattage from CPU share × system power, with the estimate and GPU limitation stated in the panel.
- **Capacity + energy on one row** — Design / full-charge / current capacity in mAh paired with the matching Wh energy values; unified row alignment, divider centred between the two columns, and coloured section icons.
- **Hover panels** — Content-sized panels that follow the hovered row vertically, avoid screen edges, and drop nested backgrounds in the compact detail view.
- **Fixed**: status bar refresh on AC plug-in, hover panel mapping and truncation, 1200pt overflow, low-power tint on action buttons, rounded corners and Chinese localization of the power panel.

See [RELEASE_NOTES.md](RELEASE_NOTES.md) for the full version archive.

### v1.4.4

- **Charger spec row** — Adapter wattage and description stay on one line in the popover, aligned with the other metrics

### v1.4.3

- **Menu bar fit** — Size the status item to the wattage label, keep the open popover anchored when the item moves, and show percent plus watts in the tooltip. Thanks to @yanrui20 for these ideas in [PR #15](https://github.com/kDolphin/PowerTop/pull/15) (this release takes only that status-item slice)

### v1.4.2

- **Popover dismiss** — Clicking outside the panel closes it on macOS 15/26 as well (status-item popovers in menu-bar apps often miss system `.transient` dismiss; issue #13)

### v1.4.1

- **Menu bar label** — Use the native status item title so wattage no longer jumps after the first refresh or stay emphasized when switching displays

### v1.4.0

- **System popover** — Menu bar panel uses a standard `NSPopover` (corners, material, and size follow the system). Fixes background/corner glitches when content height changes.

### v1.3.9

- **Supplement time-to-empty** — When estimating battery time during AC + battery supplement, use pack outflow only, not full system load (thanks @Collinw24, issue #12)

### v1.3.8

- **Manufacture date** — Read explicit `ManufactureDate` from the pack (`YYYY-MM-DD`); stop treating `ManufacturerData` as a week code (thanks @Collinw24, PR #10 / issue #7)

### v1.3.7

- **AC power-gap classification** — When system load exceeds AC input, only treat the battery as discharging if amperage or BatteryPower shows discharge; do not invent supplement power from the load gap alone (reduces false “battery supplement” during telemetry lag; issue #8)

### v1.3.6

- **Manufacture date parsing** — Prefer length-prefixed fields in `ManufacturerData` and reject far-future week codes (avoids bogus dates such as 2035-W14 on some machines; issue #7)

### v1.3.5

- **Popover type consistency** — Battery level and health rows use the same 12pt system font as other metric rows (no shrink-to-fit, no rounded digits)

### v1.3.4

- **Aligned metric bars** — Popover battery level/health rows use a fixed label column and icons so progress bars line up in both Chinese and English
- **Detail window layout** — Shared fixed label/bar columns for overview metrics and key–value rows; window width set to 480pt
- **Cell Data icon** — Uses a broadly available SF Symbol so the section icon is not missing on some macOS versions (thanks @YangFong)

### v1.3.3

- **Charge-limit-aware estimates** — Time-to-full now targets your effective charge limit (macOS Settings, AlDente, or Optimized Charging hold) instead of always assuming 100%
- **Smarter limit detection** — Ignores stale AlDente configs when `useTahoeNativeLimit` is enabled; only uses Optimized Charging `DailyMaxSoc` when the pause flag is active

### v1.3.2

- **Battery health fix** — Reads design capacity, full charge, and health % from `BatteryData` on Apple Silicon; reorganized detail view with aligned overview bars and clearer capacity labels
- **Compact detail window** — Fixed width for a tighter layout

### v1.3.1

- **Adaptive cell topology** — Detects each MacBook's actual S×P layout from IOKit (e.g. 2S2P on Air, 3S2P on Pro); no hardcoded topology

### v1.3.0

- **Estimated battery time** — Computes time to empty or full from remaining energy and smoothed power when macOS stops reporting `AvgTimeToEmpty` / `AvgTimeToFull`; shown in popover and detail view
- **Cell data fix (Apple Silicon)** — Reads per-series-group voltage/Qmax and per-parallel-cell current from IOKit bank/cell nodes; topology is detected per machine
- **Clearer cell balance** — Separate series voltage balance and parallel current balance
- **Detail window polish** — Fixed duplicate rows, moved manufacture date to device info, improved labels

### v1.2.0

- Redesigned detail window, flat layout, instant menu bar updates after wake, 0 W idle fix, cell balance summary

[Older releases →](https://github.com/byteat/PowerTop/releases)

## License

MIT License. See [LICENSE](LICENSE) for details.
