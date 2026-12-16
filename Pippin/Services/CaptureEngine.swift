import AVFoundation
import CoreMedia
import Foundation
import Observation
import ScreenCaptureKit

enum CaptureStatus: Equatable, Sendable {
    case starting
    case running
    case paused
    case sourceUnavailable(String)
    case error(String)
}

/// Manages a single ScreenCaptureKit capture stream feeding an `AVSampleBufferDisplayLayer`.
@MainActor
@Observable
final class CaptureEngine {
    let target: CaptureTarget
    private(set) var status: CaptureStatus = .starting
    private(set) var isPaused: Bool = false
    private(set) var contentAspectRatio: CGFloat

    @ObservationIgnored private var stream: SCStream?
    @ObservationIgnored private var outputHandler: StreamOutputHandler?
    @ObservationIgnored private var terminationObserver: NSObjectProtocol?
    @ObservationIgnored private let sampleQueue = DispatchQueue(
        label: "com.ctudoudou.Pippin.capture",
        qos: .userInteractive
    )
    @ObservationIgnored private weak var sampleBufferRenderer: AVSampleBufferVideoRenderer?

    init(target: CaptureTarget) {
        self.target = target
        self.contentAspectRatio = target.aspectRatio
    }

    func attach(displayLayer: AVSampleBufferDisplayLayer) {
        let renderer = displayLayer.sampleBufferRenderer
        self.sampleBufferRenderer = renderer
        outputHandler?.setRenderer(renderer)
    }

    func start() async {
        status = .starting

        do {
            let shareable = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
            let (filter, pixelSize) = try makeFilterAndSize(from: shareable)

            if pixelSize.width > 0 && pixelSize.height > 0 {
                contentAspectRatio = min(max(pixelSize.width / pixelSize.height, 0.4), 3.2)
            }

            let config = SCStreamConfiguration()
            config.width = max(Int(pixelSize.width), 320)
            config.height = max(Int(pixelSize.height), 180)
            let fps = max(AppSettings.shared.targetFrameRate, 15)
            config.minimumFrameInterval = CMTime(value: 1, timescale: CMTimeScale(fps))
            config.queueDepth = 3
            config.showsCursor = true
            config.capturesAudio = false
            config.pixelFormat = kCVPixelFormatType_32BGRA
            config.scalesToFit = true

            let handler = StreamOutputHandler(
                renderer: sampleBufferRenderer,
                onFirstFrame: { [weak self] in
                    Task { @MainActor [weak self] in
                        guard let self else { return }
                        if !self.isPaused {
                            self.status = .running
                        }
                    }
                },
                onStreamStopped: { [weak self] message in
                    Task { @MainActor [weak self] in
                        self?.status = .sourceUnavailable(message)
                    }
                }
            )
            self.outputHandler = handler

            let scStream = SCStream(filter: filter, configuration: config, delegate: handler)
            try scStream.addStreamOutput(handler, type: .screen, sampleHandlerQueue: sampleQueue)
            try await scStream.startCapture()

            self.stream = scStream
            installAppTerminationObserverIfNeeded()
            if status == .starting {
                status = .running
            }
        } catch {
            status = .error(error.localizedDescription)
        }
    }

    func togglePause() {
        isPaused.toggle()
        outputHandler?.setPaused(isPaused)
        if isPaused {
            status = .paused
        } else if stream != nil {
            status = .running
        }
    }

    func stop() {
        if let observer = terminationObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
            terminationObserver = nil
        }

        let currentStream = stream
        stream = nil
        outputHandler?.setRenderer(nil)
        outputHandler = nil

