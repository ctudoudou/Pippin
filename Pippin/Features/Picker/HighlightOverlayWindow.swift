import AppKit
import SwiftUI

struct HighlightRegion: Equatable {
    /// Highlight rect in this overlay window's local coordinates (origin top-left for SwiftUI).
    let localRect: CGRect
    let cornerRadius: CGFloat
}

struct HighlightOverlayState: Equatable {
    var regions: [HighlightRegion] = []
    var primaryBadgeCenter: CGPoint?
    var title: String = ""
    var subtitle: String = ""
    var modeLabel: String = ""
    var appIcon: NSImage?
}

/// Full-screen transparent overlay window that renders screenshot-style hover highlights.
final class HighlightOverlayWindow: NSWindow {
    let screenFrame: NSRect
    private let overlayModel = HighlightOverlayModel()
    private let onLeftClick: () -> Void
    private let onRightClick: () -> Void

    init(
        screen: NSScreen,
        onLeftClick: @escaping () -> Void,
        onRightClick: @escaping () -> Void
    ) {
        self.screenFrame = screen.frame
        self.onLeftClick = onLeftClick
        self.onRightClick = onRightClick

        super.init(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        level = NSWindow.Level(rawValue: NSWindow.Level.screenSaver.rawValue - 2)
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = false
        acceptsMouseMovedEvents = true
        isReleasedWhenClosed = false

        let hosting = NSHostingController(rootView: HighlightOverlayView(model: overlayModel))
        hosting.view.wantsLayer = true
        hosting.view.layer?.backgroundColor = NSColor.clear.cgColor
        contentViewController = hosting
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func update(state: HighlightOverlayState) {
        overlayModel.state = state
    }

    override func mouseDown(with event: NSEvent) {
        onLeftClick()
    }

    override func rightMouseDown(with event: NSEvent) {
        onRightClick()
    }
}

@MainActor
@Observable
private final class HighlightOverlayModel {
    var state = HighlightOverlayState()
}

private struct HighlightOverlayView: View {
    @Bindable var model: HighlightOverlayModel

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                // Subtle dim layer so selection mode feels crisp and unmistakable.
                Color.black.opacity(0.08)
                    .ignoresSafeArea()

                ForEach(Array(model.state.regions.enumerated()), id: \.offset) { _, region in
                    let rect = region.localRect
                    RoundedRectangle(cornerRadius: region.cornerRadius, style: .continuous)
                        .fill(Color.accentColor.opacity(0.16))
                        .overlay(
                            RoundedRectangle(cornerRadius: region.cornerRadius, style: .continuous)
                                .strokeBorder(Color.accentColor, lineWidth: 2.5)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: max(region.cornerRadius - 1, 2), style: .continuous)
                                .strokeBorder(Color.white.opacity(0.45), lineWidth: 1)
                                .padding(2)
                        )
                        .shadow(color: Color.accentColor.opacity(0.35), radius: 14)
                        .frame(width: max(rect.width, 0), height: max(rect.height, 0))
                        .position(x: rect.midX, y: rect.midY)
                }

                if let center = model.state.primaryBadgeCenter, !model.state.title.isEmpty {
                    let clampedX = min(max(center.x, 160), geometry.size.width - 160)
                    let clampedY = min(max(center.y, 70), geometry.size.height - 130)

                    HStack(spacing: 10) {
                        if let icon = model.state.appIcon {
                            Image(nsImage: icon)
                                .resizable()
                                .frame(width: 24, height: 24)
                        }

                        VStack(alignment: .leading, spacing: 1) {
                            HStack(spacing: 6) {
                                Text(model.state.title)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                    .truncationMode(.tail)

                                Text(model.state.modeLabel)
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.9))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.accentColor.opacity(0.85), in: Capsule())
                            }

                            Text("\(model.state.subtitle) · Click to pin")
                                .font(.system(size: 11))
                                .foregroundStyle(.white.opacity(0.75))
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .frame(maxWidth: 340)
                    .background(.black.opacity(0.68), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.3), radius: 16, y: 6)
                    .position(x: clampedX, y: clampedY)
                }
            }
            .animation(.easeOut(duration: 0.09), value: model.state.regions)
        }
        .ignoresSafeArea()
    }
}
