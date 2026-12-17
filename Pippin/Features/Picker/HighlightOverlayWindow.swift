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
    var isLiveDragging: Bool = false
}

/// Hosting view that accepts first-click events immediately without requiring prior focus.
final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// Full-screen transparent overlay window that renders CleanShot-style spotlight hover highlights.
final class HighlightOverlayWindow: NSWindow {
    let screenFrame: NSRect
    private let overlayModel = HighlightOverlayModel()
    private let onMouseDown: (NSPoint) -> Void
    private let onMouseDragged: (NSPoint) -> Void
    private let onMouseUp: (NSPoint) -> Void
    private let onRightClick: () -> Void

    init(
        screen: NSScreen,
        onMouseDown: @escaping (NSPoint) -> Void,
        onMouseDragged: @escaping (NSPoint) -> Void,
        onMouseUp: @escaping (NSPoint) -> Void,
        onRightClick: @escaping () -> Void
    ) {
        self.screenFrame = screen.frame
        self.onMouseDown = onMouseDown
        self.onMouseDragged = onMouseDragged
        self.onMouseUp = onMouseUp
        self.onRightClick = onRightClick

        super.init(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        level = NSWindow.Level(rawValue: NSWindow.Level.screenSaver.rawValue - 2)
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = false
        acceptsMouseMovedEvents = true
        isReleasedWhenClosed = false

        let hostingView = FirstMouseHostingView(rootView: HighlightOverlayView(model: overlayModel))
        hostingView.wantsLayer = true
        hostingView.layer?.backgroundColor = NSColor.clear.cgColor
        contentView = hostingView
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func update(state: HighlightOverlayState) {
        overlayModel.state = state
    }

    override func mouseDown(with event: NSEvent) {
        onMouseDown(NSEvent.mouseLocation)
    }

    override func mouseDragged(with event: NSEvent) {
        onMouseDragged(NSEvent.mouseLocation)
    }

    override func mouseUp(with event: NSEvent) {
        onMouseUp(NSEvent.mouseLocation)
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

private struct SpotlightCutoutShape: Shape {
    let regions: [HighlightRegion]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addRect(rect)
        for region in regions {
            path.addRoundedRect(
                in: region.localRect,
                cornerSize: CGSize(width: region.cornerRadius, height: region.cornerRadius),
                style: .continuous
            )
        }
        return path
    }
}

private struct HighlightOverlayView: View {
    @Bindable var model: HighlightOverlayModel

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                // Spotlight dim: dims everything EXCEPT the hovered target(s) so the target pops out cleanly.
                SpotlightCutoutShape(regions: model.state.regions)
                    .fill(Color.black.opacity(model.state.regions.isEmpty ? 0.14 : 0.28), style: FillStyle(eoFill: true))
                    .ignoresSafeArea()

                // Glowing border around each highlighted target
                ForEach(Array(model.state.regions.enumerated()), id: \.offset) { _, region in
                    let rect = region.localRect
                    RoundedRectangle(cornerRadius: region.cornerRadius, style: .continuous)
                        .fill(Color.accentColor.opacity(0.06))
                        .overlay(
                            RoundedRectangle(cornerRadius: region.cornerRadius, style: .continuous)
                                .strokeBorder(Color.accentColor, lineWidth: 2.5)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: max(region.cornerRadius - 1, 2), style: .continuous)
                                .strokeBorder(Color.white.opacity(0.5), lineWidth: 0.75)
                                .padding(2)
                        )
                        .shadow(color: Color.accentColor.opacity(0.42), radius: 16)
                        .frame(width: max(rect.width, 0), height: max(rect.height, 0))
                        .position(x: rect.midX, y: rect.midY)
                }

                // Crisp floating glass badge
                if let center = model.state.primaryBadgeCenter, !model.state.title.isEmpty {
                    let clampedX = min(max(center.x, 180), geometry.size.width - 180)
                    let clampedY = min(max(center.y, 70), geometry.size.height - 130)

                    HStack(alignment: .center, spacing: 11) {
                        if let icon = model.state.appIcon {
                            Image(nsImage: icon)
                                .resizable()
                                .frame(width: 26, height: 26)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(alignment: .center, spacing: 6) {
                                Text(model.state.title)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                    .truncationMode(.tail)

                                Text(model.state.modeLabel)
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.accentColor, in: Capsule())
                            }

                            Text("\(model.state.subtitle)  ·  \(L10n.shared.t(.clickToPin))")
                                .font(.system(size: 11, weight: .regular))
                                .foregroundStyle(.white.opacity(0.74))
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .frame(maxWidth: 360)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.black.opacity(0.72))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.32), Color.white.opacity(0.1)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                lineWidth: 1
                            )
                    )
                    .shadow(color: .black.opacity(0.38), radius: 18, y: 8)
                    .position(x: clampedX, y: clampedY)
                }
            }
            .animation(
                model.state.isLiveDragging ? nil : .spring(response: 0.16, dampingFraction: 0.86),
                value: model.state.regions
            )
        }
        .ignoresSafeArea()
    }
}
