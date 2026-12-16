import AppKit
import SwiftUI

struct PiPContentView: View {
    @Bindable var engine: CaptureEngine
    let opacityLevel: Double
    let onCycleOpacity: () -> Void
    let onJumpToSource: () -> Void
    let onClose: () -> Void

    @State private var isHovering = false

    private let cornerRadius: CGFloat = 14

    var body: some View {
        ZStack {
            VideoDisplayView(engine: engine)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .onTapGesture(count: 2) {
                    onJumpToSource()
                }

            statusOverlay

            if isHovering || engine.isPaused {
                controlsOverlay
                    .transition(.opacity)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(
                    Color.white.opacity(isHovering ? 0.32 : 0.16),
                    lineWidth: 1
                )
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
                Color.black.opacity(0.65)
                ProgressView()
                    .controlSize(.small)
                    .tint(.white)
            }
        case .running:
            EmptyView()
        case .paused:
            VStack {
                Spacer()
                HStack(spacing: 6) {
                    Image(systemName: "pause.fill")
                        .font(.caption2)
                    Text("Paused")
                        .font(.caption.weight(.medium))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(.ultraThinMaterial, in: Capsule())
                .padding(.bottom, 12)
            }
            .allowsHitTesting(false)
        case let .sourceUnavailable(message), let .error(message):
            ZStack {
                Color.black.opacity(0.75)
                VStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.title3)
                        .foregroundStyle(.orange)
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                        .padding(.horizontal, 16)
                    Button("Close") {
                        onClose()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
            }
        }
    }

    private var controlsOverlay: some View {
        VStack {
            HStack(spacing: 8) {
                // Source pill
                HStack(spacing: 6) {
                    if let icon = engine.target.appIcon {
                        Image(nsImage: icon)
                            .resizable()
                            .frame(width: 14, height: 14)
                    }
                    Text(engine.target.displayTitle)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(.black.opacity(0.55), in: Capsule())
                .background(.ultraThinMaterial, in: Capsule())

                Spacer(minLength: 4)

                // Compact action cluster
                HStack(spacing: 2) {
                    if engine.target.mode != .display {
                        controlButton(
                            systemImage: "arrow.up.forward.app",
                            help: "Jump to Source (Double-click)"
                        ) {
                            onJumpToSource()
                        }
                    }

                    controlButton(
                        systemImage: engine.isPaused ? "play.fill" : "pause.fill",
                        help: engine.isPaused ? "Resume" : "Pause Frame"
                    ) {
                        engine.togglePause()
                    }

                    controlButton(
                        systemImage: opacitySymbol,
                        help: "Opacity (\(Int(opacityLevel * 100))%)"
                    ) {
                        onCycleOpacity()
                    }

                    controlButton(
                        systemImage: "xmark",
                        help: "Close PiP"
                    ) {
                        onClose()
                    }
                }
                .padding(3)
                .background(.black.opacity(0.55), in: Capsule())
                .background(.ultraThinMaterial, in: Capsule())
            }
            .padding(8)

            Spacer()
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

    private func controlButton(
        systemImage: String,
        help: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(help)
    }
}
