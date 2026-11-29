import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Preferences, appearance theme, global hotkey, security, sync folder, and JSON backup/restore.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    let store: SnippetStore
    let tagStore: TagStore
    let vaultStore: VaultStore
    @Binding var selectedThemeRaw: String
    @Binding var autoPasteEnabled: Bool
    @Binding var hideAfterCopy: Bool
    @Binding var maskSecrets: Bool
    @Binding var secretClearSeconds: Int
    @Binding var requireVaultAuth: Bool
    @Binding var hotKeyPresetRaw: String
    let onHotKeyChanged: (HotKeyPreset) -> Void

    @State private var launchAtLogin = SystemIntegrationService.isLaunchAtLoginEnabled
    @State private var statusMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("CopyDeck Settings")
                    .font(.headline)
                Spacer()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }

            Form {
                Section("Appearance") {
                    Picker("Theme", selection: $selectedThemeRaw) {
                        ForEach(AppTheme.allCases) { theme in
                            Text(theme.displayName).tag(theme.rawValue)
                        }
                    }
                }

                Section("General & Hotkey") {
                    Picker("Global Hotkey", selection: $hotKeyPresetRaw) {
                        ForEach(HotKeyPreset.allCases) { preset in
                            Text(preset.displayName).tag(preset.rawValue)
                        }
                    }
                    .onChange(of: hotKeyPresetRaw) { _, newValue in
                        if let preset = HotKeyPreset(rawValue: newValue) {
                            onHotKeyChanged(preset)
                        }
                    }

                    Toggle("Launch at Login", isOn: $launchAtLogin)
                        .onChange(of: launchAtLogin) { _, enabled in
                            if let error = SystemIntegrationService.setLaunchAtLogin(enabled) {
                                statusMessage = error
                                launchAtLogin = SystemIntegrationService.isLaunchAtLoginEnabled
                            }
                        }

                    Toggle("Auto-Paste after clicking a card", isOn: $autoPasteEnabled)
                    Toggle("Hide window after copying", isOn: $hideAfterCopy)
                }

                Section("Security & Secrets") {
                    Toggle("Require Touch ID / Mac Password for Vault", isOn: $requireVaultAuth)
                    Toggle("Mask Secret card previews", isOn: $maskSecrets)

                    Picker("Auto-clear clipboard for Secrets", selection: $secretClearSeconds) {
                        Text("Off").tag(0)
                        Text("15 seconds").tag(15)
                        Text("30 seconds").tag(30)
                        Text("60 seconds").tag(60)
                    }
                }

                Section("Accessibility") {
                    HStack {
                        let trusted = ClipboardService.hasAccessibilityPermission(prompt: false)
                        Label(
                            trusted ? "Accessibility Granted" : "Accessibility Not Granted",
                            systemImage: trusted ? "checkmark.shield.fill" : "exclamationmark.shield"
                        )
                        .foregroundStyle(trusted ? .green : .orange)

                        Spacer()

                        Button("Open System Settings") {
                            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                                NSWorkspace.shared.open(url)
                            }
                        }
                    }
                }

                Section("Sync Folder & Backup") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(store.storageURL.deletingLastPathComponent().path)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)

                        HStack(spacing: 10) {
                            Button("Choose Sync Folder...") { chooseSyncFolder() }
                            if store.customSyncFolderPath != nil {
                                Button("Reset to Default") {
                                    store.setCustomSyncFolder(nil)
                                    let dir = store.storageURL.deletingLastPathComponent()
                                    tagStore.syncWithStorageDirectory(dir)
                                    vaultStore.syncWithStorageDirectory(dir)
                                    statusMessage = "Reset storage to Application Support."
                                }
                            }
                        }
                    }

                    HStack(spacing: 12) {
                        Button("Export JSON...") { exportSnippets() }
                        Button("Import JSON...") { importSnippets() }
                    }

                    if let statusMessage {
                        Text(statusMessage)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .formStyle(.grouped)

            HStack {
                Spacer()
                Text("Developed by Aditya")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer()
            }
        }
        .padding(20)
        .frame(width: 500, height: 540)
    }

    private func chooseSyncFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = "Use Folder"
        guard panel.runModal() == .OK, let folderURL = panel.url else { return }
        store.setCustomSyncFolder(folderURL)
        let dir = store.storageURL.deletingLastPathComponent()
        tagStore.syncWithStorageDirectory(dir)
        vaultStore.syncWithStorageDirectory(dir)
        statusMessage = "Sync folder set to \(folderURL.lastPathComponent)."
    }

    private func exportSnippets() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "copydeck-snippets.json"
        guard panel.runModal() == .OK, let url = panel.url else { return }

        do {
            let data = try store.exportJSON()
            try data.write(to: url, options: .atomic)
            statusMessage = "Exported \(store.snippets.count) snippets."
        } catch {
            statusMessage = "Export failed: \(error.localizedDescription)"
        }
    }

    private func importSnippets() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }

        do {
            let data = try Data(contentsOf: url)
            let count = try store.importJSON(data, merge: true)
            statusMessage = "Imported \(count) new snippet(s)."
        } catch {
            statusMessage = "Import failed: \(error.localizedDescription)"
        }
    }
}
