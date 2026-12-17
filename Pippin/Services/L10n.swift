import Foundation
import Observation

enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case system
    case english = "en"
    case simplifiedChinese = "zh-Hans"
    case traditionalChinese = "zh-Hant"
    case japanese = "ja"
    case korean = "ko"
    case german = "de"
    case french = "fr"
    case spanish = "es"
    case portuguese = "pt"

    var id: String { rawValue }

    @MainActor
    var nativeLabel: String {
        switch self {
        case .system: return L10n.shared.t(.languageSystem)
        case .english: return "English"
        case .simplifiedChinese: return "简体中文"
        case .traditionalChinese: return "繁體中文"
        case .japanese: return "日本語"
        case .korean: return "한국어"
        case .german: return "Deutsch"
        case .french: return "Français"
        case .spanish: return "Español"
        case .portuguese: return "Português"
        }
    }

    var resolvedCode: String {
        switch self {
        case .system:
            let preferred = Locale.preferredLanguages.first ?? "en"
            if preferred.hasPrefix("zh-Hant") || preferred.hasPrefix("zh-TW") || preferred.hasPrefix("zh-HK") || preferred.hasPrefix("zh-MO") {
                return "zh-Hant"
            } else if preferred.hasPrefix("zh") {
                return "zh-Hans"
            } else if preferred.hasPrefix("ja") {
                return "ja"
            } else if preferred.hasPrefix("ko") {
                return "ko"
            } else if preferred.hasPrefix("de") {
                return "de"
            } else if preferred.hasPrefix("fr") {
                return "fr"
            } else if preferred.hasPrefix("es") {
                return "es"
            } else if preferred.hasPrefix("pt") {
                return "pt"
            }
            return "en"
        default:
            return rawValue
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
    case modeRegion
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
        case "ja": return ja(key)
        case "ko": return ko(key)
        case "de": return de(key)
        case "fr": return fr(key)
        case "es": return es(key)
        case "pt": return pt(key)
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
        case .modeRegion: return "Region"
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
        case .modeRegion: return "区域"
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
        case .modeRegion: return "區域"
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

    // MARK: - Japanese (日本語)
    private func ja(_ key: L10nKey) -> String {
        switch key {
        case .tabGeneral: return "一般"
        case .tabPiP: return "ピクチャ・イン・ピクチャ"
        case .tabPermissions: return "権限"

        case .sectionShortcut: return "ショートカット"
        case .activatePickerTitle: return "ピッカーを起動"
        case .activatePickerSubtitle: return "どこからでもウィンドウ・アプリ・画面をハイライト選択"
        case .pressShortcutPrompt: return "ショートカットを入力…"
        case .sectionInterface: return "表示と起動"
        case .languageTitle: return "言語"
        case .languageSystem: return "システムに従う"
        case .showMenuBarTitle: return "メニューバーにアイコンを表示"
        case .showMenuBarSubtitle: return "任意 — 既定ではショートカットのみで静かに動作"
        case .launchAtLoginTitle: return "ログイン時に起動"
        case .launchAtLoginSubtitle: return "macOS ログイン時に自動でバックグラウンド起動"

        case .sectionBehavior: return "フローティングウィンドウ"
        case .edgeSnappingTitle: return "画面端にスナップ"
        case .edgeSnappingSubtitle: return "画面の角や端に近づけると滑らかに吸着"
        case .frameRateTitle: return "フレームレート"
        case .frameRateSubtitle: return "30 fps は省電力とのバランス良好、動画には 60 fps"
        case .previewTitle: return "プレビュー"
        case .previewSubtitle: return "どこでもドラッグで移動 · ダブルクリックで元のウィンドウへ"
        case .pickSourceAction: return "対象を選択…"
        case .closeAllPiP: return "すべて閉じる"
        case .quitPippin: return "Pippin を終了"

        case .screenRecordingTitle: return "画面収録"
        case .screenRecordingGranted: return "許可済み — キャプチャ可能です"
        case .screenRecordingNeeded: return "必須 — ウィンドウ・アプリ・画面のキャプチャに必要"
        case .accessibilityTitle: return "アクセシビリティ"
        case .accessibilitySubtitle: return "任意 — ダブルクリックで対象ウィンドウを前面表示"
        case .statusAllowed: return "許可済み"
        case .buttonGrant: return "許可する"
        case .buttonOpenSettings: return "設定を開く"
        case .safariNoticeTitle: return "Safari と DRM 動画について"
        case .safariNoticeBody: return "macOS は非アクティブな操作スペース上の Safari 動画描画を一時停止します。黒画面を検出した場合、Pippin は直前のフレームを保持します。"

        case .modeWindow: return "ウィンドウ"
        case .modeApp: return "アプリ"
        case .modeDisplay: return "画面"
        case .modeRegion: return "範囲"
        case .allSpaces: return "すべてのスペース"
        case .searchPlaceholder: return "すべてのスペースから検索…"
        case .noMatches: return "一致する項目がありません"
        case .clickToPin: return "クリックで固定"
        case .settingsTooltip: return "設定"
        case .cancelTooltip: return "キャンセル (Esc)"
        case .allSpacesTooltip: return "他のスペースのウィンドウを表示 (Tab)"
        case .applicationSubtitle: return "アプリケーション"

        case .pausedBadge: return "一時停止"
        case .jumpToSource: return "元のウィンドウへ移動"
        case .jumpToSourceHint: return "元のウィンドウへ移動（ダブルクリック）"
        case .pauseFrame: return "一時停止"
        case .resumeFrame: return "再開"
        case .cycleOpacity: return "不透明度"
        case .closePiP: return "閉じる"
        case .closeAllPiPWindows: return "すべての PiP を閉じる"
        case .dragToResize: return "ドラッグしてサイズ変更"
        case .closeButton: return "閉じる"
        case .inactiveSpaceVideoHint: return "非アクティブなスペースの動画が一時停止されました"
        case .appClosedMessage: return "元のウィンドウが閉じられました。"

        case .menuPickSource: return "画面を選択して固定…"
        case .menuCloseAll: return "すべての PiP を閉じる"
        case .menuSettings: return "設定…"
        case .menuQuit: return "Pippin を終了"
        }
    }

    // MARK: - Korean (한국어)
    private func ko(_ key: L10nKey) -> String {
        switch key {
        case .tabGeneral: return "일반"
        case .tabPiP: return "화면 속 화면"
        case .tabPermissions: return "권한"

        case .sectionShortcut: return "단축키"
        case .activatePickerTitle: return "선택기 호출"
        case .activatePickerSubtitle: return "어디서나 창, 앱 또는 디스플레이를 하이라이트 선택"
        case .pressShortcutPrompt: return "단축키 입력…"
        case .sectionInterface: return "인터페이스 및 시작"
        case .languageTitle: return "언어"
        case .languageSystem: return "시스템 기본값"
        case .showMenuBarTitle: return "메뉴 막대 아이콘 표시"
        case .showMenuBarSubtitle: return "선택 — 기본값은 단축키로만 조용히 실행"
        case .launchAtLoginTitle: return "로그인 시 자동 실행"
        case .launchAtLoginSubtitle: return "macOS 로그인 시 백그라운드에서 자동 시작"

        case .sectionBehavior: return "플로팅 창"
        case .edgeSnappingTitle: return "화면 가장자리 자석 맞춤"
        case .edgeSnappingSubtitle: return "모서리와 가장자리 근처에서 부드럽게 정렬"
        case .frameRateTitle: return "캡처 프레임 속도"
        case .frameRateSubtitle: return "30 fps는 효율과 부드러움의 균형, 영상은 60 fps"
        case .previewTitle: return "미리보기"
        case .previewSubtitle: return "아무 곳이나 드래그해 이동 · 더블 클릭으로 원본 이동"
        case .pickSourceAction: return "대상 선택…"
        case .closeAllPiP: return "모두 닫기"
        case .quitPippin: return "Pippin 종료"

        case .screenRecordingTitle: return "화면 기록"
        case .screenRecordingGranted: return "허용됨 — 캡처 준비 완료"
        case .screenRecordingNeeded: return "필수 — 창, 앱, 디스플레이 캡처에 필요"
        case .accessibilityTitle: return "손쉬운 사용"
        case .accessibilitySubtitle: return "선택 — 더블 클릭 시 해당 창을 정확히 앞으로 가져오기"
        case .statusAllowed: return "허용됨"
        case .buttonGrant: return "권한 허용"
        case .buttonOpenSettings: return "설정 열기"
        case .safariNoticeTitle: return "Safari 및 DRM 영상 안내"
        case .safariNoticeBody: return "macOS는 비활성 데스크톱의 Safari 하드웨어 영상 렌더링을 일시 중단합니다. 검은 화면이 감지되면 Pippin이 마지막 프레임을 유지합니다."

        case .modeWindow: return "창"
        case .modeApp: return "앱"
        case .modeDisplay: return "화면"
        case .modeRegion: return "영역"
        case .allSpaces: return "모든 데스크톱"
        case .searchPlaceholder: return "모든 데스크톱에서 검색…"
        case .noMatches: return "일치하는 항목 없음"
        case .clickToPin: return "클릭하여 고정"
        case .settingsTooltip: return "설정"
        case .cancelTooltip: return "취소 (Esc)"
        case .allSpacesTooltip: return "다른 데스크톱의 창 탐색 (Tab)"
        case .applicationSubtitle: return "응용 프로그램"

        case .pausedBadge: return "일시 정지"
        case .jumpToSource: return "원본 창으로 이동"
        case .jumpToSourceHint: return "원본 창으로 이동 (더블 클릭)"
        case .pauseFrame: return "화면 일시 정지"
        case .resumeFrame: return "다시 재생"
        case .cycleOpacity: return "불투명도"
        case .closePiP: return "닫기"
        case .closeAllPiPWindows: return "모든 PiP 창 닫기"
        case .dragToResize: return "드래그하여 크기 조절"
        case .closeButton: return "닫기"
        case .inactiveSpaceVideoHint: return "비활성 데스크톱의 영상이 일시 중지됨"
        case .appClosedMessage: return "원본 창이 닫혔습니다."

        case .menuPickSource: return "고정할 대상 선택…"
        case .menuCloseAll: return "모든 PiP 창 닫기"
        case .menuSettings: return "설정…"
        case .menuQuit: return "Pippin 종료"
        }
    }

    // MARK: - German (Deutsch)
    private func de(_ key: L10nKey) -> String {
        switch key {
        case .tabGeneral: return "Allgemein"
        case .tabPiP: return "Bild-in-Bild"
        case .tabPermissions: return "Berechtigungen"

        case .sectionShortcut: return "Kurzbefehl"
        case .activatePickerTitle: return "Auswahl starten"
        case .activatePickerSubtitle: return "Fenster, App oder Bildschirm überall hervorheben"
        case .pressShortcutPrompt: return "Tastenkürzel drücken…"
        case .sectionInterface: return "Oberfläche & Start"
        case .languageTitle: return "Sprache"
        case .languageSystem: return "Systemstandard"
        case .showMenuBarTitle: return "Menüleisten-Symbol anzeigen"
        case .showMenuBarSubtitle: return "Optional — standardmäßig nur per Kurzbefehl aktiv"
        case .launchAtLoginTitle: return "Bei Anmeldung starten"
        case .launchAtLoginSubtitle: return "Automatisch im Hintergrund starten"

        case .sectionBehavior: return "Schwebefenster"
        case .edgeSnappingTitle: return "An Bildschirmrändern einrasten"
        case .edgeSnappingSubtitle: return "Sanft an Ecken und Rändern ausrichten"
        case .frameRateTitle: return "Bildrate"
        case .frameRateSubtitle: return "30 fps für Effizienz, 60 fps für flüssige Videos"
        case .previewTitle: return "Vorschau"
        case .previewSubtitle: return "Zum Verschieben ziehen · Doppelklick für Originalfenster"
        case .pickSourceAction: return "Quelle wählen…"
        case .closeAllPiP: return "Alle schließen"
        case .quitPippin: return "Pippin beenden"

        case .screenRecordingTitle: return "Bildschirmaufnahme"
        case .screenRecordingGranted: return "Erteilt — bereit zur Aufnahme"
        case .screenRecordingNeeded: return "Erforderlich zum Erfassen von Fenstern & Bildschirmen"
        case .accessibilityTitle: return "Bedienungshilfen"
        case .accessibilitySubtitle: return "Optional — hebt per Doppelklick das genaue Fenster hervor"
        case .statusAllowed: return "Erlaubt"
        case .buttonGrant: return "Erlauben"
        case .buttonOpenSettings: return "Einstellungen"
        case .safariNoticeTitle: return "Hinweis zu Safari & DRM"
        case .safariNoticeBody: return "macOS pausiert Hardware-Videos von Safari auf inaktiven Spaces. Pippin behält das letzte gültige Bild bei, bis du zurückkehrst."

        case .modeWindow: return "Fenster"
        case .modeApp: return "App"
        case .modeDisplay: return "Bildschirm"
        case .modeRegion: return "Bereich"
        case .allSpaces: return "Alle Spaces"
        case .searchPlaceholder: return "Auf allen Spaces suchen…"
        case .noMatches: return "Keine Treffer"
        case .clickToPin: return "Klicken zum Anheften"
        case .settingsTooltip: return "Einstellungen"
        case .cancelTooltip: return "Abbrechen (Esc)"
        case .allSpacesTooltip: return "Fenster auf allen Spaces anzeigen (Tab)"
        case .applicationSubtitle: return "Programm"

        case .pausedBadge: return "PAUSIERT"
        case .jumpToSource: return "Zum Originalfenster"
        case .jumpToSourceHint: return "Zum Originalfenster (Doppelklick)"
        case .pauseFrame: return "Bild einfrieren"
        case .resumeFrame: return "Fortsetzen"
        case .cycleOpacity: return "Deckkraft"
        case .closePiP: return "Schließen"
        case .closeAllPiPWindows: return "Alle PiP-Fenster schließen"
        case .dragToResize: return "Zum Skalieren ziehen"
        case .closeButton: return "Schließen"
        case .inactiveSpaceVideoHint: return "Video auf inaktivem Space pausiert"
        case .appClosedMessage: return "Quelle wurde geschlossen."

        case .menuPickSource: return "Fenster anheften…"
        case .menuCloseAll: return "Alle PiP-Fenster schließen"
        case .menuSettings: return "Einstellungen…"
        case .menuQuit: return "Pippin beenden"
        }
    }

    // MARK: - French (Français)
    private func fr(_ key: L10nKey) -> String {
        switch key {
        case .tabGeneral: return "Général"
        case .tabPiP: return "Image dans l'image"
        case .tabPermissions: return "Autorisations"

        case .sectionShortcut: return "Raccourci"
        case .activatePickerTitle: return "Activer la sélection"
        case .activatePickerSubtitle: return "Mettre en surbrillance une fenêtre, app ou écran"
        case .pressShortcutPrompt: return "Appuyez sur un raccourci…"
        case .sectionInterface: return "Interface et démarrage"
        case .languageTitle: return "Langue"
        case .languageSystem: return "Système"
        case .showMenuBarTitle: return "Afficher l'icône de barre des menus"
        case .showMenuBarSubtitle: return "Optionnel — invisible par défaut via raccourci"
        case .launchAtLoginTitle: return "Lancer à la connexion"
        case .launchAtLoginSubtitle: return "Démarrer automatiquement en arrière-plan"

        case .sectionBehavior: return "Fenêtre flottante"
        case .edgeSnappingTitle: return "Aimantation aux bords"
        case .edgeSnappingSubtitle: return "Aligner doucement près des coins et bords"
        case .frameRateTitle: return "Fréquence d'images"
        case .frameRateSubtitle: return "30 ips pour l'autonomie, 60 ips pour la vidéo"
        case .previewTitle: return "Aperçu"
        case .previewSubtitle: return "Glisser pour déplacer · Double-clic pour revenir"
        case .pickSourceAction: return "Sélectionner…"
        case .closeAllPiP: return "Tout fermer"
        case .quitPippin: return "Quitter Pippin"

        case .screenRecordingTitle: return "Enregistrement de l'écran"
        case .screenRecordingGranted: return "Autorisé — prêt à capturer"
        case .screenRecordingNeeded: return "Requis pour capturer fenêtres, apps et écrans"
        case .accessibilityTitle: return "Accessibilité"
        case .accessibilitySubtitle: return "Optionnel — ramène la fenêtre exacte au premier plan"
        case .statusAllowed: return "Autorisé"
        case .buttonGrant: return "Autoriser"
        case .buttonOpenSettings: return "Réglages"
        case .safariNoticeTitle: return "Note sur Safari et DRM"
        case .safariNoticeBody: return "macOS suspend le rendu vidéo Safari sur les espaces inactifs. Pippin conserve la dernière image jusqu'à votre retour."

        case .modeWindow: return "Fenêtre"
        case .modeApp: return "App"
        case .modeDisplay: return "Écran"
        case .modeRegion: return "Zone"
        case .allSpaces: return "Tous les espaces"
        case .searchPlaceholder: return "Rechercher sur tous les espaces…"
        case .noMatches: return "Aucun résultat"
        case .clickToPin: return "Cliquer pour épingler"
        case .settingsTooltip: return "Réglages"
        case .cancelTooltip: return "Annuler (Échap)"
        case .allSpacesTooltip: return "Parcourir tous les espaces (Tab)"
        case .applicationSubtitle: return "Application"

        case .pausedBadge: return "EN PAUSE"
        case .jumpToSource: return "Aller à la source"
        case .jumpToSourceHint: return "Aller à la source (Double-clic)"
        case .pauseFrame: return "Figer l'image"
        case .resumeFrame: return "Reprendre"
        case .cycleOpacity: return "Opacité"
        case .closePiP: return "Fermer"
        case .closeAllPiPWindows: return "Fermer toutes les fenêtres PiP"
        case .dragToResize: return "Glisser pour redimensionner"
        case .closeButton: return "Fermer"
        case .inactiveSpaceVideoHint: return "Vidéo suspendue sur un espace inactif"
        case .appClosedMessage: return "Source fermée."

        case .menuPickSource: return "Sélectionner une fenêtre…"
        case .menuCloseAll: return "Fermer toutes les fenêtres PiP"
        case .menuSettings: return "Réglages…"
        case .menuQuit: return "Quitter Pippin"
        }
    }

    // MARK: - Spanish (Español)
    private func es(_ key: L10nKey) -> String {
        switch key {
        case .tabGeneral: return "General"
        case .tabPiP: return "Imagen en imagen"
        case .tabPermissions: return "Permisos"

        case .sectionShortcut: return "Atajo"
        case .activatePickerTitle: return "Activar selector"
        case .activatePickerSubtitle: return "Resalta una ventana, app o pantalla desde cualquier lugar"
        case .pressShortcutPrompt: return "Pulsa un atajo…"
        case .sectionInterface: return "Interfaz e inicio"
        case .languageTitle: return "Idioma"
        case .languageSystem: return "Predeterminado del sistema"
        case .showMenuBarTitle: return "Mostrar icono en la barra de menús"
        case .showMenuBarSubtitle: return "Opcional — invisible por defecto usando solo el atajo"
        case .launchAtLoginTitle: return "Abrir al iniciar sesión"
        case .launchAtLoginSubtitle: return "Iniciar automáticamente en segundo plano"

        case .sectionBehavior: return "Ventana flotante"
        case .edgeSnappingTitle: return "Ajustar a los bordes"
        case .edgeSnappingSubtitle: return "Acoplar suavemente cerca de esquinas y bordes"
        case .frameRateTitle: return "Fotogramas por segundo"
        case .frameRateSubtitle: return "30 fps equilibra fluidez y batería; 60 fps para vídeo"
        case .previewTitle: return "Vista previa"
        case .previewSubtitle: return "Arrastra para mover · Doble clic para volver al origen"
        case .pickSourceAction: return "Seleccionar…"
        case .closeAllPiP: return "Cerrar todo"
        case .quitPippin: return "Salir de Pippin"

        case .screenRecordingTitle: return "Grabación de pantalla"
        case .screenRecordingGranted: return "Concedido — listo para capturar"
        case .screenRecordingNeeded: return "Necesario para capturar ventanas, apps y pantallas"
        case .accessibilityTitle: return "Accesibilidad"
        case .accessibilitySubtitle: return "Opcional — trae al frente la ventana exacta con doble clic"
        case .statusAllowed: return "Permitido"
        case .buttonGrant: return "Permitir"
        case .buttonOpenSettings: return "Ajustes"
        case .safariNoticeTitle: return "Nota sobre Safari y DRM"
        case .safariNoticeBody: return "macOS suspende el vídeo por hardware de Safari en escritorios inactivos. Pippin conserva el último fotograma hasta que vuelvas."

        case .modeWindow: return "Ventana"
        case .modeApp: return "App"
        case .modeDisplay: return "Pantalla"
        case .modeRegion: return "Área"
        case .allSpaces: return "Todos los espacios"
        case .searchPlaceholder: return "Buscar en todos los espacios…"
        case .noMatches: return "Sin resultados"
        case .clickToPin: return "Clic para fijar"
        case .settingsTooltip: return "Ajustes"
        case .cancelTooltip: return "Cancelar (Esc)"
        case .allSpacesTooltip: return "Explorar ventanas en todos los espacios (Tab)"
        case .applicationSubtitle: return "Aplicación"

        case .pausedBadge: return "PAUSADO"
        case .jumpToSource: return "Ir al origen"
        case .jumpToSourceHint: return "Ir al origen (Doble clic)"
        case .pauseFrame: return "Pausar imagen"
        case .resumeFrame: return "Reanudar"
        case .cycleOpacity: return "Opacidad"
        case .closePiP: return "Cerrar"
        case .closeAllPiPWindows: return "Cerrar todas las ventanas PiP"
        case .dragToResize: return "Arrastra para redimensionar"
        case .closeButton: return "Cerrar"
        case .inactiveSpaceVideoHint: return "Vídeo suspendido en espacio inactivo"
        case .appClosedMessage: return "Origen cerrado."

        case .menuPickSource: return "Seleccionar ventana…"
        case .menuCloseAll: return "Cerrar todas las ventanas PiP"
        case .menuSettings: return "Ajustes…"
        case .menuQuit: return "Salir de Pippin"
        }
    }

    // MARK: - Portuguese (Português)
    private func pt(_ key: L10nKey) -> String {
        switch key {
        case .tabGeneral: return "Geral"
        case .tabPiP: return "Picture-in-Picture"
        case .tabPermissions: return "Permissões"

        case .sectionShortcut: return "Atalho"
        case .activatePickerTitle: return "Ativar seletor"
        case .activatePickerSubtitle: return "Destaque uma janela, app ou tela de qualquer lugar"
        case .pressShortcutPrompt: return "Pressione um atalho…"
        case .sectionInterface: return "Interface e inicialização"
        case .languageTitle: return "Idioma"
        case .languageSystem: return "Padrão do sistema"
        case .showMenuBarTitle: return "Mostrar ícone na barra de menus"
        case .showMenuBarSubtitle: return "Opcional — invisível por padrão usando o atalho"
        case .launchAtLoginTitle: return "Abrir ao iniciar sessão"
        case .launchAtLoginSubtitle: return "Iniciar automaticamente em segundo plano"

        case .sectionBehavior: return "Janela flutuante"
        case .edgeSnappingTitle: return "Encaixar nas bordas da tela"
        case .edgeSnappingSubtitle: return "Alinhar suavemente perto de cantos e bordas"
        case .frameRateTitle: return "Taxa de quadros"
        case .frameRateSubtitle: return "30 fps equilibra fluidez e bateria; 60 fps para vídeo"
        case .previewTitle: return "Prévia"
        case .previewSubtitle: return "Arraste para mover · Clique duplo para voltar à origem"
        case .pickSourceAction: return "Selecionar…"
        case .closeAllPiP: return "Fechar tudo"
        case .quitPippin: return "Encerrar Pippin"

        case .screenRecordingTitle: return "Gravação de tela"
        case .screenRecordingGranted: return "Permitido — pronto para capturar"
        case .screenRecordingNeeded: return "Necessário para capturar janelas, apps e telas"
        case .accessibilityTitle: return "Acessibilidade"
        case .accessibilitySubtitle: return "Opcional — traz a janela exata à frente com clique duplo"
        case .statusAllowed: return "Permitido"
        case .buttonGrant: return "Permitir"
        case .buttonOpenSettings: return "Ajustes"
        case .safariNoticeTitle: return "Nota sobre Safari e DRM"
        case .safariNoticeBody: return "O macOS suspende o vídeo por hardware do Safari em espaços inativos. O Pippin mantém o último quadro até você retornar."

        case .modeWindow: return "Janela"
        case .modeApp: return "App"
        case .modeDisplay: return "Tela"
        case .modeRegion: return "Área"
        case .allSpaces: return "Todos os espaços"
        case .searchPlaceholder: return "Buscar em todos os espaços…"
        case .noMatches: return "Nenhum resultado"
        case .clickToPin: return "Clique para fixar"
        case .settingsTooltip: return "Ajustes"
        case .cancelTooltip: return "Cancelar (Esc)"
        case .allSpacesTooltip: return "Navegar por todos os espaços (Tab)"
        case .applicationSubtitle: return "Aplicativo"

        case .pausedBadge: return "PAUSADO"
        case .jumpToSource: return "Ir para origem"
        case .jumpToSourceHint: return "Ir para origem (Clique duplo)"
        case .pauseFrame: return "Pausar quadro"
        case .resumeFrame: return "Retomar"
        case .cycleOpacity: return "Opacidade"
        case .closePiP: return "Fechar"
        case .closeAllPiPWindows: return "Fechar todas as janelas PiP"
        case .dragToResize: return "Arraste para redimensionar"
        case .closeButton: return "Fechar"
        case .inactiveSpaceVideoHint: return "Vídeo suspenso em espaço inativo"
        case .appClosedMessage: return "Origem fechada."

        case .menuPickSource: return "Selecionar janela…"
        case .menuCloseAll: return "Fechar todas as janelas PiP"
        case .menuSettings: return "Ajustes…"
        case .menuQuit: return "Encerrar Pippin"
        }
    }
}
