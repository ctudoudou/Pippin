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

        let hosting = NSHostingController(rootView: rootView)
        hosting.view.wantsLayer = true
        hosting.view.layer?.backgroundColor = NSColor.clear.cgColor

        let panel = PickerHUDPanel(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 420),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .screenSaver
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.contentViewController = hosting

        super.init(window: panel)
        model.onAllSpacesListToggled = { [weak self] expanded in
            self?.updatePanelSize(expanded: expanded)
            if expanded {
                self?.focusForSearchIfNeeded()
            }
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
        let width: CGFloat = 520
        let height: CGFloat = expanded ? 410 : 66
        let origin = NSPoint(
            x: round(visible.midX - width / 2),
            y: visible.minY + 28
        )
        panel.setFrame(NSRect(origin: origin, size: NSSize(width: width, height: height)), display: true)
    }

    func show() {
        positionAtBottomCenter()
        window?.orderFrontRegardless()
        if model.showAllSpacesList {
            window?.makeKey()
        }
    }

    func focusForSearchIfNeeded() {
        if model.showAllSpacesList {
            NSApp.activate(ignoringOtherApps: true)
            window?.makeKeyAndOrderFront(nil)
        }
    }
}

private struct PickerHUDView: View {
    @Bindable var model: PickerHUDModel
    let onModeChanged: (CaptureMode) -> Void
    let onSelectTarget: (CaptureTarget) -> Void
    let onOpenSettings: () -> Void
    let onCancel: () -> Void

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
        .padding(.bottom, 4)
        .animation(.spring(response: 0.24, dampingFraction: 0.85), value: model.showAllSpacesList)
    }

    private var capsuleBar: some View {
        HStack(spacing: 6) {
            // Mode selector
            HStack(spacing: 3) {
                ForEach(CaptureMode.allCases) { item in
                    modeButton(item)
                }
            }
            .padding(3)
            .background(Color.primary.opacity(0.08), in: Capsule())

            dividerLine

            // Cross-Space All Windows toggle
            Button {
                model.showAllSpacesList.toggle()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "square.stack.3d.up")
                        .font(.system(size: 12, weight: .semibold))
                    Text("All Spaces")
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(model.showAllSpacesList ? .white : .primary)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(model.showAllSpacesList ? Color.accentColor : Color.clear)
                )
            }
            .buttonStyle(.plain)
            .help("Browse windows across all Spaces (Tab)")

            dividerLine

            // Settings button
            Button(action: onOpenSettings) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .help("Settings")

            // Cancel button
            Button(action: onCancel) {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
                    .background(Color.primary.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .help("Cancel (Esc)")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(Color.white.opacity(0.24), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.28), radius: 20, y: 8)
    }

    private func modeButton(_ item: CaptureMode) -> some View {
        let isSelected = model.mode == item
        return Button {
            model.mode = item
            onModeChanged(item)
        } label: {
            HStack(spacing: 5) {
                Image(systemName: item.systemImage)
                    .font(.system(size: 12, weight: .semibold))
                Text(item.label)
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(isSelected ? .white : .primary)
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(isSelected ? Color.accentColor : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }

    private var dividerLine: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.14))
            .frame(width: 1, height: 18)
    }
}
