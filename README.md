<div align="center">

# Pippin

**Floating Picture-in-Picture for any window, app, or display on macOS 15+.**

[English](README.md) · [繁體中文](README.zh-TW.md) · [简体中文](README.zh-CN.md)

</div>

---

Pippin lets you pin any live **window**, **application**, or **display** into a clean, hardware-accelerated Picture-in-Picture (PiP) overlay that stays visible across Spaces and full-screen apps. Keep an eye on terminal builds, AI agent progress, web dashboards, or videos while working in another desktop.

## Features

- **Screenshot-Style Hover Highlight Picker** — Press `⌥⌘P` (customizable) from anywhere to highlight windows, applications, or displays right under your cursor. Click once to pin.
- **Floating Glass HUD & Cross-Space Search** — Switch between `Window` (`1`), `App` (`2`), and `Display` (`3`), or press `Tab` to search and pick windows from other Spaces without switching desktops.
- **Multiple Simultaneous PiP Windows** — Pin as many live overlays as you need; new PiP windows automatically arrange into non-overlapping corners.
- **Always Visible Across Spaces & Full-Screen** — Hardware-accelerated `ScreenCaptureKit` + `AVSampleBufferDisplayLayer` rendering keeps text razor-sharp and video smooth on Retina displays.
- **Clean, Distraction-Free Controls** — Borderless rounded overlays with hover-only glass controls:
  - **Double-click** (or click Jump) to jump straight back to the source window
  - **Pause / Freeze** a frame to inspect terminal output or logs
  - **Opacity toggle** (`100%` → `65%` → `35%`)
  - **Aspect-ratio locked resizing** and gentle **edge snapping**
  - **Right-click context menu** for quick actions
- **Invisible by Default** — Runs silently in the background via global shortcut with no Dock icon and an **optional** Menu Bar icon toggle in Settings.

## Requirements

- **macOS 15.0 (Sequoia)** or later
- **Xcode 16+** (to build from source)

## Building from Source

```bash
git clone git@github.com:ctudoudou/Pippin.git
cd Pippin

# Optional: regenerate Xcode project from project.yml (requires xcodegen)
xcodegen generate

# Build with xcodebuild
xcodebuild -project Pippin.xcodeproj -scheme Pippin -configuration Debug build
```

Or simply open `Pippin.xcodeproj` in Xcode and press `⌘R`.

## Keyboard Shortcuts

| Action | Shortcut |
| --- | --- |
| Activate / Cancel Picker | `⌥⌘P` (customizable in Settings) |
| Switch to Window / App / Display mode | `1` / `2` / `3` |
| Toggle All Spaces searchable list | `Tab` |
| Cancel Picker | `Esc` or Right-click |
| Jump back to source window | Double-click PiP window |

## Permissions

- **Screen Recording (Required)** — Used by `ScreenCaptureKit` to capture live frames of your selected window, application, or display.
- **Accessibility (Optional)** — Enables raising a specific window when double-clicking a PiP overlay for multi-window apps. Without it, Pippin gracefully falls back to activating the owning application.

## Architecture

- **Swift 6 + SwiftUI + AppKit** targeting macOS 15.0+
- **ScreenCaptureKit** + **AVSampleBufferDisplayLayer** for low-overhead, Retina-crisp video streaming
- **Carbon `RegisterEventHotKey`** for global shortcut activation without requiring Accessibility or Input Monitoring permissions

## License

MIT
