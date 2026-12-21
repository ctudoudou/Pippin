import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem?
    private var settingsWindowController: NSWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let settings = AppSettings.shared
        settings.onShortcutChanged = { [weak self] shortcut in
            self?.registerHotKey(shortcut)
        }
        settings.onMenuBarVisibilityChanged = { [weak self] visible in
            self?.updateMenuBarItem(visible: visible)
        }

        registerHotKey(settings.shortcut)
        updateMenuBarItem(visible: settings.showMenuBarIcon)

        if !settings.hasCompletedOnboarding || !PermissionManager.shared.hasScreenRecordingPermission {
            settings.hasCompletedOnboarding = true
            showSettingsWindow()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettingsWindow()
        return true
    }

    func registerHotKey(_ shortcut: HotKeyShortcut) {
        HotKeyManager.shared.register(shortcut: shortcut) { [weak self] in
            self?.togglePicker()
        }
    }

    func togglePicker() {
        ScreenPickerCoordinator.shared.toggle { [weak self] in
            PermissionManager.shared.refresh()
            self?.showSettingsWindow()
        }
    }

    func showSettingsWindow() {
        if let existing = settingsWindowController?.window {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let contentView = SettingsView(
            onStartPicker: { [weak self] in
                self?.settingsWindowController?.window?.orderOut(nil)
                self?.togglePicker()
            },
            onCloseAllPiP: {
                PiPWindowManager.shared.closeAll()
            }
        )

        let hostingController = NSHostingController(rootView: contentView)
        let window = NSWindow(contentViewController: hostingController)
        window.title = "Pippin"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.styleMask = [.titled, .closable, .fullSizeContentView]
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.center()

        let controller = NSWindowController(window: window)
        settingsWindowController = controller
        controller.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func updateMenuBarItem(visible: Bool) {
        if visible {
            guard statusItem == nil else { return }
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            if let button = item.button {
                button.image = NSImage(systemSymbolName: "pip.fill", accessibilityDescription: "Pippin")
                button.image?.isTemplate = true
            }
            item.menu = buildStatusMenu()
            statusItem = item
        } else {
            if let item = statusItem {
                NSStatusBar.system.removeStatusItem(item)
                statusItem = nil
            }
        }
    }

    private func buildStatusMenu() -> NSMenu {
        let menu = NSMenu()
        menu.delegate = self
        populateStatusMenu(menu)
        return menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        populateStatusMenu(menu)
    }

    private func populateStatusMenu(_ menu: NSMenu) {
        menu.removeAllItems()
        let l10n = L10n.shared

        let newItem = NSMenuItem(title: l10n.t(.menuPickSource), action: #selector(menuStartPicker), keyEquivalent: "")
        newItem.target = self
        menu.addItem(newItem)

        if PiPWindowManager.shared.activeCount > 0 {
            let closeAllItem = NSMenuItem(
                title: "\(l10n.t(.menuCloseAll)) (\(PiPWindowManager.shared.activeCount))",
                action: #selector(menuCloseAllPiP),
                keyEquivalent: ""
            )
            closeAllItem.target = self
            menu.addItem(closeAllItem)
        }

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(title: l10n.t(.menuSettings), action: #selector(menuOpenSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        let quitItem = NSMenuItem(title: l10n.t(.menuQuit), action: #selector(menuQuit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
    }

    @objc private func menuStartPicker() {
        togglePicker()
    }

    @objc private func menuCloseAllPiP() {
        PiPWindowManager.shared.closeAll()
    }

    @objc private func menuOpenSettings() {
        showSettingsWindow()
    }

    @objc private func menuQuit() {
        NSApplication.shared.terminate(nil)
    }
}
