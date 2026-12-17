import Foundation
import Observation

enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case system
    case english = "en"
    case simplifiedChinese = "zh-Hans"
    case traditionalChinese = "zh-Hant"

    var id: String { rawValue }

    @MainActor
    var nativeLabel: String {
        switch self {
        case .system: return L10n.shared.t(.languageSystem)
        case .english: return "English"
        case .simplifiedChinese: return "简体中文"
        case .traditionalChinese: return "繁體中文"
        }
    }

    var resolvedCode: String {
        switch self {
        case .english: return "en"
        case .simplifiedChinese: return "zh-Hans"
        case .traditionalChinese: return "zh-Hant"
        case .system:
            let preferred = Locale.preferredLanguages.first ?? "en"
            if preferred.hasPrefix("zh-Hant") || preferred.hasPrefix("zh-TW") || preferred.hasPrefix("zh-HK") || preferred.hasPrefix("zh-MO") {
                return "zh-Hant"
            } else if preferred.hasPrefix("zh") {
                return "zh-Hans"
            }
            return "en"
        }
    }
}

enum L10nKey {
    // Sidebar & Tabs
    case tabGeneral
    case tabPiP
    case tabPermissions

    // General Settings
    case sectionShortcut
    case activatePickerTitle
    case activatePickerSubtitle
    case pressShortcutPrompt
    case sectionInterface
    case languageTitle
    case languageSystem
    case showMenuBarTitle
    case showMenuBarSubtitle
    case launchAtLoginTitle
    case launchAtLoginSubtitle

    // PiP Settings
    case sectionBehavior
    case edgeSnappingTitle
    case edgeSnappingSubtitle
    case frameRateTitle
    case frameRateSubtitle
    case previewTitle
    case previewSubtitle
    case pickSourceAction
    case closeAllPiP
    case quitPippin

    // Permissions
    case screenRecordingTitle
    case screenRecordingGranted
    case screenRecordingNeeded
    case accessibilityTitle
    case accessibilitySubtitle
    case statusAllowed
    case buttonGrant
    case buttonOpenSettings
    case safariNoticeTitle
    case safariNoticeBody

    // Picker & HUD
    case modeWindow
    case modeApp
    case modeDisplay
    case allSpaces
    case searchPlaceholder
    case noMatches
    case clickToPin
    case settingsTooltip
    case cancelTooltip
    case allSpacesTooltip
    case applicationSubtitle

    // PiP Controls & Status
    case pausedBadge
    case jumpToSource
    case jumpToSourceHint
    case pauseFrame
    case resumeFrame
    case cycleOpacity
    case closePiP
    case closeAllPiPWindows
    case dragToResize
    case closeButton
    case inactiveSpaceVideoHint
    case appClosedMessage

    // Menu Bar
    case menuPickSource
    case menuCloseAll
    case menuSettings
    case menuQuit
}

@MainActor
@Observable
final class L10n {
    static let shared = L10n()

    private static let storageKey = "pippin.language"

