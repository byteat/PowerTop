# Mower

[简体中文](README.md) | **English**

A lightweight macOS menu bar app that shows how much power your MacBook is using in real time.

<p align="center">
  <img src="https://img.shields.io/badge/version-1.1.2-blue" />
  <img src="https://img.shields.io/badge/platform-macOS%2014%2B-blue" />
  <img src="https://img.shields.io/badge/architecture-Apple%20Silicon-green" />
  <img src="https://img.shields.io/badge/license-MIT-orange" />
</p>

## Core Features

- **Live power at a glance** — Optional menu bar wattage and battery percentage; readings refresh every second and update as soon as you plug or unplug.
- **Power flow and totals** — See whether power comes from the charger, the battery, or both at once, plus AC input, battery charge or discharge rate, and total system load.
- **Power breakdown** — Whole-machine load with hardware, software, difference, and outside-package items. When battery-side telemetry lags below measured hardware power, whole-machine load uses the hardware measurement as a lower bound and Outside the Package & Other shows — rather than 0.0; Difference Power remains Hardware − Software.
- **Per-process power** — Top power-consuming processes with their estimated wattage.
- **Charger and battery details** — Charger wattage and load rate, charge level, health, temperature, cycle count, charge limit, and estimated time to empty or full. Health prefers macOS's own Maximum Capacity figure, cached in the background; when the system value is unavailable it falls back to current maximum capacity divided by design capacity.
- **Battery level and health colours** — Below 50% battery level or below 80% health, the bar, icon and percentage turn orange; at or above the threshold they are green.
- **Cell and lifetime stats** — Cell topology and per-cell readings, capacity in mAh and energy in Wh side by side, and lifetime statistics.
- **Low Power Mode aware** — Follows system Low Power Mode and turns amber while it is on.
- **Liquid Glass** — Uses Apple's Liquid Glass look on macOS 26 and later, with a translucent material on older systems.

## High-Precision Energy (Experimental)

Off by default. You can enable it in Settings after one administrator authorization. It adds higher-precision power readings and per-process energy estimates covering all processes. These figures are estimates, not exact meter readings. Turning it off removes its background service and returns to standard readings.

## Installation

### Download (Recommended)

Download the latest `Mower.zip` from [Releases](https://github.com/byteat/Mower/releases):

1. Unzip the file.
2. Drag `Mower.app` into `/Applications`.
3. First launch: right-click the app → **Open** (the app is not signed).

### Build from Source

```bash
git clone https://github.com/byteat/Mower.git
cd Mower
bash build.sh
open build/Mower.app
```

## Requirements

- Apple Silicon MacBook with a built-in battery
- macOS 14 or later

## How to Use

1. Click the Mower item in the menu bar to open the popover.
2. Hover **Whole-Machine Load** to view the power breakdown, or **Details** for battery health and cell data.
3. Hover **Settings** to change menu bar options, launch at login, or High-Precision Energy; **Quit** is in the popover footer.

## Screenshots

| **Main UI** |
|-------------|
| <a href="screenshot/popover-main.png" target="_blank"><img src="screenshot/popover-main.png" width="260" alt="Main popover from a real Mac, with private details masked"></a> |

| **Power Breakdown Panel** | **Settings Panel** |
|----------------------------|--------------------|
| <a href="screenshot/panel-top-processes.png" target="_blank"><img src="screenshot/panel-top-processes.png" width="340" alt="Power breakdown hover panel"></a> | <a href="screenshot/panel-settings.png" target="_blank"><img src="screenshot/panel-settings.png" width="340" alt="Settings hover panel"></a> |

| **Details Panel — Power & Health** |
|------------------------------------|
| <a href="screenshot/panel-details-power.png" target="_blank"><img src="screenshot/panel-details-power.png" width="340" alt="Details hover panel: power and battery health"></a> |

Screenshots are taken from a real Mac running Mower; battery serial number, chip identifier and process names are masked. For release notes and newer versions, see [Releases](https://github.com/byteat/Mower/releases).

## License

MIT License. See [LICENSE](LICENSE) for details.
