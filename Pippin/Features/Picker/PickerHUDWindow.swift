import AppKit
import SwiftUI

@MainActor
@Observable
final class PickerHUDModel {
    var mode: CaptureMode = .window
    var showAllSpacesList: Bool = false {
        didSet {
            onAllSpacesListToggled?(showAllSpacesList)
        }
    }
    var snapshot: ShareableContentSnapshot?
    @ObservationIgnored var onAllSpacesListToggled: ((Bool) -> Void)?
}

final class PickerHUDPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class PickerHUDWindowController: NSWindowController {
    let model: PickerHUDModel
    private let screen: NSScreen

    init(
        screen: NSScreen,
        model: PickerHUDModel,
        onModeChanged: @escaping (CaptureMode) -> Void,
        onSelectTarget: @escaping (CaptureTarget) -> Void,
        onOpenSettings: @escaping () -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.model = model
        self.screen = screen

        let rootView = PickerHUDView(
            model: model,
            onModeChanged: onModeChanged,
            onSelectTarget: onSelectTarget,
            onOpenSettings: onOpenSettings,
            onCancel: onCancel
        )

        let hostingView = FirstMouseHostingView(rootView: rootView)
        hostingView.wantsLayer = true
        hostingView.layer?.backgroundColor = NSColor.clear.cgColor

        let panel = PickerHUDPanel(
            contentRect: NSRect(x: 0, y: 0, width: 540, height: 74),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        panel.level = .screenSaver
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.worksWhenModal = true
        panel.isReleasedWhenClosed = false
        panel.contentView = hostingView

        super.init(window: panel)
        model.onAllSpacesListToggled = { [weak self] expanded in
            self?.updatePanelSize(expanded: expanded)
            self?.focusPanel()
        }
        positionAtBottomCenter()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func positionAtBottomCenter() {
        updatePanelSize(expanded: model.showAllSpacesList)
    }

    func updatePanelSize(expanded: Bool) {
        guard let panel = window else { return }
        let visible = screen.visibleFrame
        let width: CGFloat = 540
        let height: CGFloat = expanded ? 420 : 74
        let origin = NSPoint(
            x: round(visible.midX - width / 2),
            y: visible.minY + 28
        )
        panel.setFrame(NSRect(origin: origin, size: NSSize(width: width, height: height)), display: true)
    }

    func show() {
        positionAtBottomCenter()
        focusPanel()
    }

    func focusPanel() {
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

private struct PickerHUDView: View {
    @Bindable var model: PickerHUDModel
    let onModeChanged: (CaptureMode) -> Void
    let onSelectTarget: (CaptureTarget) -> Void
    let onOpenSettings: () -> Void
    let onCancel: () -> Void

    @Namespace private var modePillNamespace

    var body: some View {
        VStack(spacing: 12) {
            Spacer(minLength: 0)

            if model.showAllSpacesList, let snapshot = model.snapshot {
                AllWindowsPanelView(
                    mode: model.mode,
                    snapshot: snapshot,
                    onSelect: onSelectTarget
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            capsuleBar
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .padding(.bottom, 6)
        .animation(.spring(response: 0.25, dampingFraction: 0.84), value: model.showAllSpacesList)
    }

    private var capsuleBar: some View {
        HStack(alignment: .center, spacing: 8) {
            // Sliding mode selector
            HStack(spacing: 2) {
                ForEach(Array(CaptureMode.allCases.enumerated()), id: \.element.id) { index, item in
                    modeButton(item, keyHint: "\(index + 1)")
                }
            }
            .padding(3)
            .background(Color.black.opacity(0.24), in: Capsule())

            dividerLine

            // Cross-Space All Windows toggle
            HUDActionPill(
                title: L10n.shared.t(.allSpaces),
                systemImage: "square.stack.3d.up",
                isActive: model.showAllSpacesList
            ) {
                withAnimation(.spring(response: 0.24, dampingFraction: 0.84)) {
                    model.showAllSpacesList.toggle()
                }
            }
            .help(L10n.shared.t(.allSpacesTooltip))

            dividerLine

            // Settings button
            HUDIconButton(systemImage: "gearshape.fill", help: L10n.shared.t(.settingsTooltip), action: onOpenSettings)

            // Cancel button
            HUDIconButton(systemImage: "xmark", help: L10n.shared.t(.cancelTooltip), isCircleFilled: true, action: onCancel)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            VisualEffectView(material: .hudWindow, blendingMode: .behindWindow, state: .active)
                .clipShape(Capsule())
        )
        .overlay(
            Capsule()
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.32), Color.white.opacity(0.10)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: .black.opacity(0.35), radius: 22, y: 10)
    }

    private func modeButton(_ item: CaptureMode, keyHint: String) -> some View {
        let isSelected = model.mode == item
        return Button {
            withAnimation(.spring(response: 0.24, dampingFraction: 0.8)) {
                model.mode = item
            }
            onModeChanged(item)
        } label: {
            HStack(alignment: .center, spacing: 5) {
                Image(systemName: item.systemImage)
                    .font(.system(size: 12, weight: .semibold))
                Text(item.label)
                    .font(.system(size: 12, weight: .semibold))
                Text(keyHint)
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundStyle(isSelected ? .white.opacity(0.8) : .secondary)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .background(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(isSelected ? Color.white.opacity(0.22) : Color.primary.opacity(0.08))
                    )
            }
            .foregroundStyle(isSelected ? .white : .primary.opacity(0.88))
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background {
                if isSelected {
                    Capsule()
                        .fill(Color.accentColor)
                        .matchedGeometryEffect(id: "activeModePill", in: modePillNamespace)
                        .shadow(color: Color.accentColor.opacity(0.4), radius: 6, y: 2)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private var dividerLine: some View {
        Rectangle()
            .fill(Color.white.opacity(0.16))
            .frame(width: 1, height: 18)
    }
}

private struct HUDActionPill: View {
    let title: String
    let systemImage: String
    let isActive: Bool
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: 5) {
                Image(systemName: systemImage)
                    .font(.system(size: 12, weight: .semibold))
                Text(title)
                    .font(.system(size: 12, weight: .medium))
            }
            .foregroundStyle(isActive ? .white : .primary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(isActive ? Color.accentColor : (isHovered ? Color.primary.opacity(0.12) : Color.clear))
            )
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

private struct HUDIconButton: View {
    let systemImage: String
    let help: String
    var isCircleFilled: Bool = false
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(isHovered ? .primary : .secondary)
                .frame(width: 28, height: 28)
                .background(
                    Circle()
                        .fill(isHovered ? Color.primary.opacity(0.16) : (isCircleFilled ? Color.primary.opacity(0.08) : Color.clear))
                )
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(help)
        .onHover { isHovered = $0 }
    }
}
