# PowerTop

**[English](README.md)** | **简体中文**

一个简洁轻量的菜单栏应用，实时显示你的 MacBook 正在消耗多少功率。

<p align="center">
  <img src="https://img.shields.io/badge/version-1.5.3-blue" />
  <img src="https://img.shields.io/badge/platform-macOS%2014%2B-blue" />
  <img src="https://img.shields.io/badge/architecture-Apple%20Silicon-green" />
  <img src="https://img.shields.io/badge/license-MIT-orange" />
</p>

> **仅支持 MacBook** — 需要配备内置电池的 Apple Silicon MacBook。

## 终于能看到 MacBook 真实的功耗了

macOS 从来不会直接告诉你「现在系统正在消耗多少瓦」。PowerTop 解决了这个问题。

它把清晰、实时的功率信息放在菜单栏和弹窗里，让你随时知道电脑的用电情况。

## 主要功能

- **菜单栏功率显示（可选）** — 需要时可在菜单栏直接看到 `23W` 这样的实时数字。
- **功率流向图** — 一目了然地看到功率是来自充电器、电池，还是两者同时提供。
- **即时功率数据** — 整机负载、充电器输出、电池充电或放电功率。
- **充电器负载情况** — 显示你的适配器功率以及当前使用率。
- **电池概览** — 快速查看电量、健康度、温度和循环次数。
- **预估剩余时间** — 在 Popover 和详细参数中估算可用时间；支持 macOS 充电上限（80/85/90/95%）及 AlDente 等第三方工具。
- **详细参数窗口** — 自动识别电芯拓扑（如 3S2P）、串联组电压、并联节电流、充电状态与生命周期统计。
- **系统电池图标与百分比** — 菜单栏图标跟随系统分档电池样式，可显示电量百分比。
- **低电量模式联动** — 跟随系统低电量模式，开启时界面变为琥珀色。
- **容量与能量同行** — 设计、当前满充、剩余容量（mAh）与对应的设计、满电、当前总能量（Wh）并排显示。
- **硬件功耗（实测）** — 免 root 通过 IOReport 读取 Apple Silicon 能耗计数器：SoC 封装合计与 CPU、GPU、ANE、DRAM、DCS 分项。在悬停面板中它是电池侧「整机负载」下的从属子项，并说明两者测量点不同导致的差异。
- **软件功耗（可读即实测）** — 用内核每进程能耗计数器测量当前用户各进程的 CPU 能耗，在悬停面板中作为「整机负载」的从属子项展示，并列出软件功耗前 5 个进程；系统与其他用户进程需 root 权限、未计入，GPU 能耗不按进程归属。计数器不可用时回退为「CPU 占比 × 整机负载」估算并明确标注为估算。
- **整机负载与四色子项构成** — Popover 只保留一行高亮的「整机负载」（电池侧遥测，蓝色，无备注）。其悬停面板以整机负载为父行（蓝色），在「构成」小标题与细连接线下缩进展示三个从属子项：**硬件功耗**（绿色，IOReport / AppleCLPC 实测 SoC 封装，或 root powermetrics）、**软件功耗**（靛蓝，内核每进程能耗计数实测的当前用户进程 CPU 能耗；不含 GPU；估算回退时标注）与**差值功耗**（紫色，硬件功耗 − 软件功耗：硬件功耗中未归属到当前用户进程的部分——内核/系统守护进程、其他用户进程、不按进程归属的 GPU/ANE/DRAM/DCS 单元及采样时间窗差异）。四行的图标、标签与 13pt 加粗圆体数值都使用各自的自适应强调色并配同色浅色胶囊底，备注为次要小字。整机负载与硬件功耗之差说明为测量点差：屏幕、存储、外设、主板/电源转换损耗等不在 SoC 封装内。软件为估算或任一侧不可用时隐藏差值功耗，绝不显示假 0 W。
- **高精度能耗（实验性，需要 root，默认关闭）** — 设置面板中的可选开关会安装一个最小的 root LaunchDaemon，每秒运行一次 `powermetrics`，只写入 `/Library/Application Support/PowerTop`。它补充 root 实测的 CPU / GPU / ANE / 组合功耗、E/P 集群频率与活跃驻留，以及每进程 Energy Impact 前 5（含 GPU 时间与唤醒的综合评分，不是瓦数；瓦数按占比估算）。关闭开关会卸载 daemon 及其文件并回退到免 root 读数；限制与具体文件见下文。
- **液态玻璃** — macOS 26 及以上功能层控件使用系统液态玻璃，旧系统降级为半透明材质。
- **1 秒刷新、插拔立即生效** — 功率读数每秒刷新；插拔电源瞬间立即刷新显示，并从该事件重新计时 1 秒周期。
- **设置面板** — 菜单栏、低电量模式与通用设置集中管理；悬停「设置」行即可展开。
- **悬停侧边面板** — 鼠标悬停在 Popover 区域时，侧边自动弹出对应面板，垂直跟随悬停行并避让屏幕边界；指针移入面板不关闭。

