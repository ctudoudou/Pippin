import AppKit
import CoreMedia
import CoreVideo
import Foundation
import IOSurface
import Observation
import QuartzCore
import ScreenCaptureKit

enum CaptureStatus: Equatable, Sendable {
    case starting
    case running
    case paused
    case sourceUnavailable(String)
    case error(String)
}

/// High-efficiency ScreenCaptureKit stream feeding a zero-copy `CALayer` (`IOSurface`).
/// Adapts capture resolution to the PiP window size and guards against Safari inactive-Space black frames.
@MainActor
@Observable
final class CaptureEngine {
    let target: CaptureTarget
    private(set) var status: CaptureStatus = .starting
    private(set) var isPaused: Bool = false
    private(set) var isVideoSuspendedOnInactiveSpace: Bool = false
    private(set) var contentAspectRatio: CGFloat

    @ObservationIgnored private var stream: SCStream?
    @ObservationIgnored private var outputHandler: StreamOutputHandler?
    @ObservationIgnored private var terminationObserver: NSObjectProtocol?
    @ObservationIgnored private var currentSourcePointSize: CGSize = .zero
    @ObservationIgnored private var currentSourceCropRect: CGRect?
    @ObservationIgnored private var currentStreamConfig: SCStreamConfiguration?
    @ObservationIgnored private var resizeConfigTask: Task<Void, Never>?
    @ObservationIgnored private weak var targetLayer: CALayer?

    @ObservationIgnored private let sampleQueue = DispatchQueue(
        label: "com.ctudoudou.Pippin.capture",
        qos: .userInteractive
    )

    init(target: CaptureTarget) {
        self.target = target
        self.contentAspectRatio = target.aspectRatio
    }

    func attach(layer: CALayer) {
        self.targetLayer = layer
        outputHandler?.setTargetLayer(layer)
    }

