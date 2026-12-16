import AppKit
import CoreGraphics
import Foundation

enum CaptureMode: String, CaseIterable, Identifiable, Sendable {
    case window
    case application
    case display

    var id: String { rawValue }

    var label: String {
        switch self {
        case .window: return "Window"
        case .application: return "App"
        case .display: return "Display"
        }
    }

    var systemImage: String {
        switch self {
        case .window: return "macwindow"
        case .application: return "app.dashed"
        case .display: return "display"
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
        }
    }

    var displayTitle: String {
        switch kind {
        case let .window(_, title, appName, _, _, _):
            let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? appName : trimmed
        case let .application(_, appName, _, _, _):
            return appName
        case let .display(_, name, _):
            return name
        }
    }

    var subtitle: String {
        switch kind {
        case let .window(_, _, appName, _, _, _):
            return appName
        case .application:
            return "Application"
        case let .display(_, _, frame):
            return "\(Int(frame.width)) × \(Int(frame.height))"
        }
    }

    var sourceFrame: CGRect {
        switch kind {
        case let .window(_, _, _, _, _, frame): return frame
        case let .application(_, _, _, _, frame): return frame
        case let .display(_, _, frame): return frame
        }
    }

    var aspectRatio: CGFloat {
        let size = sourceFrame.size
        guard size.width > 10, size.height > 10 else { return 16.0 / 9.0 }
        return min(max(size.width / size.height, 0.4), 3.2)
    }

    var ownerPID: pid_t? {
        switch kind {
        case let .window(_, _, _, _, pid, _): return pid
        case let .application(pid, _, _, _, _): return pid
        case .display: return nil
        }
    }

    @MainActor
    var appIcon: NSImage? {
        if let pid = ownerPID,
           let app = NSRunningApplication(processIdentifier: pid) {
            return app.icon
        }
        return NSImage(systemSymbolName: "display", accessibilityDescription: "Display")
    }
}
