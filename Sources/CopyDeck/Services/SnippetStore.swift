import Foundation
import Observation

/// Lightweight, atomic JSON-backed store for user snippets with optional custom sync folder.
@Observable
@MainActor
public final class SnippetStore {
    public private(set) var snippets: [Snippet] = []
    public private(set) var storageURL: URL
    public var lastErrorMessage: String?

    private static let customFolderDefaultsKey = "customSyncFolderPath"
    private let usesCustomFolderPreference: Bool
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(storageURL: URL? = nil, seedDefaultsIfEmpty: Bool = true) {
        self.usesCustomFolderPreference = (storageURL == nil)
        self.storageURL = storageURL ?? Self.resolvedStorageURL()

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder

        load(seedDefaultsIfEmpty: seedDefaultsIfEmpty)
    }

    public static func defaultStorageURL() -> URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
        return appSupport
            .appendingPathComponent("CopyDeck", isDirectory: true)
            .appendingPathComponent("snippets.json", isDirectory: false)
    }

    public static func resolvedStorageURL() -> URL {
        if let customPath = UserDefaults.standard.string(forKey: customFolderDefaultsKey),
           !customPath.isEmpty {
            return URL(fileURLWithPath: customPath, isDirectory: true)
                .appendingPathComponent("snippets.json", isDirectory: false)
        }
        return defaultStorageURL()
    }

    public var customSyncFolderPath: String? {
        UserDefaults.standard.string(forKey: Self.customFolderDefaultsKey)
    }

    /// Switches storage to a custom folder (e.g. iCloud Drive / Dropbox) or resets to default.
    public func setCustomSyncFolder(_ folderURL: URL?) {
        guard usesCustomFolderPreference else { return }

        if let folderURL {
            UserDefaults.standard.set(folderURL.path, forKey: Self.customFolderDefaultsKey)
        } else {
            UserDefaults.standard.removeObject(forKey: Self.customFolderDefaultsKey)
        }

        let newURL = Self.resolvedStorageURL()
        guard newURL != storageURL else { return }
        storageURL = newURL

        if FileManager.default.fileExists(atPath: newURL.path) {
            load(seedDefaultsIfEmpty: false)
        } else {
            save()
        }
    }

    /// All distinct non-empty project tags sorted alphabetically.
    public var allTags: [String] {
        let tags = Set(
            snippets
                .map { $0.tag.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
        )
        return tags.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    /// Returns snippets matching the selected filter, optional tag, and search query.
    public func filteredSnippets(filter: SnippetFilter, tag: String? = nil, query: String) -> [Snippet] {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let activeTag = tag?.trimmingCharacters(in: .whitespacesAndNewlines)

        let base: [Snippet] = snippets.filter { snippet in
            let matchesFilter: Bool
            switch filter {
            case .recents, .all:
                matchesFilter = true
            case .pinned:
                matchesFilter = snippet.isPinned
            case .kind(let kind):
                matchesFilter = snippet.kind == kind
            }

            guard matchesFilter else { return false }

            if let activeTag, !activeTag.isEmpty {
                if snippet.tag.trimmingCharacters(in: .whitespacesAndNewlines)
                    .localizedCaseInsensitiveCompare(activeTag) != .orderedSame {
                    return false
                }
            }

            guard !trimmedQuery.isEmpty else { return true }

            return snippet.title.lowercased().contains(trimmedQuery)
                || snippet.content.lowercased().contains(trimmedQuery)
                || snippet.tag.lowercased().contains(trimmedQuery)
        }

        switch filter {
        case .recents:
            return base.sorted { lhs, rhs in
                if lhs.isPinned != rhs.isPinned { return lhs.isPinned && !rhs.isPinned }
                let lDate = lhs.lastCopiedAt ?? lhs.createdAt
                let rDate = rhs.lastCopiedAt ?? rhs.createdAt
                if lDate != rDate { return lDate > rDate }
                return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
            }
        case .all, .pinned, .kind:
            return base.sorted { lhs, rhs in
                if lhs.isPinned != rhs.isPinned { return lhs.isPinned && !rhs.isPinned }
                return lhs.createdAt > rhs.createdAt
            }
        }
    }

    public func add(title: String, content: String, kind: SnippetKind, tag: String = "", isPinned: Bool = false) {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedTitle = cleanTitle.isEmpty ? "Untitled" : cleanTitle
        let cleanTag = tag.trimmingCharacters(in: .whitespacesAndNewlines)
        let snippet = Snippet(title: resolvedTitle, content: content, kind: kind, tag: cleanTag, isPinned: isPinned)
        snippets.insert(snippet, at: 0)
        save()
    }

    @discardableResult
    public func addFromClipboard(_ clipboardText: String?) -> Bool {
        guard let raw = clipboardText,
              !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return false
        }
        let text = raw.trimmingCharacters(in: .newlines)
        let firstLine = text.components(separatedBy: .newlines).first ?? text
        let previewTitle = String(firstLine.prefix(36)).trimmingCharacters(in: .whitespacesAndNewlines)
        let inferred = Snippet.inferredKind(for: text)
        add(title: previewTitle.isEmpty ? "Clipboard Snippet" : previewTitle, content: text, kind: inferred)
        return true
    }

    public func update(_ snippet: Snippet) {
        guard let index = snippets.firstIndex(where: { $0.id == snippet.id }) else { return }
        var updated = snippet
        let cleanTitle = updated.title.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.title = cleanTitle.isEmpty ? "Untitled" : cleanTitle
        updated.tag = updated.tag.trimmingCharacters(in: .whitespacesAndNewlines)
        snippets[index] = updated
        save()
    }

    public func delete(id: UUID) {
        snippets.removeAll { $0.id == id }
        save()
    }

    public func duplicate(id: UUID) {
        guard let original = snippets.first(where: { $0.id == id }) else { return }
        let copy = Snippet(
            title: "\(original.title) Copy",
            content: original.content,
            kind: original.kind,
            tag: original.tag,
            isPinned: false
        )
        snippets.insert(copy, at: 0)
        save()
    }

    public func togglePin(id: UUID) {
        guard let index = snippets.firstIndex(where: { $0.id == id }) else { return }
        snippets[index].isPinned.toggle()
        save()
    }

    public func markCopied(id: UUID) {
        guard let index = snippets.firstIndex(where: { $0.id == id }) else { return }
        snippets[index].lastCopiedAt = Date()
        snippets[index].copyCount += 1
        save()
    }

    public func exportJSON() throws -> Data {
        try encoder.encode(snippets)
    }

    @discardableResult
    public func importJSON(_ data: Data, merge: Bool = true) throws -> Int {
        let imported = try decoder.decode([Snippet].self, from: data)
        if merge {
            let existingIDs = Set(snippets.map(\.id))
            let newItems = imported.filter { !existingIDs.contains($0.id) }
            snippets.insert(contentsOf: newItems, at: 0)
            save()
            return newItems.count
        } else {
            snippets = imported
            save()
            return imported.count
        }
    }

    private func load(seedDefaultsIfEmpty: Bool) {
        guard FileManager.default.fileExists(atPath: storageURL.path) else {
            if seedDefaultsIfEmpty {
                snippets = Self.starterSnippets()
                save()
            } else {
                snippets = []
            }
            return
        }

        do {
            let data = try Data(contentsOf: storageURL)
            snippets = try decoder.decode([Snippet].self, from: data)
        } catch {
            lastErrorMessage = "Failed to load snippets: \(error.localizedDescription)"
            snippets = seedDefaultsIfEmpty ? Self.starterSnippets() : []
        }
    }

    private func save() {
        do {
            let directory = storageURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let data = try encoder.encode(snippets)
            try data.write(to: storageURL, options: .atomic)
            lastErrorMessage = nil
        } catch {
            lastErrorMessage = "Failed to save snippets: \(error.localizedDescription)"
        }
    }

    private static func starterSnippets() -> [Snippet] {
        [
            Snippet(
                title: "Docker Running Containers",
                content: "docker ps --format \"table {{.Names}}\\t{{.Status}}\\t{{.Ports}}\"",
                kind: .command,
                tag: "Docker",
                isPinned: true
            ),
            Snippet(
                title: "Git Rebase Off",
                content: "git config --local pull.rebase false",
                kind: .command,
                tag: "Git"
            ),
            Snippet(
                title: "Local Dev Server",
                content: "http://localhost:3000",
                kind: .link,
                tag: "Dev"
            ),
            Snippet(
                title: "Standup Update ({{date}})",
                content: "Date: {{date}}\nYesterday: Completed API integration\nToday: Writing unit tests & PR review\nBlockers: None",
                kind: .text,
                tag: "Work"
            )
        ]
    }
}
