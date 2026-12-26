# 更新说明 / Release Notes

Mower · macOS 菜单栏电源与电池监控应用

## v1.1.3

| 中文 | English |
| --- | --- |
| 本地工程与 root helper 标识统一改为 Mower：源码目录改为 `Mower/`、入口改为 `MowerApp.swift`，helper 标签改为 `com.mower.powermetrics-helper`，系统支持目录改为 `/Library/Application Support/Mower`。从旧版升级后需在设置中重新开启一次高精度模式，以安装新路径下的 helper。 | Unified local project and root helper identifiers under Mower: the source directory is now `Mower/`, the entry point is `MowerApp.swift`, the helper label is `com.mower.powermetrics-helper`, and the system support directory is `/Library/Application Support/Mower`. After upgrading from an older version, turn High-Precision mode on once in Settings to install the helper at the new paths. |

## v1.1.2

| 中文 | English |
| --- | --- |
| 修正电池健康度与 macOS 系统报告不一致的问题：健康度优先采用系统报告的「最大容量」（Maximum Capacity）口径并在后台缓存，系统值不可用时回退为原有容量比值算法；主面板与详细参数的百分比及阈值颜色共用同一健康度。 | Fixed battery health disagreeing with macOS: health now prefers the system-reported Maximum Capacity value, cached in the background, and falls back to the previous capacity-ratio formula when the system value is unavailable; the popover and details panel share the same health percentage and threshold colour. |

## v1.1.1

| 中文 | English |
| --- | --- |
| 修正非 root 模式下整机负载低于硬件实测时「封装外及其他」被误显示为 0.0 的问题：整机负载暂以硬件实测为下界，电池侧遥测不一致时「封装外及其他」显示「—」并标注遥测滞后；差值功耗口径不变（硬件 − 软件）。 | Fixed Outside the Package & Other being shown as 0.0 W when whole-machine load was below measured hardware power in non-root mode: whole-machine load now uses the hardware measurement as a lower bound, and Outside the Package & Other shows — with a battery-side telemetry lag note when readings disagree; Difference Power is unchanged (Hardware − Software). |

## v1.1.0

| 中文 | English |
| --- | --- |
| 修复深色模式下主面板电量、健康度百分比条闪烁：改用自绘胶囊进度条，并修正已显示面板的重定位，不再重复呈现。 | Fixed battery level and health percentage bars flickering in dark mode: they now use a self-drawn capsule bar, and an already visible popover is repositioned without being presented again. |
| 电量与健康度着色统一：电量低于 50% 为橙色、50% 及以上为绿色；健康度低于 80% 为橙色、80% 及以上为绿色；进度条、图标与百分比数字使用同一阈值，取消红色档。 | Unified battery and health colours: battery below 50% is orange and 50% or above is green; health below 80% is orange and 80% or above is green; bar, icon and percentage use the same threshold, with no red tier. |
| 应用更名为 Mower（原 PowerTop）。 | Renamed the app to Mower (formerly PowerTop). |
| Bundle ID 改为 `com.byteat.mower`；旧版 `com.kdolphin.PowerTop` 的菜单栏设置自动迁移，root helper 路径保持不变。 | Bundle ID changed to `com.byteat.mower`; menu bar preferences migrate automatically from the old `com.kdolphin.PowerTop` domain, while the root helper paths stay unchanged. |

## v1.0.2

| 中文 | English |
| --- | --- |
| 菜单栏实时功率：可选显示瓦数与电量百分比，每秒刷新，插拔电源立即更新。 | Live power in the menu bar: optional wattage and battery percentage, 1-second refresh, instant update on plug or unplug. |
| 清晰的供电与功耗流向：充电器、电池或同时供电，显示适配器输入、电池充放电功率与整机总负载。 | Clear power flow: charger, battery, or both at once; shows AC input, battery charge or discharge rate, and total system load. |
| 功耗分项：整机负载拆分为硬件、软件、差值与封装外各项，并提供进程功耗估算排行。 | Power breakdown: whole-machine load split into hardware, software, difference, and outside-package items, plus per-process power estimates. |
| 充电器与电池详情：充电器功率与负载率、健康度、温度、循环次数、充电上限，以及预计剩余或充满时间。 | Charger and battery details: charger wattage and load rate, health, temperature, cycle count, charge limit, and estimated time to empty or full. |
| 电芯与寿命数据：电芯组合与逐节读数、容量（mAh）与能量（Wh）并排展示、寿命统计。 | Cell and lifetime data: cell topology, per-cell readings, capacity (mAh) and energy (Wh) side by side, and lifetime statistics. |
| 支持低电量模式状态提示与 Liquid Glass 外观（macOS 26 及以上，旧系统回退为半透明材质）。 | Low Power Mode awareness and Liquid Glass appearance (macOS 26+, with fallback on older systems). |
| 实验性高精度能耗：默认关闭，在设置中开启并需一次管理员授权；补充更高精度功耗与全部进程能耗估算（属于估算结果，非精确电表读数），关闭即卸载后台服务并恢复常规读数。 | Experimental High-Precision Energy: off by default, enabled in Settings with one administrator authorization; adds higher-precision power and per-process energy estimates (estimates, not exact meter readings), and turning it off removes the service and restores standard readings. |

**系统要求 / Requirements**：内置电池的 Apple 芯片 MacBook，macOS 14 及以上 / Apple Silicon MacBook with a built-in battery, macOS 14+.
**安装 / Install**：下载 `Mower.zip`，解压后将 `Mower.app` 拖入「应用程序」，首次启动右键 → 打开（应用未签名）/ Download `Mower.zip`, unzip and move `Mower.app` to `/Applications`; first launch via right-click → Open (unsigned).
