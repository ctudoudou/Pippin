import AppKit
import SwiftUI

private enum SettingsTab: String, CaseIterable, Identifiable {
    case general
    case pip
    case permissions

    var id: String { rawValue }

    @MainActor
    var title: String {
        switch self {
        case .general: return L10n.shared.t(.tabGeneral)
        case .pip: return L10n.shared.t(.tabPiP)
        case .permissions: return L10n.shared.t(.tabPermissions)
        }
    }

    var icon: String {
        switch self {
        case .general: return "gearshape.fill"
        case .pip: return "pip.fill"
        case .permissions: return "lock.shield.fill"
        }
    }

    var iconColor: Color {
        switch self {
        case .general: return .gray
        case .pip: return .blue
        case .permissions: return .green
        }
    }
}

struct SettingsView: View {
    @Bindable var settings = AppSettings.shared
    @Bindable var permissions = PermissionManager.shared
    @Bindable var appState = AppState.shared
    @Bindable var l10n = L10n.shared

    let onStartPicker: () -> Void
    let onCloseAllPiP: () -> Void

    @State private var selectedTab: SettingsTab = .general

    var body: some View {
        HStack(spacing: 0) {
            sidebar
                .frame(width: 206)

            Divider()
                .overlay(Color.primary.opacity(0.08))

            detailPane
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: 684, height: 468)
        .onAppear {
            permissions.refresh()
        }
    }

