import AppKit
import AVFoundation
import SwiftUI

struct VideoDisplayView: NSViewRepresentable {
    let engine: CaptureEngine

    func makeNSView(context: Context) -> SampleBufferNSView {
        let view = SampleBufferNSView()
        engine.attach(displayLayer: view.displayLayer)
        return view
    }

    func updateNSView(_ nsView: SampleBufferNSView, context: Context) {
        engine.attach(displayLayer: nsView.displayLayer)
    }
}

final class SampleBufferNSView: NSView {
    let displayLayer = AVSampleBufferDisplayLayer()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer = displayLayer
        displayLayer.videoGravity = .resizeAspect
        displayLayer.backgroundColor = NSColor.black.cgColor
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        displayLayer.frame = bounds
        CATransaction.commit()
    }
}
