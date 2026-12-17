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
        case .general: return "gearshape"
        case .pip: return "pip"
        case .permissions: return "lock.shield"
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
    @Namespace private var tabNamespace

    var body: some View {
        VStack(spacing: 0) {
            // Compact integrated top tab bar (zero wasted vertical space)
            topTabBar
                .padding(.top, 10)
                .padding(.bottom, 10)
                .padding(.horizontal, 16)

            Divider()
                .overlay(Color.primary.opacity(0.08))

            // Tight grouped form hugging exact content height
            Group {
                switch selectedTab {
                case .general:
                    generalForm
                case .pip:
                    pipForm
                case .permissions:
                    permissionsForm
                }
            }
            .fixedSize(horizontal: false, vertical: true)

            Divider()
                .overlay(Color.primary.opacity(0.08))

            // Slim utility footer
            footerBar
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
        }
        .frame(width: 452)
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear {
            permissions.refresh()
        }
    }

    // MARK: - Top Compact Segmented Bar

    private var topTabBar: some View {
        HStack(spacing: 4) {
            Spacer(minLength: 56) // Clears macOS traffic lights cleanly

            HStack(spacing: 2) {
                ForEach(SettingsTab.allCases) { tab in
                    let isSelected = selectedTab == tab
                    Button {
                        withAnimation(.spring(response: 0.22, dampingFraction: 0.85)) {
                            selectedTab = tab
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 11.5, weight: .medium))
                            Text(tab.title)
                                .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                            if tab == .permissions && !permissions.hasScreenRecordingPermission {
                                Circle()
                                    .fill(.orange)
                                    .frame(width: 6, height: 6)
                            }
                        }
                        .foregroundStyle(isSelected ? Color.primary : Color.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background {
                            if isSelected {
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(Color.primary.opacity(0.10))
                                    .matchedGeometryEffect(id: "selectedSettingsTab", in: tabNamespace)
                            }
                        }
                        .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(Color.primary.opacity(0.05))
            )

            Spacer(minLength: 56)
        }
    }

    // MARK: - Compact Grouped Forms

    private var generalForm: some View {
        Form {
            Section {
                LabeledContent {
                    ShortcutRecorderView(shortcut: $settings.shortcut)
                } label: {
                    Text(l10n.t(.activatePickerTitle))
                    Text(l10n.t(.activatePickerSubtitle))
                }
            }

            Section {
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
        .scrollDisabled(true)
        .scrollContentBackground(.hidden)
    }

    private var pipForm: some View {
        Form {
            Section {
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
                    .frame(width: 176)
                } label: {
                    Text(l10n.t(.frameRateTitle))
                    Text(l10n.t(.frameRateSubtitle))
                }
            }

            Section {
                HStack(spacing: 10) {
                    Image(systemName: "hand.point.up.left.and.text")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                    Text(l10n.t(.previewSubtitle))
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .scrollContentBackground(.hidden)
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

            Section {
                HStack(alignment: .top, spacing: 9) {
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .padding(.top, 1)
                    Text(l10n.t(.safariNoticeBody))
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .scrollContentBackground(.hidden)
    }

    // MARK: - Slim Footer

    private var footerBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 18, height: 18)
                Text("Pippin")
                    .font(.system(size: 12, weight: .semibold))
                Text("0.2")
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(.tertiary)
            }

            Spacer()

            if appState.activePiPCount > 0 {
                Button("\(l10n.t(.closeAllPiP)) (\(appState.activePiPCount))") {
                    onCloseAllPiP()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            Button(action: onStartPicker) {
                HStack(spacing: 4) {
                    Text(l10n.t(.pickSourceAction))
                    Text(settings.shortcut.displayString)
                        .font(.system(size: 10.5, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            Button(l10n.t(.quitPippin)) {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.plain)
            .font(.system(size: 11.5, weight: .medium))
            .foregroundStyle(.secondary)
            .padding(.leading, 4)
        }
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
