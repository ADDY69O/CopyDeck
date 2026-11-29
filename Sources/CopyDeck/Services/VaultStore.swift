import Foundation
import LocalAuthentication
import Observation

/// Manages saved passwords per tag with owner-only file permissions and optional Touch ID lock.
@Observable
@MainActor
public final class VaultStore {
    public private(set) var entries: [PasswordEntry] = []
    public private(set) var storageURL: URL
    public var isUnlocked: Bool = false
    public var authErrorMessage: String?

    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(storageURL: URL? = nil) {
        self.storageURL = storageURL ?? Self.defaultStorageURL()

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder

        load()
    }

    public static func defaultStorageURL() -> URL {
        SnippetStore.resolvedStorageURL()
            .deletingLastPathComponent()
            .appendingPathComponent("vault.json", isDirectory: false)
    }

    public func syncWithStorageDirectory(_ directoryURL: URL) {
        let newURL = directoryURL.appendingPathComponent("vault.json", isDirectory: false)
        guard newURL != storageURL else { return }
        storageURL = newURL
        if FileManager.default.fileExists(atPath: newURL.path) {
            load()
        } else {
            save()
        }
    }

    public func filteredEntries(tag: String?, query: String) -> [PasswordEntry] {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let activeTag = tag?.trimmingCharacters(in: .whitespacesAndNewlines)

        return entries.filter { entry in
            if let activeTag, !activeTag.isEmpty {
                if entry.tag.trimmingCharacters(in: .whitespacesAndNewlines)
                    .localizedCaseInsensitiveCompare(activeTag) != .orderedSame {
                    return false
                }
            }

            guard !trimmedQuery.isEmpty else { return true }
            return entry.title.lowercased().contains(trimmedQuery)
                || entry.username.lowercased().contains(trimmedQuery)
                || entry.url.lowercased().contains(trimmedQuery)
                || entry.tag.lowercased().contains(trimmedQuery)
        }
        .sorted { $0.updatedAt > $1.updatedAt }
    }

    public func add(title: String, username: String, password: String, url: String, tag: String, notes: String) {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let entry = PasswordEntry(
            title: cleanTitle.isEmpty ? "Untitled Login" : cleanTitle,
            username: username.trimmingCharacters(in: .whitespacesAndNewlines),
            password: password,
            url: url.trimmingCharacters(in: .whitespacesAndNewlines),
            tag: tag.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: notes
        )
        entries.insert(entry, at: 0)
        save()
    }

    public func update(_ entry: PasswordEntry) {
        guard let index = entries.firstIndex(where: { $0.id == entry.id }) else { return }
        var updated = entry
        let cleanTitle = updated.title.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.title = cleanTitle.isEmpty ? "Untitled Login" : cleanTitle
        updated.tag = updated.tag.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.updatedAt = Date()
        entries[index] = updated
        save()
    }

    public func delete(id: UUID) {
        entries.removeAll { $0.id == id }
        save()
    }

    public func lock() {
        isUnlocked = false
    }

    /// Prompts Touch ID or macOS user password to unlock the Password Manager.
    public func authenticateWithBiometricsOrPassword() {
        let context = LAContext()
        var error: NSError?
        let reason = "Unlock your saved passwords in CopyDeck"

        if context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) {
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { [weak self] success, authError in
                Task { @MainActor in
                    guard let self else { return }
                    if success {
                        self.isUnlocked = true
                        self.authErrorMessage = nil
                    } else {
                        self.authErrorMessage = authError?.localizedDescription ?? "Authentication cancelled."
                    }
                }
            }
        } else {
            // Fallback when running in environments without local authentication
            isUnlocked = true
            authErrorMessage = nil
        }
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: storageURL.path) else {
            entries = []
            return
        }

        do {
            let data = try Data(contentsOf: storageURL)
            entries = try decoder.decode([PasswordEntry].self, from: data)
        } catch {
            entries = []
        }
    }

    private func save() {
        do {
            let directory = storageURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let data = try encoder.encode(entries)
            try data.write(to: storageURL, options: .atomic)
            try FileManager.default.setAttributes(
                [.posixPermissions: 0o600],
                ofItemAtPath: storageURL.path
            )
        } catch {
            // Ignore transient disk write errors
        }
    }
}

