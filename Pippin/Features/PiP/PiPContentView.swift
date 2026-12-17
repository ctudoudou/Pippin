import AppKit
import SwiftUI

struct PiPContentView: View {
    @Bindable var engine: CaptureEngine
    @Bindable var l10n = L10n.shared
    let opacityLevel: Double
    let onCycleOpacity: () -> Void
    let onJumpToSource: () -> Void
    let onClose: () -> Void
    let onResizeEnd: (CGSize) -> Void

    @State private var isHovering = false

    private let cornerRadius: CGFloat = 14

    var body: some View {
        ZStack {
            VideoDisplayView(engine: engine, onDoubleClick: onJumpToSource)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))

            statusOverlay

            if isHovering || engine.isPaused {
                hoverChrome
                    .transition(.opacity.animation(.easeInOut(duration: 0.16)))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(isHovering ? 0.42 : 0.20),
                            Color.white.opacity(isHovering ? 0.16 : 0.08)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 1
                )
                .allowsHitTesting(false)
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.16)) {
                isHovering = hovering
            }
        }
        .contextMenu {
            if engine.target.mode != .display {
                Button(l10n.t(.jumpToSource)) {
                    onJumpToSource()
                }
            }
            Button(engine.isPaused ? l10n.t(.resumeFrame) : l10n.t(.pauseFrame)) {
                engine.togglePause()
            }
            Button("\(l10n.t(.cycleOpacity)) (\(Int(opacityLevel * 100))%)") {
                onCycleOpacity()
            }
            Divider()
            Button(l10n.t(.closePiP)) {
                onClose()
            }
            Button(l10n.t(.closeAllPiPWindows)) {
                PiPWindowManager.shared.closeAll()
            }
        }
    }

    @ViewBuilder
    private var statusOverlay: some View {
        switch engine.status {
        case .starting:
            ZStack {
                Color.black.opacity(0.6)
                ProgressView()
                    .controlSize(.small)
                    .tint(.white)
            }
            .allowsHitTesting(false)
        case .running:
            if engine.isVideoSuspendedOnInactiveSpace {
                VStack {
                    Spacer()
                    HStack(spacing: 6) {
                        Image(systemName: "moon.zzz.fill")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.orange)
                        Text(l10n.t(.inactiveSpaceVideoHint))
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(.white.opacity(0.92))
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.black.opacity(0.72), in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 0.75))
                    .padding(.bottom, isHovering ? 48 : 12)
                }
                .allowsHitTesting(false)
                .transition(.opacity)
            }
        case .paused:
            VStack {
                HStack(spacing: 5) {
                    Image(systemName: "pause.fill")
                        .font(.system(size: 9, weight: .bold))
                    Text(l10n.t(.pausedBadge))
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .tracking(0.5)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Color.orange.opacity(0.88), in: Capsule())
                .padding(.top, 10)
                Spacer()
            }
            .allowsHitTesting(false)
        case let .sourceUnavailable(message), let .error(message):
            ZStack {
                Color.black.opacity(0.78)
                VStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.title3)
                        .foregroundStyle(.orange)
                    Text(message)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.92))
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                        .padding(.horizontal, 20)
                    Button(l10n.t(.closeButton)) {
                        onClose()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
            }
        }
    }

    private var hoverChrome: some View {
        ZStack {
            VStack(spacing: 0) {
                LinearGradient(
                    colors: [Color.black.opacity(0.45), Color.clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 44)
                Spacer()
                LinearGradient(
                    colors: [Color.clear, Color.black.opacity(0.55)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 54)
            }
            .allowsHitTesting(false)

            VStack {
                HStack(alignment: .center, spacing: 8) {
                    HStack(spacing: 6) {
                        if let icon = engine.target.appIcon {
                            Image(nsImage: icon)
                                .resizable()
                                .frame(width: 14, height: 14)
                        }
                        Text(engine.target.displayTitle)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Color.black.opacity(0.48), in: Capsule())
                    .allowsHitTesting(false)

                    Spacer(minLength: 4)

                    PiPControlButton(
                        systemImage: "xmark",
                        help: l10n.t(.closePiP),
                        isDestructive: true,
                        action: onClose
                    )
                }
                .padding(10)

                Spacer()

                ZStack {
                    HStack(spacing: 4) {
                        if engine.target.mode != .display {
                            PiPControlButton(
                                systemImage: "arrow.up.forward.app",
                                help: l10n.t(.jumpToSourceHint),
                                action: onJumpToSource
                            )
                        }

                        PiPControlButton(
                            systemImage: engine.isPaused ? "play.fill" : "pause.fill",
                            help: engine.isPaused ? l10n.t(.resumeFrame) : l10n.t(.pauseFrame),
                            action: { engine.togglePause() }
                        )

                        PiPControlButton(
                            systemImage: opacitySymbol,
                            help: "\(l10n.t(.cycleOpacity)) (\(Int(opacityLevel * 100))%)",
                            action: onCycleOpacity
                        )
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(Color.black.opacity(0.60))
                            .overlay(
                                Capsule()
                                    .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.75)
                            )
                    )

                    HStack {
                        Spacer()
                        NativeResizeGrip(
                            aspectRatio: engine.contentAspectRatio,
                            onResizeEnd: onResizeEnd
                        )
                        .frame(width: 24, height: 24)
                        .help(l10n.t(.dragToResize))
                    }
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 10)
            }
        }
    }

    private var opacitySymbol: String {
        if opacityLevel >= 0.95 {
            return "circle.fill"
        } else if opacityLevel >= 0.55 {
            return "circle.lefthalf.filled"
        } else {
            return "circle.dotted"
        }
    }
}

