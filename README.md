# PowerTop

**English** | **[简体中文](README.zh-CN.md)**

A clean, lightweight menu bar app that shows you exactly how much power your MacBook is using.

<p align="center">
  <img src="https://img.shields.io/badge/version-1.5.11-blue" />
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
- **Instant power numbers** — Whole-machine load, charger output, and battery charge or discharge rate.
- **Charger load** — Know your adapter's wattage and how much of it is being used.
- **Battery overview** — Quick view of battery level, health, temperature, and cycle count.
- **Estimated battery time** — Time to empty or full in the popover and detail view; respects macOS charge limits (80/85/90/95%) and third-party apps like AlDente.
- **Detailed information** — Auto-detected cell topology (e.g. 3S2P), series-group voltage, parallel cell currents, charging status, and lifetime stats.
- **System battery icon with percentage** — Menu bar icon follows the system's filled battery symbols by charge level and can show the charge percentage.
- **Low Power Mode aware** — Follows the system Low Power Mode and turns amber while it is on.
- **Capacity and energy side by side** — Design, full-charge and current capacity in mAh paired with design, full-charge and current energy in Wh on the same row.
- **Hardware power (measured; mixed-source total in root mode)** — Reads Apple Silicon energy counters through IOReport without root: the SoC package total plus CPU, GPU, ANE, DRAM and DCS rails. In the hover panel it is a subordinate item under the battery-side Whole-Machine Load; DRAM and DCS always carry a rootless-telemetry label, and AppleCLPC adds a derived "Other package items (Package − rails)" row when the package counter exceeds the five listed rails. **In root mode** Hardware Power is a mixed-source total: root-measured CPU + GPU + ANE (powermetrics) + rootless-telemetry DRAM + DCS (IOReport AppleCLPC / Energy Model) + the rootless-derived Other package items (CLPC Package − its five listed rails, positive remainder only; missing items are simply left out of the sum, and nothing is shown only when everything is missing). Short note "root measured + rootless telemetry · includes DRAM/DCS"; every rail names its source: CPU / GPU / ANE are marked "root measured", DRAM / DCS "rootless telemetry · included in total", and the other package items "(derived · in total)". The two sources are sampled in slightly different windows, so the total is a mixed-source summary. Cluster frequency / active residency is a 10 pt tertiary footnote ("Clusters E 1848 MHz·82% · P0 2718 MHz·65% · P1 1642 MHz·17%") that only wraps between whole clusters and never mixes into the watt column. With root off the total stays the CLPC Package (which already includes DRAM/DCS) or the Energy Model rail sum.
- **Software power (measured when root is off, all-process estimate when root is on)** — With root mode off, per-process CPU energy from the kernel's per-process energy counters for the current user's processes; the measured Top 5 sits directly under the Software Power row. System and other users' processes need root and are excluded, GPU energy is not attributed per process, and when the counters are unavailable it falls back to the CPU-share estimate and labels it so. With root mode on, Software Power becomes the apportioned estimate total over all root-visible processes (`powermetrics tasks` Energy Impact share × hardware CPU + GPU + ANE total — it apportions only the compute part CPU + GPU + ANE and does not apportion DRAM/DCS), with the root Top 5 (score + ≈W) directly underneath — no separate section. The kernel-measured current-user CPU energy is still read every second and appears only as a reference in the title explanation, which also states that only CPU + GPU + ANE is apportioned and DRAM/DCS are not.
- **Whole-Machine Load with a colour-coded breakdown** — The popover keeps a single highlighted row, **Whole-Machine Load** (battery-side telemetry; neutral colours matching the detail view: secondary label, bold rounded primary value, neutral icon and quaternary capsule, disclosure chevron, no note). Its hover panel is a restrained list with no filled colour blocks: Whole-Machine Load sits on top (blue icon, 13 pt semibold label, 15 pt bold rounded value) with one short 10 pt note; the indented 16 pt children below it are, in order: **Hardware Power** (green; compact 11 pt secondary CPU / GPU / ANE / DRAM / DCS watt rails — DRAM and DCS always carry a rootless-telemetry label, plus a derived "Other package items" row when the CLPC package counter exceeds the five rails; in root mode a mixed-source total with per-row source labels and the cluster footnote described above), **Outside the Package & Other** (teal, always visible; value = Whole-Machine Load − Hardware Power, where the root-on hardware total includes DRAM/DCS: root 25.3 − 9.1 = 16.2 W, root off 10.7 − 9.1 = 1.6 W; short note "Whole − hardware · display, backlight, storage, peripherals, board losses etc. combined, not itemised"), **Software Power** (indigo; root off: measured kernel per-process CPU energy of the current user's processes, GPU excluded, estimated fallback labelled; root on: the apportioned Energy Impact estimate total over all root-visible processes, covering CPU + GPU + ANE only, with the short note "root estimate · apportioned by Energy Impact share") and **Difference Power** (purple; root off: Hardware Power − Software Power − listed GPU/ANE/DRAM/DCS rails; root on: Hardware Power − Software Power − listed DRAM − DCS, no further GPU/ANE deduction, leaving the unlisted package remainder (other package items); short note "Hardware − Software (root estimate) − DRAM/DCS") — each with a 12 pt icon / label, a 13 pt semibold rounded value and one short note, values right-aligned to the same edge. Both balances read at a glance: **Whole-Machine Load = Hardware Power + Outside the Package & Other** (root 25.3 = 9.1 + 16.2; root off 10.7 = 9.1 + 1.6); **with root on, Hardware Power = Software Power (root estimate, CPU+GPU+ANE) + DRAM + DCS + Difference Power (other package items)** (9.1 = 4.5 + 1.6 + 1.7 + 1.3); with root off, Hardware Power = Software Power + Difference Power + the listed non-CPU rails (GPU/ANE/DRAM/DCS, see rails). The per-process list sits directly under the Software Power row in the same compact 11 pt secondary style as the hardware rails (2 pt rows, single-line truncated names, right-aligned value columns; with root on: secondary score column and an indigo 11 pt medium rounded ≈W column). In the hover panel colours are carried only by icon, label and value (adaptive in light, dark and Increase Contrast). Full definitions — what the difference includes, the outside-package remainder, the software fallback and root-mode caveats — are not shown inline: each of the five titles (Whole-Machine Load, Hardware Power, Outside the Package & Other, Software Power, Difference Power) carries a small secondary exclamation-mark badge (SF Symbol `exclamationmark.circle`, 12 pt, 18 × 18 pt hover target). Resting the pointer on a badge opens a custom borderless, non-activating floating tooltip drawn by the app (default width 312 pt, 11 pt text, wraps without truncation, never takes focus, does not close the hover panel). **The tooltip never crosses the panel or covers it**: it is placed only outside the hover panel — left side first, then right, then above or below the panel, vertically aligned near the hovered badge — and avoids both the hover panel and the popover that opened it: zero intersection area with either, fully inside the visible screen (clear of menu bar and Dock). When space is tight it first narrows itself from 312 pt in steps (312 / 280 / 252 / 228 / 220 pt) and re-measures the full text at the final width; only then does it change direction, use another free rectangle or another screen; in the extreme it uses the largest free rectangle with the full text scrollable (never truncated). If no non-overlapping position exists it shows nothing rather than covering a panel; moving away hides it, and it re-places itself when the hover panel moves. Difference Power is hidden (never a fake 0 W) when software is estimated or either side is unavailable; Outside the Package & Other is hidden when either side is missing or not finite, and negative gaps clamp to 0 — never a fake value.
- **High-Precision Energy (experimental, root, off by default)** — An optional Settings toggle installs a minimal root LaunchDaemon that runs `powermetrics` every second and writes only to `/Library/Application Support/PowerTop`. It adds root-measured CPU / GPU / ANE / combined power, E/P cluster frequency and active residency, and the all-process estimate merged directly into the hover panel's Software Power area (composite Energy Impact score including GPU time and wakeups — not watts; the watt figures are an estimate by score share). Turning it off removes the daemon and its files and falls back to the rootless readings. See the section below for limits and the exact files.
- **Liquid Glass** — Functional-layer controls use Apple's system Liquid Glass on macOS 26 and later, falling back to a translucent material on older systems.
- **1-second refresh, instant plug/unplug** — Power readings refresh every second; plugging or unplugging the charger refreshes the display immediately and restarts the 1-second cadence.
- **Settings panel** — Menu bar, Low Power Mode, General preferences and the experimental High-Precision Energy toggle in one place; hover the Settings row to open it. Quit lives in the popover footer (hand cursor on hover), not in Settings.
- **Hover side panels** — Hover a region in the popover to open its panel to the side, vertically aligned with the hovered row and clamped to the visible screen; the panel stays while the pointer is over it.

### Where the numbers come from

| Figure | Source | Measured or estimate | How it relates |
|--------|--------|----------------------|----------------|
| Whole-Machine Load (battery side) | `AppleSmartBattery` → `PowerTelemetryData` | macOS battery-side telemetry of the whole machine | Top-level total; Whole-Machine Load = Hardware Power + Outside the Package & Other (outside items not measured individually) |
| Hardware Power / SoC package + CPU, GPU, ANE, DRAM, DCS | IOReport energy counters: AppleCLPC on macOS 27+, Energy Model otherwise. Root mode: root-measured CPU + GPU + ANE (powermetrics) plus rootless-telemetry DRAM / DCS plus the rootless-derived other package items | Vendor telemetry estimate (counter delta ÷ elapsed time), not a physical power meter; mixed-source summary in root mode | Root off: the CLPC Package includes DRAM/DCS; AppleCLPC adds a derived "Other package items (Package − rails)" row when the package counter exceeds the five rails by more than 0.05 W. Root on: total = root CPU + GPU + ANE + rootless DRAM + DCS + rootless-derived other package items (CLPC Package − its five listed rails, positive remainder only), example 2.2 + 2.3 + 0.0 + 1.6 + 1.7 + 1.3 ≈ 9.1 W; the two sources are sampled in slightly different windows; missing items are left out of the sum; powermetrics itself reports no DRAM/DCS watts |
| Outside the Package & Other (always visible) | Whole-Machine Load − Hardware Power (`max(0, whole − hardware total)`; with root on the hardware total is the mixed-source total including DRAM/DCS) | Derived (outside-package items not measured item by item) | Combined total of display, keyboard backlight, storage, peripherals, Wi-Fi, board and power-conversion losses etc. — cannot be split; root 25.3 − 9.1 = 16.2 W, root off 10.7 − 9.1 = 1.6 W. Hidden when either side is missing or not finite; negative gaps clamp to 0 — never a fake value. Whole-Machine Load = Hardware Power + Outside the Package & Other |
| Software Power (root off) | `proc_pid_rusage` per-process CPU energy counters (`ri_energy_nj`) | Measured CPU energy for the current user's processes only, no GPU; estimated fallback labelled | Current-user CPU energy subset; the list underneath is the top 5 of the same measurement (CPU watts). With root on this is no longer the displayed Software Power value — it is kept only as a reference in the title explanation |
| Software Power (root on, experimental) | `powermetrics tasks` Energy Impact score share × hardware CPU+GPU+ANE total | Estimate (composite score, not watts) | Covers all root-visible processes including system daemons, other users and GPU activity; apportions only the compute part CPU + GPU + ANE, not DRAM/DCS; the value is the total apportioned across all positive-score tasks (theoretical value = hardware CPU+GPU+ANE combined power); the top 5 processes (score + ≈W) are listed directly underneath, no separate section; shows "—" and a waiting hint (never a fake value) when the sample lacks hardware/combined power or positive scores |
| Difference Power (root off) | Hardware Power − Software Power − listed non-CPU rails in the hardware total (GPU, ANE, DRAM, DCS where present) | Derived | Only the CPU portion not attributed to the current user's processes (kernel/system daemons, other users, sampling-window differences) plus, for CLPC, the package remainder above the listed rails. DRAM, DCS, GPU and ANE are not counted again; hidden (never a fake 0 W) when software is estimated or hardware is missing |
| Difference Power (root on) | Hardware Power (mixed-source total) − Software Power (root all-process estimate) − listed DRAM − DCS | Derived | No further GPU/ANE deduction (the estimate already covers CPU + GPU + ANE); CPU/GPU/ANE are attributed to processes by the estimate and DRAM/DCS are listed and deducted, so the difference is the unlisted package remainder — the rootless-derived Other package items plus sampling-window differences, example 9.1 − 4.5 − 1.6 − 1.7 = 1.3 W; DRAM/DCS are not part of the difference. Hidden when the estimate or hardware is missing, never a fake 0 W |

Two balances and two gaps are deliberately kept apart:

- **Difference Power** — with root off: Hardware Power − Software Power − listed non-CPU rails (for example 9.1 − 1.3 − 2.1 − 0.0 − 1.3 − 1.5 = 2.9 W). It contains only the CPU portion not attributed to the current user's processes (kernel/system daemons, other users' processes, sampling-window differences) plus, for CLPC, the package remainder above the listed rails; DRAM, DCS, GPU and ANE are listed separately and not counted again. With root on: Hardware Power (mixed-source total) − Software Power (root estimate) − listed DRAM − DCS (for example 9.1 − 4.5 − 1.6 − 1.7 = 1.3 W). CPU/GPU/ANE are attributed to processes by the estimate and DRAM/DCS are listed and deducted, so what remains is the unlisted package remainder — the rootless-derived Other package items plus sampling-window differences — usually a small positive figure. DRAM/DCS are not part of the difference and GPU/ANE are not deducted again. Hidden (never a fake 0 W) when software is an estimate (the root-off fallback) or either side is unavailable.
- **Outside the package and other (Whole-Machine Load − Hardware Power)** (root on 25.3 − 9.1 = 16.2 W; root off 10.7 − 9.1 = 1.6 W): combined total of display, keyboard backlight, storage, peripherals, board and power-conversion losses etc. — not measured item by item and cannot be split. It is not missing power. The two balances: Whole-Machine Load = Hardware Power + Outside the Package & Other (25.3 = 9.1 + 16.2); with root on, Hardware Power = Software Power (CPU+GPU+ANE estimate) + DRAM + DCS + Difference Power (other package items) (9.1 = 4.5 + 1.6 + 1.7 + 1.3).

