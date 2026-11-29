import AppKit
import ApplicationServices
import Carbon.HIToolbox

/// Handles instant clipboard writes, optional auto-clear for secrets, and Accessibility-backed auto-paste.
@MainActor
public enum ClipboardService {
    private static var pendingClearWorkItem: DispatchWorkItem?

    /// Reads the current plain-text string from the system clipboard.
    public static func currentString() -> String? {
        NSPasteboard.general.string(forType: .string)
    }

    /// Copies plain text to the system clipboard immediately, with optional auto-clear timeout.
    public static func copy(_ text: String, clearAfter seconds: TimeInterval? = nil) {
        pendingClearWorkItem?.cancel()
        pendingClearWorkItem = nil

        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)

        if let seconds, seconds > 0 {
            let expectedChangeCount = pasteboard.changeCount
            let workItem = DispatchWorkItem {
                if NSPasteboard.general.changeCount == expectedChangeCount {
                    NSPasteboard.general.clearContents()
                }
            }
            pendingClearWorkItem = workItem
            DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: workItem)
        }
    }

    /// Checks whether Accessibility permission is granted (optionally prompting the user).
    public static func hasAccessibilityPermission(prompt: Bool) -> Bool {
        let key = "AXTrustedCheckOptionPrompt" as CFString
        let options = [key: prompt] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    /// Hides the app so focus returns to the previous window, then posts Cmd+V.
    public static func pasteIntoPreviousApp() {
        guard hasAccessibilityPermission(prompt: true) else { return }

        NSApp.hide(nil)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            guard let source = CGEventSource(stateID: .hidSystemState) else { return }
            let vKeyCode = CGKeyCode(kVK_ANSI_V)

            let keyDown = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: true)
            keyDown?.flags = .maskCommand

            let keyUp = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: false)
            keyUp?.flags = .maskCommand

            keyDown?.post(tap: .cghidEventTap)
            keyUp?.post(tap: .cghidEventTap)
        }
    }
}