/// Native AppKit screen-space resize grip (zero oscillation, silky 120Hz aspect-locked resize).
private struct NativeResizeGrip: NSViewRepresentable {
    let aspectRatio: CGFloat
    let onResizeEnd: (CGSize) -> Void

    func makeNSView(context: Context) -> ResizeGripNSView {
        let view = ResizeGripNSView()
        view.aspectRatio = aspectRatio
        view.onResizeEnd = onResizeEnd
        return view
    }

    func updateNSView(_ nsView: ResizeGripNSView, context: Context) {
        nsView.aspectRatio = aspectRatio
        nsView.onResizeEnd = onResizeEnd
    }
}

private final class ResizeGripNSView: NSView {
    var aspectRatio: CGFloat = 16.0 / 9.0
    var onResizeEnd: ((CGSize) -> Void)?

    private var isHovered = false
    private var trackingArea: NSTrackingArea?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingArea { removeTrackingArea(trackingArea) }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeAlways],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        isHovered = true
        needsDisplay = true
    }

    override func mouseExited(with event: NSEvent) {
        isHovered = false
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        let circleRect = bounds.insetBy(dx: 1, dy: 1)
        let path = NSBezierPath(ovalIn: circleRect)
        NSColor.black.withAlphaComponent(isHovered ? 0.72 : 0.48).setFill()
        path.fill()
        NSColor.white.withAlphaComponent(isHovered ? 0.36 : 0.18).setStroke()
        path.lineWidth = 0.75
        path.stroke()

        // Crisp diagonal corner grip lines
        NSColor.white.withAlphaComponent(isHovered ? 0.95 : 0.75).setStroke()
        let grip = NSBezierPath()
        grip.lineWidth = 1.4
        grip.lineCapStyle = .round
        grip.move(to: NSPoint(x: bounds.midX - 3, y: bounds.midY - 3))
        grip.line(to: NSPoint(x: bounds.midX + 3.5, y: bounds.midY + 3.5))
        grip.move(to: NSPoint(x: bounds.midX + 0.5, y: bounds.midY - 3.5))
        grip.line(to: NSPoint(x: bounds.midX + 3.5, y: bounds.midY - 0.5))
        grip.stroke()
    }

    override func mouseDown(with event: NSEvent) {
        guard let window else { return }
        let startMouse = NSEvent.mouseLocation
        let startFrame = window.frame
        let ratio = max(aspectRatio, 0.35)
        let minSize = window.minSize
        let maxSize = window.maxSize

        while let next = window.nextEvent(matching: [.leftMouseDragged, .leftMouseUp]) {
            let current = NSEvent.mouseLocation
            let dx = current.x - startMouse.x
            let dy = startMouse.y - current.y // Positive when dragging downward

            let widthFromX = startFrame.width + dx
            let widthFromY = (startFrame.height + dy) * ratio
            let rawWidth = abs(dx) >= abs(dy * ratio) ? widthFromX : widthFromY

            var width = min(max(rawWidth, minSize.width), maxSize.width)
            var height = round(width / ratio)
            if height < minSize.height {
                height = minSize.height
                width = round(height * ratio)
            } else if height > maxSize.height {
                height = maxSize.height
                width = round(height * ratio)
            }

            // Anchor top-left corner so the bottom-right corner follows the cursor smoothly.
            let newOriginY = startFrame.maxY - height
            let newFrame = NSRect(x: startFrame.minX, y: newOriginY, width: width, height: height)
            window.setFrame(newFrame, display: true)

            if next.type == .leftMouseUp {
                onResizeEnd?(newFrame.size)
                break
            }
        }
    }
}

private struct PiPControlButton: View {
    let systemImage: String
    let help: String
    var isDestructive: Bool = false
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(
                    Circle()
                        .fill(
                            isHovered
                                ? (isDestructive ? Color.red.opacity(0.85) : Color.white.opacity(0.24))
                                : (isDestructive ? Color.black.opacity(0.52) : Color.clear)
                        )
                )
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(help)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.12)) {
                isHovered = hovering
            }
        }
    }
}
