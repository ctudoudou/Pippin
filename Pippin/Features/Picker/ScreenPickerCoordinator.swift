import AppKit
import Carbon.HIToolbox
import Foundation

/// Coordinates screenshot-style hover highlighting across all displays plus the floating glass HUD.
@MainActor
final class ScreenPickerCoordinator {
    static let shared = ScreenPickerCoordinator()

    private var overlayWindows: [HighlightOverlayWindow] = []
    private var hudController: PickerHUDWindowController?
    private var hudModel = PickerHUDModel()
    private var snapshot: ShareableContentSnapshot?
    private var hoveredTarget: CaptureTarget?
    private var lastRenderedTargetKey: String?

    private var localKeyMonitor: Any?
    private var globalKeyMonitor: Any?
    private var localMouseMonitor: Any?
    private var globalMouseMonitor: Any?

    private var onOpenSettings: (() -> Void)?

    private init() {}

    var isActive: Bool {
        !overlayWindows.isEmpty
    }

    func toggle(onOpenSettings: @escaping () -> Void) {
        if isActive {
            cancel()
        } else {
            start(onOpenSettings: onOpenSettings)
        }
    }

    func start(onOpenSettings: @escaping () -> Void) {
        guard !isActive else { return }
        self.onOpenSettings = onOpenSettings

        Task { [weak self] in
            guard let self else { return }
            do {
                let fetched = try await ShareableContentProvider.fetchSnapshot()
                self.presentPicker(with: fetched)
            } catch {
                // If permission was revoked or unavailable, guide user to settings.
                PermissionManager.shared.refresh()
                onOpenSettings()
            }
        }
    }

    func cancel() {
        tearDown()
    }

    private func presentPicker(with snapshot: ShareableContentSnapshot) {
        self.snapshot = snapshot
        self.hoveredTarget = nil

        hudModel = PickerHUDModel()
        hudModel.snapshot = snapshot
        hudModel.mode = .window
        hudModel.showAllSpacesList = false

        // One borderless highlight overlay per connected display.
        overlayWindows = NSScreen.screens.map { screen in
            let overlay = HighlightOverlayWindow(
                screen: screen,
                onLeftClick: { [weak self] in
                    self?.confirmHoveredSelection()
                },
                onRightClick: { [weak self] in
                    self?.cancel()
                }
            )
            overlay.orderFrontRegardless()
            return overlay
        }

        // Place the glass HUD on the display currently holding the mouse cursor.
        let cursorLocation = NSEvent.mouseLocation
        let activeScreen = NSScreen.screens.first { $0.frame.contains(cursorLocation) }
            ?? NSScreen.main
            ?? NSScreen.screens.first

        if let activeScreen {
            let hud = PickerHUDWindowController(
                screen: activeScreen,
                model: hudModel,
                onModeChanged: { [weak self] _ in
                    self?.lastRenderedTargetKey = nil
                    self?.updateHighlight(at: NSEvent.mouseLocation)
                },
                onSelectTarget: { [weak self] target in
                    self?.completeSelection(with: target)
                },
                onOpenSettings: { [weak self] in
                    let callback = self?.onOpenSettings
                    self?.cancel()
                    callback?()
                },
                onCancel: { [weak self] in
                    self?.cancel()
                }
            )
            hudController = hud
            hud.show()
        }

        AppState.shared.isPickerActive = true
        installEventMonitors()
        NSCursor.crosshair.push()
        updateHighlight(at: cursorLocation)
    }

    private func updateCursor(overHUD: Bool) {
        if overHUD {
            NSCursor.arrow.set()
        } else {
            NSCursor.crosshair.set()
        }
    }

