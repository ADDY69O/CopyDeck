import Foundation
import SwiftUI

/// Categorizes a snippet for badge styling and quick filtering.
public enum SnippetKind: String, Codable, CaseIterable, Sendable, Identifiable {
    case text
    case link
    case command
    case secret

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .text: return "Text"
        case .link: return "Link"
        case .command: return "Command"
        case .secret: return "Secret"
        }
    }

    public var systemImage: String {
        switch self {
        case .text: return "text.alignleft"
        case .link: return "link"
        case .command: return "terminal"
        case .secret: return "key.fill"
        }
    }

    public var badgeColor: Color {
        switch self {
        case .text: return Color(red: 0.08, green: 0.56, blue: 0.98)
        case .link: return Color(red: 0.49, green: 0.44, blue: 0.95)
        case .command: return Color(red: 0.11, green: 0.72, blue: 0.64)
        case .secret: return Color(red: 0.93, green: 0.55, blue: 0.16)
        }
    }
}

/// Filter options shown in the top toolbar dropdown.
public enum SnippetFilter: Hashable, Sendable, Identifiable {
    case recents
    case all
    case pinned
    case kind(SnippetKind)

    public var id: String {
        switch self {
        case .recents: return "recents"
        case .all: return "all"
        case .pinned: return "pinned"
        case .kind(let kind): return "kind-\(kind.rawValue)"
        }
    }

    public var displayName: String {
        switch self {
        case .recents: return "Recents"
        case .all: return "All Snippets"
        case .pinned: return "Pinned"
        case .kind(let kind): return kind.displayName + "s"
        }
    }

    public var systemImage: String {
        switch self {
        case .recents: return "clock"
        case .all: return "square.grid.2x2"
        case .pinned: return "pin.fill"
        case .kind(let kind): return kind.systemImage
        }
    }

    public static var allCases: [SnippetFilter] {
        [.recents, .all, .pinned] + SnippetKind.allCases.map { .kind($0) }
    }
}

/// A reusable text snippet stored locally on disk.
public struct Snippet: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var title: String
    public var content: String
    public var kind: SnippetKind
    public var tag: String
    public var isPinned: Bool
    public let createdAt: Date
    public var lastCopiedAt: Date?
    public var copyCount: Int

    public init(
        id: UUID = UUID(),
        title: String,
        content: String,
        kind: SnippetKind = .text,
        tag: String = "",
        isPinned: Bool = false,
        createdAt: Date = Date(),
        lastCopiedAt: Date? = nil,
        copyCount: Int = 0
    ) {
        self.id = id
        self.title = title
        self.content = content
        self.kind = kind
        self.tag = tag
        self.isPinned = isPinned
        self.createdAt = createdAt
        self.lastCopiedAt = lastCopiedAt
        self.copyCount = copyCount
    }

    enum CodingKeys: String, CodingKey {
        case id, title, content, kind, tag, isPinned, createdAt, lastCopiedAt, copyCount
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        content = try container.decode(String.self, forKey: .content)
        kind = try container.decode(SnippetKind.self, forKey: .kind)
        tag = try container.decodeIfPresent(String.self, forKey: .tag) ?? ""
        isPinned = try container.decode(Bool.self, forKey: .isPinned)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        lastCopiedAt = try container.decodeIfPresent(Date.self, forKey: .lastCopiedAt)
        copyCount = try container.decodeIfPresent(Int.self, forKey: .copyCount) ?? 0
    }

    /// Infers an appropriate kind from content when creating a snippet quickly.
    public static func inferredKind(for content: String) -> SnippetKind {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") {
            return .link
        }
        if trimmed.hasPrefix("git ") || trimmed.hasPrefix("docker ") || trimmed.hasPrefix("npm ") || trimmed.hasPrefix("swift ") {
            return .command
        }
        return .text
    }
}
