import AppKit
import Carbon.HIToolbox
import Foundation

/// Coordinates screenshot-style hover highlighting and drag-to-crop region selection across all displays.
@MainActor
final class ScreenPickerCoordinator {
    static let shared = ScreenPickerCoordinator()

    private var overlayWindows: [HighlightOverlayWindow] = []
    private var hudController: PickerHUDWindowController?
    private var hudModel = PickerHUDModel()
    private var snapshot: ShareableContentSnapshot?
    private var hoveredTarget: CaptureTarget?
    private var lastRenderedTargetKey: String?

    // Drag-to-crop state for `.region` mode (AppKit screen coordinates)
    private var dragStartAppKit: NSPoint?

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
        self.lastRenderedTargetKey = nil
        self.dragStartAppKit = nil

        hudModel = PickerHUDModel()
        hudModel.snapshot = snapshot
        hudModel.mode = .window
        hudModel.showAllSpacesList = false

        overlayWindows = NSScreen.screens.map { screen in
            let overlay = HighlightOverlayWindow(
                screen: screen,
                onMouseDown: { [weak self] point in
                    self?.handleOverlayMouseDown(at: point)
                },
                onMouseDragged: { [weak self] point in
                    self?.handleOverlayMouseDragged(to: point)
                },
                onMouseUp: { [weak self] point in
                    self?.handleOverlayMouseUp(at: point)
                },
                onRightClick: { [weak self] in
                    self?.cancel()
                }
            )
            overlay.orderFrontRegardless()
            return overlay
        }

        let cursorLocation = NSEvent.mouseLocation
        let activeScreen = NSScreen.screens.first { $0.frame.contains(cursorLocation) }
            ?? NSScreen.main
            ?? NSScreen.screens.first

