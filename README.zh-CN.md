<div align="center">

<img src="docs/assets/icon.png" width="96" height="96" alt="Pippin Icon" />

# Pippin

**专为 macOS 15+ 打造的现代化桌面画中画（Picture-in-Picture）工具。**

[![macOS 15+](https://img.shields.io/badge/macOS-15.0%2B-0A84FF?style=flat-square&logo=apple&logoColor=white)](https://github.com/ctudoudou/Pippin/releases)
[![Universal](https://img.shields.io/badge/Arch-Universal%20(arm64%20%2B%20x86__64)-5856D6?style=flat-square)](https://github.com/ctudoudou/Pippin/releases)
[![Swift 6](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Release](https://img.shields.io/github/v/release/ctudoudou/Pippin?style=flat-square&color=30D158)](https://github.com/ctudoudou/Pippin/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-gray?style=flat-square)](LICENSE)

[官方网站](https://pippin-web.potato-cao20.workers.dev) · [English](README.md) · [繁體中文](README.zh-TW.md) · [简体中文](README.zh-CN.md)

<br />

<img src="docs/assets/pippin-demo.gif" width="840" alt="Pippin 宣传动画 — 高亮选取、生成画中画、跨桌面常驻" />

*按下 `⌥⌘P` 实时高亮选取窗口、应用、屏幕或局部区域，生成悬浮画中画，切换到其他桌面或全屏应用依然一目了然。*

</div>

---

## 核心特性

| 特性 | 说明 |
| --- | --- |
| **聚光灯高亮选取器** | 在任意界面按下全局快捷键 `⌥⌘P`（可自定义），鼠标滑过实时高亮目标，搭配底部毛玻璃悬浮 HUD。 |
| **局部区域框选（`4`）** | 拖拽框选屏幕或应用的局部区域（如终端进度条、日志末尾）；框在单个窗口内时自动绑定该窗口，移动或切桌面仍持续追踪。 |
| **跨桌面搜索（`Tab`）** | 无需切换 Space，直接搜索并钉住其他桌面中的窗口。 |
| **支持多个画中画** | 可同时悬浮多个目标，新窗口自动错开四角排布，互不遮挡。 |
| **零拷贝 `IOSurface` 引擎** | GPU 直出渲染 + 自适应 Retina 分辨率，文字清晰锐利、视频流畅、极低 CPU 与内存占用。 |
| **顺手直觉的操作** | 任意位置拖动移动、右下角锁比例顺滑缩放、屏幕边缘轻磁吸、透明度切换（`100% / 65% / 35%`）、暂停冻结画面、右键菜单及**双击跳回原窗口**。 |
| **默认无感常驻** | 不占 Dock，菜单栏图标默认隐藏（可在设置自由开启），纯粹靠快捷键随叫随到。 |
| **内置 9 种语言** | English、简体中文、繁體中文、日本語、한국어、Deutsch、Français、Español、Português，支持免重启热切换。 |

## 下载安装

前往 [**GitHub Releases**](https://github.com/ctudoudou/Pippin/releases/latest) 下载最新版本：

- **`Pippin-v0.2.0-universal.zip`** *（推荐）* — 通用双架构（同时原生支持 Apple Silicon 与 Intel Mac）
- **`Pippin-v0.2.0-arm64.zip`** — Apple Silicon（M1 / M2 / M3 / M4+）
- **`Pippin-v0.2.0-x86_64.zip`** — Intel Mac

> **首次打开提示**：公开版本目前采用本地签名（未经 Apple 付费公证），解压将 `Pippin.app` 拖入「应用程序」后，若系统提示无法验证开发者，执行 `xattr -cr /Applications/Pippin.app` 即可正常打开。

## 快捷键一览

| 操作 | 快捷键 |
| --- | --- |
| 唤起 / 取消选取器 | `⌥⌘P` *（可在设置中自定义）* |
| 切换模式：窗口 / 应用 / 屏幕 / 区域 | `1` / `2` / `3` / `4` |
| 开关「全部桌面」搜索列表 | `Tab` |
| 取消选取 | `Esc` 或鼠标右键 |
| 跳回原窗口 | 双击画中画窗口 |

## 从源码构建

需要 **macOS 15.0 (Sequoia)+** 与 **Xcode 16+**。

```bash
git clone https://github.com/ctudoudou/Pippin.git
cd Pippin

# 可选：通过 project.yml 重新生成 Xcode 工程（需安装 xcodegen）
xcodegen generate

# 构建 Universal Release（arm64 + x86_64）
xcodebuild -project Pippin.xcodeproj -scheme Pippin -configuration Release ONLY_ACTIVE_ARCH=NO ARCHS="arm64 x86_64" build
```

或者直接用 Xcode 打开 `Pippin.xcodeproj` 并按 `⌘R` 运行。

## 权限与说明

- **屏幕录制（必需）** — 供 `ScreenCaptureKit` 实时捕获画面。
- **辅助功能（可选）** — 用于双击画中画时精准将多窗口应用的特定窗口置前。
- **Safari 与受保护视频** — macOS 会在切换桌面时暂停后台 Safari 硬件视频层渲染（且系统会屏蔽 DRM 加密视频）。检测到黑屏帧时，Pippin 会自动保留最后一帧直到切回原桌面。

## 开源协议

MIT
