# Changelog

All notable changes to **Pippin** will be documented in this file.

## [0.2.1] - 2026-12-22

### Fixed
- **Prevent False "System Paused Rendering" on Pure-Black Terminals**: Restricted the inactive-Space pitch-black frame guard to apps known to suspend hardware video compositing (`Safari`, `Safari Technology Preview`, `Safari WebApp`, `Apple TV`, `QuickTime Player`), eliminating false freezes and pause banners on dark/pure-black terminals such as iTerm2 and Terminal.
- **Tightened Black-Frame Probe**: Upgraded pixel sampling from a `3×3` (9-point) grid to a denser `5×5` (25-point) grid with stricter luminance threshold (`≤ 1`) to reduce false positives on dark browser pages.

## [0.2.0] - 2026-12-17

### Added
- **Drag-to-Crop Region Mode (`4`)**: Drag any rectangle on screen to pin part of a window or display. Regions drawn inside a single window automatically stay bound to that window across Spaces and moves.
- **Zero-Copy `IOSurface` Capture Engine**: Direct GPU `IOSurface -> CALayer` rendering with adaptive Retina resolution matching the PiP window size and `ignoreShadowsSingleWindow`.
- **Safari Inactive-Space Guard**: Detects pitch-black suspended frames when switching Spaces and preserves the last valid frame with a subtle status indicator.
- **9 Built-In Languages**: Live hot-switching across System Default, English, 简体中文, 繁體中文, 日本語, 한국어, Deutsch, Français, Español, and Português.
- **Universal Binary Distribution**: Pre-built `universal` (`arm64` + `x86_64`), `arm64`, and `x86_64` releases on GitHub Releases.
- **Official Landing Page**: Interactive macOS showcase deployed at [pippin.tdzero.com](https://pippin.tdzero.com).

### Improved
- Compact, zero-waste native macOS grouped Settings window and refined glassmorphic app icon.
- Native AppKit screen-space bottom-right resize grip with smooth aspect-locked scaling.
- Authoritative ScreenCaptureKit permission verification to avoid stale permission prompts.

## [0.1.0] - 2026-12-16

### Added
- Initial macOS 15+ release with screenshot-style hover highlight picker (`Window`, `App`, `Display`), floating glass HUD, and cross-Space `All Spaces` search (`Tab`).
- Multiple simultaneous Picture-in-Picture overlays visible across Spaces and full-screen apps.
- Global hotkey activation (`⌥⌘P`, customizable), optional Menu Bar icon, Launch at Login, opacity cycling, frame pause, edge snapping, and double-click jump back to source.