        if let activeScreen {
            let hud = PickerHUDWindowController(
                screen: activeScreen,
                model: hudModel,
                onModeChanged: { [weak self] newMode in
                    guard let self else { return }
                    self.dragStartAppKit = nil
                    self.lastRenderedTargetKey = nil
                    if newMode == .region {
                        self.hudModel.showAllSpacesList = false
                        self.hoveredTarget = nil
                        self.clearAllHighlights()
                    } else {
                        self.updateHighlight(at: NSEvent.mouseLocation)
                    }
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
            if hudModel.mode == .region {
                hudModel.mode = .window
            }
            hudModel.showAllSpacesList.toggle()
            hudController?.focusPanel()
            return true
        case kVK_ANSI_1 where !hudModel.showAllSpacesList:
            switchMode(.window)
            return true
        case kVK_ANSI_2 where !hudModel.showAllSpacesList:
            switchMode(.application)
            return true
        case kVK_ANSI_3 where !hudModel.showAllSpacesList:
            switchMode(.display)
            return true
        case kVK_ANSI_4 where !hudModel.showAllSpacesList:
            switchMode(.region)
            return true
        default:
            return false
        }
    }

    private func switchMode(_ mode: CaptureMode) {
        hudModel.mode = mode
        dragStartAppKit = nil
        lastRenderedTargetKey = nil
        if mode == .region {
            hudModel.showAllSpacesList = false
            hoveredTarget = nil
            clearAllHighlights()
        } else {
            updateHighlight(at: NSEvent.mouseLocation)
        }
    }

    // MARK: - Mouse Handling (Click vs Drag-to-Crop)

    private func handleOverlayMouseDown(at appKitPoint: NSPoint) {
        if hudModel.mode == .region {
            dragStartAppKit = appKitPoint
            clearAllHighlights()
        } else {
            confirmHoveredSelection()
        }
    }

    private func handleOverlayMouseDragged(to appKitPoint: NSPoint) {
        guard hudModel.mode == .region, let start = dragStartAppKit else { return }
        let cgStart = ShareableContentProvider.cgPoint(fromAppKit: start)
        let cgEnd = ShareableContentProvider.cgPoint(fromAppKit: appKitPoint)
        let cgRect = normalizedRect(from: cgStart, to: cgEnd)
        guard cgRect.width >= 4, cgRect.height >= 4 else { return }

        let matchedWindow = bestMatchingWindow(forCGRect: cgRect)
        let title = "\(Int(cgRect.width)) × \(Int(cgRect.height))"
        let subtitle: String
        let icon: NSImage?
        if let matchedWindow {
            subtitle = matchedWindow.displayTitle
            icon = matchedWindow.appIcon
        } else {
            subtitle = L10n.shared.t(.modeDisplay)
            icon = NSImage(systemSymbolName: "crop", accessibilityDescription: nil)
        }

        renderCustomHighlight(
            cgRects: [cgRect],
            primaryCGRect: cgRect,
            cornerRadius: 10,
            title: title,
            subtitle: subtitle,
            modeLabel: L10n.shared.t(.modeRegion),
            appIcon: icon,
            isLiveDragging: true
        )
    }

    private func handleOverlayMouseUp(at appKitPoint: NSPoint) {
        guard hudModel.mode == .region, let start = dragStartAppKit else { return }
        dragStartAppKit = nil

        let cgStart = ShareableContentProvider.cgPoint(fromAppKit: start)
        let cgEnd = ShareableContentProvider.cgPoint(fromAppKit: appKitPoint)
        let cgRect = normalizedRect(from: cgStart, to: cgEnd)

        guard cgRect.width >= 32, cgRect.height >= 32 else {
            clearAllHighlights()
            return
        }

        if let target = buildRegionTarget(forCGRect: cgRect) {
            completeSelection(with: target)
        } else {
            clearAllHighlights()
        }
    }

    private func normalizedRect(from a: CGPoint, to b: CGPoint) -> CGRect {
        CGRect(
            x: min(a.x, b.x),
            y: min(a.y, b.y),
            width: abs(b.x - a.x),
            height: abs(b.y - a.y)
        )
    }

    /// If >= 75% of the dragged region lies inside a single front-most on-screen window,
    /// binds the crop to that window so it continues tracking even if moved or on another Space.
    private func bestMatchingWindow(forCGRect cgRect: CGRect) -> CaptureTarget? {
        guard let snapshot else { return nil }
        let area = cgRect.width * cgRect.height
        guard area > 0 else { return nil }

        for window in snapshot.onScreenWindows {
            let intersection = cgRect.intersection(window.sourceFrame)
            guard !intersection.isNull else { continue }
            let overlapRatio = (intersection.width * intersection.height) / area
            if overlapRatio >= 0.75 {
                return window
            }
        }
        return nil
    }

    private func buildRegionTarget(forCGRect cgRect: CGRect) -> CaptureTarget? {
        guard let snapshot else { return nil }

        if let matchedWindow = bestMatchingWindow(forCGRect: cgRect),
           case let .window(windowID, title, appName, bundleID, pid, windowFrame) = matchedWindow.kind {
            let clipped = cgRect.intersection(windowFrame)
            guard !clipped.isNull, clipped.width >= 24, clipped.height >= 24 else { return nil }
            let localCrop = CGRect(
                x: clipped.origin.x - windowFrame.origin.x,
                y: clipped.origin.y - windowFrame.origin.y,
                width: clipped.width,
                height: clipped.height
            )
            return CaptureTarget(
                kind: .windowRegion(
                    windowID: windowID,
                    title: title,
                    appName: appName,
                    bundleID: bundleID,
                    pid: pid,
                    windowFrame: windowFrame,
                    cropRect: localCrop
                )
            )
        }

        let center = CGPoint(x: cgRect.midX, y: cgRect.midY)
        let matchedDisplay = snapshot.displays.first(where: { $0.sourceFrame.contains(center) }) ?? snapshot.displays.first
        guard let matchedDisplay,
              case let .display(displayID, name, displayFrame) = matchedDisplay.kind else {
            return nil
        }

        let clipped = cgRect.intersection(displayFrame)
        guard !clipped.isNull, clipped.width >= 24, clipped.height >= 24 else { return nil }
        let localCrop = CGRect(
            x: clipped.origin.x - displayFrame.origin.x,
            y: clipped.origin.y - displayFrame.origin.y,
            width: clipped.width,
            height: clipped.height
        )
        return CaptureTarget(
            kind: .displayRegion(
                displayID: displayID,
                name: name,
                displayFrame: displayFrame,
                cropRect: localCrop
            )
        )
    }

    // MARK: - Hover Highlighting (Window / App / Display modes)

    private func updateHighlight(at appKitMouse: NSPoint) {
        guard let snapshot else { return }

        if let hudFrame = hudController?.window?.frame, hudFrame.contains(appKitMouse) {
            updateCursor(overHUD: true)
            if dragStartAppKit == nil && lastRenderedTargetKey != nil {
                clearAllHighlights()
                hoveredTarget = nil
                lastRenderedTargetKey = nil
            }
            return
        }
        updateCursor(overHUD: false)

        if hudModel.mode == .region {
            return
        }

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

        case .region:
            break
        }
    }

    private func renderHighlight(cgRects: [CGRect], primaryCGRect: CGRect, target: CaptureTarget) {
        renderCustomHighlight(
            cgRects: cgRects,
            primaryCGRect: primaryCGRect,
            cornerRadius: target.mode == .display ? 16 : 12,
            title: target.displayTitle,
            subtitle: target.subtitle,
            modeLabel: target.mode.label,
            appIcon: target.appIcon,
            isLiveDragging: false
        )
    }

    private func renderCustomHighlight(
        cgRects: [CGRect],
        primaryCGRect: CGRect,
        cornerRadius: CGFloat,
        title: String,
        subtitle: String,
        modeLabel: String,
        appIcon: NSImage?,
        isLiveDragging: Bool
    ) {
        let primaryAppKit = ShareableContentProvider.appKitRect(fromCG: primaryCGRect)
        let primaryMidAppKit = NSPoint(x: primaryAppKit.midX, y: primaryAppKit.midY)

        for overlay in overlayWindows {
            let screenFrame = overlay.screenFrame
            var localRegions: [HighlightRegion] = []

            for cgRect in cgRects {
                let appKitRect = ShareableContentProvider.appKitRect(fromCG: cgRect)
                let intersection = appKitRect.intersection(screenFrame)
                guard !intersection.isNull, intersection.width > 4, intersection.height > 4 else { continue }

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
                overlay.update(state: HighlightOverlayState(isLiveDragging: isLiveDragging))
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
                        title: title,
                        subtitle: subtitle,
                        modeLabel: modeLabel,
                        appIcon: appIcon,
                        isLiveDragging: isLiveDragging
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
        dragStartAppKit = nil
        AppState.shared.isPickerActive = false
    }
}
