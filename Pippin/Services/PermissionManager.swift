import AppKit
import ApplicationServices
import CoreGraphics
import Observation
import ScreenCaptureKit

@MainActor
@Observable
final class PermissionManager {
    static let shared = PermissionManager()

    private(set) var hasScreenRecordingPermission: Bool = false
    private(set) var hasAccessibilityPermission: Bool = false

    private init() {
        refresh()
    }

    func refresh() {
        hasAccessibilityPermission = AXIsProcessTrusted()
        if CGPreflightScreenCaptureAccess() {
            hasScreenRecordingPermission = true
            return
        }
        // `CGPreflightScreenCaptureAccess()` can return stale `false` after granting on macOS 15+.
        // Verify authoritatively with ScreenCaptureKit without triggering a system prompt.
        Task { [weak self] in
            await self?.verifyScreenRecordingWithSCKit()
        }
    }

    private func verifyScreenRecordingWithSCKit() async {
        do {
            _ = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            hasScreenRecordingPermission = true
        } catch {
            hasScreenRecordingPermission = false
        }
    }

    @discardableResult
    func requestScreenRecordingPermission() -> Bool {
        let granted = CGRequestScreenCaptureAccess()
        refresh()
        return granted
    }

    func openScreenRecordingSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
    }

    func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}