    // MARK: - Left Native Sidebar (Inspired by Ice, Loop & macOS System Settings)

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            // App identity header (below traffic lights)
            HStack(spacing: 10) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 32, height: 32)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))

                VStack(alignment: .leading, spacing: 1) {
                    Text("Pippin")
                        .font(.system(size: 14, weight: .semibold))
                    Text("v0.2")
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 38)
            .padding(.bottom, 18)

            // Navigation items
            VStack(spacing: 3) {
                ForEach(SettingsTab.allCases) { tab in
                    sidebarItem(tab)
                }
            }
            .padding(.horizontal, 10)

            Spacer()

            // Quick actions footer
            VStack(spacing: 8) {
                Button(action: onStartPicker) {
                    HStack(spacing: 6) {
                        Image(systemName: "viewfinder")
                            .font(.system(size: 12, weight: .semibold))
                        Text(l10n.t(.pickSourceAction))
                            .font(.system(size: 12, weight: .medium))
                        Spacer()
                        Text(settings.shortcut.displayString)
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color.primary.opacity(0.06))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.75)
                    )
                }
                .buttonStyle(.plain)

                HStack {
                    if appState.activePiPCount > 0 {
                        Button("\(l10n.t(.closeAllPiP)) (\(appState.activePiPCount))") {
                            onCloseAllPiP()
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button(l10n.t(.quitPippin)) {
                        NSApplication.shared.terminate(nil)
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 4)
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 14)
        }
        .background(VisualEffectView(material: .sidebar, blendingMode: .behindWindow))
    }

    private func sidebarItem(_ tab: SettingsTab) -> some View {
        let isSelected = selectedTab == tab
        return Button {
            withAnimation(.easeOut(duration: 0.14)) {
                selectedTab = tab
            }
        } label: {
            HStack(spacing: 9) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(tab.iconColor.gradient)
                        .frame(width: 22, height: 22)
                    Image(systemName: tab.icon)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                }

                Text(tab.title)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? Color.primary : Color.primary.opacity(0.82))

                Spacer()

                if tab == .permissions && !permissions.hasScreenRecordingPermission {
                    Circle()
                        .fill(.orange)
                        .frame(width: 7, height: 7)
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isSelected ? Color.accentColor.opacity(0.16) : Color.clear)
            )
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Right Detail Pane (Native macOS Grouped Form)

    @ViewBuilder
    private var detailPane: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(selectedTab.title)
                .font(.system(size: 19, weight: .semibold))
                .padding(.horizontal, 24)
                .padding(.top, 26)
                .padding(.bottom, 6)

            switch selectedTab {
            case .general:
                generalForm
            case .pip:
                pipForm
            case .permissions:
                permissionsForm
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var generalForm: some View {
        Form {
            Section(l10n.t(.sectionShortcut)) {
                LabeledContent {
                    ShortcutRecorderView(shortcut: $settings.shortcut)
                } label: {
                    Text(l10n.t(.activatePickerTitle))
                    Text(l10n.t(.activatePickerSubtitle))
                }
            }

            Section(l10n.t(.sectionInterface)) {
                Picker(l10n.t(.languageTitle), selection: $l10n.language) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(lang.nativeLabel).tag(lang)
                    }
                }

                Toggle(isOn: $settings.showMenuBarIcon) {
                    Text(l10n.t(.showMenuBarTitle))
                    Text(l10n.t(.showMenuBarSubtitle))
                }

                Toggle(isOn: Binding(
                    get: { settings.launchAtLogin },
                    set: { settings.launchAtLogin = $0 }
                )) {
                    Text(l10n.t(.launchAtLoginTitle))
                    Text(l10n.t(.launchAtLoginSubtitle))
                }
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
    }

    private var pipForm: some View {
        Form {
            Section {
                pipVisualPreview
                    .listRowInsets(EdgeInsets(top: 10, leading: 10, bottom: 10, trailing: 10))
            }

            Section(l10n.t(.sectionBehavior)) {
                Toggle(isOn: $settings.edgeSnapping) {
                    Text(l10n.t(.edgeSnappingTitle))
                    Text(l10n.t(.edgeSnappingSubtitle))
                }

                LabeledContent {
                    Picker("", selection: $settings.targetFrameRate) {
                        Text("15 fps").tag(15)
                        Text("30 fps").tag(30)
                        Text("60 fps").tag(60)
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .frame(width: 186)
                } label: {
                    Text(l10n.t(.frameRateTitle))
                    Text(l10n.t(.frameRateSubtitle))
                }
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
    }

    /// Miniature interactive desktop preview inspired by Loop & Alcove.
    private var pipVisualPreview: some View {
        ZStack {
            // Subtle macOS wallpaper backdrop
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.11, green: 0.15, blue: 0.28),
                            Color(red: 0.18, green: 0.14, blue: 0.34),
                            Color(red: 0.08, green: 0.19, blue: 0.28)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Faux background workspace window
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(Color.white.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.75)
                )
                .padding(.top, 14)
                .padding(.bottom, 14)
                .padding(.leading, 14)
                .padding(.trailing, 86)

            // Floating PiP miniature in corner
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    ZStack(alignment: .topLeading) {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.accentColor.opacity(0.88), Color.indigo.opacity(0.9)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.45), lineWidth: 1)
                            )
                            .shadow(color: .black.opacity(0.45), radius: 10, y: 4)

                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 4) {
                                Circle().fill(.white.opacity(0.9)).frame(width: 5, height: 5)
                                Text("\(settings.targetFrameRate) fps")
                                    .font(.system(size: 8.5, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.92))
                            }
                            Spacer()
                            RoundedRectangle(cornerRadius: 2).fill(.white.opacity(0.35)).frame(width: 56, height: 4)
                            RoundedRectangle(cornerRadius: 2).fill(.white.opacity(0.22)).frame(width: 38, height: 4)
                        }
                        .padding(8)
                    }
                    .frame(width: 112, height: 68)
                    .padding(settings.edgeSnapping ? 10 : 18)
                    .animation(.spring(response: 0.26, dampingFraction: 0.8), value: settings.edgeSnapping)
                }
            }

            // Bottom-left caption
            VStack {
                Spacer()
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(l10n.t(.previewTitle))
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(.white)
                        Text(l10n.t(.previewSubtitle))
                            .font(.system(size: 10.5))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
        }
        .frame(height: 122)
    }

    private var permissionsForm: some View {
        Form {
            Section {
                LabeledContent {
                    if permissions.hasScreenRecordingPermission {
                        permissionBadge(text: l10n.t(.statusAllowed))
                    } else {
                        Button(l10n.t(.buttonGrant)) {
                            permissions.requestScreenRecordingPermission()
                            permissions.openScreenRecordingSettings()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    }
                } label: {
                    Text(l10n.t(.screenRecordingTitle))
                    Text(permissions.hasScreenRecordingPermission
                         ? l10n.t(.screenRecordingGranted)
                         : l10n.t(.screenRecordingNeeded))
                }

                LabeledContent {
                    if permissions.hasAccessibilityPermission {
                        permissionBadge(text: l10n.t(.statusAllowed))
                    } else {
                        Button(l10n.t(.buttonOpenSettings)) {
                            permissions.openAccessibilitySettings()
                        }
                        .controlSize(.small)
                    }
                } label: {
                    Text(l10n.t(.accessibilityTitle))
                    Text(l10n.t(.accessibilitySubtitle))
                }
            }

            Section(l10n.t(.safariNoticeTitle)) {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(.blue)
                        .padding(.top, 1)
                    Text(l10n.t(.safariNoticeBody))
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 2)
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
    }

    private func permissionBadge(text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 11))
            Text(text)
                .font(.system(size: 11.5, weight: .medium))
        }
        .foregroundStyle(.green)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(Color.green.opacity(0.12), in: Capsule())
    }
}