    func start(initialWindowPointSize: CGSize) async {
        status = .starting
        isVideoSuspendedOnInactiveSpace = false

        do {
            let shareable = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
            let (filter, sourcePointSize, cropRect) = try makeFilterAndSourceSize(from: shareable)
            self.currentSourcePointSize = sourcePointSize
            self.currentSourceCropRect = cropRect

            if sourcePointSize.width > 10 && sourcePointSize.height > 10 {
                contentAspectRatio = min(max(sourcePointSize.width / sourcePointSize.height, 0.35), 4.0)
            }

            let config = makeStreamConfiguration(forWindowPointSize: initialWindowPointSize)
            self.currentStreamConfig = config

            let handler = StreamOutputHandler(
                targetLayer: targetLayer,
                enableBlackFrameGuard: target.shouldGuardInactiveSpaceBlackFrames,
                onFirstFrame: { [weak self] in
                    Task { @MainActor [weak self] in
                        guard let self else { return }
                        if !self.isPaused {
                            self.status = .running
                        }
                    }
                },
                onBlackFrameStateChanged: { [weak self] isSuspended in
                    Task { @MainActor [weak self] in
                        guard let self else { return }
                        if self.isVideoSuspendedOnInactiveSpace != isSuspended {
                            self.isVideoSuspendedOnInactiveSpace = isSuspended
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

    /// Dynamically adapts ScreenCaptureKit output resolution to match the PiP window's Retina size,
    /// avoiding unnecessary GPU/VRAM bandwidth when the PiP is small while staying razor-sharp when enlarged.
    func updateCaptureSize(forWindowPointSize pointSize: CGSize) {
        guard stream != nil, pointSize.width >= 100, pointSize.height >= 60 else { return }
        resizeConfigTask?.cancel()
        resizeConfigTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 220_000_000)
            guard !Task.isCancelled, let self, let stream = self.stream else { return }
            let updated = self.makeStreamConfiguration(forWindowPointSize: pointSize)
            if let current = self.currentStreamConfig,
               abs(current.width - updated.width) < 48,
               abs(current.height - updated.height) < 48 {
                return
            }
            self.currentStreamConfig = updated
            try? await stream.updateConfiguration(updated)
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
        resizeConfigTask?.cancel()
        resizeConfigTask = nil

        if let observer = terminationObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
            terminationObserver = nil
        }

        let currentStream = stream
        stream = nil
        outputHandler?.setTargetLayer(nil)
        outputHandler = nil

        if let currentStream {
            Task {
                try? await currentStream.stopCapture()
            }
        }
    }

    private func makeStreamConfiguration(forWindowPointSize windowPointSize: CGSize) -> SCStreamConfiguration {
        let scale = NSScreen.main?.backingScaleFactor ?? 2.0
        let pixelSize = adaptivePixelSize(windowPointSize: windowPointSize, sourcePointSize: currentSourcePointSize, scale: scale)

        let config = SCStreamConfiguration()
        config.width = Int(pixelSize.width)
        config.height = Int(pixelSize.height)
        let fps = max(AppSettings.shared.targetFrameRate, 15)
        config.minimumFrameInterval = CMTime(value: 1, timescale: CMTimeScale(fps))
        config.queueDepth = 2
        config.showsCursor = true
        config.capturesAudio = false
        config.pixelFormat = kCVPixelFormatType_32BGRA
        config.scalesToFit = true
        config.shouldBeOpaque = true
        if let cropRect = currentSourceCropRect {
            config.sourceRect = cropRect
        }
        if !target.isDisplayBased {
            config.ignoreShadowsSingleWindow = true
        }
        return config
    }

    private func adaptivePixelSize(
        windowPointSize: CGSize,
        sourcePointSize: CGSize,
        scale: CGFloat
    ) -> CGSize {
        let desiredW = max(windowPointSize.width * scale, 480)
        let desiredH = max(windowPointSize.height * scale, 270)

        let sourceW = sourcePointSize.width > 10 ? sourcePointSize.width * scale : desiredW
        let sourceH = sourcePointSize.height > 10 ? sourcePointSize.height * scale : desiredH

        // Never upscale beyond native source resolution, and cap at 2560px longest side.
        var w = min(desiredW, sourceW)
        var h = min(desiredH, sourceH)
        let maxDim: CGFloat = 2560
        let longest = max(w, h)
        if longest > maxDim && longest > 0 {
            let factor = maxDim / longest
            w *= factor
            h *= factor
        }

        // Preserve source aspect ratio cleanly with even pixel dimensions.
        let ratio = contentAspectRatio
        h = round(w / ratio)
        let evenW = max(Int(w) & ~1, 320)
        let evenH = max(Int(h) & ~1, 180)
        return CGSize(width: evenW, height: evenH)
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
                self.status = .sourceUnavailable(L10n.shared.t(.appClosedMessage))
                self.stop()
            }
        }
    }

    private func makeFilterAndSourceSize(from content: SCShareableContent) throws -> (SCContentFilter, CGSize, CGRect?) {
        let ownPID = ProcessInfo.processInfo.processIdentifier
        let ownApp = content.applications.filter { $0.processID == ownPID }

        switch target.kind {
        case let .window(windowID, _, _, _, _, fallbackFrame):
            guard let scWindow = content.windows.first(where: { $0.windowID == windowID }) else {
                throw NSError(
                    domain: "Pippin.Capture",
                    code: 404,
                    userInfo: [NSLocalizedDescriptionKey: L10n.shared.t(.appClosedMessage)]
                )
            }
            let filter = SCContentFilter(desktopIndependentWindow: scWindow)
            let size = scWindow.frame.width > 10 ? scWindow.frame.size : fallbackFrame.size
            return (filter, size, nil)

        case let .windowRegion(windowID, _, _, _, _, fallbackWindowFrame, cropRect):
            guard let scWindow = content.windows.first(where: { $0.windowID == windowID }) else {
                throw NSError(
                    domain: "Pippin.Capture",
                    code: 404,
                    userInfo: [NSLocalizedDescriptionKey: L10n.shared.t(.appClosedMessage)]
                )
            }
            let filter = SCContentFilter(desktopIndependentWindow: scWindow)
            let boundsSize = scWindow.frame.width > 10 ? scWindow.frame.size : fallbackWindowFrame.size
            let clamped = clampRect(cropRect, inside: boundsSize)
            return (filter, clamped.size, clamped)

        case let .application(pid, _, _, displayID, fallbackFrame):
            let appWindows = content.windows
                .filter { $0.owningApplication?.processID == pid && $0.windowLayer == 0 && $0.frame.width >= 80 && $0.frame.height >= 60 }
                .sorted { ($0.frame.width * $0.frame.height) > ($1.frame.width * $1.frame.height) }

            if let primaryWindow = appWindows.first {
                let filter = SCContentFilter(desktopIndependentWindow: primaryWindow)
                let size = primaryWindow.frame.width > 10 ? primaryWindow.frame.size : fallbackFrame.size
                return (filter, size, nil)
            }

            guard let scApp = content.applications.first(where: { $0.processID == pid }) else {
                throw NSError(
                    domain: "Pippin.Capture",
                    code: 404,
                    userInfo: [NSLocalizedDescriptionKey: L10n.shared.t(.appClosedMessage)]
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
            let filter = SCContentFilter(display: scDisplay, including: [scApp], exceptingWindows: [])
            let size = fallbackFrame.width > 10 ? fallbackFrame.size : CGSize(width: scDisplay.width, height: scDisplay.height)
            return (filter, size, nil)

        case let .display(displayID, _, _):
            let scDisplay = content.displays.first(where: { $0.displayID == displayID }) ?? content.displays.first
            guard let scDisplay else {
                throw NSError(
                    domain: "Pippin.Capture",
                    code: 404,
                    userInfo: [NSLocalizedDescriptionKey: "The selected display is unavailable."]
                )
            }
            let filter = SCContentFilter(display: scDisplay, excludingApplications: ownApp, exceptingWindows: [])
            return (filter, CGSize(width: scDisplay.width, height: scDisplay.height), nil)

        case let .displayRegion(displayID, _, _, cropRect):
            let scDisplay = content.displays.first(where: { $0.displayID == displayID }) ?? content.displays.first
            guard let scDisplay else {
                throw NSError(
                    domain: "Pippin.Capture",
                    code: 404,
                    userInfo: [NSLocalizedDescriptionKey: "The selected display is unavailable."]
                )
            }
            let filter = SCContentFilter(display: scDisplay, excludingApplications: ownApp, exceptingWindows: [])
            let boundsSize = CGSize(width: scDisplay.width, height: scDisplay.height)
            let clamped = clampRect(cropRect, inside: boundsSize)
            return (filter, clamped.size, clamped)
        }
    }

    private func clampRect(_ rect: CGRect, inside size: CGSize) -> CGRect {
        let maxW = max(size.width, 32)
        let maxH = max(size.height, 32)
        let x = min(max(rect.origin.x, 0), maxW - 32)
        let y = min(max(rect.origin.y, 0), maxH - 32)
        let w = min(max(rect.width, 32), maxW - x)
        let h = min(max(rect.height, 32), maxH - y)
        return CGRect(x: x, y: y, width: w, height: h)
    }
}

private final class StreamOutputHandler: NSObject, SCStreamOutput, SCStreamDelegate, @unchecked Sendable {
    private let lock = NSLock()
    private weak var targetLayer: CALayer?
    private let enableBlackFrameGuard: Bool
    private var isPaused: Bool = false
    private var hasDeliveredFirstFrame: Bool = false
    private var hasNonBlackFrame: Bool = false
    private var isCurrentlyBlackSuspended: Bool = false

    private let onFirstFrame: @Sendable () -> Void
    private let onBlackFrameStateChanged: @Sendable (Bool) -> Void
    private let onStreamStopped: @Sendable (String) -> Void

    init(
        targetLayer: CALayer?,
        enableBlackFrameGuard: Bool,
        onFirstFrame: @escaping @Sendable () -> Void,
        onBlackFrameStateChanged: @escaping @Sendable (Bool) -> Void,
        onStreamStopped: @escaping @Sendable (String) -> Void
    ) {
        self.targetLayer = targetLayer
        self.enableBlackFrameGuard = enableBlackFrameGuard
        self.onFirstFrame = onFirstFrame
        self.onBlackFrameStateChanged = onBlackFrameStateChanged
        self.onStreamStopped = onStreamStopped
        super.init()
    }

    func setTargetLayer(_ layer: CALayer?) {
        lock.lock()
        self.targetLayer = layer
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

        if let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
           let statusRaw = attachments.first?[.status] as? Int,
           let frameStatus = SCFrameStatus(rawValue: statusRaw),
           frameStatus != .complete {
            return
        }

        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer),
              let surfaceRef = CVPixelBufferGetIOSurface(pixelBuffer) else {
            return
        }

        let surface = surfaceRef.takeUnretainedValue()

        lock.lock()
        let paused = isPaused
        let hadNonBlack = hasNonBlackFrame
        let wasBlackSuspended = isCurrentlyBlackSuspended
        let first = !hasDeliveredFirstFrame
        if first { hasDeliveredFirstFrame = true }
        let layer = targetLayer
        lock.unlock()

        if first {
            onFirstFrame()
        }

        guard !paused, let layer else { return }

        // Detect completely pitch-black frames only for apps known to suspend hardware video
        // compositing on inactive Spaces (e.g. Safari/WebKit/TV) so pure-black terminals
        // like iTerm2 never trigger false positives.
        if enableBlackFrameGuard {
            let isPitchBlack = Self.isUniformlyPitchBlack(pixelBuffer)
            if isPitchBlack && hadNonBlack {
                if !wasBlackSuspended {
                    lock.lock()
                    isCurrentlyBlackSuspended = true
                    lock.unlock()
                    onBlackFrameStateChanged(true)
                }
                return
            } else if !isPitchBlack {
                var shouldClearSuspended = false
                lock.lock()
                hasNonBlackFrame = true
                if isCurrentlyBlackSuspended {
                    isCurrentlyBlackSuspended = false
                    shouldClearSuspended = true
                }
                lock.unlock()
                if shouldClearSuspended {
                    onBlackFrameStateChanged(false)
                }
            }
        }

        // Zero-copy GPU-direct IOSurface swap on the CALayer.
        let box = UncheckedSendableSurface(surface: surface, layer: layer)
        DispatchQueue.main.async {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            box.layer.contents = box.surface
            CATransaction.commit()
        }
    }

    func stream(_ stream: SCStream, didStopWithError error: any Error) {
        onStreamStopped(error.localizedDescription)
    }

    /// Ultra-fast 25-point (5×5) interior pixel probe (< 0.02ms) to detect pitch-black suspended frames.
    private static func isUniformlyPitchBlack(_ pixelBuffer: CVPixelBuffer) -> Bool {
        let width = CVPixelBufferGetWidth(pixelBuffer)
        let height = CVPixelBufferGetHeight(pixelBuffer)
        guard width >= 16, height >= 16 else { return false }

        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }

        guard let base = CVPixelBufferGetBaseAddress(pixelBuffer) else { return false }
        let bytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer)
        let ptr = base.assumingMemoryBound(to: UInt8.self)

        let fractions = [0.12, 0.31, 0.5, 0.69, 0.88]
        let xs = fractions.map { min(max(Int(Double(width) * $0), 0), width - 1) }
        let ys = fractions.map { min(max(Int(Double(height) * $0), 0), height - 1) }

        for y in ys {
            let rowOffset = y * bytesPerRow
            for x in xs {
                let offset = rowOffset + x * 4
                let b = ptr[offset]
                let g = ptr[offset + 1]
                let r = ptr[offset + 2]
                if r > 1 || g > 1 || b > 1 {
                    return false
                }
            }
        }
        return true
    }
}

private struct UncheckedSendableSurface: @unchecked Sendable {
    let surface: IOSurfaceRef
    let layer: CALayer
}
