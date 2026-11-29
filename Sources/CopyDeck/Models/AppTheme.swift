import SwiftUI

/// Lightweight built-in color themes for Copy Info.
public enum AppTheme: String, CaseIterable, Identifiable, Sendable {
    case oceanTeal
    case midnightSlate
    case emeraldForest
    case sunsetPlum
    case lightFrost

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .oceanTeal: return "Ocean Teal"
        case .midnightSlate: return "Midnight Slate"
        case .emeraldForest: return "Emerald Forest"
        case .sunsetPlum: return "Sunset Plum"
        case .lightFrost: return "Light Frost"
        }
    }

    public var colorScheme: ColorScheme {
        self == .lightFrost ? .light : .dark
    }

    public var accentColor: Color {
        switch self {
        case .oceanTeal: return Color(red: 0.24, green: 0.80, blue: 0.98)
        case .midnightSlate: return Color(red: 0.38, green: 0.65, blue: 1.00)
        case .emeraldForest: return Color(red: 0.25, green: 0.88, blue: 0.65)
        case .sunsetPlum: return Color(red: 0.98, green: 0.55, blue: 0.72)
        case .lightFrost: return Color(red: 0.05, green: 0.48, blue: 0.88)
        }
    }

    public var backdropColors: [Color] {
        switch self {
        case .oceanTeal:
            return [
                Color(red: 0.03, green: 0.24, blue: 0.31),
                Color(red: 0.03, green: 0.13, blue: 0.19),
                Color(red: 0.02, green: 0.06, blue: 0.10)
            ]
        case .midnightSlate:
            return [
                Color(red: 0.10, green: 0.13, blue: 0.22),
                Color(red: 0.07, green: 0.09, blue: 0.15),
                Color(red: 0.04, green: 0.05, blue: 0.09)
            ]
        case .emeraldForest:
            return [
                Color(red: 0.04, green: 0.23, blue: 0.18),
                Color(red: 0.03, green: 0.13, blue: 0.11),
                Color(red: 0.02, green: 0.07, blue: 0.06)
            ]
        case .sunsetPlum:
            return [
                Color(red: 0.24, green: 0.10, blue: 0.24),
                Color(red: 0.14, green: 0.07, blue: 0.16),
                Color(red: 0.07, green: 0.04, blue: 0.09)
            ]
        case .lightFrost:
            return [
                Color(red: 0.94, green: 0.96, blue: 0.99),
                Color(red: 0.90, green: 0.93, blue: 0.97),
                Color(red: 0.87, green: 0.90, blue: 0.95)
            ]
        }
    }

    public var primaryText: Color {
        self == .lightFrost ? Color(red: 0.10, green: 0.13, blue: 0.18) : .white
    }

    public var secondaryText: Color {
        self == .lightFrost ? Color(red: 0.30, green: 0.35, blue: 0.44) : .white.opacity(0.68)
    }

    public var mutedText: Color {
        self == .lightFrost ? Color(red: 0.45, green: 0.50, blue: 0.58) : .white.opacity(0.42)
    }

    public func cardFillTop(highlighted: Bool) -> Color {
        if self == .lightFrost {
            return highlighted ? Color.white : Color.white.opacity(0.88)
        }
        return Color.white.opacity(highlighted ? 0.12 : 0.07)
    }

    public var cardFillBottom: Color {
        self == .lightFrost ? Color.white.opacity(0.75) : Color.black.opacity(0.28)
    }

    public var cardBorder: Color {
        self == .lightFrost ? Color.black.opacity(0.09) : Color.white.opacity(0.12)
    }

    public var pillBackground: Color {
        self == .lightFrost ? Color.black.opacity(0.06) : Color.white.opacity(0.08)
    }

    public var pillBorder: Color {
        self == .lightFrost ? Color.black.opacity(0.12) : Color.white.opacity(0.16)
    }

    public var activePillForeground: Color {
        self == .lightFrost ? .white : Color(red: 0.04, green: 0.15, blue: 0.20)
    }
}

