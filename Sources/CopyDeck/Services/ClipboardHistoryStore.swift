import AppKit
import Foundation
import Observation

/// A single captured clipboard text entry.
public struct ClipboardHistoryEntry: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let content: String
    public let kind: SnippetKind
    public let copiedAt: Date

    public init(id: UUID = UUID(), content: String, kind: SnippetKind? = nil, copiedAt: Date = Date()) {
        self.id = id
        self.content = content
        self.kind = kind ?? Snippet.inferredKind(for: content)
        self.copiedAt = copiedAt
    }
}

/// Lightweight, battery-friendly clipboard history ring monitored via NSPasteboard.changeCount.
@Observable
@MainActor
public final class ClipboardHistoryStore {
    public private(set) var items: [ClipboardHistoryEntry] = []

    private let maxItems: Int
    private var lastObservedChangeCount: Int
    private var monitorTimer: Timer?

    public init(maxItems: Int = 50, startMonitoring: Bool = true) {
        self.maxItems = maxItems
        self.lastObservedChangeCount = NSPasteboard.general.changeCount

        if let initial = NSPasteboard.general.string(forType: .string) {
            record(initial)
        }

        if startMonitoring {
            start()
        }
    }

    public func start() {
        guard monitorTimer == nil else { return }
        monitorTimer = Timer.scheduledTimer(withTimeInterval: 0.9, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.pollPasteboard()
            }
        }
    }

    public func stop() {
        monitorTimer?.invalidate()
        monitorTimer = nil
    }

    public func pollPasteboard() {
        let pasteboard = NSPasteboard.general
        let currentCount = pasteboard.changeCount
        guard currentCount != lastObservedChangeCount else { return }
        lastObservedChangeCount = currentCount

        if let text = pasteboard.string(forType: .string) {
            record(text)
        }
    }

    public func record(_ text: String, now: Date = Date()) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }

        if let existingIndex = items.firstIndex(where: { $0.content == text }) {
            items.remove(at: existingIndex)
        }

        items.insert(ClipboardHistoryEntry(content: text, copiedAt: now), at: 0)
        if items.count > maxItems {
            items.removeLast(items.count - maxItems)
        }
    }

    public func filteredItems(query: String) -> [ClipboardHistoryEntry] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return items }
        return items.filter { $0.content.lowercased().contains(trimmed) }
    }

    public func delete(id: UUID) {
        items.removeAll { $0.id == id }
    }

    public func clearAll() {
        items.removeAll()
    }
}

