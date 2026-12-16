import AppKit
import SwiftUI

struct PiPContentView: View {
    @Bindable var engine: CaptureEngine
    let opacityLevel: Double
    let onCycleOpacity: () -> Void
    let onJumpToSource: () -> Void
    let onClose: () -> Void
    let onResizeDrag: (CGSize) -> Void
    let onResizeEnd: () -> Void

    @State private var isHovering = false
    @State private var dragStartSize: CGSize = .zero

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
                            Color.white.opacity(isHovering ? 0.42 : 0.22),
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
                Button("Jump to Source") {
                    onJumpToSource()
                }
            }
            Button(engine.isPaused ? "Resume" : "Pause Frame") {
                engine.togglePause()
            }
            Button("Cycle Opacity (\(Int(opacityLevel * 100))%)") {
                onCycleOpacity()
            }
            Divider()
            Button("Close PiP") {
                onClose()
            }
            Button("Close All PiP Windows") {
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
            EmptyView()
        case .paused:
            VStack {
                HStack(spacing: 5) {
                    Image(systemName: "pause.fill")
                        .font(.system(size: 9, weight: .bold))
                    Text("PAUSED")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .tracking(0.6)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Color.orange.opacity(0.85), in: Capsule())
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
                    Button("Close") {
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
            // Subtle top & bottom gradient vignette for legibility (non-blocking for drag)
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

            // Top bar: Title pill + Close button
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
                    .background(Color.black.opacity(0.45), in: Capsule())
                    .allowsHitTesting(false)

                    Spacer(minLength: 4)

                    PiPControlButton(
                        systemImage: "xmark",
                        help: "Close PiP",
                        isDestructive: true,
                        action: onClose
                    )
                }
                .padding(10)

                Spacer()

                // Bottom-center floating pill controls + bottom-right resize grip
                ZStack {
                    HStack(spacing: 4) {
                        if engine.target.mode != .display {
                            PiPControlButton(
                                systemImage: "arrow.up.forward.app",
                                help: "Jump to Source (Double-click)",
                                action: onJumpToSource
                            )
                        }

                        PiPControlButton(
                            systemImage: engine.isPaused ? "play.fill" : "pause.fill",
                            help: engine.isPaused ? "Resume" : "Pause Frame",
                            action: { engine.togglePause() }
                        )

                        PiPControlButton(
                            systemImage: opacitySymbol,
                            help: "Opacity (\(Int(opacityLevel * 100))%)",
                            action: onCycleOpacity
                        )
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(Color.black.opacity(0.58))
                            .overlay(
                                Capsule()
                                    .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.75)
                            )
                    )

                    HStack {
                        Spacer()
                        resizeGrip
                    }
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 10)
            }
        }
    }

    private var resizeGrip: some View {
        Image(systemName: "arrow.up.left.and.arrow.down.right")
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(.white.opacity(0.8))
            .frame(width: 24, height: 24)
            .background(Color.black.opacity(0.45), in: Circle())
            .overlay(Circle().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.75))
            .help("Drag to resize")
            .gesture(
                DragGesture(minimumDistance: 1, coordinateSpace: .global)
                    .onChanged { value in
                        onResizeDrag(value.translation)
                    }
                    .onEnded { _ in
                        onResizeEnd()
                    }
            )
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
                                : (isDestructive ? Color.black.opacity(0.5) : Color.clear)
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
