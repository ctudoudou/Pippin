import Foundation
import Observation
import ServiceManagement

@MainActor
@Observable
final class AppSettings {
    static let shared = AppSettings()

    private enum Keys {
        static let shortcut = "pippin.shortcut"
        static let showMenuBarIcon = "pippin.showMenuBarIcon"
        static let edgeSnapping = "pippin.edgeSnapping"
        static let targetFrameRate = "pippin.targetFrameRate"
        static let hasCompletedOnboarding = "pippin.hasCompletedOnboarding"
    }

    var shortcut: HotKeyShortcut {
        didSet {
            if let data = try? JSONEncoder().encode(shortcut) {
                UserDefaults.standard.set(data, forKey: Keys.shortcut)
            }
            onShortcutChanged?(shortcut)
        }
    }

    /// Defaults to false so Pippin stays unobtrusive unless opted in.
    var showMenuBarIcon: Bool {
        didSet {
            UserDefaults.standard.set(showMenuBarIcon, forKey: Keys.showMenuBarIcon)
            onMenuBarVisibilityChanged?(showMenuBarIcon)
        }
    }

    var edgeSnapping: Bool {
        didSet {
            UserDefaults.standard.set(edgeSnapping, forKey: Keys.edgeSnapping)
        }
    }

    var targetFrameRate: Int {
        didSet {
            UserDefaults.standard.set(targetFrameRate, forKey: Keys.targetFrameRate)
        }
    }

    var launchAtLogin: Bool {
        get { SMAppService.mainApp.status == .enabled }
        set {
            do {
                if newValue {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                // Login item registration may fail for unsigned/uninstalled dev builds.
            }
        }
    }

    var hasCompletedOnboarding: Bool {
        didSet {
            UserDefaults.standard.set(hasCompletedOnboarding, forKey: Keys.hasCompletedOnboarding)
        }
    }

    @ObservationIgnored var onShortcutChanged: ((HotKeyShortcut) -> Void)?
    @ObservationIgnored var onMenuBarVisibilityChanged: ((Bool) -> Void)?

    private init() {
        let defaults = UserDefaults.standard

        if let data = defaults.data(forKey: Keys.shortcut),
           let decoded = try? JSONDecoder().decode(HotKeyShortcut.self, from: data) {
            self.shortcut = decoded
        } else {
            self.shortcut = .defaultShortcut
        }

        if defaults.object(forKey: Keys.showMenuBarIcon) != nil {
            self.showMenuBarIcon = defaults.bool(forKey: Keys.showMenuBarIcon)
        } else {
            self.showMenuBarIcon = false
        }

        if defaults.object(forKey: Keys.edgeSnapping) != nil {
            self.edgeSnapping = defaults.bool(forKey: Keys.edgeSnapping)
        } else {
            self.edgeSnapping = true
        }

        let storedFPS = defaults.integer(forKey: Keys.targetFrameRate)
        self.targetFrameRate = storedFPS > 0 ? storedFPS : 60

        self.hasCompletedOnboarding = defaults.bool(forKey: Keys.hasCompletedOnboarding)
    }
}
