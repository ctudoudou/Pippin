import AppKit
import CoreGraphics
import Foundation

enum CaptureMode: String, CaseIterable, Identifiable, Sendable {
    case window
    case application
    case display
    case region

    var id: String { rawValue }

    @MainActor
    var label: String {
        switch self {
        case .window: return L10n.shared.t(.modeWindow)
        case .application: return L10n.shared.t(.modeApp)
        case .display: return L10n.shared.t(.modeDisplay)
        case .region: return L10n.shared.t(.modeRegion)
        }
    }

    var systemImage: String {
        switch self {
        case .window: return "macwindow"
        case .application: return "app.dashed"
        case .display: return "display"
        case .region: return "crop"
        }
    }
}

struct CaptureTarget: Identifiable, Sendable, Equatable {
    enum Kind: Sendable, Equatable {
        case window(
            windowID: CGWindowID,
            title: String,
            appName: String,
            bundleID: String?,
            pid: pid_t,
            frame: CGRect
        )
        case application(
            pid: pid_t,
            appName: String,
            bundleID: String?,
            displayID: CGDirectDisplayID,
            frame: CGRect
        )
        case display(
            displayID: CGDirectDisplayID,
            name: String,
            frame: CGRect
        )
        case windowRegion(
            windowID: CGWindowID,
            title: String,
            appName: String,
            bundleID: String?,
            pid: pid_t,
            windowFrame: CGRect,
            cropRect: CGRect
        )
        case displayRegion(
            displayID: CGDirectDisplayID,
            name: String,
            displayFrame: CGRect,
            cropRect: CGRect
        )
    }

    let id: UUID
    let kind: Kind

    init(id: UUID = UUID(), kind: Kind) {
        self.id = id
        self.kind = kind
    }

    var mode: CaptureMode {
        switch kind {
        case .window: return .window
        case .application: return .application
        case .display: return .display
        case .windowRegion, .displayRegion: return .region
        }
    }

    var isDisplayBased: Bool {
        switch kind {
        case .display, .displayRegion: return true
        case .window, .application, .windowRegion: return false
        }
    }

    var displayTitle: String {
        switch kind {
        case let .window(_, title, appName, _, _, _),
             let .windowRegion(_, title, appName, _, _, _, _):
            let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? appName : trimmed
        case let .application(_, appName, _, _, _):
            return appName
        case let .display(_, name, _),
             let .displayRegion(_, name, _, _):
            return name
        }
    }

    @MainActor
    var subtitle: String {
        switch kind {
        case let .window(_, _, appName, _, _, _):
            return appName
        case let .windowRegion(_, _, appName, _, _, _, cropRect):
            return "\(appName) · \(Int(cropRect.width)) × \(Int(cropRect.height))"
        case .application:
            return L10n.shared.t(.applicationSubtitle)
        case let .display(_, _, frame):
            return "\(Int(frame.width)) × \(Int(frame.height))"
        case let .displayRegion(_, _, _, cropRect):
            return "\(Int(cropRect.width)) × \(Int(cropRect.height))"
        }
    }

    var sourceFrame: CGRect {
        switch kind {
        case let .window(_, _, _, _, _, frame): return frame
        case let .application(_, _, _, _, frame): return frame
        case let .display(_, _, frame): return frame
        case let .windowRegion(_, _, _, _, _, _, cropRect): return cropRect
        case let .displayRegion(_, _, _, cropRect): return cropRect
        }
    }

    var aspectRatio: CGFloat {
        let size = sourceFrame.size
        guard size.width > 10, size.height > 10 else { return 16.0 / 9.0 }
        return min(max(size.width / size.height, 0.35), 4.0)
    }

    var ownerPID: pid_t? {
        switch kind {
        case let .window(_, _, _, _, pid, _): return pid
        case let .windowRegion(_, _, _, _, pid, _, _): return pid
        case let .application(pid, _, _, _, _): return pid
        case .display, .displayRegion: return nil
        }
    }

    var bundleID: String? {
        switch kind {
        case let .window(_, _, _, bundleID, _, _): return bundleID
        case let .windowRegion(_, _, _, bundleID, _, _, _): return bundleID
        case let .application(_, _, bundleID, _, _): return bundleID
        case .display, .displayRegion: return nil
        }
    }

    /// Only enable pitch-black suspended-frame detection for apps known to suspend
    /// hardware video compositing on inactive macOS Spaces (e.g. Safari / WebKit / TV),
    /// preventing false positives on pure-black terminals (such as iTerm2) or dark editors.
    var shouldGuardInactiveSpaceBlackFrames: Bool {
        guard let bundleID else { return false }
        if bundleID == "com.apple.Safari"
            || bundleID == "com.apple.SafariTechnologyPreview"
            || bundleID == "com.apple.TV"
            || bundleID == "com.apple.QuickTimePlayerX"
            || bundleID.hasPrefix("com.apple.Safari.WebApp") {
            return true
        }
        return false
    }

    @MainActor
    var appIcon: NSImage? {
        if let pid = ownerPID,
           let app = NSRunningApplication(processIdentifier: pid) {
            return app.icon
        }
        return NSImage(systemSymbolName: mode == .region ? "crop" : "display", accessibilityDescription: "Display")
    }
}