    private func installEventMonitors() {
        localMouseMonitor = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved]) { [weak self] event in
            self?.updateHighlight(at: NSEvent.mouseLocation)
            return event
        }
        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved]) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.updateHighlight(at: NSEvent.mouseLocation)
            }
        }

        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            if self?.handleKeyEvent(event) == true {
                return nil
            }
            return event
        }
        globalKeyMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            Task { @MainActor [weak self] in
                _ = self?.handleKeyEvent(event)
            }
        }
    }

    private func handleKeyEvent(_ event: NSEvent) -> Bool {
        switch Int(event.keyCode) {
        case kVK_Escape:
            cancel()
            return true
        case kVK_Tab:
            hudModel.showAllSpacesList.toggle()
            hudController?.focusPanel()
            return true
        case kVK_ANSI_1 where !hudModel.showAllSpacesList:
            hudModel.mode = .window
            lastRenderedTargetKey = nil
            updateHighlight(at: NSEvent.mouseLocation)
            return true
        case kVK_ANSI_2 where !hudModel.showAllSpacesList:
            hudModel.mode = .application
            lastRenderedTargetKey = nil
            updateHighlight(at: NSEvent.mouseLocation)
            return true
        case kVK_ANSI_3 where !hudModel.showAllSpacesList:
            hudModel.mode = .display
            lastRenderedTargetKey = nil
            updateHighlight(at: NSEvent.mouseLocation)
            return true
        default:
            return false
        }
    }

    private func updateHighlight(at appKitMouse: NSPoint) {
        guard let snapshot else { return }

        // Do not highlight underneath the HUD capsule when cursor is inside it.
        if let hudFrame = hudController?.window?.frame, hudFrame.contains(appKitMouse) {
            updateCursor(overHUD: true)
            if lastRenderedTargetKey != nil {
                clearAllHighlights()
                hoveredTarget = nil
                lastRenderedTargetKey = nil
            }
            return
        }
        updateCursor(overHUD: false)

        let cgMouse = ShareableContentProvider.cgPoint(fromAppKit: appKitMouse)

        switch hudModel.mode {
        case .window:
            if let hitWindow = snapshot.onScreenWindows.first(where: { $0.sourceFrame.contains(cgMouse) }) {
                let key = "w:\(hitWindow.id)"
                guard key != lastRenderedTargetKey else { return }
                lastRenderedTargetKey = key
                hoveredTarget = hitWindow
                renderHighlight(
                    cgRects: [hitWindow.sourceFrame],
                    primaryCGRect: hitWindow.sourceFrame,
                    target: hitWindow
                )
            } else if lastRenderedTargetKey != nil {
                lastRenderedTargetKey = nil
                hoveredTarget = nil
                clearAllHighlights()
            }

        case .application:
            if let hitWindow = snapshot.onScreenWindows.first(where: { $0.sourceFrame.contains(cgMouse) }),
               let pid = hitWindow.ownerPID {
                let key = "a:\(pid)"
                guard key != lastRenderedTargetKey else { return }
                lastRenderedTargetKey = key
                let appWindows = snapshot.onScreenWindows.filter { $0.ownerPID == pid }
                let appTarget = snapshot.applications.first(where: { $0.ownerPID == pid }) ?? hitWindow
                hoveredTarget = appTarget
                renderHighlight(
                    cgRects: appWindows.map(\.sourceFrame),
                    primaryCGRect: hitWindow.sourceFrame,
                    target: appTarget
                )
            } else if lastRenderedTargetKey != nil {
                lastRenderedTargetKey = nil
                hoveredTarget = nil
                clearAllHighlights()
            }

        case .display:
            if let hitDisplay = snapshot.displays.first(where: { $0.sourceFrame.contains(cgMouse) }) {
                let key = "d:\(hitDisplay.id)"
                guard key != lastRenderedTargetKey else { return }
                lastRenderedTargetKey = key
                hoveredTarget = hitDisplay
                renderHighlight(
                    cgRects: [hitDisplay.sourceFrame.insetBy(dx: 6, dy: 6)],
                    primaryCGRect: hitDisplay.sourceFrame,
                    target: hitDisplay
                )
            } else if lastRenderedTargetKey != nil {
                lastRenderedTargetKey = nil
                hoveredTarget = nil
                clearAllHighlights()
            }
        }
    }

    private func renderHighlight(cgRects: [CGRect], primaryCGRect: CGRect, target: CaptureTarget) {
        let primaryAppKit = ShareableContentProvider.appKitRect(fromCG: primaryCGRect)
        let primaryMidAppKit = NSPoint(x: primaryAppKit.midX, y: primaryAppKit.midY)
        let cornerRadius: CGFloat = target.mode == .display ? 16 : 12

        for overlay in overlayWindows {
            let screenFrame = overlay.screenFrame
            var localRegions: [HighlightRegion] = []

            for cgRect in cgRects {
                let appKitRect = ShareableContentProvider.appKitRect(fromCG: cgRect)
                let intersection = appKitRect.intersection(screenFrame)
                guard !intersection.isNull, intersection.width > 4, intersection.height > 4 else { continue }

                // Convert AppKit global rect to SwiftUI top-left local coordinates within this overlay window.
                let localX = intersection.origin.x - screenFrame.origin.x
                let localY = screenFrame.maxY - intersection.maxY
                let localRect = CGRect(
                    x: localX,
                    y: localY,
                    width: intersection.width,
                    height: intersection.height
                )
                localRegions.append(HighlightRegion(localRect: localRect, cornerRadius: cornerRadius))
            }

            if localRegions.isEmpty {
                overlay.update(state: HighlightOverlayState())
            } else {
                var badgeCenter: CGPoint?
                if screenFrame.contains(primaryMidAppKit) {
                    badgeCenter = CGPoint(
                        x: primaryMidAppKit.x - screenFrame.origin.x,
                        y: screenFrame.maxY - primaryMidAppKit.y
                    )
                }

                overlay.update(
                    state: HighlightOverlayState(
                        regions: localRegions,
                        primaryBadgeCenter: badgeCenter,
                        title: target.displayTitle,
                        subtitle: target.subtitle,
                        modeLabel: target.mode.label,
                        appIcon: target.appIcon
                    )
                )
            }
        }
    }

    private func clearAllHighlights() {
        for overlay in overlayWindows {
            overlay.update(state: HighlightOverlayState())
        }
    }

    private func confirmHoveredSelection() {
        guard let target = hoveredTarget else {
            cancel()
            return
        }
        completeSelection(with: target)
    }

    private func completeSelection(with target: CaptureTarget) {
        tearDown()
        PiPWindowManager.shared.openPiP(for: target)
    }

    private func tearDown() {
        if let localMouseMonitor { NSEvent.removeMonitor(localMouseMonitor) }
        if let globalMouseMonitor { NSEvent.removeMonitor(globalMouseMonitor) }
        if let localKeyMonitor { NSEvent.removeMonitor(localKeyMonitor) }
        if let globalKeyMonitor { NSEvent.removeMonitor(globalKeyMonitor) }
        localMouseMonitor = nil
        globalMouseMonitor = nil
        localKeyMonitor = nil
        globalKeyMonitor = nil

        if isActive {
            NSCursor.pop()
        }

        for overlay in overlayWindows {
            overlay.orderOut(nil)
            overlay.close()
        }
        overlayWindows.removeAll()

        hudController?.window?.orderOut(nil)
        hudController?.window?.close()
        hudController = nil

        snapshot = nil
        hoveredTarget = nil
        lastRenderedTargetKey = nil
        AppState.shared.isPickerActive = false
    }
}
