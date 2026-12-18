<div align="center">

<img src="docs/assets/icon.png" width="96" height="96" alt="Pippin Icon" />

# Pippin

**Floating Picture-in-Picture for any window, app, display, or region on macOS 15+.**

[![macOS 15+](https://img.shields.io/badge/macOS-15.0%2B-0A84FF?style=flat-square&logo=apple&logoColor=white)](https://github.com/ctudoudou/Pippin/releases)
[![Universal](https://img.shields.io/badge/Arch-Universal%20(arm64%20%2B%20x86__64)-5856D6?style=flat-square)](https://github.com/ctudoudou/Pippin/releases)
[![Swift 6](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Release](https://img.shields.io/github/v/release/ctudoudou/Pippin?style=flat-square&color=30D158)](https://github.com/ctudoudou/Pippin/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-gray?style=flat-square)](LICENSE)

[Website](https://pippin-web.potato-cao20.workers.dev) · [English](README.md) · [繁體中文](README.zh-TW.md) · [简体中文](README.zh-CN.md)

<br />

<img src="docs/assets/pippin-demo.gif" width="840" alt="Pippin Demo Animation — Highlight, Pin, and Follow Across Spaces" />

*Press `⌥⌘P` to highlight any window, pin it into a floating Picture-in-Picture overlay, and keep watching live progress as you swipe to another Space.*

</div>

---

## Why Pippin?

When working across multiple macOS Spaces or full-screen apps, you constantly need to keep an eye on something running elsewhere — terminal builds, AI agent progress, live logs, dashboards, or videos.

**Pippin** turns any live **window**, **application**, **display**, or **cropped region** into an ultra-lightweight, zero-copy GPU floating overlay that follows you across every Space and full-screen app.

## Features

| Feature | Details |
| --- | --- |
| **Spotlight Hover Picker** | Press `⌥⌘P` (customizable) from anywhere to highlight windows, apps, or displays under your cursor with a native frosted-glass HUD. |
| **Drag-to-Crop Region (`4`)** | Drag any rectangle on screen to pin just a portion of an app (e.g. terminal tail or progress bar) — automatically tracks the window even if moved or on another Space. |
| **Cross-Space Search (`Tab`)** | Browse and search windows across **all Spaces** without switching desktops. |
| **Multiple PiP Overlays** | Pin as many live overlays simultaneously as you need; new windows auto-arrange in corners without overlapping. |
| **Zero-Copy `IOSurface` Engine** | Direct GPU `IOSurface → CALayer` rendering with adaptive Retina resolution — razor-sharp text, smooth video, minimal CPU & memory. |
| **Effortless Controls** | Drag anywhere to move, smooth aspect-locked bottom-right resize grip, gentle edge snapping, opacity toggle (`100% / 65% / 35%`), pause/freeze frame, right-click menu, and **double-click to jump back** to the source window. |
| **Invisible by Default** | No Dock icon, optional Menu Bar icon in Settings — lives quietly via global shortcut. |
| **9 Languages Built-In** | English, 简体中文, 繁體中文, 日本語, 한국어, Deutsch, Français, Español, Português — instant hot-switching without restart. |

## Download

Grab the latest pre-built macOS app from [**GitHub Releases**](https://github.com/ctudoudou/Pippin/releases/latest):

- **`Pippin-v0.2.0-universal.zip`** *(Recommended)* — Native Universal binary for Apple Silicon & Intel Macs
- **`Pippin-v0.2.0-arm64.zip`** — Apple Silicon (M1 / M2 / M3 / M4+)
- **`Pippin-v0.2.0-x86_64.zip`** — Intel Mac

> **First Launch Note:** Because public releases are currently ad-hoc signed, unzip `Pippin.app` into `/Applications` and run `xattr -cr /Applications/Pippin.app` if macOS Gatekeeper prompts on first launch.

## Keyboard Shortcuts

| Action | Shortcut |
| --- | --- |
| Activate / Cancel Picker | `⌥⌘P` *(customizable in Settings)* |
| Switch mode: Window / App / Display / Region | `1` / `2` / `3` / `4` |
| Toggle **All Spaces** searchable list | `Tab` |
| Cancel Picker | `Esc` or Right-click |
| Jump back to source window | Double-click PiP window |

## Building from Source

Requires **macOS 15.0 (Sequoia)+** and **Xcode 16+**.

```bash
git clone https://github.com/ctudoudou/Pippin.git
cd Pippin

# Optional: regenerate Pippin.xcodeproj from project.yml (requires xcodegen)
xcodegen generate

# Build Universal Release binary (arm64 + x86_64)
xcodebuild -project Pippin.xcodeproj -scheme Pippin -configuration Release ONLY_ACTIVE_ARCH=NO ARCHS="arm64 x86_64" build
```

Or open `Pippin.xcodeproj` in Xcode and press `⌘R`.

## Permissions & Notes

- **Screen Recording (Required)** — Used by `ScreenCaptureKit` to capture live frames.
- **Accessibility (Optional)** — Enables raising the exact window of multi-window apps on double-click.
- **Safari & DRM Video** — macOS suspends hardware video compositing for Safari windows on inactive Spaces (and blocks DRM streams). Pippin automatically preserves the last valid frame instead of flashing black until you return.

## License

MIT