On macOS 27 the public IOReport Energy Model counters freeze without a private entitlement, so PowerTop reads the ungated AppleCLPC counters instead. Per-process energy is only readable for the current user's processes without root; system and other users' processes are excluded rather than estimated. Software watts cover CPU energy only.

### High-Precision Energy (experimental, root) — off by default

The optional **High-Precision Energy (root, experimental)** toggle lives in the Settings hover panel. It exists so you can try finer-grained data and decide for yourself whether to keep it.

- **Enable** — turn on the toggle; macOS asks for administrator authorization once. PowerTop installs a minimal root LaunchDaemon (`com.powertop.powermetrics-helper`) plus a small shell loop in `/Library/Application Support/PowerTop/` and loads it. The password is entered in macOS's own dialog and is never seen or stored by PowerTop.
- **What runs** — once per second the helper runs `/usr/bin/powermetrics -n 1 -i 1000 --samplers cpu_power,gpu_power,ane_power,tasks --show-process-energy -f plist` and atomically replaces `/Library/Application Support/PowerTop/powermetrics.plist`; it writes nothing else.
- **What it adds** — root-measured CPU / GPU / ANE / combined power is merged with rootless telemetry in the hover panel: with root on, Hardware Power is a mixed-source total = root CPU + GPU + ANE (powermetrics) + rootless DRAM + DCS (IOReport AppleCLPC / Energy Model) + rootless-derived Other package items (CLPC Package − its five listed rails, positive remainder only), short note "root measured + rootless telemetry · includes DRAM/DCS", each rail labelled with its source: CPU / GPU / ANE "root measured", DRAM / DCS "rootless telemetry · included in total", other package items "(derived · in total)"; the two sources are sampled in slightly different windows, missing items are left out of the sum and nothing is invented. E/P cluster frequency and active residency are a 10 pt tertiary footnote ("Clusters E 1848 MHz·82% · P0 2718 MHz·65% · P1 1642 MHz·17%") that wraps only between whole clusters. The all-process estimate is merged directly into Software Power: with root on, the Software Power value becomes the total apportioned across all root-visible processes by Energy Impact score share (theoretical value = hardware CPU+GPU+ANE combined power, apportions only the compute part CPU+GPU+ANE and not DRAM/DCS; fictional preview 4.5 W), with the short note "root estimate · apportioned by Energy Impact share". The top 5 root processes (name, score, ≈W) sit directly under the Software Power row and note in the same compact list: 11 pt secondary single-line truncated names, secondary score column, indigo 11 pt medium rounded ≈W column, 18 pt left edge, right-aligned values. The separate "All-Process Energy" section, its title and its badge are gone. The kernel-measured current-user CPU energy is still read every second and appears only as a reference in the Software Power explanation (about X W, no GPU); it is no longer the displayed Software Power value with root on. The list stays fixed under Software Power: "Waiting for the first sample…" before the first sample, then a sticky cache of the last valid sample (which must contain tasks AND a usable hardware total, otherwise the cache is not overwritten); slow, empty-task, missing-hardware, failed or missing ticks never hide it. A sample older than 5 s adds the small stale hint "Data may be stale · waiting for an update" while the cached values stay. When no usable total exists Software Power shows "—" and the hint "No usable sample yet · waiting for an update" — never a fake 0 W. The Software Power badge explains the root estimate, that only CPU + GPU + ANE is apportioned, and the measured reference; the Difference Power badge explains the root formula (Hardware − Software − DRAM − DCS = other package items). Outside the Package & Other sits between Hardware Power and Software Power (root: 25.3 − 9.1 = 16.2 W); the Difference Power short note reads "Hardware − Software (root estimate) − DRAM/DCS".
- **Limits on this Mac (macOS 27.3)** — powermetrics exposes no `memory_power` sampler, so DRAM and DCS always come from rootless telemetry and are labelled "DRAM (rootless telemetry)" / "DCS (rootless telemetry)" in Hardware Power in both modes; with root mode on those two rows read "rootless telemetry · included in total" and are counted in the mixed-source Hardware Power total together with the rootless-derived Other package items, so Hardware Power no longer understates DRAM/DCS; the two sources are sampled in slightly different windows. AppleCLPC's Package counter can exceed the sum of the five listed rails; PowerTop derives that remainder as "Other package items (Package − rails, derived)": with root off it is a normal derived rail row; with root on the same remainder is taken from the rootless CLPC reading and included in the total (no derivation when any rail is missing — only available items are summed; the Energy Model has no package counter, so no such row exists in root mode). It does not publish per-cluster E/P watts (only frequency/residency); with root on the Software Power estimate covers every process root can see (including system daemons, other users' processes and GPU activity), apportioning only CPU + GPU + ANE, not DRAM/DCS; with root off Software Power and its Top 5 keep the current-user CPU energy from the kernel counters. powermetrics itself notes its power values are estimates.
- **Disable / fallback** — turning the toggle off asks for administrator authorization once more, stops and removes the daemon, its plist and `/Library/Application Support/PowerTop`, then returns to rootless IOReport / `proc_pid_rusage` readings. Cancelling or failing authorization leaves the previous state and rootless readings untouched, with a message in the settings panel.
- **Quit behaviour** — launchd watches a user-owned flag in `~/Library/Application Support/PowerTop/root-mode.active`; quitting PowerTop removes the flag so the helper stops immediately. The daemon stays installed for the next launch until the toggle is turned off.
- **Privacy** — all samples stay in the two local folders above; nothing is uploaded and no password is stored.