    var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: Self.storageKey)
        }
    }

    private init() {
        if let raw = UserDefaults.standard.string(forKey: Self.storageKey),
           let saved = AppLanguage(rawValue: raw) {
            self.language = saved
        } else {
            self.language = .system
        }
    }

    func t(_ key: L10nKey) -> String {
        switch language.resolvedCode {
        case "zh-Hans": return zhHans(key)
        case "zh-Hant": return zhHant(key)
        default: return en(key)
        }
    }

    // MARK: - English
    private func en(_ key: L10nKey) -> String {
        switch key {
        case .tabGeneral: return "General"
        case .tabPiP: return "Picture-in-Picture"
        case .tabPermissions: return "Permissions"

        case .sectionShortcut: return "Shortcut"
        case .activatePickerTitle: return "Select Screen Target"
        case .activatePickerSubtitle: return "Highlight a window, app, or display from anywhere"
        case .pressShortcutPrompt: return "Press shortcut…"
        case .sectionInterface: return "Interface & Startup"
        case .languageTitle: return "Language"
        case .languageSystem: return "System Default"
        case .showMenuBarTitle: return "Show Menu Bar Icon"
        case .showMenuBarSubtitle: return "Optional — Pippin runs quietly via shortcut by default"
        case .launchAtLoginTitle: return "Launch at Login"
        case .launchAtLoginSubtitle: return "Start automatically when you sign in"

        case .sectionBehavior: return "Floating Window"
        case .edgeSnappingTitle: return "Snap to Screen Edges"
        case .edgeSnappingSubtitle: return "Gently dock PiP windows near corners and edges"
        case .frameRateTitle: return "Capture Frame Rate"
        case .frameRateSubtitle: return "30 fps balances smoothness and battery; 60 fps for video"
        case .previewTitle: return "Live Preview"
        case .previewSubtitle: return "Drag anywhere to move · Double-click to jump back"
        case .pickSourceAction: return "Select Window…"
        case .closeAllPiP: return "Close All"
        case .quitPippin: return "Quit Pippin"

        case .screenRecordingTitle: return "Screen Recording"
        case .screenRecordingGranted: return "Granted — ready to capture"
        case .screenRecordingNeeded: return "Required to capture windows, apps, and displays"
        case .accessibilityTitle: return "Accessibility"
        case .accessibilitySubtitle: return "Optional — raises the exact window on double-click"
        case .statusAllowed: return "Allowed"
        case .buttonGrant: return "Grant"
        case .buttonOpenSettings: return "Open Settings"
        case .safariNoticeTitle: return "Note on Safari & DRM Video"
        case .safariNoticeBody: return "macOS suspends hardware video rendering for Safari windows on inactive Spaces (and blacks out DRM streams). Pippin preserves the last frame until you return."

        case .modeWindow: return "Window"
        case .modeApp: return "App"
        case .modeDisplay: return "Display"
        case .allSpaces: return "All Spaces"
        case .searchPlaceholder: return "Search across all Spaces…"
        case .noMatches: return "No matching items"
        case .clickToPin: return "Click to pin"
        case .settingsTooltip: return "Settings"
        case .cancelTooltip: return "Cancel (Esc)"
        case .allSpacesTooltip: return "Browse windows across all Spaces (Tab)"
        case .applicationSubtitle: return "Application"

        case .pausedBadge: return "PAUSED"
        case .jumpToSource: return "Jump to Source"
        case .jumpToSourceHint: return "Jump to Source (Double-click)"
        case .pauseFrame: return "Pause Frame"
        case .resumeFrame: return "Resume"
        case .cycleOpacity: return "Opacity"
        case .closePiP: return "Close"
        case .closeAllPiPWindows: return "Close All PiP Windows"
        case .dragToResize: return "Drag to resize"
        case .closeButton: return "Close"
        case .inactiveSpaceVideoHint: return "Video suspended on inactive Space"
        case .appClosedMessage: return "Source closed."

        case .menuPickSource: return "Select Window to Pin…"
        case .menuCloseAll: return "Close All PiP Windows"
        case .menuSettings: return "Settings…"
        case .menuQuit: return "Quit Pippin"
        }
    }

    // MARK: - Simplified Chinese (简体中文)
    private func zhHans(_ key: L10nKey) -> String {
        switch key {
        case .tabGeneral: return "通用"
        case .tabPiP: return "画中画"
        case .tabPermissions: return "权限"

        case .sectionShortcut: return "快捷键"
        case .activatePickerTitle: return "唤起选取器"
        case .activatePickerSubtitle: return "在任意桌面高亮选取窗口、应用或屏幕"
        case .pressShortcutPrompt: return "请按下快捷键…"
        case .sectionInterface: return "界面与启动"
        case .languageTitle: return "语言"
        case .languageSystem: return "跟随系统"
        case .showMenuBarTitle: return "显示菜单栏图标"
        case .showMenuBarSubtitle: return "可选 — 默认完全隐身，仅靠快捷键唤起"
        case .launchAtLoginTitle: return "开机自动启动"
        case .launchAtLoginSubtitle: return "登录 macOS 时自动在后台运行"

        case .sectionBehavior: return "悬浮窗行为"
        case .edgeSnappingTitle: return "屏幕边缘磁吸"
        case .edgeSnappingSubtitle: return "靠近屏幕边角时自动轻柔贴合"
        case .frameRateTitle: return "捕获帧率"
        case .frameRateSubtitle: return "30 fps 兼顾流畅与省电，观看视频可选 60 fps"
        case .previewTitle: return "交互预览"
        case .previewSubtitle: return "按住任意位置拖动 · 双击画面跳回原窗口"
        case .pickSourceAction: return "选取画面…"
        case .closeAllPiP: return "全部关闭"
        case .quitPippin: return "退出 Pippin"

        case .screenRecordingTitle: return "屏幕录制"
        case .screenRecordingGranted: return "已授权 — 可正常捕获画面"
        case .screenRecordingNeeded: return "必需 — 用于捕获窗口、应用与屏幕画面"
        case .accessibilityTitle: return "辅助功能"
        case .accessibilitySubtitle: return "可选 — 双击画中画时精准置前多窗口应用的特定窗口"
        case .statusAllowed: return "已开启"
        case .buttonGrant: return "去授权"
        case .buttonOpenSettings: return "打开设置"
        case .safariNoticeTitle: return "关于 Safari 与受保护视频"
        case .safariNoticeBody: return "macOS 会在切换桌面时暂停后台 Safari 硬件视频层渲染（且系统会屏蔽 DRM 加密视频）。发生黑屏帧时，Pippin 会自动保留最后一帧画面。"

        case .modeWindow: return "窗口"
        case .modeApp: return "应用"
        case .modeDisplay: return "屏幕"
        case .allSpaces: return "全部桌面"
        case .searchPlaceholder: return "搜索所有桌面中的目标…"
        case .noMatches: return "没有匹配的结果"
        case .clickToPin: return "点击钉住"
        case .settingsTooltip: return "设置"
        case .cancelTooltip: return "取消 (Esc)"
        case .allSpacesTooltip: return "浏览其他桌面中的窗口 (Tab)"
        case .applicationSubtitle: return "应用程序"

        case .pausedBadge: return "已暂停"
        case .jumpToSource: return "跳回原窗口"
        case .jumpToSourceHint: return "跳回原窗口（双击画面）"
        case .pauseFrame: return "暂停画面"
        case .resumeFrame: return "恢复实时画面"
        case .cycleOpacity: return "透明度"
        case .closePiP: return "关闭"
        case .closeAllPiPWindows: return "关闭全部画中画"
        case .dragToResize: return "拖拽调整大小"
        case .closeButton: return "关闭"
        case .inactiveSpaceVideoHint: return "原桌面视频已被系统暂停渲染"
        case .appClosedMessage: return "原窗口或应用已关闭。"

        case .menuPickSource: return "选取画面生成画中画…"
        case .menuCloseAll: return "关闭全部画中画"
        case .menuSettings: return "设置…"
        case .menuQuit: return "退出 Pippin"
        }
    }

    // MARK: - Traditional Chinese (繁體中文)
    private func zhHant(_ key: L10nKey) -> String {
        switch key {
        case .tabGeneral: return "一般"
        case .tabPiP: return "畫中畫"
        case .tabPermissions: return "權限"

        case .sectionShortcut: return "快捷鍵"
        case .activatePickerTitle: return "喚起選取器"
        case .activatePickerSubtitle: return "在任意桌面高亮選取視窗、應用程式或螢幕"
        case .pressShortcutPrompt: return "請按下快捷鍵…"
        case .sectionInterface: return "介面與啟動"
        case .languageTitle: return "語言"
        case .languageSystem: return "跟隨系統"
        case .showMenuBarTitle: return "顯示選單列圖示"
        case .showMenuBarSubtitle: return "選用 — 預設完全隱身，僅靠快捷鍵喚起"
        case .launchAtLoginTitle: return "登入時自動啟動"
        case .launchAtLoginSubtitle: return "登入 macOS 時自動在背景執行"

        case .sectionBehavior: return "懸浮視窗行為"
        case .edgeSnappingTitle: return "螢幕邊緣磁吸"
        case .edgeSnappingSubtitle: return "靠近螢幕邊角時自動輕柔貼齊"
        case .frameRateTitle: return "擷取影格率"
        case .frameRateSubtitle: return "30 fps 兼顧流暢與省電，觀看影片可選 60 fps"
        case .previewTitle: return "互動預覽"
        case .previewSubtitle: return "按住任意位置拖曳 · 雙擊畫面跳回原視窗"
        case .pickSourceAction: return "選取畫面…"
        case .closeAllPiP: return "全部關閉"
        case .quitPippin: return "結束 Pippin"

        case .screenRecordingTitle: return "螢幕錄製"
        case .screenRecordingGranted: return "已授權 — 可正常擷取畫面"
        case .screenRecordingNeeded: return "必要 — 用於擷取視窗、應用程式與螢幕畫面"
        case .accessibilityTitle: return "輔助使用"
        case .accessibilitySubtitle: return "選用 — 雙擊畫中畫時精準將特定視窗置於最前"
        case .statusAllowed: return "已開啟"
        case .buttonGrant: return "前往授權"
        case .buttonOpenSettings: return "開啟設定"
        case .safariNoticeTitle: return "關於 Safari 與受保護影片"
        case .safariNoticeBody: return "macOS 會在切換桌面時暫停背景 Safari 硬體影片層渲染（且系統會屏蔽 DRM 加密影片）。偵測到黑畫面時，Pippin 會自動保留最後一幀。"

        case .modeWindow: return "視窗"
        case .modeApp: return "應用"
        case .modeDisplay: return "螢幕"
        case .allSpaces: return "全部桌面"
        case .searchPlaceholder: return "搜尋所有桌面中的目標…"
        case .noMatches: return "沒有符合的項目"
        case .clickToPin: return "點擊釘選"
        case .settingsTooltip: return "設定"
        case .cancelTooltip: return "取消 (Esc)"
        case .allSpacesTooltip: return "瀏覽其他桌面中的視窗 (Tab)"
        case .applicationSubtitle: return "應用程式"

        case .pausedBadge: return "已暫停"
        case .jumpToSource: return "跳回原視窗"
        case .jumpToSourceHint: return "跳回原視窗（雙擊畫面）"
        case .pauseFrame: return "暫停畫面"
        case .resumeFrame: return "恢復即時畫面"
        case .cycleOpacity: return "透明度"
        case .closePiP: return "關閉"
        case .closeAllPiPWindows: return "關閉全部畫中畫"
        case .dragToResize: return "拖曳調整大小"
        case .closeButton: return "關閉"
        case .inactiveSpaceVideoHint: return "原桌面影片已被系統暫停渲染"
        case .appClosedMessage: return "原視窗或應用程式已關閉。"

        case .menuPickSource: return "選取畫面建立畫中畫…"
        case .menuCloseAll: return "關閉全部畫中畫"
        case .menuSettings: return "設定…"
        case .menuQuit: return "結束 Pippin"
        }
    }
}
