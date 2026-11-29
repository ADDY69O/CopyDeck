import Foundation
import Observation

/// Manages user-created tags with custom logo images or fallback colors.
@Observable
@MainActor
public final class TagStore {
    public private(set) var tags: [TagItem] = []
    public private(set) var storageURL: URL

    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(storageURL: URL? = nil, seedDefaultsIfEmpty: Bool = true) {
        self.storageURL = storageURL ?? Self.defaultStorageURL()

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.encoder = encoder

        self.decoder = JSONDecoder()
        load(seedDefaultsIfEmpty: seedDefaultsIfEmpty)
    }

    public static func defaultStorageURL() -> URL {
        SnippetStore.resolvedStorageURL()
            .deletingLastPathComponent()
            .appendingPathComponent("tags.json", isDirectory: false)
    }

    public func syncWithStorageDirectory(_ directoryURL: URL) {
        let newURL = directoryURL.appendingPathComponent("tags.json", isDirectory: false)
        guard newURL != storageURL else { return }
        storageURL = newURL
        if FileManager.default.fileExists(atPath: newURL.path) {
            load(seedDefaultsIfEmpty: false)
        } else {
            save()
        }
    }

    public func tag(named name: String) -> TagItem? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return tags.first { $0.name.localizedCaseInsensitiveCompare(trimmed) == .orderedSame }
    }

    public func upsert(id: UUID? = nil, name: String, colorHex: String, imageData: Data?) {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return }

        if let id, let index = tags.firstIndex(where: { $0.id == id }) {
            tags[index].name = cleanName
            tags[index].colorHex = colorHex
            tags[index].imageData = imageData
        } else if let existingIndex = tags.firstIndex(where: {
            $0.name.localizedCaseInsensitiveCompare(cleanName) == .orderedSame
        }) {
            tags[existingIndex].name = cleanName
            tags[existingIndex].colorHex = colorHex
            tags[existingIndex].imageData = imageData
        } else {
            tags.append(TagItem(name: cleanName, colorHex: colorHex, imageData: imageData))
        }
        tags.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        save()
    }

    public func ensureTagExists(named name: String) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, tag(named: clean) == nil else { return }
        let color = TagItem.presetColors[tags.count % TagItem.presetColors.count]
        upsert(name: clean, colorHex: color, imageData: nil)
    }

    public func delete(id: UUID) {
        tags.removeAll { $0.id == id }
        save()
    }

    private func load(seedDefaultsIfEmpty: Bool) {
        guard FileManager.default.fileExists(atPath: storageURL.path) else {
            if seedDefaultsIfEmpty {
                tags = Self.starterTags()
                save()
            } else {
                tags = []
            }
            return
        }

        do {
            let data = try Data(contentsOf: storageURL)
            tags = try decoder.decode([TagItem].self, from: data)
                .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        } catch {
            tags = seedDefaultsIfEmpty ? Self.starterTags() : []
        }
    }

    private func save() {
        do {
            let directory = storageURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let data = try encoder.encode(tags)
            try data.write(to: storageURL, options: .atomic)
        } catch {
            // Keep UI responsive; ignore transient disk errors
        }
    }

    private static func starterTags() -> [TagItem] {
        [
            TagItem(name: "Dev", colorHex: "#6366F1"),
            TagItem(name: "Docker", colorHex: "#38BDF8"),
            TagItem(name: "Git", colorHex: "#F59E0B"),
            TagItem(name: "Work", colorHex: "#10B981")
        ]
    }
}

