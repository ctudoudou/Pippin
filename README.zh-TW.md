<div align="center">

<img src="docs/assets/icon.png" width="96" height="96" alt="Pippin Icon" />

# Pippin

**專為 macOS 15+ 打造的現代化桌面畫中畫（Picture-in-Picture）工具。**

[![macOS 15+](https://img.shields.io/badge/macOS-15.0%2B-0A84FF?style=flat-square&logo=apple&logoColor=white)](https://github.com/ctudoudou/Pippin/releases)
[![Universal](https://img.shields.io/badge/Arch-Universal%20(arm64%20%2B%20x86__64)-5856D6?style=flat-square)](https://github.com/ctudoudou/Pippin/releases)
[![Swift 6](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Release](https://img.shields.io/github/v/release/ctudoudou/Pippin?style=flat-square&color=30D158)](https://github.com/ctudoudou/Pippin/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-gray?style=flat-square)](LICENSE)

[官方網站](https://pippin-web.potato-cao20.workers.dev) · [English](README.md) · [繁體中文](README.zh-TW.md) · [简体中文](README.zh-CN.md)

<br />

<img src="docs/assets/pippin-demo.gif" width="840" alt="Pippin 宣傳動畫 — 高亮選取、生成畫中畫、跨桌面常駐" />

*按下 `⌥⌘P` 即時高亮選取視窗、應用程式、螢幕或局部區域，生成懸浮畫中畫，切換到其他桌面或全螢幕應用依然一目了然。*

</div>

---

## 核心特色

| 功能 | 說明 |
| --- | --- |
| **聚光燈高亮選取器** | 在任意畫面按下全域快捷鍵 `⌥⌘P`（可自訂），游標移過即時高亮目標，搭配底部毛玻璃懸浮 HUD。 |
| **局部區域框選（`4`）** | 拖曳框選螢幕或應用程式的局部範圍（如終端機進度列）；框在單一視窗內時自動綁定該視窗，移動或切換桌面仍持續追蹤。 |
| **跨桌面搜尋（`Tab`）** | 無須切換 Space，直接搜尋並釘選其他桌面中的視窗。 |
| **同時開啟多個畫中畫** | 支援同時懸浮多個目標，新視窗自動錯開四角排列，互不遮擋。 |
| **零拷貝 `IOSurface` 引擎** | GPU 直出渲染 + 自適應 Retina 解析度，文字銳利、影片流暢、極低 CPU 與記憶體佔用。 |
| **順手直覺的操作** | 任意位置拖曳移動、右下角鎖比例順滑縮放、螢幕邊緣輕磁吸、透明度切換（`100% / 65% / 35%`）、暫停凍結畫面、右鍵選單與**雙擊跳回原視窗**。 |
| **預設無感常駐** | 不佔 Dock，選單列圖示預設隱藏（可在設定自由開啟），純靠快捷鍵隨叫隨到。 |
| **內建 9 種語言** | English、简体中文、繁體中文、日本語、한국어、Deutsch、Français、Español、Português，支援免重啟即時切換。 |

## 下載安裝

前往 [**GitHub Releases**](https://github.com/ctudoudou/Pippin/releases/latest) 下載最新版本：

- **`Pippin-v0.2.0-universal.zip`** *（推薦）* — 通用雙架構（支援 Apple Silicon 與 Intel Mac）
- **`Pippin-v0.2.0-arm64.zip`** — Apple Silicon（M1 / M2 / M3 / M4+）
- **`Pippin-v0.2.0-x86_64.zip`** — Intel Mac

> **首次開啟提示**：由於公開釋出版尚未經 Apple 公證，解壓後將 `Pippin.app` 拖入「應用程式」資料夾，若系統提示無法驗證，執行 `xattr -cr /Applications/Pippin.app` 後即可正常開啟。

## 快捷鍵一覽

| 操作 | 快捷鍵 |
| --- | --- |
| 喚起 / 取消選取器 | `⌥⌘P` *（可在設定中自訂）* |
| 切換模式：視窗 / 應用 / 螢幕 / 區域 | `1` / `2` / `3` / `4` |
| 開關「全部桌面」搜尋清單 | `Tab` |
| 取消選取 | `Esc` 或滑鼠右鍵 |
| 跳回原視窗 | 雙擊畫中畫視窗 |

## 從原始碼建置

需要 **macOS 15.0 (Sequoia)+** 與 **Xcode 16+**。

```bash
git clone https://github.com/ctudoudou/Pippin.git
cd Pippin

# 選用：由 project.yml 重新產生 Xcode 專案（需安裝 xcodegen）
xcodegen generate

# 建置 Universal Release（arm64 + x86_64）
xcodebuild -project Pippin.xcodeproj -scheme Pippin -configuration Release ONLY_ACTIVE_ARCH=NO ARCHS="arm64 x86_64" build
```

或直接以 Xcode 開啟 `Pippin.xcodeproj` 按 `⌘R` 執行。

## 權限與注意事項

- **螢幕錄製（必要）** — 供 `ScreenCaptureKit` 即時擷取畫面。
- **輔助使用（選用）** — 用於雙擊畫中畫時精準將多視窗應用的特定視窗置前。
- **Safari 與受保護影片** — macOS 會在切換桌面時暫停背景 Safari 硬體影片層渲染（且系統會屏蔽 DRM 加密影片）。偵測到黑畫面時，Pippin 會自動保留最後一幀直到返回原桌面。

## 授權條款

MIT