### 数据口径

| 读数 | 来源 | 性质 |
|------|------|------|
| 整机负载（电池侧） | `AppleSmartBattery` → `PowerTelemetryData` | macOS 上报的电池侧遥测 |
| 硬件功耗 / SoC 封装合计 + CPU、GPU、ANE、DRAM、DCS | IOReport 能耗计数器：macOS 27+ 用 AppleCLPC，其余用 Energy Model | 实测（累计能量增量 ÷ 实际间隔） |
| 软件功耗 + 前 5 进程 | `proc_pid_rusage` 每进程 CPU 能耗计数器 | 当前用户进程为实测；不可用时回退为「CPU 占比 × 整机负载」估算 |
| 差值功耗 | 硬件功耗 − 软件功耗（仅两者均为实测时） | 派生值：硬件功耗中未归属到当前用户进程的部分 |
| 高精度能耗（实验性，root） | root LaunchDaemon 每秒运行 `powermetrics -f plist`（`cpu_power`、`gpu_power`、`ane_power`、`tasks --show-process-energy`） | root 实测：CPU / GPU / ANE / 组合功耗与 E/P 集群频率/驻留；每任务 Energy Impact 是综合评分而非瓦数，瓦数列为按占比估算 |

两处差值要分清：

- **差值功耗 = 硬件功耗 − 软件功耗**（例如 2.0 W − 0.5 W = 1.5 W）：SoC 封装功耗中未归属到当前用户进程的部分——内核与系统守护进程、免 root 无权限读取的其他用户进程、每进程 CPU 能耗计数器不归属到任何进程的 GPU/ANE/DRAM/DCS 等硬件单元，以及少量采样时间窗差异。只有硬件与软件都为实测时才显示该行；软件为估算或任一侧不可用时隐藏，绝不显示假 0 W。
- **整机负载 − 硬件功耗**（例如 4.0 W − 2.0 W = 2.0 W）：电池侧读数是整机耗电，硬件遥测只覆盖 SoC 封装，差额是封装之外的部分——屏幕、存储、外设，以及主板/电源转换损耗。它不是丢失的功耗。

macOS 27 上公开的 IOReport Energy Model 计数器在没有私有授权时会冻结，所以 PowerTop 改读不受限的 AppleCLPC 计数器。免 root 只能读当前用户进程的能耗，系统与其他用户进程直接排除、不做估算；软件瓦数只含 CPU 能耗。

### 高精度能耗（实验性，需要 root）——默认关闭

设置悬停面板中的可选开关 **高精度能耗（需要 root，实验性）** 用于体验更细的数据，是否保留由你实测后决定。

