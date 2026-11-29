import AppKit
import SwiftUI

@main
struct CopyDeckApp: App {
    @State private var store = SnippetStore()
    @State private var tagStore = TagStore()
    @State private var vaultStore = VaultStore()
    @State private var historyStore = ClipboardHistoryStore()
    @Environment(\.openWindow) private var openWindow

    var body: some Scene {
        WindowGroup("CopyDeck", id: "main") {
            MainWindowView(
                store: store,
                tagStore: tagStore,
                vaultStore: vaultStore,
                historyStore: historyStore
            ) {
                toggleMainWindow()
            }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 880, height: 620)

        MenuBarExtra("CopyDeck", systemImage: "doc.on.clipboard.fill") {
            MenuBarView(store: store) {
                NSApp.activate(ignoringOtherApps: true)
                openWindow(id: "main")
            }
        }
        .menuBarExtraStyle(.window)
    }

    private func toggleMainWindow() {
        if NSApp.isActive, NSApp.windows.contains(where: { $0.isVisible && $0.canBecomeMain }) {
            NSApp.hide(nil)
        } else {
            NSApp.activate(ignoringOtherApps: true)
            openWindow(id: "main")
        }
    }
}
