import Carbon.HIToolbox
import Foundation

/// Global hotkey manager backed by Carbon's `RegisterEventHotKey`.
/// Works system-wide without requiring Accessibility or Input Monitoring permissions.
@MainActor
final class HotKeyManager {
    static let shared = HotKeyManager()

    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?
    private var action: (@MainActor () -> Void)?

    private static let hotKeySignature: OSType = 0x5049504E // 'PIPN'
    private static let hotKeyID: UInt32 = 1

    private init() {
        installEventHandler()
    }

    func register(shortcut: HotKeyShortcut, action: @escaping @MainActor () -> Void) {
        self.action = action
        unregisterHotKey()

        var eventHotKeyID = EventHotKeyID(signature: Self.hotKeySignature, id: Self.hotKeyID)
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(
            shortcut.keyCode,
            shortcut.carbonModifiers,
            eventHotKeyID,
            GetApplicationEventTarget(),
            0,
            &ref
        )

        if status == noErr {
            hotKeyRef = ref
        }
    }

    func unregisterHotKey() {
        if let ref = hotKeyRef {
            UnregisterEventHotKey(ref)
            hotKeyRef = nil
        }
    }

    private func installEventHandler() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let callback: EventHandlerUPP = { _, event, _ in
            guard let event else { return OSStatus(eventNotHandledErr) }
            var hotKeyID = EventHotKeyID()
            let status = GetEventParameter(
                event,
                EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID),
                nil,
                MemoryLayout<EventHotKeyID>.size,
                nil,
                &hotKeyID
            )
            guard status == noErr,
                  hotKeyID.signature == HotKeyManager.hotKeySignature,
                  hotKeyID.id == HotKeyManager.hotKeyID else {
                return OSStatus(eventNotHandledErr)
            }

            Task { @MainActor in
                HotKeyManager.shared.handleTrigger()
            }
            return noErr
        }

        InstallEventHandler(
            GetApplicationEventTarget(),
            callback,
            1,
            &eventType,
            nil,
            &eventHandlerRef
        )
    }

    private func handleTrigger() {
        action?()
    }
}
