import SwiftUI

struct SettingsView: View {
    @Bindable var settings = AppSettings.shared
    @Bindable var permissions = PermissionManager.shared
    @Bindable var appState = AppState.shared
    let onStartPicker: () -> Void
    let onCloseAllPiP: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            header

            Divider()

            VStack(spacing: 14) {
                shortcutSection
                behaviorSection
                permissionsSection
            }

            Divider()

            footer
        }
        .padding(24)
        .frame(width: 440)
        .onAppear {
            permissions.refresh()
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.accentColor, Color.accentColor.opacity(0.72)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 44, height: 44)
                Image(systemName: "pip.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Pippin")
                    .font(.title2.weight(.semibold))
                Text("Floating Picture-in-Picture for any window, app, or display.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button("New PiP") {
                onStartPicker()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.regular)
        }
    }

    private var shortcutSection: some View {
        settingCard {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Activate Picker")
                        .font(.subheadline.weight(.medium))
                    Text("Invoke screen highlight selection from anywhere")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                ShortcutRecorderView(shortcut: $settings.shortcut)
            }
        }
    }

    private var behaviorSection: some View {
        settingCard {
            VStack(spacing: 12) {
                Toggle(isOn: $settings.showMenuBarIcon) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Show Menu Bar Icon")
                            .font(.subheadline.weight(.medium))
                        Text("Optional — Pippin can run invisibly via shortcut")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .toggleStyle(.switch)

                Divider()

                Toggle(isOn: $settings.edgeSnapping) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Snap to Screen Edges")
                            .font(.subheadline.weight(.medium))
                        Text("Gently dock floating windows near corners & borders")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .toggleStyle(.switch)

                Divider()

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Target Frame Rate")
                            .font(.subheadline.weight(.medium))
                        Text("Higher for video, lower for ultra-low power")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Picker("", selection: $settings.targetFrameRate) {
                        Text("15 fps").tag(15)
                        Text("30 fps").tag(30)
                        Text("60 fps").tag(60)
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .frame(width: 170)
                }

                Divider()

                Toggle(isOn: Binding(
                    get: { settings.launchAtLogin },
                    set: { settings.launchAtLogin = $0 }
                )) {
                    Text("Launch at Login")
                        .font(.subheadline.weight(.medium))
                }
                .toggleStyle(.switch)
            }
        }
    }

    private var permissionsSection: some View {
        settingCard {
            VStack(spacing: 10) {
                HStack {
                    Image(systemName: permissions.hasScreenRecordingPermission ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(permissions.hasScreenRecordingPermission ? .green : .orange)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Screen Recording")
                            .font(.subheadline.weight(.medium))
                        Text(permissions.hasScreenRecordingPermission ? "Granted — ready to capture" : "Required to capture windows and displays")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if !permissions.hasScreenRecordingPermission {
                        Button("Grant") {
                            permissions.requestScreenRecordingPermission()
                            permissions.openScreenRecordingSettings()
                        }
                        .controlSize(.small)
                    } else {
                        Button("Refresh") {
                            permissions.refresh()
                        }
                        .controlSize(.small)
                        .buttonStyle(.borderless)
                    }
                }

                Divider()

                HStack {
                    Image(systemName: permissions.hasAccessibilityPermission ? "checkmark.circle.fill" : "circle.dashed")
                        .foregroundStyle(permissions.hasAccessibilityPermission ? .green : .secondary)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Accessibility (Optional)")
                            .font(.subheadline.weight(.medium))
                        Text("Enables raising a specific window on double-click")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if !permissions.hasAccessibilityPermission {
                        Button("Open Settings") {
                            permissions.openAccessibilitySettings()
                        }
                        .controlSize(.small)
                    }
                }
            }
        }
    }

    private var footer: some View {
        HStack {
            if appState.activePiPCount > 0 {
                Button("Close All PiP (\(appState.activePiPCount))") {
                    onCloseAllPiP()
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
            } else {
                Text("Press \(settings.shortcut.displayString) anytime")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button("Quit Pippin") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.borderless)
            .foregroundStyle(.red)
        }
    }

    private func settingCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.primary.opacity(0.04))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
            )
    }
}
