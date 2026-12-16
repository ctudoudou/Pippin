import AppKit
import SwiftUI

final class PiPPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class PiPWindowController: NSWindowController, NSWindowDelegate {
    let id: UUID
    let engine: CaptureEngine

    private let opacitySteps: [Double] = [1.0, 0.65, 0.35]
    private var opacityIndex: Int = 0
    private var snapWorkItem: DispatchWorkItem?
    private var resizeAnchorFrame: NSRect?
    private let onClose: (UUID) -> Void

    init(target: CaptureTarget, initialOrigin: CGPoint, onClose: @escaping (UUID) -> Void) {
        self.id = target.id
        self.engine = CaptureEngine(target: target)
        self.onClose = onClose

        let aspect = target.aspectRatio
        let defaultWidth: CGFloat = 400
        let defaultHeight = round(defaultWidth / aspect)
        let initialFrame = NSRect(
            x: initialOrigin.x,
            y: initialOrigin.y,
            width: defaultWidth,
            height: max(defaultHeight, 150)
        )

        let panel = PiPPanel(
            contentRect: initialFrame,
            styleMask: [.borderless, .resizable, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        panel.level = .floating
        panel.collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .ignoresCycle
        ]
        panel.isMovableByWindowBackground = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.worksWhenModal = true
        panel.isReleasedWhenClosed = false
        panel.minSize = NSSize(width: 220, height: 124)
        panel.maxSize = NSSize(width: 1440, height: 1000)
        panel.contentAspectRatio = NSSize(width: aspect, height: 1.0)

        super.init(window: panel)
        panel.delegate = self

        panel.alphaValue = 0
        refreshRootView(applyAlpha: false)
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.2
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = opacitySteps[opacityIndex]
        }

        Task { [weak self] in
            guard let self else { return }
            await self.engine.start()
            self.updateAspectRatioIfNeeded()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func tearDown() {
        snapWorkItem?.cancel()
        engine.stop()
        window?.orderOut(nil)
        window?.close()
    }

    private func refreshRootView(applyAlpha: Bool = true) {
        guard let panel = window else { return }
        let level = opacitySteps[opacityIndex]
        if applyAlpha {
            panel.alphaValue = level
        }

        let rootView = PiPContentView(
            engine: engine,
            opacityLevel: level,
            onCycleOpacity: { [weak self] in
                self?.cycleOpacity()
            },
            onJumpToSource: { [weak self] in
                guard let self else { return }
                WindowActivationService.jumpToSource(self.engine.target)
            },
            onClose: { [weak self] in
                guard let self else { return }
                self.onClose(self.id)
            },
            onResizeDrag: { [weak self] translation in
                self?.handleInteractiveResize(translation: translation)
            },
            onResizeEnd: { [weak self] in
                self?.resizeAnchorFrame = nil
                self?.scheduleEdgeSnap()
            }
        )

        if let hosting = panel.contentViewController as? NSHostingController<PiPContentView> {
            hosting.rootView = rootView
        } else {
            let hosting = NSHostingController(rootView: rootView)
            hosting.view.wantsLayer = true
            hosting.view.layer?.backgroundColor = NSColor.clear.cgColor
            panel.contentViewController = hosting
        }
    }

    private func handleInteractiveResize(translation: CGSize) {
        guard let panel = window else { return }
        if resizeAnchorFrame == nil {
            resizeAnchorFrame = panel.frame
        }
        guard let anchor = resizeAnchorFrame else { return }

        let ratio = engine.contentAspectRatio
        let proposedWidth = min(max(anchor.width + translation.width, panel.minSize.width), panel.maxSize.width)
        let proposedHeight = min(max(round(proposedWidth / ratio), panel.minSize.height), panel.maxSize.height)
        let finalWidth = round(proposedHeight * ratio)

        // Keep top-left corner anchored while dragging bottom-right grip.
        let newOriginY = anchor.maxY - proposedHeight
        let newFrame = NSRect(x: anchor.minX, y: newOriginY, width: finalWidth, height: proposedHeight)
        panel.setFrame(newFrame, display: true)
    }

    private func cycleOpacity() {
        opacityIndex = (opacityIndex + 1) % opacitySteps.count
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.15
            window?.animator().alphaValue = opacitySteps[opacityIndex]
        }
        refreshRootView()
    }

    private func updateAspectRatioIfNeeded() {
        guard let panel = window else { return }
        let ratio = engine.contentAspectRatio
        panel.contentAspectRatio = NSSize(width: ratio, height: 1.0)
        let currentWidth = panel.frame.width
        let newHeight = max(round(currentWidth / ratio), panel.minSize.height)
        var frame = panel.frame
        frame.size.height = newHeight
        panel.setFrame(frame, display: true, animate: true)
    }

    // MARK: - NSWindowDelegate (Gentle Edge Snapping)

    func windowDidMove(_ notification: Notification) {
        scheduleEdgeSnap()
    }

    private func scheduleEdgeSnap() {
        guard AppSettings.shared.edgeSnapping else { return }
        snapWorkItem?.cancel()

        let item = DispatchWorkItem { [weak self] in
            self?.snapToNearestEdgeIfClose()
        }
        snapWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14, execute: item)
    }

    private func snapToNearestEdgeIfClose() {
        guard let panel = window, let screen = panel.screen else { return }
        guard NSEvent.pressedMouseButtons == 0 else { return }

        let visible = screen.visibleFrame
        let margin: CGFloat = 16
        let threshold: CGFloat = 26
        var frame = panel.frame
        var snapped = false

        let leftTarget = visible.minX + margin
        let rightTarget = visible.maxX - frame.width - margin
        let bottomTarget = visible.minY + margin
        let topTarget = visible.maxY - frame.height - margin

        if abs(frame.minX - leftTarget) < threshold {
            frame.origin.x = leftTarget
            snapped = true
        } else if abs(frame.minX - rightTarget) < threshold {
            frame.origin.x = rightTarget
            snapped = true
        }

        if abs(frame.minY - bottomTarget) < threshold {
            frame.origin.y = bottomTarget
            snapped = true
        } else if abs(frame.minY - topTarget) < threshold {
            frame.origin.y = topTarget
            snapped = true
        }

        if snapped {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.16
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                panel.animator().setFrame(frame, display: true)
            }
        }
    }
}
