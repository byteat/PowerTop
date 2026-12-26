# PowerTop

**[English](README.md)** | **简体中文**

一款轻量 macOS 菜单栏应用，实时查看 MacBook 当前的耗电情况。

<p align="center">
  <img src="https://img.shields.io/badge/version-1.0.0-blue" />
  <img src="https://img.shields.io/badge/platform-macOS%2014%2B-blue" />
  <img src="https://img.shields.io/badge/architecture-Apple%20Silicon-green" />
  <img src="https://img.shields.io/badge/license-MIT-orange" />
</p>

## 核心功能

- **实时功率一眼可见** — 可选在菜单栏显示瓦数与电量百分比；每秒刷新，插拔电源立即更新。
- **供电与功耗流向** — 一眼看清当前由充电器、电池还是两者同时供电，以及适配器输入、电池充电或放电功率与整机总负载。
- **功耗分项查看** — 整机负载拆分为硬件功耗、软件功耗、差值功耗与封装外各项。
- **进程功耗排行** — 查看最耗电的进程及其估算功率。
- **充电器与电池信息** — 充电器功率与负载率、电量、健康度、温度、循环次数、充电上限，以及预计剩余或充满时间。
- **电芯与寿命数据** — 电芯组合与逐节读数，容量（mAh）与能量（Wh）并排展示，以及寿命统计。
- **低电量模式提醒** — 跟随系统低电量模式，开启时界面提示变为琥珀色。
- **Liquid Glass 外观** — macOS 26 及以上使用系统 Liquid Glass 效果，旧系统回退为半透明材质。

## 高精度能耗（实验性）

默认关闭，可在设置中开启，需一次管理员授权。开启后补充更高精度的功耗读数与覆盖全部进程的能耗估算。这些数值属于估算结果，不是精确电表读数。关闭后会卸载后台服务并恢复常规读数。

## 安装方式

### 下载安装（推荐）

从 [v1.0.0](https://github.com/byteat/PowerTop/releases/tag/v1.0.0) 下载 `PowerTop.zip`（[直接下载](https://github.com/byteat/PowerTop/releases/download/v1.0.0/PowerTop.zip)）：

1. 解压文件。
2. 把 `PowerTop.app` 拖入「应用程序」文件夹。
3. 首次启动：右键点击应用 → **打开**（应用未签名）。

### 从源码构建

```bash
git clone https://github.com/byteat/PowerTop.git
cd PowerTop
bash build.sh
open build/PowerTop.app
```

## 系统要求

- 搭载 Apple 芯片并内置电池的 MacBook
- macOS 14 或更高版本

## 使用方法

1. 点击菜单栏中的 PowerTop 图标打开主面板。
2. 悬停「整机负载」查看功耗分项，悬停「详细参数」查看电池健康与电芯数据。
3. 悬停「设置」调整菜单栏选项、登录自启或高精度能耗；「退出」在主面板底部。

## 截图展示

| **主界面 — 电池供电** | **主界面 — 外接电源** |
|----------------------|----------------------|
| <a href="screenshot/popover-main-battery.png" target="_blank"><img src="screenshot/popover-main-battery.png" width="260" alt="电池供电主界面"></a> | <a href="screenshot/popover-main-ac-charging.png" target="_blank"><img src="screenshot/popover-main-ac-charging.png" width="260" alt="外接电源主界面"></a> |

| **功耗分项面板** | **设置面板** |
|------------------|--------------|
| <a href="screenshot/panel-top-processes.png" target="_blank"><img src="screenshot/panel-top-processes.png" width="340" alt="功耗分项悬停面板"></a> | <a href="screenshot/panel-settings.png" target="_blank"><img src="screenshot/panel-settings.png" width="340" alt="设置悬停面板"></a> |

| **详细参数 — 功耗与健康** | **详细参数 — 电芯与寿命** |
|--------------------------|--------------------------|
| <a href="screenshot/panel-details-power.png" target="_blank"><img src="screenshot/panel-details-power.png" width="340" alt="详细参数面板：功耗与电池健康"></a> | <a href="screenshot/panel-details-cells.png" target="_blank"><img src="screenshot/panel-details-cells.png" width="340" alt="详细参数面板：电芯数据与寿命统计"></a> |

截图均使用示例数据。更新说明与后续版本见 [Releases](https://github.com/byteat/PowerTop/releases)。

## 许可证

MIT 许可证。详见 [LICENSE](LICENSE)。
