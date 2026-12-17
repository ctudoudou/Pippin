import AppKit
import ApplicationServices

@MainActor
enum WindowActivationService {
    /// Activates the source application and, when Accessibility permission is available,
    /// raises the specific source window.
    static func jumpToSource(_ target: CaptureTarget) {
        switch target.kind {
        case let .window(_, title, _, _, pid, _),
             let .windowRegion(_, title, _, _, pid, _, _):
            activateApp(pid: pid)
            raiseSpecificWindow(pid: pid, matchingTitle: title)
        case let .application(pid, _, _, _, _):
            activateApp(pid: pid)
        case .display, .displayRegion:
            break
        }
    }

    private static func activateApp(pid: pid_t) {
        guard let app = NSRunningApplication(processIdentifier: pid) else { return }
        if app.isHidden {
            app.unhide()
        }
        app.activate(options: [.activateAllWindows])
    }

    private static func raiseSpecificWindow(pid: pid_t, matchingTitle targetTitle: String) {
        guard AXIsProcessTrusted() else { return }

        let appElement = AXUIElementCreateApplication(pid)
        var windowsValue: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &windowsValue)
        guard result == .success, let axWindows = windowsValue as? [AXUIElement] else { return }

        let trimmedTarget = targetTitle.trimmingCharacters(in: .whitespacesAndNewlines)

        for axWindow in axWindows {
            var titleValue: CFTypeRef?
            AXUIElementCopyAttributeValue(axWindow, kAXTitleAttribute as CFString, &titleValue)
            let axTitle = (titleValue as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

            if !trimmedTarget.isEmpty && axTitle == trimmedTarget {
                // Unminimize if needed, then raise.
                var minimizedValue: CFTypeRef?
                AXUIElementCopyAttributeValue(axWindow, kAXMinimizedAttribute as CFString, &minimizedValue)
                if (minimizedValue as? Bool) == true {
                    AXUIElementSetAttributeValue(axWindow, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
                }
                AXUIElementPerformAction(axWindow, kAXRaiseAction as CFString)
                return
            }
        }
    }
}
