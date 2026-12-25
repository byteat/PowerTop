# Release Notes / 更新说明

PowerTop · macOS 菜单栏电源与电池监控应用 / menu bar power and battery monitor

## v1.5.2

### New Features / 新增功能

| # | English | 中文 |
| --- | --- | --- |
| 1 | The four power rows now colour the label and value too, not only the icon and capsule: System Power blue, Hardware Power green, Software Power indigo, Difference Power purple, each with a matching tinted capsule. Colours adapt to light, dark and Increase Contrast; values stay 13 pt semibold rounded, notes stay secondary. | 四行功耗的标签与数值也按行着色（不只图标与胶囊底）：系统功耗蓝、硬件功耗绿、软件功耗靛蓝、差值功耗紫，并配同色浅色胶囊底。颜色随亮色、暗色与「增强对比度」自适应；数值保持 13pt 加粗圆体，备注仍为次要色。 |
| 2 | Detail view removes the "Hardware Power (measured)" and "Software Power" sections (already covered in the System Power hover panel); the Difference Power section stays. Telemetry source, measured/estimated rules, rootless limits and measurement-point notes now live in the System Power hover panel. | 详细参数移除「硬件功耗（实测）」「软件功耗」两个分区（系统功耗悬停面板已有），保留「差值功耗」分区；遥测来源、实测/估算口径、免 root 限制与测量点说明统一放在「系统功耗」悬停面板。 |
| 3 | Experimental "High-Precision Energy (root, experimental)" mode, off by default: a Settings toggle asks for administrator authorization once and installs a minimal root LaunchDaemon that runs `powermetrics` every second (`cpu_power,gpu_power,ane_power,tasks --show-process-energy`, plist output) and writes only to `/Library/Application Support/PowerTop`. It adds root-measured CPU / GPU / ANE / combined power, E/P cluster frequency and active residency, and a per-process Energy Impact Top 5. | 新增实验性「高精度能耗（需要 root，实验性）」模式，默认关闭：设置面板开关经一次管理员授权安装最小 root LaunchDaemon，每秒运行 `powermetrics`（`cpu_power,gpu_power,ane_power,tasks --show-process-energy`，plist 输出），只写 `/Library/Application Support/PowerTop`。补充 root 实测的 CPU / GPU / ANE / 组合功耗、E/P 集群频率与活跃驻留，以及每进程 Energy Impact 前 5。 |
| 4 | Root data is labelled "root measured (experimental)" in the popover caption, hardware note, hover panel and settings. Energy Impact is powermetrics' composite score covering CPU, GPU time and wakeups — not watts; the watt column beside it is an estimate by each task's share of Energy Impact × combined power. | root 数据在 Popover 标注、硬件备注、悬停面板与设置中都明确写「root 实测（实验性）」。Energy Impact 是覆盖 CPU、GPU 时间与唤醒的综合评分，不是瓦数；旁边的瓦数列为按各任务 Energy Impact 占比分摊组合功耗的估算。 |
| 5 | Limits stated in UI and docs: on this Mac (macOS 27.3) powermetrics has no `memory_power` sampler, so no DRAM/DCS power and no per-cluster E/P watts (only frequency/residency); the estimate covers every process root can see; the Software Power row and its Top 5 keep the measured current-user CPU energy from the kernel counters. | 限制已写入界面与文档：本机（macOS 27.3）powermetrics 没有 `memory_power` 采样器，不提供 DRAM/DCS 功耗，也不提供 E/P 分核瓦数（只有频率/驻留）；估算覆盖 root 可见的全部进程；「软件功耗」行及其前 5 仍为内核计数器实测的当前用户 CPU 能耗。 |
| 6 | Turning the toggle off asks for administrator authorization once more, stops and removes the daemon, its plist and `/Library/Application Support/PowerTop`, then falls back to rootless IOReport / `proc_pid_rusage` readings. Cancelling or failing authorization leaves the previous state and rootless readings untouched with a message. Quitting PowerTop removes the user-owned flag so launchd stops the helper immediately. | 关闭开关会再请求一次管理员授权，停止并移除 daemon、其 plist 与 `/Library/Application Support/PowerTop`，随后回退到免 root 的 IOReport / `proc_pid_rusage` 读数。取消或授权失败保持原状态与免 root 读数不变并给出提示。退出 PowerTop 会删除用户目录下的标记文件，launchd 立即停止 helper。 |

