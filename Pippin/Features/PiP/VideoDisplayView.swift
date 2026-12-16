import AppKit
import AVFoundation
import SwiftUI

struct VideoDisplayView: NSViewRepresentable {
    let engine: CaptureEngine
    let onDoubleClick: () -> Void

    func makeNSView(context: Context) -> SampleBufferNSView {
        let view = SampleBufferNSView()
        view.onDoubleClick = onDoubleClick
        engine.attach(displayLayer: view.displayLayer)
        return view
    }

    func updateNSView(_ nsView: SampleBufferNSView, context: Context) {
        nsView.onDoubleClick = onDoubleClick
        engine.attach(displayLayer: nsView.displayLayer)
    }
}

final class SampleBufferNSView: NSView {
    let displayLayer = AVSampleBufferDisplayLayer()
    var onDoubleClick: (() -> Void)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer = displayLayer
        displayLayer.videoGravity = .resizeAspect
        displayLayer.backgroundColor = NSColor(calibratedWhite: 0.08, alpha: 1.0).cgColor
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
        displayLayer.frame = bounds
        CATransaction.commit()
    }
}