Everything updates live every second, and plugging in or unplugging your charger refreshes the power display immediately.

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
4. Hover **Whole-Machine Load** for the parent row and its indented breakdown (Hardware Power with rails, Outside the Package & Other, Software Power with its per-process list directly underneath, Difference Power); with root on, Hardware Power is a mixed-source total including DRAM/DCS, Software Power is the all-process estimate total and the root process list sits right under it — there is no separate section. Full definitions are not printed in the panel: rest the pointer on the exclamation-mark badge beside any title to open the custom floating explanation drawn by the app (not the system tooltip) outside the hover panel, clear of both the panel and the popover, so it never covers panel content; it disappears when the pointer leaves. Hover **Details** for the full breakdown of battery and power information; hover **Settings** for preferences (Quit stays in the popover footer).
5. Optional experimental: hover **Settings** and turn on **High-Precision Energy (root, experimental)** to try root `powermetrics` data; turn it off again to remove the helper and fall back to rootless readings.

## Screenshots

All screenshots below are rendered from the real SwiftUI views with **fictional test data only** (placeholder battery values, fake serial/chip identifiers, and made-up process names such as `ExampleStudio` and `BrowserHelper`). No real battery serial number, device identifier, personal account, or running process list is shown.

### Main Popover

| **Main UI — Battery Discharging** | **Main UI — AC Charging** |
|----------------------------------|---------------------------|
| <a href="screenshot/popover-main-battery.png" target="_blank"><img src="screenshot/popover-main-battery.png" width="260" alt="Main popover on battery power (fictional data)"></a> | <a href="screenshot/popover-main-ac-charging.png" target="_blank"><img src="screenshot/popover-main-ac-charging.png" width="260" alt="Main popover on AC charging (fictional data)"></a> |

