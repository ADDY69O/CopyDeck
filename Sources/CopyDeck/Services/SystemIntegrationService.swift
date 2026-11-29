import AppKit
import ServiceManagement

/// Manages native macOS Launch-at-Login and floating window level.
@MainActor
public enum SystemIntegrationService {
    public static var isLaunchAtLoginEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    @discardableResult
    public static func setLaunchAtLogin(_ enabled: Bool) -> String? {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            return nil
        } catch {
            return "Launch at Login requires running CopyDeck from /Applications: \(error.localizedDescription)"
        }
    }

    public static func setMainWindowFloating(_ floating: Bool) {
        for window in (NSApp?.windows ?? []) where window.canBecomeMain {
            window.level = floating ? .floating : .normal
        }
    }
}