        if let currentStream {
            Task {
                try? await currentStream.stopCapture()
            }
        }
    }

    private func installAppTerminationObserverIfNeeded() {
        guard let ownerPID = target.ownerPID else { return }
        terminationObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didTerminateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  app.processIdentifier == ownerPID else {
                return
            }
            Task { @MainActor [weak self] in
                guard let self else { return }
                let appName = app.localizedName ?? self.target.subtitle
                self.status = .sourceUnavailable("\(appName) was closed.")
                self.stop()
            }
        }
    }

    private func makeFilterAndSize(from content: SCShareableContent) throws -> (SCContentFilter, CGSize) {
        let ownPID = ProcessInfo.processInfo.processIdentifier
        let ownApp = content.applications.filter { $0.processID == ownPID }
        let scale = NSScreen.main?.backingScaleFactor ?? 2.0

        switch target.kind {
        case let .window(windowID, _, _, _, _, fallbackFrame):
            guard let scWindow = content.windows.first(where: { $0.windowID == windowID }) else {
                throw NSError(
                    domain: "Pippin.Capture",
                    code: 404,
                    userInfo: [NSLocalizedDescriptionKey: "The selected window is no longer available."]
                )
            }
            let filter = SCContentFilter(desktopIndependentWindow: scWindow)
            let frame = scWindow.frame.width > 10 ? scWindow.frame : fallbackFrame
            return (filter, cappedPixelSize(for: frame.size, scale: scale))

        case let .application(pid, _, _, displayID, fallbackFrame):
            // Prefer desktop-independent window capture for the app's primary window so it stays
            // live even when the user switches to another Space or full-screen desktop.
            let appWindows = content.windows
                .filter { $0.owningApplication?.processID == pid && $0.windowLayer == 0 && $0.frame.width >= 80 && $0.frame.height >= 60 }
                .sorted { ($0.frame.width * $0.frame.height) > ($1.frame.width * $1.frame.height) }

            if let primaryWindow = appWindows.first {
                let filter = SCContentFilter(desktopIndependentWindow: primaryWindow)
                let frame = primaryWindow.frame.width > 10 ? primaryWindow.frame : fallbackFrame
                return (filter, cappedPixelSize(for: frame.size, scale: scale))
            }

            guard let scApp = content.applications.first(where: { $0.processID == pid }) else {
                throw NSError(
                    domain: "Pippin.Capture",
                    code: 404,
                    userInfo: [NSLocalizedDescriptionKey: "The selected application is no longer running."]
                )
            }
            let scDisplay = content.displays.first(where: { $0.displayID == displayID }) ?? content.displays.first
            guard let scDisplay else {
                throw NSError(
                    domain: "Pippin.Capture",
                    code: 404,
                    userInfo: [NSLocalizedDescriptionKey: "No active display found."]
                )
            }
            let filter = SCContentFilter(
                display: scDisplay,
                including: [scApp],
                exceptingWindows: []
            )
            let baseSize = fallbackFrame.width > 10
                ? fallbackFrame.size
                : CGSize(width: scDisplay.width, height: scDisplay.height)
            return (filter, cappedPixelSize(for: baseSize, scale: scale))

        case let .display(displayID, _, _):
            let scDisplay = content.displays.first(where: { $0.displayID == displayID }) ?? content.displays.first
            guard let scDisplay else {
                throw NSError(
                    domain: "Pippin.Capture",
                    code: 404,
                    userInfo: [NSLocalizedDescriptionKey: "The selected display is unavailable."]
                )
            }
            let filter = SCContentFilter(
                display: scDisplay,
                excludingApplications: ownApp,
                exceptingWindows: []
            )
            let baseSize = CGSize(width: scDisplay.width, height: scDisplay.height)
            return (filter, cappedPixelSize(for: baseSize, scale: scale))
        }
    }

    private func cappedPixelSize(for points: CGSize, scale: CGFloat) -> CGSize {
        let maxDimension: CGFloat = 2560
        var width = points.width * scale
        var height = points.height * scale
        let longest = max(width, height)
        if longest > maxDimension && longest > 0 {
            let ratio = maxDimension / longest
            width *= ratio
            height *= ratio
        }
        // Ensure even dimensions for hardware video pipelines.
        let evenW = max(Int(width) & ~1, 2)
        let evenH = max(Int(height) & ~1, 2)
        return CGSize(width: evenW, height: evenH)
    }
}

private final class StreamOutputHandler: NSObject, SCStreamOutput, SCStreamDelegate, @unchecked Sendable {
    private let lock = NSLock()
    private weak var renderer: AVSampleBufferVideoRenderer?
    private var isPaused: Bool = false
    private var hasDeliveredFirstFrame: Bool = false

    private let onFirstFrame: @Sendable () -> Void
    private let onStreamStopped: @Sendable (String) -> Void

    init(
        renderer: AVSampleBufferVideoRenderer?,
        onFirstFrame: @escaping @Sendable () -> Void,
        onStreamStopped: @escaping @Sendable (String) -> Void
    ) {
        self.renderer = renderer
        self.onFirstFrame = onFirstFrame
        self.onStreamStopped = onStreamStopped
        super.init()
    }

    func setRenderer(_ renderer: AVSampleBufferVideoRenderer?) {
        lock.lock()
        self.renderer = renderer
        lock.unlock()
    }

    func setPaused(_ paused: Bool) {
        lock.lock()
        isPaused = paused
        lock.unlock()
    }

    func stream(
        _ stream: SCStream,
        didOutputSampleBuffer sampleBuffer: CMSampleBuffer,
        of outputType: SCStreamOutputType
    ) {
        guard outputType == .screen, sampleBuffer.isValid else { return }

        // Only enqueue complete frames so blank/idle notifications don't clear the view.
        if let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
           let statusRaw = attachments.first?[.status] as? Int,
           let frameStatus = SCFrameStatus(rawValue: statusRaw),
           frameStatus != .complete {
            return
        }

        lock.lock()
        let first = !hasDeliveredFirstFrame
        if first { hasDeliveredFirstFrame = true }
        let activeRenderer = renderer
        let paused = isPaused
        lock.unlock()

        if first {
            onFirstFrame()
        }

        guard !paused, let activeRenderer else { return }

        if activeRenderer.status == .failed {
            activeRenderer.flush()
        }
        activeRenderer.enqueue(sampleBuffer)
    }

    func stream(_ stream: SCStream, didStopWithError error: any Error) {
        onStreamStopped(error.localizedDescription)
    }
}
