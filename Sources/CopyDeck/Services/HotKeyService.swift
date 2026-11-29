import AppKit
import Carbon.HIToolbox
import Foundation

/// Supported global hotkey presets to summon or hide Copy Info from anywhere.
public enum HotKeyPreset: String, CaseIterable, Identifiable, Sendable {
    case optionSpace
    case commandShiftC
    case controlOptionC
    case disabled

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .optionSpace: return "⌥ Space"
        case .commandShiftC: return "⌘ ⇧ C"
        case .controlOptionC: return "⌃ ⌥ C"
        case .disabled: return "Disabled"
        }
    }

    var keyCode: UInt32 {
        switch self {
        case .optionSpace: return UInt32(kVK_Space)
        case .commandShiftC, .controlOptionC: return UInt32(kVK_ANSI_C)
        case .disabled: return 0
        }
    }

    var modifiers: UInt32 {
        switch self {
        case .optionSpace: return UInt32(optionKey)
        case .commandShiftC: return UInt32(cmdKey | shiftKey)
        case .controlOptionC: return UInt32(controlKey | optionKey)
        case .disabled: return 0
        }
    }
}

/// Registers a system-wide Carbon hotkey without external dependencies.
@MainActor
public final class HotKeyService {
    public static let shared = HotKeyService()

    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?
    private var onTrigger: (() -> Void)?

    private init() {}

    public func register(preset: HotKeyPreset, onTrigger: @escaping () -> Void) {
        unregister()
        self.onTrigger = onTrigger

        guard preset != .disabled else { return }

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, _ -> OSStatus in
                Task { @MainActor in
                    HotKeyService.shared.handleHotKeyPressed()
                }
                return noErr
            },
            1,
            &eventType,
            nil,
            &eventHandlerRef
        )

        let hotKeyID = EventHotKeyID(signature: OSType(0x4350494E), id: 1) // 'CPIN'
        RegisterEventHotKey(
            preset.keyCode,
            preset.modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
    }

    public func unregister() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
            self.eventHandlerRef = nil
        }
    }

    private func handleHotKeyPressed() {
        onTrigger?()
    }
}