### Fixes / 修复的 bug

| # | English | 中文 |
| --- | --- | --- |
| 1 | Localization cleanup: removed keys for the deleted detail sections and dead legacy keys; all new colour and root-mode strings added to en and zh-Hans (key sets identical, no missing keys). | 本地化清理：删除已移除详细参数分区对应的键及历史死键；四色与 root 模式的新文案全部补齐中英文（两套键集合一致，无缺失键）。 |
| 2 | README screenshots regenerated with fictional data only: the battery popover shows System 4.0 W (blue), Hardware 2.0 W (green), Software 0.5 W (indigo) and Difference 1.5 W (purple); Settings shows the new experimental section, off. | README 截图仅以虚构数据重渲染：电池供电主界面为系统 4.0 W（蓝）、硬件 2.0 W（绿）、软件 0.5 W（靛蓝）、差值 1.5 W（紫）；设置面板显示默认关闭的实验分区。 |

## Older versions / 旧版本

| Version | English | 中文 |
| --- | --- | --- |
| v1.5.1 | New highlighted "Difference Power" row = Hardware Power − Software Power, shown only when both are live measurements. | 新增高亮「差值功耗 / Difference Power」行 = 硬件功耗 − 软件功耗，仅两者均为实测时显示。 |
| v1.5.1 | Difference Power is explained in the row note, hover panel, detail view and README: the part of hardware power not attributed to the current user's processes — kernel and system daemons, other users' processes (not readable without root), GPU/ANE/DRAM/DCS units that per-process CPU counters do not attribute, and sampling-window differences. | 差值功耗在行内备注、悬停面板、详细参数与 README 中说明：硬件功耗中未归属到当前用户进程的部分——内核与系统守护进程、无权限读取的其他用户进程（免 root 不可读）、每进程 CPU 计数器不归属的 GPU/ANE/DRAM/DCS 单元，以及采样时间窗差异。 |
| v1.5.1 | System Power − Hardware Power is explained too: whole-machine load vs the SoC package; the gap is display, storage, peripherals and board/power-conversion losses outside the package. | 同时说明 系统功耗 − 硬件功耗：整机负载 vs SoC 封装，差额是屏幕、存储、外设以及主板/电源转换损耗等封装外部分。 |
| v1.5.1 | Short notes under the labels of the four power rows: System Power (whole-machine load), Hardware Power (measured SoC package), Software Power (CPU energy attributed to the current user's processes) and Difference Power (hardware not attributed to processes). | 四行功耗标签下新增简短备注：系统功耗（整机负载）、硬件功耗（SoC 封装实测）、软件功耗（已归属当前用户进程的 CPU 能耗）、差值功耗（硬件中未归属到进程的部分）。 |
| v1.5.1 | The four power figures are highlighted: bold 13 pt rounded values, primary labels and semantic tinted capsules (grey / green / blue / purple) matching their icons, standing out from AC adapter output, charger spec and battery charging rows. | 四行功耗数值高亮：13pt 加粗圆体数值、主色标签与各自图标语义协调的浅色胶囊底（灰/绿/蓝/紫），比 AC 适配器输出、充电器规格、电池充电等次要行更醒目。 |
| v1.5.1 | Hover panel and detail view explain Difference Power and the System-vs-Hardware gap in full; the difference row is hidden (never a fake 0 W) when software power is estimated or either side is unavailable. | 悬停面板与详细参数完整解释差值功耗与「系统功耗 − 硬件功耗」；软件为估算或任一侧不可用时隐藏差值行，绝不显示假 0 W。 |
| v1.5.1 | README screenshots regenerated with fictional data only: the battery popover shows System 4.0 W, Hardware 2.0 W, Software 0.5 W and Difference 1.5 W; the hover panels reuse the same 2.0 W / 0.5 W / 1.5 W telemetry. | README 截图仅以虚构数据重渲染：电池供电主界面为系统 4.0 W、硬件 2.0 W、软件 0.5 W、差值 1.5 W；悬停面板沿用同一组 2.0 W / 0.5 W / 1.5 W 遥测。 |
| v1.5.0 | Hardware power: a rootless IOReport reader (AppleCLPC energy counters on macOS 27+, Energy Model fallback) shows the SoC package total and CPU, GPU, ANE, DRAM and DCS rails as measured watts. | 硬件功耗：免 root 的 IOReport 读取（macOS 27+ 用 AppleCLPC 能耗计数器，回退 Energy Model），实测显示 SoC 封装合计与 CPU、GPU、ANE、DRAM、DCS 分项瓦数。 |
| v1.5.0 | The popover shows Hardware Power and Software Power next to the battery-side System Power; the hover panel and detail view explain why the battery-side and hardware totals differ (whole-system load vs SoC package; display, storage and peripherals are not inside the package). | Popover 在电池侧「系统功耗」旁并列显示「硬件功耗」「软件功耗」；悬停面板与详细参数说明电池侧与硬件遥测合计为何不同（整机负载 vs SoC 封装，显示、存储与外设不在封装内）。 |
| v1.5.0 | Software power: per-process CPU energy is read from the kernel's per-process energy counters (`proc_pid_rusage`, `ri_energy_nj`) for the current user's processes; the hover panel lists the top five software power users. | 软件功耗：通过内核每进程能耗计数器（`proc_pid_rusage`、`ri_energy_nj`）读取当前用户进程的 CPU 能耗，悬停面板列出软件功耗前 5 个进程。 |
| v1.5.0 | Measured vs estimated is stated explicitly: measured figures come from hardware energy counters; when the per-process counters are unavailable the list falls back to the CPU-share estimate and is labelled as estimated. | 明确标注「实测」与「估算」：实测来自硬件能耗计数器；每进程计数器不可用时回退为 CPU 占比估算，并标注为估算。 |
| v1.5.0 | Detail view adds "Hardware Power (measured)" and "Software Power" sections with telemetry source, attributed software total and the limits of each figure. | 详细参数新增「硬件功耗（实测）」「软件功耗」分区，写明遥测来源、已归属软件合计与各读数的限制。 |
| v1.5.0 | Power readings refresh every 1 second (was 2 s). | 功率读数刷新周期改为 1 秒（原为 2 秒）。 |
| v1.5.0 | Plugging or unplugging the charger refreshes the power display immediately and restarts the 1-second timer; the old 0.1–5 s coalesced settle sequence is removed. | 插拔电源瞬间立即刷新功率显示并重置 1 秒计时；移除旧的 0.1–5 秒抖动刷新序列。 |
| v1.5.0 | README screenshots regenerated from the real SwiftUI views with fictional data only. | README 截图由真实 SwiftUI 视图以虚构数据重新渲染。 |
| v1.4.8 | Measured SF Symbol painted midpoint is offset onto the icon column's centre line so every row icon shares one centre x, while label text stays left-aligned. | 按 SF Symbol 实际绘制中心校正偏移，所有行图标的绘制墨迹中心落在同一条竖线上，文字列保持左对齐。 |
| v1.4.8 | Fixed the Capsule title rows (Details, Settings) whose icons sat left of the metric rows' centre line because of asymmetric symbol bearings. | 修复「详细参数」「设置」胶囊标题行图标偏左于指标行中心线的问题，原因是符号左右内边距不对称。 |
| v1.4.8 | Detail, settings and top-apps section icons use the same centre-aligned symbol geometry. | 详细参数、设置与耗电前五面板的分区图标统一采用中心线对齐几何。 |
| v1.4.7 | Measured SF Symbol left bearing is trimmed so every row icon's painted left edge starts at one exact x, while label text stays aligned. | 按 SF Symbol 实际绘制左缘裁去内部边距，所有行图标的绘制左缘落在同一条竖线上，文字列保持对齐。 |
| v1.4.7 | Fixed floating icon left edges in the popover (System Power, AC Adapter Output, Charger Spec, Details, battery metrics, Settings) caused by centred icon frames and differing symbol bearings. | 修复弹出层各行图标左缘浮动（系统功耗、AC 适配器输出、充电器规格、详细参数、电量等、设置），原因是图标在固定槽中居中且各符号内边距不同。 |
| v1.4.7 | Detail, settings and top-apps section icons use the same leading-aligned symbol geometry. | 详细参数、设置与耗电前五面板的分区图标统一采用左缘对齐几何。 |
| v1.4.6 | Unified icon and label alignment across the popover, detail, settings and top-apps panels; primary rows keep their capsule background without indenting content. | 弹出层、详细参数、设置与耗电前五面板统一图标与文字左缘；主行保留胶囊底色但不再缩进内容。 |
| v1.4.6 | System Power, Details and Settings rows now align with the rows below them (icon left-aligned, label left-aligned). | 「系统功耗」「详细参数」「设置」行与下方各行图标左对齐、文字左对齐。 |
| v1.4.6 | Detail panel section titles, subheadings and data labels share one text column; capacity and energy rows keep their right-edge alignment. | 详细参数面板分区标题、小标题与数据标签共用同一文字列；容量与能量行右缘仍对齐。 |
| v1.4.6 | Popover header, Details and Settings label text share the metric rows' text column. | 弹出层标题、详细参数与设置行文字与指标行共用同一文字列。 |
| v1.4.5 | System battery symbols by charge level, with optional percentage in the menu bar. | 菜单栏图标跟随系统分档电池样式，可显示电量百分比。 |
| v1.4.5 | Low Power Mode state: amber tint while Low Power Mode is on. | 低电量模式联动：开启时界面呈琥珀色。 |
| v1.4.5 | Liquid Glass on functional-layer controls for macOS 26+, with a translucent material fallback on older systems. | macOS 26+ 功能层控件使用系统液态玻璃，旧系统降级为半透明材质。 |
| v1.4.5 | Settings panel holding menu bar, Low Power Mode and General preferences; opened by hovering the Settings row. | 设置面板集中管理菜单栏、低电量模式与通用偏好；悬停「设置」行展开。 |
| v1.4.5 | Top 5 power users with estimated wattage (CPU share × system power, GPU excluded, not official per-app watts). | 耗电前五 App 及估算功率（CPU 占比 × 系统功率，未计入 GPU，非官方每 App 瓦数）。 |
| v1.4.5 | Capacity (mAh) and energy (Wh) paired on one row: design, full-charge and current. | 容量（mAh）与能量（Wh）同行并排：设计、满充、当前三项。 |
| v1.4.5 | Hover side panels sized to content, vertically aligned with the hovered row, clamped to the visible screen. | 悬停侧边面板按内容自适应尺寸，垂直跟随悬停行并避让屏幕边界。 |
| v1.4.5 | Compact detail panel drops nested backgrounds; capacity and energy columns share one aligned grid. | 紧凑详情面板去除嵌套背景；容量与能量列统一对齐坐标系。 |
| v1.4.5 | Status bar refreshes immediately on AC plug-in even when the rounded watt number is unchanged. | 插电瞬间状态栏立即刷新，整瓦数未变时也重绘。 |
| v1.4.5 | Hover panel maps Details and Settings rows to their own panels; no click required. | 「详细参数」「设置」悬停映射各自面板，无需点击。 |
| v1.4.5 | Hover panel height follows content and stays inside the screen; no 1200pt overflow. | 悬停面板高度随内容自适应且不出屏，消除 1200pt 溢出。 |
| v1.4.5 | Action buttons no longer turn amber on press while Low Power Mode is on. | 低电量模式下操作按钮不再变橙。 |
| v1.4.5 | System Power row uses the same Capsule corners, padding and alignment as the other rows; Chinese localization key fixed. | 系统功耗行圆角、内距与对齐与其他行一致；修正中文本地化 key。 |
| v1.4.5 | Cycle / Design Life expressed in one row (`cycles / design cycles`); no duplicate row. | 「循环 / 设计寿命」单行表达（`当前 / 设计`），不再多列一行。 |
| v1.4.5 | Single-digit watt values use an invisible leading zero for width measurement only; displayed text unchanged. | 个位瓦数仅在测宽时补不可见前导零，显示文字不变。 |
| v1.4.5 | Device Information icon uses a blue semantic colour; scrollbar keeps 20pt from text; capacity/energy right edge aligns with other rows. | 设备信息图标改为蓝色语义色；滚动条距文字 20pt；容量/能量与其余数据右缘齐平。 |
| v1.4.4 | Charger spec row: adapter wattage and description stay on one line in the popover, aligned with the other metrics. | 充电器规格：弹出层里瓦数和适配器描述保持同一行，与其它指标对齐。 |
| v1.4.3 | Menu bar fit: size the status item to the wattage label, keep the open popover anchored when the item moves, and show percent plus watts in the tooltip. Thanks to @yanrui20 for these ideas in PR #15 (this release takes only that status-item slice). | 菜单栏贴合：状态项按功率文字收紧宽度，弹出层开着时跟着按钮移动，悬停显示电量与瓦数。感谢 @yanrui20 在 PR #15 里提出的这些思路（本版只采纳了状态栏这一小块）。 |
| v1.4.2 | Popover dismiss: clicking outside the panel closes it on macOS 15/26 as well (issue #13). | 弹出框收回：点击空白处即可关闭面板（菜单栏应用在 macOS 15/26 上系统 `.transient` 经常不生效；issue #13）。 |
| v1.4.1 | Menu bar label: use the native status item title so wattage no longer jumps after the first refresh or stay emphasized when switching displays. | 菜单栏标签：改用系统状态栏按钮绘制功率数字，避免首次刷新后左右跳动，以及切换屏幕窗口时文字一直处于高亮。 |
| v1.4.0 | System popover: menu bar panel uses a standard `NSPopover` (corners, material and size follow the system). Fixes background/corner glitches when content height changes. | 系统弹出框：菜单栏面板改用标准 `NSPopover`（圆角、材质、尺寸跟系统走），修复内容变高变矮时底色/圆角错位。 |
| v1.3.9 | Supplement time-to-empty: when estimating battery time during AC + battery supplement, use pack outflow only, not full system load (thanks @Collinw24, issue #12). | 补电剩余时间：AC + 电池补电时，自算放空时间只按电池实际放电功率，不再用整机功耗（感谢 @Collinw24，issue #12）。 |
| v1.3.8 | Manufacture date: read explicit `ManufactureDate` from the pack (`YYYY-MM-DD`); stop treating `ManufacturerData` as a week code (thanks @Collinw24, PR #10 / issue #7). | 制造日期：从电池 pack 读取明确的 `ManufactureDate`（`YYYY-MM-DD`），不再把 `ManufacturerData` 当成周次（感谢 @Collinw24，PR #10 / issue #7）。 |
| v1.3.7 | AC power-gap classification: when system load exceeds AC input, only treat the battery as discharging if amperage or BatteryPower shows discharge (issue #8). | AC 功率差判定：系统负载高于 AC 输入时，仅在电流或 BatteryPower 明确显示放电时才判为电池补电（issue #8）。 |
| v1.3.6 | Manufacture date parsing: prefer length-prefixed fields in `ManufacturerData` and reject far-future week codes (issue #7). | 制造日期解析：优先按 `ManufacturerData` 长度前缀字段解析，并拒绝不合理的未来周次（issue #7）。 |
| v1.3.5 | Popover type consistency: battery level and health rows use the same 12pt system font as other metric rows. | Popover 字号统一：电量/健康度行与其它指标行一致使用 12pt 系统字体。 |
| v1.3.4 | Aligned metric bars, shared fixed columns in the detail window (480pt), and a broadly available Cell Data SF Symbol (thanks @YangFong). | 进度条对齐、详细参数统一固定列（480pt）、电芯数据图标改用兼容性更好的 SF Symbol（感谢 @YangFong）。 |
| v1.3.3 | Charge-limit-aware estimates and smarter limit detection (macOS Settings, AlDente, Optimized Charging). | 充电上限感知的预计充满时间与更智能的上限检测。 |
| v1.3.2 | Battery health fix from `BatteryData` on Apple Silicon; compact detail window with aligned bars. | 从 Apple Silicon 的 `BatteryData` 正确读取电池健康；紧凑详细窗口与对齐进度条。 |
| v1.3.1 | Adaptive cell topology detected from IOKit (e.g. 2S2P on Air, 3S2P on Pro). | 从 IOKit 自动识别电芯拓扑（如 Air 的 2S2P、Pro 的 3S2P）。 |
| v1.3.0 | Estimated battery time, Apple Silicon cell data fix, clearer cell balance and detail window polish. | 预估剩余时间、Apple Silicon 电芯数据修复、电芯均衡更清晰与详细参数优化。 |
| v1.2.0 | Redesigned detail window, flat layout, instant menu bar updates after wake, 0 W idle fix, cell balance summary. | 详细参数窗口重设计、平铺布局、休眠唤醒后菜单栏即时刷新、0W idle 修复、电芯压差摘要。 |
