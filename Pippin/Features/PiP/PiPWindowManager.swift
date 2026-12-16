import AppKit
import Foundation

@MainActor
final class PiPWindowManager {
    static let shared = PiPWindowManager()

    private var controllers: [UUID: PiPWindowController] = [:]
    private var placementCounter: Int = 0

    private init() {}

    var activeCount: Int {
        controllers.count
    }

    func openPiP(for target: CaptureTarget) {
        let origin = nextOrigin(for: target)
        let controller = PiPWindowController(target: target, initialOrigin: origin) { [weak self] id in
            self?.close(id: id)
        }
        controllers[target.id] = controller
        AppState.shared.activePiPCount = controllers.count
    }

    func close(id: UUID) {
        guard let controller = controllers.removeValue(forKey: id) else { return }
        controller.tearDown()
        AppState.shared.activePiPCount = controllers.count
    }

    func closeAll() {
        let all = Array(controllers.values)
        controllers.removeAll()
        for controller in all {
            controller.tearDown()
        }
        AppState.shared.activePiPCount = 0
    }

    /// Places multiple PiP windows in non-overlapping corners on the active screen.
    private func nextOrigin(for target: CaptureTarget) -> CGPoint {
        let screen = NSScreen.main ?? NSScreen.screens.first
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let margin: CGFloat = 20
        let width: CGFloat = 380
        let height = max(round(width / target.aspectRatio), 140)

        let slot = placementCounter % 4
        let cascade = CGFloat((placementCounter / 4) % 4) * 28
        placementCounter += 1

        switch slot {
        case 0: // Bottom-Right
            return CGPoint(
                x: visible.maxX - width - margin - cascade,
                y: visible.minY + margin + cascade
            )
        case 1: // Top-Right
            return CGPoint(
                x: visible.maxX - width - margin - cascade,
                y: visible.maxY - height - margin - cascade
            )
        case 2: // Bottom-Left
            return CGPoint(
                x: visible.minX + margin + cascade,
                y: visible.minY + margin + cascade
            )
        default: // Top-Left
            return CGPoint(
                x: visible.minX + margin + cascade,
                y: visible.maxY - height - margin - cascade
            )
        }
    }
}