### Hover Side Panels

Hovering a section of the popover opens a compact Liquid Glass side panel: **Whole-Machine Load** → the parent row with its indented children Hardware Power (with rails; with root on a mixed-source total: CPU / GPU / ANE marked root measured, DRAM / DCS marked rootless telemetry · included in total, other package items derived · in total, followed by the cluster footnote), Outside the Package & Other (Whole − hardware; root on 25.3 − 9.1 = 16.2 W, root off 10.7 − 9.1 = 1.6 W), Software Power (with its per-process list directly underneath; with root on the value is the all-process estimate total 4.5 W and the list is the root Top 5, apportioning CPU + GPU + ANE only) and Difference Power (with root on: Hardware − Software − DRAM − DCS, leaving other package items 1.3 W, short note "Hardware − Software (root estimate) − DRAM/DCS"). No explanatory paragraphs are printed in the panel: the exclamation-mark badge beside each of the five titles opens a custom floating tooltip (default width 312 pt, narrowing to 280 / 252 / 228 / 220 pt when space is tight, 11 pt text, full wrap, never takes focus) that is placed only outside the hover panel and never intersects the panel or the popover that opened it. **Details / Battery** → current power (Whole-Machine Load, charging status and averages), health, cell and lifetime breakdown; and **Settings** → preferences including the experimental High-Precision Energy toggle (no Quit button there; Quit stays in the popover footer with a pointing-hand cursor).

| **Details Panel — Power & Health** | **Details Panel — Cells & Lifetime** |
|------------------------------------|--------------------------------------|
| <a href="screenshot/panel-details-power.png" target="_blank"><img src="screenshot/panel-details-power.png" width="340" alt="Details hover panel: current power and battery health (fictional data)"></a> | <a href="screenshot/panel-details-cells.png" target="_blank"><img src="screenshot/panel-details-cells.png" width="340" alt="Details hover panel: cell data, lifetime stats and device info (fictional data)"></a> |

| **Power Breakdown Panel** | **Settings Panel** |
|----------------------------|--------------------|
| <a href="screenshot/panel-top-processes.png" target="_blank"><img src="screenshot/panel-top-processes.png" width="340" alt="Whole-Machine Load hover panel: indented Hardware Power with rails, Software Power with its process list directly underneath, Difference Power, exclamation-mark help badges beside the titles (fictional data)"></a> | <a href="screenshot/panel-settings.png" target="_blank"><img src="screenshot/panel-settings.png" width="340" alt="Settings hover panel"></a> |

To regenerate these images locally with fake data only, run `scripts/render-screenshots.sh` (compiles a temporary renderer in `/tmp`, never reads live battery or process data, and cleans up after itself).

## What's New

### v1.5.11

- **Root-mode Hardware Power now includes DRAM/DCS (mixed-source total)** — New `PowerAttribution.rootMergedHardware(root:rootless:)`: with root mode on and a cached root hardware sample, `PowerMonitor.effectiveHardwarePower` returns a merged reading — root-measured CPU + GPU + ANE (powermetrics) + rootless-telemetry DRAM + DCS (IOReport AppleCLPC / Energy Model) + the rootless-derived Other package items (CLPC Package − its five listed rails, positive remainder only). Fictional preview at the user-screenshot order of magnitude: 2.2 + 2.3 + 0.0 + 1.6 + 1.7 + 1.3 = **9.1 W** (previously 4.5 W). Missing items are simply left out of the sum; only when everything is missing is the total nil — nothing is invented; a combined-only root sample keeps combined power as the compute part; the two sources are sampled in slightly different windows, so the total is a mixed-source summary. Root-off mode is unchanged (the CLPC Package already includes DRAM/DCS).
- **Every hardware rail names its source in root mode** — CPU / GPU / ANE read "CPU (root measured)" etc.; DRAM / DCS read "DRAM (rootless telemetry · included in total)" / "DCS (rootless telemetry · included in total)"; the other package items row reads "Other package items (derived · in total)" (the longer full name was truncated in English, so it is shortened); the Hardware Power short note becomes "root measured + rootless telemetry · includes DRAM/DCS". When both rootless DRAM and DCS are missing, a small note says "Rootless telemetry unavailable · total includes root rails only". The cluster footnote stays. Root-off rows and "Other package items (Package − rails, derived)" are unchanged.
- **New root-mode Difference formula** — Difference = Hardware total (incl. DRAM/DCS/other package items) − Software Power (root estimate) − listed DRAM − DCS = the remaining Other package items remainder: 9.1 − 4.5 − 1.6 − 1.7 = **1.3 W** (no longer 0.0 W); DRAM/DCS are not part of the difference and GPU/ANE are not deducted again. Short note becomes "Hardware − Software (root estimate) − DRAM/DCS". Root-off formula unchanged (9.14 − 1.34 − 2.10 − 0.0 − 1.30 − 1.50 = 2.90 W). Missing estimate or hardware still hides the row; negative clamps to 0.
- **Software Power (root) stays** — still the all-process estimate total apportioning only CPU + GPU + ANE (not DRAM/DCS; fictional preview 4.5 W); `estimatedTotalW` unchanged; process list unchanged; the Software Power tooltip now states that only CPU + GPU + ANE is apportioned and DRAM/DCS are not.
- **Outside the Package & Other follows the new total** — Whole-Machine Load − mixed-source Hardware total: 25.3 − 9.1 = **16.2 W** (previously 20.8 W, overstated because DRAM/DCS were missing); root off stays 10.7 − 9.14 = 1.6 W. The two balances: Whole-Machine Load = Hardware Power + Outside the Package & Other (25.3 = 9.1 + 16.2); root on: Hardware Power = Software Power (root estimate) + DRAM + DCS + Difference Power (9.1 = 4.5 + 1.6 + 1.7 + 1.3); root off: Hardware Power = Software Power + Difference Power + listed GPU/ANE/DRAM/DCS.
- **Explanation tooltip can no longer cross or overlap the panel** — `HelpTooltipController.place(text:anchor:hostFrame:sourceFrame:screens:)` is a pure placement function: the hover panel frame and the popover (source window) frame are both obstacles; the tooltip must lie fully inside the visible screen (inset 8 pt) with zero intersection area with either. Order: ① left of the panel, then right (aligned near the hovered badge, 10 pt gap), width tried from 312 pt in steps 312 / 280 / 252 / 228 / 220 pt with the full text re-measured at the final width; ② above, then below the panel, same widths; ③ any maximal empty rectangle on the primary screen, then other screens; ④ extreme case: the largest empty rectangle at the narrowest readable width with the full text in a scroll view (never truncated); ⑤ otherwise return nil and show nothing — **the old "no space → clamp into the panel" overlapping fallback is deleted**. `HoverPanelController` records `sourceFrame` and calls `hostDidMove` when the panel is re-positioned, so a visible tooltip re-places itself; the same text with the same frames is not rebuilt (no flicker).
- **Verification** — 90 harness checks pass in English and 90 in Simplified Chinese. Data layer 44: merged total 9.1 W (rails 2.2 / 2.3 / 0.0 / 1.6 / 1.7 / 1.3), no rootless → 4.5 W, Energy Model companion → 7.8 W without other items, rootless missing a rail → no residual → 7.8 W, rootless missing DRAM → 6.2 W, combined-only fallback → 9.1 W, all-NaN → nil; root difference 9.1 − 4.5 − 1.6 − 1.7 = 1.3 W, no rootless → 0.0 W, Energy Model companion → 0.0 W, estimate 4.4 → 1.4 W, negative clamps to 0, missing estimate/hardware → nil, root off 2.90 W; outside root 16.2 W, root off 1.56 W, negative clamps to 0, missing/NaN/infinite → nil; parser 4500 mW → 4.5 W; monitor-level root on hardware 9.1 W, software 4.5 W (measured reference 2.3 W kept), difference 1.3 W, outside 16.2 W; root off 9.14 / 1.34 / 2.90 / 1.56 W. Tooltip 45 + render 1: in the real layout (popover on the right, hover panel just left of it, 1512 × 950) all 10 explanations land 10 pt left of the panel at full width 312 pt with zero intersection with panel or popover; **invariant sweep 3600 cases** (1280×800 / 1440×900 / 1512×950 / 1920×1080 × host at left/right/top/bottom/centre/left-of-popover × popover right/left/above/below/none × 3 host heights × 10 texts) all satisfy tooltip ⊆ visible screen ∧ ∩host = 0 ∧ ∩source = 0 ∧ full text (0 violations, 0 unplaceable; 120 cases narrowed automatically to 280 pt without truncation); 1280×800 centred host narrows to 280 pt on the left of the panel; host flush left/right/top/bottom placed clear of panel and popover; wide host with neither side fitting goes above or below the panel; extreme host 1200×500 + popover → inside the largest free rectangle at 312 pt wide, 192 pt tall, scrollable (full text 274 pt, not truncated); host covering the whole screen → nil, no window; multi-screen (1280×800 + 1920×1080) falls to the other screen when the primary is covered, and stays on the second screen when the host is there; `hostDidMove` moved the tooltip from (250, 381) to (692, 381) when the panel moved to the left edge, still disjoint; A→B switch keeps one window, stale exit does not hide, hiding clears. Fitting height under the real 368 pt panel width (including 16 pt inner padding): root off **480 pt**, root on **513 pt** (both languages), root placeholder **366 pt** — all within the 949 pt visible height.
- **Screenshots and previews** — Six README screenshots re-rendered and reviewed (root-off values unchanged: 10.7 / 9.1 / 1.6 / 1.3 / 2.9 W); root-on previews reviewed: Chinese light/dark, English light/dark, Chinese placeholder, plus composite previews with the tooltip in place (English/Chinese light/dark: schematic popover on the right, hover panel in the middle, tooltip fully in the free area to the left of the panel): 25.3 / 9.1 / 16.2 / 4.5 / 1.3 W, DRAM/DCS/other package items all marked included in total, no truncation, no overlap. Localization: removed 6 dead keys and added 13; en and zh-Hans each have 183 keys, identical sets, no missing or unreferenced keys; `plutil -lint` OK. Build and smoke-launch pass; installed 1.5.11(40). Real pointer hover still needs a quick user check (cua here reports `systemInput: false`, so the real pointer could not be driven; placement and the non-overlap invariants are proven by the harness).

