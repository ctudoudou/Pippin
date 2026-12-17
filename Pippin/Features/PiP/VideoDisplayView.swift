import AppKit
import QuartzCore
import SwiftUI

struct VideoDisplayView: NSViewRepresentable {
    let engine: CaptureEngine
    let onDoubleClick: () -> Void

    func makeNSView(context: Context) -> SurfaceDisplayNSView {
        let view = SurfaceDisplayNSView()
        view.onDoubleClick = onDoubleClick
        engine.attach(layer: view.surfaceLayer)
        return view
    }

    func updateNSView(_ nsView: SurfaceDisplayNSView, context: Context) {
        nsView.onDoubleClick = onDoubleClick
        engine.attach(layer: nsView.surfaceLayer)
    }
}

/// Zero-copy `CALayer` display surface supporting native window dragging and double-click activation.
final class SurfaceDisplayNSView: NSView {
    let surfaceLayer = CALayer()
    var onDoubleClick: (() -> Void)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer = surfaceLayer
        surfaceLayer.contentsGravity = .resizeAspect
        surfaceLayer.backgroundColor = NSColor(calibratedWhite: 0.07, alpha: 1.0).cgColor
        surfaceLayer.magnificationFilter = .trilinear
        surfaceLayer.minificationFilter = .trilinear
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var mouseDownCanMoveWindow: Bool { true }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 {
            onDoubleClick?()
            return
        }
        window?.performDrag(with: event)
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        surfaceLayer.frame = bounds
        CATransaction.commit()
    }
}
