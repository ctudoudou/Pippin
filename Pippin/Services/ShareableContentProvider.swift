import AppKit
import CoreGraphics
import Foundation
import ScreenCaptureKit

struct ShareableContentSnapshot: Sendable {
    /// On-screen windows in exact front-to-back z-order (Quartz coordinates).
    let onScreenWindows: [CaptureTarget]
    /// All shareable windows across all Spaces.
    let allWindows: [CaptureTarget]
    /// Deduplicated running applications that own at least one shareable window.
    let applications: [CaptureTarget]
    /// Connected displays.
    let displays: [CaptureTarget]
}

@MainActor
enum ShareableContentProvider {
    static func fetchSnapshot() async throws -> ShareableContentSnapshot {
        let content = try await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: false)
        let ownPID = ProcessInfo.processInfo.processIdentifier

        // Build front-to-back z-order index from Quartz on-screen window list.
        let zOrderMap = fetchOnScreenZOrder()

        var scWindowByID: [CGWindowID: SCWindow] = [:]
        var allWindows: [CaptureTarget] = []

        for window in content.windows {
            guard let app = window.owningApplication else { continue }
            guard app.processID != ownPID else { continue }
            guard window.windowLayer == 0 else { continue }
            guard window.frame.width >= 60, window.frame.height >= 40 else { continue }

            let bundleID = app.bundleIdentifier
            if isExcludedSystemBundle(bundleID) { continue }

            scWindowByID[window.windowID] = window

            let target = CaptureTarget(
                kind: .window(
                    windowID: window.windowID,
                    title: window.title ?? "",
                    appName: app.applicationName,
                    bundleID: bundleID,
                    pid: app.processID,
                    frame: window.frame
                )
            )
            allWindows.append(target)
        }

        // Order on-screen windows by exact Quartz z-order (front-most first).
        let onScreenWindows = allWindows
            .filter { target in
                if case let .window(windowID, _, _, _, _, _) = target.kind {
                    return zOrderMap[windowID] != nil
                }
                return false
            }
            .sorted { lhs, rhs in
                guard case let .window(lID, _, _, _, _, _) = lhs.kind,
                      case let .window(rID, _, _, _, _, _) = rhs.kind else {
                    return false
                }
                return (zOrderMap[lID] ?? Int.max) < (zOrderMap[rID] ?? Int.max)
            }

        // Sort allWindows so on-screen windows appear first, then by app name.
        allWindows.sort { lhs, rhs in
            let lOnScreen: Bool
            let rOnScreen: Bool
            if case let .window(lID, _, _, _, _, _) = lhs.kind { lOnScreen = zOrderMap[lID] != nil } else { lOnScreen = false }
            if case let .window(rID, _, _, _, _, _) = rhs.kind { rOnScreen = zOrderMap[rID] != nil } else { rOnScreen = false }
            if lOnScreen != rOnScreen { return lOnScreen }
            return lhs.subtitle.localizedCaseInsensitiveCompare(rhs.subtitle) == .orderedAscending
        }

        // Connected displays.
        let screens = NSScreen.screens
        let primaryHeight = screens.first?.frame.height ?? 0
        var displays: [CaptureTarget] = []

        for scDisplay in content.displays {
            let matchedScreen = screens.first { screen in
                (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID) == scDisplay.displayID
            }
            let name = matchedScreen?.localizedName ?? "Display \(scDisplay.displayID)"
            let cgFrame: CGRect
            if let screenFrame = matchedScreen?.frame {
                cgFrame = CGRect(
                    x: screenFrame.origin.x,
                    y: primaryHeight - screenFrame.origin.y - screenFrame.height,
                    width: screenFrame.width,
                    height: screenFrame.height
                )
            } else {
                cgFrame = CGRect(x: 0, y: 0, width: scDisplay.width, height: scDisplay.height)
            }

            displays.append(
                CaptureTarget(
                    kind: .display(
                        displayID: scDisplay.displayID,
                        name: name,
                        frame: cgFrame
                    )
                )
            )
        }

        // Deduplicated applications that own at least one shareable window.
        var seenPIDs = Set<pid_t>()
        var applications: [CaptureTarget] = []
        let primaryDisplayID = displays.first.flatMap { target -> CGDirectDisplayID? in
            if case let .display(id, _, _) = target.kind { return id }
            return nil
        } ?? CGMainDisplayID()

        for target in allWindows {
            guard case let .window(_, _, appName, bundleID, pid, frame) = target.kind else { continue }
            guard !seenPIDs.contains(pid) else { continue }
            seenPIDs.insert(pid)

            let displayID = displayIDContaining(cgRect: frame, displays: displays) ?? primaryDisplayID
            let displayFrame = displays.first {
                if case let .display(id, _, _) = $0.kind { return id == displayID }
                return false
            }?.sourceFrame ?? frame

            applications.append(
                CaptureTarget(
                    kind: .application(
                        pid: pid,
                        appName: appName,
                        bundleID: bundleID,
                        displayID: displayID,
                        frame: displayFrame
                    )
                )
            )
        }

        return ShareableContentSnapshot(
            onScreenWindows: onScreenWindows,
            allWindows: allWindows,
            applications: applications,
            displays: displays
        )
    }

    private static func fetchOnScreenZOrder() -> [CGWindowID: Int] {
        guard let infoList = CGWindowListCopyWindowInfo(
            [.optionOnScreenOnly, .excludeDesktopElements],
            kCGNullWindowID
        ) as? [[String: Any]] else {
            return [:]
        }

        var map: [CGWindowID: Int] = [:]
        for (index, info) in infoList.enumerated() {
            if let windowNumber = info[kCGWindowNumber as String] as? UInt32 {
                map[CGWindowID(windowNumber)] = index
            }
        }
        return map
    }

    private static func displayIDContaining(cgRect: CGRect, displays: [CaptureTarget]) -> CGDirectDisplayID? {
        let center = CGPoint(x: cgRect.midX, y: cgRect.midY)
        for display in displays {
            if case let .display(id, _, frame) = display.kind, frame.contains(center) {
                return id
            }
        }
        return nil
    }

    private static func isExcludedSystemBundle(_ bundleID: String?) -> Bool {
        guard let bundleID else { return false }
        let excluded: Set<String> = [
            "com.apple.dock",
            "com.apple.WindowManager",
            "com.apple.controlcenter",
            "com.apple.notificationcenterui",
            "com.apple.Spotlight"
        ]
        return excluded.contains(bundleID)
    }

    // MARK: - Coordinate Conversion Helpers

    static func cgPoint(fromAppKit point: NSPoint) -> CGPoint {
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        return CGPoint(x: point.x, y: primaryHeight - point.y)
    }

    static func appKitRect(fromCG rect: CGRect) -> NSRect {
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        return NSRect(
            x: rect.origin.x,
            y: primaryHeight - rect.origin.y - rect.height,
            width: rect.width,
            height: rect.height
        )
    }
}
