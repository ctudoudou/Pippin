import SwiftUI

struct SettingsView: View {
    @Bindable var settings = AppSettings.shared
    @Bindable var permissions = PermissionManager.shared
    @Bindable var appState = AppState.shared
    let onStartPicker: () -> Void
    let onCloseAllPiP: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            heroHeader
                .padding(.horizontal, 22)
                .padding(.top, 26)
                .padding(.bottom, 18)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    sectionGroup(title: "Shortcut") {
                        SettingRow(
                            icon: "command",
                            iconColor: .blue,
                            title: "Activate Picker",
                            subtitle: "Highlight any window, app, or display from anywhere"
                        ) {
                            ShortcutRecorderView(shortcut: $settings.shortcut)
                        }
                    }

                    sectionGroup(title: "General") {
                        SettingRow(
                            icon: "menubar.rectangle",
                            iconColor: .indigo,
                            title: "Show Menu Bar Icon",
                            subtitle: "Optional — Pippin runs invisibly by default"
                        ) {
                            Toggle("", isOn: $settings.showMenuBarIcon)
                                .labelsHidden()
                                .toggleStyle(.switch)
                                .controlSize(.small)
                        }

                        rowDivider

                        SettingRow(
                            icon: "magnet.fill",
                            iconColor: .teal,
                            title: "Snap to Screen Edges",
                            subtitle: "Gently dock PiP windows near corners & borders"
                        ) {
                            Toggle("", isOn: $settings.edgeSnapping)
                                .labelsHidden()
                                .toggleStyle(.switch)
                                .controlSize(.small)
                        }

                        rowDivider

                        SettingRow(
                            icon: "gauge.with.dots.needle.67percent",
                            iconColor: .purple,
                            title: "Frame Rate",
                            subtitle: "60 fps for video, 15–30 fps for ultra-low power"
                        ) {
                            Picker("", selection: $settings.targetFrameRate) {
                                Text("15").tag(15)
                                Text("30").tag(30)
                                Text("60").tag(60)
                            }
                            .labelsHidden()
                            .pickerStyle(.segmented)
                            .frame(width: 126)
                        }

                        rowDivider

                        SettingRow(
                            icon: "power",
                            iconColor: .orange,
                            title: "Launch at Login",
                            subtitle: "Start Pippin automatically when you sign in"
                        ) {
                            Toggle("", isOn: Binding(
                                get: { settings.launchAtLogin },
                                set: { settings.launchAtLogin = $0 }
                            ))
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .controlSize(.small)
                        }
                    }

                    sectionGroup(title: "Permissions") {
                        SettingRow(
                            icon: "record.circle",
                            iconColor: permissions.hasScreenRecordingPermission ? .green : .orange,
                            title: "Screen Recording",
                            subtitle: permissions.hasScreenRecordingPermission
                                ? "Granted — ready to capture"
                                : "Required to capture windows and displays"
                        ) {
                            if permissions.hasScreenRecordingPermission {
                                statusBadge(text: "Allowed", color: .green)
                            } else {
                                Button("Grant") {
                                    permissions.requestScreenRecordingPermission()
                                    permissions.openScreenRecordingSettings()
                                }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.small)
                            }
                        }

                        rowDivider

                        SettingRow(
                            icon: "hand.raised.fill",
                            iconColor: permissions.hasAccessibilityPermission ? .green : .gray,
                            title: "Accessibility",
                            subtitle: "Optional — raises the exact window on double-click"
                        ) {
                            if permissions.hasAccessibilityPermission {
                                statusBadge(text: "Allowed", color: .green)
                            } else {
                                Button("Open") {
                                    permissions.openAccessibilitySettings()
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }
                    }
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 18)
            }

            Divider()
                .overlay(Color.primary.opacity(0.08))

            footerBar
                .padding(.horizontal, 22)
                .padding(.vertical, 12)
        }
        .frame(width: 472, height: 540)
        .background(VisualEffectView(material: .underWindowBackground, blendingMode: .behindWindow))
        .onAppear {
            permissions.refresh()
        }
    }

    private var heroHeader: some View {
        HStack(alignment: .center, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.22, green: 0.56, blue: 0.99),
                                Color(red: 0.34, green: 0.30, blue: 0.92)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 46, height: 46)
                    .shadow(color: Color.accentColor.opacity(0.32), radius: 10, y: 4)

                Image(systemName: "pip.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("Pippin")
                        .font(.system(size: 18, weight: .bold))
                    Text("v0.1")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1)
                        .background(Color.primary.opacity(0.06), in: Capsule())
                }
                Text("Floating Picture-in-Picture for macOS")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button(action: onStartPicker) {
                HStack(spacing: 5) {
                    Image(systemName: "plus.viewfinder")
                        .font(.system(size: 12, weight: .semibold))
                    Text("New PiP")
                        .font(.system(size: 12, weight: .semibold))
                }
                .padding(.horizontal, 4)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.regular)
        }
    }

    private var footerBar: some View {
        HStack(alignment: .center) {
            if appState.activePiPCount > 0 {
                Button {
                    onCloseAllPiP()
                } label: {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(Color.accentColor)
                            .frame(width: 6, height: 6)
                        Text("Close All PiP (\(appState.activePiPCount))")
                            .font(.system(size: 12, weight: .medium))
                    }
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            } else {
                HStack(spacing: 6) {
                    Text("Press")
                        .foregroundStyle(.secondary)
                    Text(settings.shortcut.displayString)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                    Text("anytime")
                        .foregroundStyle(.secondary)
                }
                .font(.system(size: 12))
            }

            Spacer()

            Button("Quit Pippin") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.plain)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.red.opacity(0.9))
        }
    }

    private func sectionGroup<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title.uppercased())
                .font(.system(size: 10.5, weight: .semibold))
                .tracking(0.6)
                .foregroundStyle(.secondary)
                .padding(.leading, 4)

            VStack(spacing: 0) {
                content()
            }
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.primary.opacity(0.045))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
            )
        }
    }

    private var rowDivider: some View {
        Divider()
            .overlay(Color.primary.opacity(0.07))
            .padding(.leading, 54)
    }

    private func statusBadge(text: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: "checkmark")
                .font(.system(size: 9, weight: .bold))
            Text(text)
                .font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(color.opacity(0.14), in: Capsule())
    }
}

private struct SettingRow<Control: View>: View {
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String
    @ViewBuilder let control: () -> Control

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(iconColor.opacity(0.15))
                    .frame(width: 28, height: 28)
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(iconColor)
            }

            VStack(alignment: .leading, spacing: 1.5) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 12)

            control()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}