### v1.5.10

- **Always-visible "Outside the Package & Other" row** — Solves the missing place for the Whole-Machine Load vs Hardware Power gap once root-mode Difference Power is ≈0. The new row sits in the Whole-Machine Load child hierarchy (same 16 pt indent as Hardware Power, Software Power and Difference Power), between the Hardware Power block and Software Power. Teal icon / label / value, distinct from the other four colours; 13 pt semibold rounded tabular, right edge aligned with the other children. Value = Whole-Machine Load − Hardware Power (negative clamps to 0; the row is hidden when either side is missing or not finite — never a fake value): root on 25.3 − 4.5 = **20.8 W**, root off 10.7 − 9.14 = **1.6 W**. Short note "Whole − hardware · display, backlight, storage, peripherals, board losses etc. combined, not itemised"; its badge explains: Outside the Package & Other = Whole-Machine Load − Hardware Power, the combined total of display, keyboard backlight, storage, peripherals, Wi-Fi, board and power-conversion losses etc. — not measured item by item and cannot be split; not part of Hardware Power and not lost power.
- **Both balances read at a glance** — Whole-Machine Load = Hardware Power + Outside the Package & Other (root 25.3 = 4.5 + 20.8; root off 10.7 = 9.1 + 1.6); with root on, Hardware Power = Software Power (root all-process estimate) + Difference Power (≈0, because the estimate is apportioned over the hardware CPU+GPU+ANE total — near 0 is expected); with root off, Hardware Power = Software Power + Difference Power + the listed non-CPU rails (GPU/ANE/DRAM/DCS). The root-mode Difference Power note becomes "Hardware − Software (root all-process estimate) · near 0 is expected", and its badge explains that ≈0 only means the root estimate apportions all SoC compute power to processes — it does not mean the whole machine has no losses; the Whole-Machine Load vs Hardware Power gap is in Outside the Package & Other.
- **Tooltip moved outside the hover panel** — The custom floating explanation now receives the hover panel's screen frame and picks the first slot that fits: left of the panel, then right, then above, then below, vertically aligned near the hovered badge, clamped to the visible screen and kept 10 pt away from the panel. It only falls back to the old near-pointer placement when no host frame is known (e.g. a bare preview). Still 312 pt wide, 11 pt, full wrap, non-activating, click-through, hidden on exit, one window at a time, cleaned up when the parent panel hides; the same text repositions without flicker if the host panel moves.
- **Hardware rail layout tidy-up (from the user's screenshot)** — ① Cluster frequency / active residency no longer mixes into the watt column: CPU / GPU / ANE stay a clean watt list and the clusters become a 10 pt tertiary footnote "Clusters E 1848 MHz·82% · P0 2718 MHz·65% · P1 1642 MHz·17%" that wraps only between whole clusters (never splitting "1642 MHz·17%"). ② In root mode a 10 pt tertiary label "Rootless telemetry · not included in the root total" precedes DRAM / DCS, marking them as a secondary group outside the root total; with root off DRAM / DCS remain part of the hardware total with the normal rail style and their rootless-telemetry labels. ③ The root Hardware Power short note is two lines: "root measured · powermetrics (experimental)" / "total = CPU+GPU+ANE, excludes DRAM/DCS". ④ Software Power and its list: the root list stays directly under Software Power — 11 pt secondary single-line truncated names, secondary score column, indigo 11 pt medium rounded ≈W right-aligned — and is no longer covered by the tooltip; the root-off measured Top 5 is unchanged. ⑤ Whole-Machine Load and its four children (Hardware Power, Outside the Package & Other, Software Power, Difference Power) share the same indent, spacing and right-aligned value edge; titles and badges are vertically centred.
- **Unchanged** — Difference formulas (root: Hardware − Software without deducting GPU/ANE again; root off: Hardware − Software − listed GPU/ANE/DRAM/DCS), derived Other package items row, root sticky cache / placeholder / stale hint, root process list merged into Software Power, neutral single-row popover, Details and Settings.
- **Verification and panel heights** — 98 harness checks pass in English and 98 in Simplified Chinese (logic 21, render height 1, tooltip 76). Logic: Outside root 25.3 − 4.5 = 20.8 W, root off 10.7 − 9.14 = 1.56 W, negative clamps to 0, missing hardware / no total / non-finite → nil (row hidden); difference root 4.5 − 4.5 = 0.0 W, residual 0.1 W, root off 2.90 W, other package items 1.34 W, none in root; parser 4500 mW → 4.5 W; `effectiveSoftwarePower` root on 4.5 W with measured reference 2.3 W kept, root off 1.34 W. Tooltip: all 10 explanation texts (5 per mode) show fully on screen, do not intersect the hover panel, and only one tooltip window exists; centred host prefers the left side (tooltip.maxX=562, host.minX=572, 10 pt gap); host at the left edge falls to the right (minX=378, host.maxX=368); host at the right edge uses the left (maxX=1134, host.minX=1144); neither side fits → above the host (tooltip y=584, host.maxY=574); wide host near the top → below the host (tooltip maxY=543, host.minY=553); anchors near the bottom/top clamp inside the screen with no overlap; A→B switch leaves one window, A's stale exit does not hide B, hiding removes the window and clears the host frame; badge tracking area and `mouseEntered`/`mouseExited` wiring pass. Fitting height measured under the real 368 pt panel width (including 16 pt inner padding): root off **480 pt**; root on **540 pt** English / **527 pt** Simplified Chinese; root placeholder **366 pt** — all within the 949 pt visible height. (v1.5.9 reported 425/461 pt without the width constraint, an underestimate; this round matches how `HoverPanelController` measures.) Six README screenshots were re-rendered and reviewed: `panel-top-processes.png` canvas 416 × 528 pt shows 10.7 / 9.1 / 1.6 / 1.3 / 2.9 W with the teal Outside row in root-off mode; root-on previews reviewed: Chinese light/dark, English light/dark, Chinese placeholder, plus the Outside explanation preview — at the user-screenshot order of magnitude: 25.3 / 4.5 / 20.8 / 4.5 / 0.0 W, three clusters as one footnote, DRAM/DCS in their own labelled group, process list and Difference row fully visible. Localization: removed 6 dead keys and added 10; en and zh-Hans each have 176 keys, identical sets, no missing or unreferenced keys; `plutil -lint` OK. Build and smoke-launch pass; installed 1.5.10(39). Real pointer hover and on-device appearance still need a quick user check (no system mouse input permission here; tooltip placement and content are verified by the harness).

### v1.5.9

- **Custom hover explanation replaces the native tooltip** — The native `.help` tooltip did not appear inside the borderless non-activating hover panel. Each badge now uses an AppKit `NSTrackingArea` (`.activeAlways`) and shows a dedicated borderless, non-activating, click-through floating panel: 312 pt wide, 11 pt text, full wrap without truncation, same glass material and rounded corners as the panel, anchored near the badge, flipping above when the bottom would clip and always clamped to the visible screen. Leaving the badge hides it; hovering another badge replaces the content; hiding or rebuilding the hover panel cleans it up. It never takes focus and ignores mouse events, so it does not close the hover panel.
- **Root process energy merged into Software Power** — The standalone "All-Process Energy · root estimate (experimental)" section, title and badge are removed. With root on, the Software Power value is the root all-process estimate total (sum of all positive task score shares × hardware CPU+GPU+ANE combined power; fictional preview 2.97 → 3.0 W), with the short note "root estimate · apportioned by Energy Impact share". The top 5 root processes (name, score, ≈W) sit directly under the Software Power row and note in the compact list: 11 pt secondary single-line truncated names, secondary score column, indigo 11 pt medium rounded ≈W, 18 pt left edge, right-aligned values. The "Waiting for the first sample…" placeholder and "Data may be stale · waiting for an update" hint move into the Software Power area; a sample without a usable hardware total or positive scores shows "—" with "No usable sample yet · waiting for an update" — never a fake value. The sticky cache now also requires a usable total, so a tasks-only sample without hardware power cannot overwrite the last valid reading.
- **Difference Power in root mode** — With root on: Difference = Hardware Power − Software Power only, no further GPU/ANE deduction (Software Power already covers CPU+GPU+ANE); fictional preview 2.97 − 2.97 = 0.0 W. The short note becomes "Hardware − Software (all-process root estimate)". With root off the formula and display are unchanged (fictional data still 2.9 W). The Software Power and Difference Power explanations are now mode-specific; with root on the Software Power explanation includes the kernel-measured reference (about 1.3 W, no GPU), while the root-off explanation keeps the measured wording.
- **Unchanged** — Hardware Power and its rails (DRAM/DCS rootless labels, derived Other package items), root sticky cache and stale hint, neutral single-row popover, Details, Settings and the Difference Power hiding rules keep v1.5.8 behaviour.
- **Verification and panel heights** — 75 harness checks pass in English and 75 in Simplified Chinese: parser `estimatedTotalW` 9, difference formulas 8, `PowerMonitor` effective Software Power 8, sticky cache 2, render heights 3, tooltip window / switching / edge clamping / badge wiring 44. Fitting height (including inner padding): rootless **425 pt** (unchanged); root fresh 560 → **461 pt**; root stale 583 → **478 pt**; root placeholder 417 → **311 pt**; root without a usable total 347 pt. Six README screenshots were re-rendered and reviewed; root-on previews reviewed: English light/dark/stale/placeholder/no-total, Chinese light/dark, plus English and Chinese tooltip previews (longest 194 pt English, 146 pt Chinese) — no truncation or overflow. Localization: removed 9 dead keys (5 replaced long-paragraph keys + 4 legacy unreferenced keys) and added 9; en and zh-Hans each have 172 keys, identical sets, no missing or unreferenced keys. Build and smoke-launch pass; installed 1.5.9(38). Real pointer hover still needs a quick check on the installed app (the harness verified the custom panel is on screen when shown, sized to the full text, switches and hides correctly, but it was not triggered by a physical pointer).

### v1.5.8

- **Long explanations moved into title tooltips** — The bottom footnote block (difference formula, outside-package remainder, root hardware-total caveat, software fallback) and the three-line relation paragraph under the All-Process Energy title are removed from the visible panel. One-line row notes and the waiting / stale status hints remain.
- **Exclamation-mark badges** — A small secondary `exclamationmark.circle` (12 pt, 18 × 18 pt hover target) sits immediately after each of five titles: Whole-Machine Load, Hardware Power, Software Power, Difference Power and All-Process Energy · root estimate (experimental). Hovering a badge shows the complete localized explanation in a native tooltip; moving away hides it. Mapping: Whole-Machine Load → battery-side telemetry + outside-package remainder (display, keyboard backlight, storage, peripherals, board and power-conversion losses combined, not measured item by item); Hardware Power → telemetry source, rootless DRAM/DCS, derived Other package items, root hardware total; Software Power → kernel-measured current-user CPU energy, no GPU, estimated fallback, root-on pointer to All-Process Energy; Difference Power → new formula and composition; All-Process Energy → Energy Impact score, ≈W estimate, coverage, not additive or directly comparable with Software Power.
- **Much shorter panel** — Fitting height (including inner padding): rootless 610 → **425 pt**; root fresh 868 → **560 pt**; root stale 891 → **583 pt**; root placeholder 725 → **417 pt**. Screenshot canvas is 416 × 473 pt; the panel is a clean list with no visible paragraphs.
- **Unchanged behaviour** — Difference formula (fictional 2.9 W), Other package items derived row (1.3 W), single per-process list when root is on, DRAM/DCS rootless labels, sticky root cache, neutral single-row popover, Details and Settings all remain as in v1.5.7. en / zh-Hans each 172 keys (5 long paragraph keys replaced by 5 tooltip keys), no missing or unused keys.
- **Tooltip verification** — `.help(text)` and an accessibility label are attached to every badge; the native tooltip's real pointer hover still needs a quick user check on the installed app (rendered previews confirm the badges, shorter panel and absence of paragraphs).

See [RELEASE_NOTES.md](RELEASE_NOTES.md) for the full version archive.

### v1.5.7

- **Difference Power no longer double-counts listed rails** — Difference Power is now Hardware Power − Software Power − the listed non-CPU rails present in the hardware total (GPU, ANE, DRAM, DCS). Example: 9.1 − 1.3 − 2.1 − 0.0 − 1.3 − 1.5 = **2.9 W**. In root mode the hardware total is CPU + GPU + ANE, so only root GPU/ANE are deducted and rootless DRAM/DCS are not part of it. The result is only the unattributed CPU share (kernel/system daemons, other users, sampling-window differences) plus, for CLPC, the package remainder above the listed rails.
- **Other package items row** — For AppleCLPC, when the Package counter exceeds the five listed rails by more than 0.05 W, Hardware Power adds a derived row "Other package items (Package − rails, derived)" (fictional screenshot: 9.1 = 2.9 + 2.1 + 0.0 + 1.3 + 1.5 + 1.3 W). No row when rails are incomplete, the difference is ≤ 0.05 W, or in root / Energy Model modes.
- **Outside-package residual stated honestly** — The footnote now reads "Outside the package and other (Whole-Machine Load − Hardware Power): combined total of display, keyboard backlight, storage, peripherals, board and power-conversion losses etc. — not measured item by item and cannot be split." No screen or keyboard-backlight wattage is implied to be measured.
- **One per-process list at a time** — When root mode is on, Software Power shows only its measured current-user CPU total with the note "Measured in kernel · current-user CPU energy only; per-process estimates below in All-Process Energy"; the measured Top 5 is hidden. The root section is retitled "All-Process Energy · root estimate (experimental)" / "全部进程能耗 · root 估算（实验性）" and its concise note explains the Energy Impact score, the ≈W share estimate over all root-visible processes, and that it is not additive or directly comparable with Software Power. With root off, the measured Top 5 stays under Software Power as before.
- **Verification** — 33 harness checks passed: new formula examples (2.9 W; root mode 3.86 W), missing/estimated/NaN handling, clamping, partial rails, package residual thresholds/modes, and sticky-cache regression. Panel fitting heights: 610 pt rootless, 725 pt placeholder, 868 pt root fresh, 891 pt root stale (visible height 949 pt). en / zh-Hans each 172 keys, no missing or unused keys.

See [RELEASE_NOTES.md](RELEASE_NOTES.md) for the full version archive.

### v1.5.6

- **Stable root per-process section** — While root mode is on, the per-process energy section is always present at a fixed position. A placeholder ("Waiting for the first sample…") shows before the first sample; after that PowerMonitor keeps a sticky cache of the last valid sample, so slow ticks (1.2 / 2.4 / 4.2 s), an empty-task sample, a parse failure or a briefly missing file no longer make the section or root hardware disappear and reappear. A sample older than 5 s shows a small "Data may be stale · waiting for an update" hint while the cached root values stay on screen; turning root mode off clears the cache and returns completely to rootless readings.
- **Localized root per-process section without "Top 5"** — The title is now "Per-Process Energy · root measured (experimental)" / "进程能耗 · root 实测（实验性）"; the score column reads "Score N" / "评分 N" and the hover help is localized. The note explains the Energy Impact score (CPU/GPU time + wakeups, not watts), ≈W = score share × hardware CPU+GPU+ANE total over all root-visible processes, and how it differs from measured Software Power (current-user CPU only, no GPU) and from Difference Power: it includes system/other users and GPU, is only an estimate for ranking, and cannot be added to or subtracted from the Hardware/Software rows.
- **DRAM / DCS explicitly rootless in both modes** — Hardware Power always lists "DRAM (rootless telemetry)" and "DCS (rootless telemetry)" (zh: DRAM（免 root 遥测）/ DCS（免 root 遥测）). With root off the CLPC/Energy Model total still includes them as before. With root on, the rails are root CPU / GPU / ANE plus E-Cluster / P-Cluster frequency and residency, followed by the two rootless DRAM/DCS rows; the root Hardware Power total is CPU + GPU + ANE and excludes them, and the footnote says so. No row is shown when a rootless value is unavailable.
- **Verification** — A 22-check harness simulated 1.0 / 1.2 / 2.4 / 4.2 s cadence, an empty-task sample, a parse failure, a missing file, a >5 s stall, recovery and disable/re-enable: root hardware and the section stayed stable, and disabling restored rootless readings. Hover-panel fitting height: 514 pt rootless, 727 pt placeholder, 870 pt fresh root, 893 pt stale root (visible height 949 pt). en / zh-Hans each 170 keys, no missing or unused keys.

See [RELEASE_NOTES.md](RELEASE_NOTES.md) for the full version archive.

### v1.5.5

- **Process list moved under Software Power** — The standalone "Software Power Top 5" section at the bottom is removed. The per-process list now sits directly under the Software Power row, in the same compact secondary style as the hardware rails: 11 pt secondary names and percent, 2 pt rows, left edge aligned with the child label text, single-line truncated names, right-aligned percent and indigo 11 pt medium rounded watt columns. Order: Whole-Machine Load → Hardware Power + rails → Software Power + process list → Difference Power → footnotes. The root Energy Impact Top 5 stays in its original position.
- **Popover load row now neutral** — Whole-Machine Load in the main popover matches the detail view: secondary label, bold rounded primary value, neutral icon and the neutral quaternary capsule, with the disclosure chevron kept. Blue/colours remain only in the hover panel hierarchy.
- **Settings trimmed; Quit stays in the popover** — The Quit button is removed from the Settings panel. The popover's Quit button keeps working and shows a pointing-hand cursor while hovered; the arrow is restored on exit and when the popover closes.
- **Shorter panels** — Hover panel fitting height drops from 579 pt to 514 pt in the default rootless mode (root mode 836 pt → 771 pt); the Settings panel fits at 496 pt. Screenshots regenerated with the same fictional data; en / zh-Hans each 163 keys with no missing or unused keys.

See [RELEASE_NOTES.md](RELEASE_NOTES.md) for the full version archive.

### v1.5.4

- **Compact list instead of colour blocks** — The Whole-Machine Load hover panel drops all four full-width tinted capsules, the "Composition" caption and the connector line. It is again a restrained list: Whole-Machine Load on top (blue icon, 13 pt semibold label, 15 pt bold rounded value), Hardware Power / Software Power / Difference Power indented 16 pt as subordinate items (12 pt icon and label, 13 pt semibold rounded value), colours only on icon, label and value.
- **One short note per row** — Each of the four rows carries a single 10 pt secondary line (at most two lines); the hardware rails are a compact 11 pt secondary list aligned with the child label text and sharing the right value edge.
- **Full definitions at the bottom** — A faint divider and a compact 10 pt tertiary footnote block explain the difference composition, the measurement-point gap between Whole-Machine Load and Hardware Power, the software estimate fallback and root-mode caveats (no DRAM/DCS watts, Energy Impact is a score not watts, estimate covers root-visible processes).
- **Software Power Top 5 tidied** — One-line tertiary note ("Measured · kernel per-process CPU energy · total …"), compact rows with single-line truncated names and right-aligned percent / watt columns; the root Energy Impact note is also at most two lines.
- **Height compressed** — Hover panel fitting height (including padding) drops from 781 pt to **579 pt** in the default rootless mode; the root-mode panel fits at 836 pt, within the 949 pt visible height on this Mac.
- **Unified fictional data in screenshots** — All six README screenshots were re-rendered with the same fictional telemetry: Whole-Machine Load 10.7 W, Hardware Power 9.1 W (CPU 2.9 / GPU 2.1 / ANE 0.0 / DRAM 1.3 / DCS 1.5), Software Power 1.3 W, Difference Power 7.7 W, with a long fictional process name truncated cleanly. Root mode, the settings switch, the single-row popover and the detail view are unchanged.

See [RELEASE_NOTES.md](RELEASE_NOTES.md) for the full version archive.

### v1.5.3

- **One power row in the popover** — The main popover now shows only **Whole-Machine Load** (blue accent, capsule, disclosure chevron) with no note underneath. Hardware Power, Software Power and Difference Power are no longer sibling rows there.
- **Subordinate breakdown in the hover panel** — Hovering Whole-Machine Load opens a panel with Whole-Machine Load as the parent row (blue) and, under a "Composition" caption with a thin connector line, three indented child capsules: Hardware Power (green, with CPU / GPU / ANE / DRAM / DCS rails), Software Power (indigo) and Difference Power (purple). All four rows colour icon, label and bold 13 pt rounded value with their own adaptive accent; notes stay secondary and concise, with the migrated telemetry source, measured/estimated rules and limits kept in place.
- **Renamed to Whole-Machine Load** — All current user-facing "System Power / 系统功耗" copy is now **Whole-Machine Load / 整机负载** in the popover, hover panel, detail view, settings, localizations, README and screenshots. Historical release notes keep the old name.
- **Details trimmed further** — The Difference Power section is removed from Details as well; its Current Power section keeps Whole-Machine Load, charging rows and averages, followed by battery health, cells and lifetime. All three subordinate items and their explanations live only in the hover panel.
- **Root mode unchanged** — Still off by default; when enabled, the Hardware Power item in the hover panel is marked "root measured · powermetrics (experimental)" and shows root power rails, E/P cluster frequency/residency and footnotes inside the same hierarchy, with the root Energy Impact Top 5 below.
- **Localization & screenshots** — Dead keys removed and all new strings added in en and zh-Hans; README screenshots regenerated with fictional data only (popover single row; hover panel parent + indented children; Details without the child sections).

See [RELEASE_NOTES.md](RELEASE_NOTES.md) for the full version archive.

### v1.5.2

- **Four-colour labels and values** — System Power (blue), Hardware Power (green), Software Power (indigo) and Difference Power (purple) now colour the icon, label and bold 13 pt rounded value, with a matching tinted capsule; colours adapt to light, dark and Increase Contrast.
- **Detail view trimmed** — the "Hardware Power (measured)" and "Software Power" sections are removed from Details; the Difference Power section stays. Telemetry source, measured/estimated rules, rootless limits and measurement-point notes live in the System Power hover panel.
- **Experimental High-Precision Energy (root)** — off by default; one administrator authorization installs a minimal LaunchDaemon that runs `powermetrics` every second and writes only to `/Library/Application Support/PowerTop`. Adds root-measured CPU / GPU / ANE / combined power, E/P cluster frequency/residency and a per-process Energy Impact Top 5 (score, not watts; watt column estimated by share). Turning it off removes the daemon and its files; cancelling leaves rootless readings untouched.
- **Limits stated in UI and docs** — no DRAM/DCS power or per-cluster E/P watts from powermetrics on this Mac; Energy Impact is a composite score; estimates cover all root-visible processes; the Software Power row keeps the measured current-user CPU energy.
- **Localization & screenshots** — dead keys removed, all new strings in en and zh-Hans; README screenshots regenerated with fictional data only (Settings now shows the experimental toggle, off).

See [RELEASE_NOTES.md](RELEASE_NOTES.md) for the full version archive.

### v1.5.1

- **Difference Power row** — New highlighted `差值功耗 / Difference Power` row = Hardware Power − Software Power, shown only when both are live measurements; explains that it is the part of hardware power not attributed to the current user's processes (kernel/system daemons, other users' processes without root, GPU/ANE/DRAM/DCS, sampling-window differences).
- **Short notes on the four power rows** — System, Hardware, Software and Difference Power each carry a concise note under the label; System Power also states that its gap to Hardware Power is the measurement-point difference (display, storage, peripherals, board/power-conversion losses outside the SoC package).
- **Highlighted power figures** — The four power values use bold 13 pt rounded digits, primary labels and semantic tinted capsules (grey / green / blue / purple) matching their icons, standing out from secondary rows such as AC adapter output, charger spec and battery charging.
- **Hover panel & detail view** — Both explain Difference Power and the System-vs-Hardware gap in full; README screenshots regenerated with fictional data only: the battery popover shows System 4.0 W, Hardware 2.0 W, Software 0.5 W and Difference 1.5 W; the hover panels reuse the same Hardware 2.0 W / Software 0.5 W / Difference 1.5 W telemetry.

See [RELEASE_NOTES.md](RELEASE_NOTES.md) for the full version archive.

### v1.5.0

- **Hardware power** — Rootless IOReport reader (AppleCLPC on macOS 27+, Energy Model fallback) showing the SoC package total and CPU / GPU / ANE / DRAM / DCS rails; shown alongside the battery-side System Power with an explanation of the difference.
- **Software power** — Kernel per-process CPU energy counters (`ri_energy_nj`) for the current user's processes replace the CPU-share estimate when readable; the hover panel lists the top five software power users and states whether the figures are measured or estimated.
- **Detail view** — New "Hardware Power (measured)" and "Software Power" sections with source and limits.
- **Refresh logic** — Power readings now refresh every 1 s; plugging or unplugging the charger refreshes immediately and restarts the 1 s timer. The old 0.1–5 s coalesced refresh burst is removed.
- **Screenshots and docs** — README screenshots regenerated with fictional data only.

See [RELEASE_NOTES.md](RELEASE_NOTES.md) for the full version archive.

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