- **开启** — 打开开关后，macOS 只弹一次管理员授权。PowerTop 会在 `/Library/Application Support/PowerTop/` 安装一个最小的 root LaunchDaemon（`com.powertop.powermetrics-helper`）和一段 shell 循环并加载它。密码在系统自带的弹窗中输入，PowerTop 不会看到也不会保存。
- **运行内容** — helper 每秒运行一次 `/usr/bin/powermetrics -n 1 -i 1000 --samplers cpu_power,gpu_power,ane_power,tasks --show-process-energy -f plist`，原子替换 `/Library/Application Support/PowerTop/powermetrics.plist`，不写其他文件。
- **补充的数据** — root 实测的 CPU / GPU / ANE / 组合功耗替代悬停面板中的硬件功耗子项及其分项，并在悬停面板与设置中明确写「root 实测 · powermetrics（实验性）」；E/P 集群频率与活跃驻留；以及 `tasks` 采样器的每进程 Energy Impact 前 5。Energy Impact 是 powermetrics 覆盖 CPU、GPU 时间与唤醒的综合评分，**不是瓦数**；旁边的瓦数只是按各任务 Energy Impact 占 SoC 组合功耗的比例估算。
- **本机限制（macOS 27.3）** — powermetrics 没有 `memory_power` 采样器，因此 DRAM/DCS 功耗仍来自免 root 遥测并以脚注列出；它不提供 E/P 分核瓦数（只有频率/驻留）；估算覆盖 root 可见的全部进程，不只是当前用户；「软件功耗」子项与其前 5 仍保留内核计数器实测的当前用户 CPU 能耗。powermetrics 自身也说明其功耗值为估算。
- **关闭 / 回退** — 关闭开关会再次请求一次管理员授权，停止并移除 daemon、其 plist 与 `/Library/Application Support/PowerTop`，随后回到免 root 的 IOReport / `proc_pid_rusage` 读数。取消或授权失败会保持原状态与免 root 读数不变，并在设置面板显示提示。
- **退出行为** — launchd 监视用户目录下的标记文件 `~/Library/Application Support/PowerTop/root-mode.active`；退出 PowerTop 会删除该标记，helper 立即停止。daemon 本身保留到下次启动，直到关闭开关才卸载。
- **隐私** — 所有采样只保存在上述两个本地目录，不上传，不保存密码。

数据每秒实时更新；插拔电源瞬间立即刷新功率显示，无需等待下一个刷新周期。

## 为什么用户喜欢用它

- 想知道 MacBook 实际消耗了多少功率
- 想了解自己的充电器在高负载时是否够用
- 想看到电池什么时候在帮忙供电
- 希望有一个简单漂亮的方式查看电池健康和充电行为

它是一个小巧的原生 Mac 应用，只做好一件事 —— 没有多余功能，没有订阅。

## 安装方式

### 下载安装（推荐）

