# PowerTop

**English** | **[简体中文](README.zh-CN.md)**

A lightweight macOS menu bar app that shows how much power your MacBook is using in real time.

<p align="center">
  <img src="https://img.shields.io/badge/version-1.0.0-blue" />
  <img src="https://img.shields.io/badge/platform-macOS%2014%2B-blue" />
  <img src="https://img.shields.io/badge/architecture-Apple%20Silicon-green" />
  <img src="https://img.shields.io/badge/license-MIT-orange" />
</p>

## Core Features

- **Live power at a glance** — Optional menu bar wattage and battery percentage; readings refresh every second and update as soon as you plug or unplug.
- **Power flow and totals** — See whether power comes from the charger, the battery, or both at once, plus AC input, battery charge or discharge rate, and total system load.
- **Power breakdown** — Whole-machine load with hardware, software, difference, and outside-package items.
- **Per-process power** — Top power-consuming processes with their estimated wattage.
- **Charger and battery details** — Charger wattage and load rate, charge level, health, temperature, cycle count, charge limit, and estimated time to empty or full.
- **Cell and lifetime stats** — Cell topology and per-cell readings, capacity in mAh and energy in Wh side by side, and lifetime statistics.
- **Low Power Mode aware** — Follows system Low Power Mode and turns amber while it is on.
- **Liquid Glass** — Uses Apple's Liquid Glass look on macOS 26 and later, with a translucent material on older systems.

## High-Precision Energy (Experimental)

Off by default. You can enable it in Settings after one administrator authorization. It adds higher-precision power readings and per-process energy estimates covering all processes. These figures are estimates, not exact meter readings. Turning it off removes its background service and returns to standard readings.

## Installation

### Download (Recommended)

Download `PowerTop.zip` from [v1.0.0](https://github.com/byteat/PowerTop/releases/tag/v1.0.0) ([direct download](https://github.com/byteat/PowerTop/releases/download/v1.0.0/PowerTop.zip)):

1. Unzip the file.
2. Drag `PowerTop.app` into `/Applications`.
3. First launch: right-click the app → **Open** (the app is not signed).

### Build from Source

```bash
git clone https://github.com/byteat/PowerTop.git
cd PowerTop
bash build.sh
open build/PowerTop.app
```

## Requirements

- Apple Silicon MacBook with a built-in battery
- macOS 14 or later

## How to Use

1. Click the PowerTop item in the menu bar to open the popover.
2. Hover **Whole-Machine Load** to view the power breakdown, or **Details** for battery health and cell data.
3. Hover **Settings** to change menu bar options, launch at login, or High-Precision Energy; **Quit** is in the popover footer.

## Screenshots

| **Main UI — Battery Discharging** | **Main UI — Power Adapter Connected** |
|----------------------------------|---------------------------------------|
| <a href="screenshot/popover-main-battery.png" target="_blank"><img src="screenshot/popover-main-battery.png" width="260" alt="Main popover on battery power"></a> | <a href="screenshot/popover-main-ac-charging.png" target="_blank"><img src="screenshot/popover-main-ac-charging.png" width="260" alt="Main popover with power adapter connected"></a> |

| **Power Breakdown Panel** | **Settings Panel** |
|----------------------------|--------------------|
| <a href="screenshot/panel-top-processes.png" target="_blank"><img src="screenshot/panel-top-processes.png" width="340" alt="Power breakdown hover panel"></a> | <a href="screenshot/panel-settings.png" target="_blank"><img src="screenshot/panel-settings.png" width="340" alt="Settings hover panel"></a> |

| **Details Panel — Power & Health** | **Details Panel — Cells & Lifetime** |
|------------------------------------|--------------------------------------|
| <a href="screenshot/panel-details-power.png" target="_blank"><img src="screenshot/panel-details-power.png" width="340" alt="Details hover panel: power and battery health"></a> | <a href="screenshot/panel-details-cells.png" target="_blank"><img src="screenshot/panel-details-cells.png" width="340" alt="Details hover panel: cell data and lifetime stats"></a> |

Screenshots use sample data only. For release notes and newer versions, see [Releases](https://github.com/byteat/PowerTop/releases).

## License

MIT License. See [LICENSE](LICENSE) for details.
