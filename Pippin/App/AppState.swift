import Foundation
import Observation

@MainActor
@Observable
final class AppState {
    static let shared = AppState()

    var isPickerActive: Bool = false
    var activePiPCount: Int = 0

    private init() {}
}