从 [Releases](https://github.com/byteat/PowerTop/releases) 页面下载最新的 `PowerTop.zip`：

1. 解压文件
2. 把 `PowerTop.app` 拖到「应用程序」文件夹
3. 首次启动：右键点击应用 → **打开**（应用未签名）

### 从源码构建

```bash
git clone https://github.com/byteat/PowerTop.git
cd PowerTop
bash build.sh
open build/PowerTop.app
```

## 系统要求

- Apple Silicon MacBook（M 系列芯片）
- macOS 14（Sonoma）或更高版本

## 使用方法

1. 打开 PowerTop，图标会出现在菜单栏。
2. 点击图标即可看到功率流向图和当前各项数据。
3. 在弹窗底部开启「菜单栏显示功率」，即可让功率数值常驻菜单栏。
4. 悬停「整机负载」查看父行与缩进子项（硬件功耗、软件功耗、差值功耗及软件功耗前 5）；悬停「详细参数」查看完整的功率和电池信息；悬停「设置」打开偏好设置。
5. 可选实验功能：悬停「设置」，打开「高精度能耗（需要 root，实验性）」体验 root `powermetrics` 数据；再次关闭即可卸载 helper 并回退免 root 读数。

## 截图展示

以下截图均由真实 SwiftUI 界面渲染，**全部使用虚构测试数据**（示例电池数值、`DEMO-BAT-000001` 假序列号、假芯片名，以及 `ExampleStudio`、`BrowserHelper` 等虚构进程名），不包含真实电池序列号、设备标识、个人账号或本机运行进程列表。

### 主弹出界面

| **主界面 — 电池放电** | **主界面 — AC 充电** |
|----------------------|---------------------|
| <a href="screenshot/popover-main-battery.png" target="_blank"><img src="screenshot/popover-main-battery.png" width="260" alt="主弹出界面（电池放电，虚构数据）"></a> | <a href="screenshot/popover-main-ac-charging.png" target="_blank"><img src="screenshot/popover-main-ac-charging.png" width="260" alt="主弹出界面（AC 充电，虚构数据）"></a> |

### 各悬停侧框

悬停弹出界面的对应区块会展开液态玻璃侧框：悬停「整机负载」→ 父行与缩进的子项：硬件功耗（含分项与遥测来源/限制）、软件功耗、差值功耗及精炼备注，下方是软件功耗前 5，开启实验性 root 模式时还有 root Energy Impact 前 5；悬停详细参数区 → 当前功率（整机负载、充电状态与历史平均）、电池健康、电芯与寿命明细；悬停设置区 → 偏好设置面板（含实验性高精度能耗开关）。

| **详细参数侧框 — 功率与健康** | **详细参数侧框 — 电芯与寿命** |
|------------------------------|------------------------------|
| <a href="screenshot/panel-details-power.png" target="_blank"><img src="screenshot/panel-details-power.png" width="340" alt="详细参数侧框：当前功率与电池健康（虚构数据）"></a> | <a href="screenshot/panel-details-cells.png" target="_blank"><img src="screenshot/panel-details-cells.png" width="340" alt="详细参数侧框：电芯数据、寿命统计与设备信息（虚构数据）"></a> |

| **功耗明细侧框** | **设置侧框** |
|-------------------------|--------------|
| <a href="screenshot/panel-top-processes.png" target="_blank"><img src="screenshot/panel-top-processes.png" width="340" alt="整机负载父行与缩进的硬件/软件/差值功耗子项及软件功耗前 5 侧框（虚构数据）"></a> | <a href="screenshot/panel-settings.png" target="_blank"><img src="screenshot/panel-settings.png" width="340" alt="设置侧框"></a> |

本地可用 `scripts/render-screenshots.sh` 复现：在 `/tmp` 临时目录编译专用渲染器，只使用虚构数据、不读取真实电池或进程信息，结束后自动清理临时文件。

## 更新内容

### v1.5.3

- **主界面只留一行功耗** — Popover 只保留「整机负载」（蓝色强调色、胶囊底、展开箭头），下方不再有描述文本；硬件功耗、软件功耗、差值功耗不再作为平级行出现在主界面。
- **悬停弹窗体现父子层级** — 悬停「整机负载」打开弹窗：整机负载为父行（蓝色），其下「构成」小标题配细连接线，缩进展示三个子项胶囊：硬件功耗（绿色，含 CPU / GPU / ANE / DRAM / DCS 分项）、软件功耗（靛蓝）、差值功耗（紫色）。四行的图标、标签与 13pt 加粗圆体数值都使用各自自适应强调色，备注为次要小字且精炼；从详细参数迁来的遥测来源、实测/估算口径与限制说明保留在对应位置。
- **改名「整机负载」** — 现行界面文案中的「系统功耗」全部改为「整机负载」（英文 Whole-Machine Load）：Popover、悬停弹窗、详细参数、设置、本地化、README 与截图；历史版本说明保留旧称。
- **详细参数继续精简** — 移除「差值功耗」分区；「当前功率」只保留整机负载、充电相关行与历史平均，后续为电池健康、电芯与寿命。三个子项及说明统一只放在悬停弹窗。
- **root 实验模式不变** — 仍默认关闭；开启后悬停弹窗的硬件功耗子项标注「root 实测 · powermetrics（实验性）」，在同一层级内显示 root 功耗分项、E/P 集群频率/驻留与脚注，下方保留 root Energy Impact 前 5。
- **本地化与截图** — 清理死键并补齐中英文案；README 截图仅以虚构数据重渲染（主界面单行；悬停弹窗父行 + 缩进子项；详细参数无子项分区）。

完整版本档案见 [RELEASE_NOTES.md](RELEASE_NOTES.md)。

### v1.5.2

- **四色标签与数值** — 系统功耗（蓝）、硬件功耗（绿）、软件功耗（靛蓝）、差值功耗（紫）四行的图标、标签与 13pt 加粗圆体数值都改用各自强调色，并配同色浅色胶囊底；颜色随亮色、暗色与「增强对比度」自适应。
- **详细参数精简** — 详细参数面板移除「硬件功耗（实测）」「软件功耗」两个分区，保留「差值功耗」分区；遥测来源、实测/估算口径、免 root 限制与测量点说明全部放在「系统功耗」悬停面板。
- **实验性高精度能耗（root）** — 默认关闭；一次管理员授权安装最小 LaunchDaemon，每秒运行 `powermetrics` 且只写 `/Library/Application Support/PowerTop`。补充 root 实测 CPU / GPU / ANE / 组合功耗、E/P 集群频率/驻留与每进程 Energy Impact 前 5（评分非瓦数，瓦数列为按占比估算）。关闭即卸载 daemon 及其文件；取消授权不影响免 root 读数。
- **限制已写入界面与文档** — 本机 powermetrics 不提供 DRAM/DCS 功耗与 E/P 分核瓦数；Energy Impact 是综合评分；估算覆盖 root 可见的全部进程；「软件功耗」行保留当前用户 CPU 能耗实测值。
- **本地化与截图** — 清理死键，新增中英文案；README 截图以虚构数据重渲染（设置面板显示默认关闭的实验开关）。

完整版本档案见 [RELEASE_NOTES.md](RELEASE_NOTES.md)。

### v1.5.1

- **新增「差值功耗」行** — Popover 新增高亮的「差值功耗 / Difference Power」= 硬件功耗 − 软件功耗，仅两者均为实测时显示；说明它是硬件功耗中未归属到当前用户进程的部分（内核/系统守护进程、无 root 不可读的其他用户进程、GPU/ANE/DRAM/DCS、采样时间窗差异）。
- **四行功耗的简短备注** — 系统功耗、硬件功耗、软件功耗、差值功耗标签下各有一行小字备注；系统功耗备注同时说明它与硬件功耗之差是测量点差异（屏幕、存储、外设、主板/电源转换损耗等封装外部分）。
- **功耗数值高亮** — 四行功耗使用 13pt 加粗圆体数值、主色标签与各自图标语义协调的浅色胶囊底（灰/绿/蓝/紫），比 AC 适配器输出、充电器规格、电池充电等次要行更醒目。
- **悬停面板与详细参数** — 完整解释差值功耗与「系统功耗 − 硬件功耗」的构成；README 截图仅以虚构数据重渲染：电池供电主界面为系统 4.0 W、硬件 2.0 W、软件 0.5 W、差值 1.5 W；悬停面板沿用同一组硬件 2.0 W / 软件 0.5 W / 差值 1.5 W 遥测。

完整版本档案见 [RELEASE_NOTES.md](RELEASE_NOTES.md)。

### v1.5.0

- **硬件功耗** — 免 root 的 IOReport 读取（macOS 27+ 用 AppleCLPC，回退 Energy Model），显示 SoC 封装合计与 CPU / GPU / ANE / DRAM / DCS 分项，并与电池侧系统功耗并列、说明差异来源。
- **软件功耗** — 可读时用内核每进程 CPU 能耗计数器（`ri_energy_nj`）替代 CPU 占比估算；悬停面板列出软件功耗前 5，并标注「实测」或「估算」。
- **详细参数** — 新增「硬件功耗（实测）」与「软件功耗」分区，写明来源与限制。
- **刷新逻辑** — 功率读数改为每 1 秒刷新；插拔电源瞬间立即刷新并重置 1 秒计时，移除旧的 0.1–5 秒抖动刷新序列。
- **截图与文档** — README 截图全部以虚构数据重新渲染。

完整版本档案见 [RELEASE_NOTES.md](RELEASE_NOTES.md)。

### v1.4.8

- **图标中心线对齐** — 所有行图标的绘制墨迹中心落在同一条竖线上，文字列保持左对齐。

完整版本档案见 [RELEASE_NOTES.md](RELEASE_NOTES.md)。

### v1.4.7

- **图标左缘严格对齐** — 所有行图标按 SF Symbol 实际绘制左缘裁去内部边距，弹出层、详细参数、设置与耗电前五面板的图标左缘完全一致。

完整版本档案见 [RELEASE_NOTES.md](RELEASE_NOTES.md)。

### v1.4.6

- **标题与图标统一对齐** — 主行与指标行共用同一图标列和文字列；弹出层、详细参数、设置与耗电前五面板的分区标题、小标题和数据标签左缘一致。

完整版本档案见 [RELEASE_NOTES.md](RELEASE_NOTES.md)。

### v1.4.5

- **Apple 风格界面** — 系统电池分档图标、低电量模式琥珀色联动；macOS 26+ 使用系统液态玻璃，旧系统降级半透明材质。
- **设置面板** — 菜单栏、低电量模式与通用设置集中到悬停面板；「详细参数」「设置」两行改为纯展示。
- **耗电前五** — 按 CPU 占比 × 系统功率估算功率，面板内注明估算依据与未计入 GPU 的限制。
- **容量与能量同行** — 设计/满充/剩余容量（mAh）与对应 Wh 能量并排显示；统一行对齐、分隔符居中、分区图标着色。
- **悬停面板** — 按内容自适应尺寸、垂直跟随悬停行并避让屏幕边界；紧凑详情面板去掉嵌套背景。
- **修复** — 插电瞬间状态栏刷新、悬停面板映射与截断、1200pt 溢出、按钮点击变橙、系统功耗行圆角与中文文案。

完整版本档案见 [RELEASE_NOTES.md](RELEASE_NOTES.md)。

### v1.4.4

- **充电器规格** — 弹出层里瓦数和适配器描述保持同一行，与其它指标对齐

### v1.4.3

- **菜单栏贴合** — 状态项按功率文字收紧宽度，弹出层开着时跟着按钮移动，悬停显示电量与瓦数。感谢 @yanrui20 在 [PR #15](https://github.com/kDolphin/PowerTop/pull/15) 里提出的这些思路（本版只采纳了状态栏这一小块）

### v1.4.2

- **弹出框收回** — 点击空白处即可关闭面板（菜单栏应用在 macOS 15/26 上系统 `.transient` 经常不生效；issue #13）

### v1.4.1

- **菜单栏标签** — 改用系统状态栏按钮绘制功率数字，避免首次刷新后左右跳动，以及切换屏幕窗口时文字一直处于高亮

### v1.4.0

- **系统弹出框** — 菜单栏面板改用标准 `NSPopover`（圆角、材质、尺寸跟系统走），修复内容变高变矮时底色/圆角错位。

### v1.3.9

- **补电剩余时间** — AC + 电池补电时，自算放空时间只按电池实际放电功率，不再用整机功耗（感谢 @Collinw24，issue #12）

### v1.3.8

- **制造日期** — 从电池 pack 读取明确的 `ManufactureDate`（`YYYY-MM-DD`），不再把 `ManufacturerData` 当成周次（感谢 @Collinw24，PR #10 / issue #7）

### v1.3.7

- **AC 功率差判定** — 系统负载高于 AC 输入时，仅在电流或 BatteryPower 明确显示放电时才判为电池补电，不再单靠负载差推算补电功率（减轻遥测不同步时的误报；issue #8）

### v1.3.6

- **制造日期解析** — 优先按 `ManufacturerData` 长度前缀字段解析，并拒绝不合理的未来周次（避免部分机型出现如 2035 年第 14 周的错误显示；issue #7）

### v1.3.5

- **Popover 字号统一** — 电量/健康度行与其它指标行一致使用 12pt 系统字体（不再缩字、不再用 rounded 数字）

### v1.3.4

- **进度条对齐** — Popover 电量/健康度行使用固定标签列与图标，中英文下进度条起点一致
- **详细参数排版** — 概览与键值行统一固定标签/进度条列；窗口宽度调整为 480pt
- **电芯数据图标** — 改用兼容性更好的 SF Symbol，避免部分 macOS 版本图标缺失（感谢 @YangFong）

### v1.3.3

- **充电上限感知** — 预计充满时间按实际充电目标计算（macOS 设置、AlDente 或优化充电暂停点），不再一律按 100% 估算
- **更智能的上限检测** — AlDente Pro 开启「使用系统原生上限」时忽略旧配置；仅在优化充电暂停时才采用 `DailyMaxSoc`

### v1.3.2

- **电池健康修复** — 从 `BatteryData` 正确读取设计容量、满充电量与健康度；详细参数概览进度条对齐，容量命名更清晰
- **紧凑详细窗口** — 固定宽度以获得更紧凑的布局

### v1.3.1

- **电芯拓扑自动适配** — 从 IOKit 读取本机实际 S×P 结构（如 Air 的 2S2P、Pro 的 3S2P），不再写死某一种拓扑

### v1.3.0

- **预估剩余时间** — macOS 不再报告 `AvgTimeToEmpty` / `AvgTimeToFull` 时，根据剩余能量与平滑功耗自算放空/充满时间；Popover 与详细参数均可查看
- **电芯数据修复（Apple Silicon）** — 从 IOKit bank/cell 节点读取串联组电压/Qmax 与并联节电流，按本机实际拓扑自动适配
- **电芯均衡更清晰** — 拆分串联组电压均衡与并联节电流均衡
- **详细参数优化** — 修复重复行、制造日期移至设备信息、改进标签说明

### v1.2.0

- 详细参数窗口重设计、平铺布局、休眠唤醒后菜单栏即时刷新、0W idle 修复、电芯压差摘要

[更早版本 →](https://github.com/byteat/PowerTop/releases)

## 许可证

MIT 许可证。详见 [LICENSE](LICENSE)。
