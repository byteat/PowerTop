# Release Notes / 更新说明

PowerTop · macOS 菜单栏电源与电池监控应用 / menu bar power and battery monitor

## v1.0.0

| English | 中文 |
| --- | --- |
| Live power in the menu bar: optional wattage and battery percentage, 1-second refresh, instant update on plug or unplug. | 菜单栏实时功率：可选显示瓦数与电量百分比，每秒刷新，插拔电源立即更新。 |
| Clear power flow: charger, battery, or both at once; shows AC input, battery charge or discharge rate, and total system load. | 清晰的供电与功耗流向：充电器、电池或同时供电，显示适配器输入、电池充放电功率与整机总负载。 |
| Power breakdown: whole-machine load split into hardware, software, difference, and outside-package items, plus per-process power estimates. | 功耗分项：整机负载拆分为硬件、软件、差值与封装外各项，并提供进程功耗估算排行。 |
| Charger and battery details: charger wattage and load rate, health, temperature, cycle count, charge limit, and estimated time to empty or full. | 充电器与电池详情：充电器功率与负载率、健康度、温度、循环次数、充电上限，以及预计剩余或充满时间。 |
| Cell and lifetime data: cell topology, per-cell readings, capacity (mAh) and energy (Wh) side by side, and lifetime statistics. | 电芯与寿命数据：电芯组合与逐节读数、容量（mAh）与能量（Wh）并排展示、寿命统计。 |
| Low Power Mode awareness and Liquid Glass appearance (macOS 26+, with fallback on older systems). | 支持低电量模式状态提示与 Liquid Glass 外观（macOS 26 及以上，旧系统回退为半透明材质）。 |
| Experimental High-Precision Energy: off by default, enabled in Settings with one administrator authorization; adds higher-precision power and per-process energy estimates (estimates, not exact meter readings), and turning it off removes the service and restores standard readings. | 实验性高精度能耗：默认关闭，在设置中开启并需一次管理员授权；补充更高精度功耗与全部进程能耗估算（属于估算结果，非精确电表读数），关闭即卸载后台服务并恢复常规读数。 |

**Requirements / 系统要求**: Apple Silicon MacBook with a built-in battery, macOS 14+ / 内置电池的 Apple 芯片 MacBook，macOS 14+。
**Install / 安装**: Download `PowerTop.zip`, unzip and move `PowerTop.app` to `/Applications`; first launch via right-click → Open (unsigned). / 下载 `PowerTop.zip`，解压后将 `PowerTop.app` 拖入「应用程序」，首次启动右键 → 打开（应用未签名）。
