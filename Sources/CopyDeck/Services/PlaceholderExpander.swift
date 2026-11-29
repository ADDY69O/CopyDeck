import Foundation

/// Expands lightweight dynamic placeholders such as {{date}}, {{time}}, {{datetime}}, {{uuid}}, and {{clipboard}}.
public enum PlaceholderExpander {
    public static func expand(
        _ text: String,
        clipboardProvider: () -> String? = { nil },
        now: Date = Date()
    ) -> String {
        guard text.contains("{{") else { return text }

        var result = text

        if result.contains("{{date}}") {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            result = result.replacingOccurrences(of: "{{date}}", with: formatter.string(from: now))
        }

        if result.contains("{{time}}") {
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:mm"
            result = result.replacingOccurrences(of: "{{time}}", with: formatter.string(from: now))
        }

        if result.contains("{{datetime}}") {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd HH:mm"
            result = result.replacingOccurrences(of: "{{datetime}}", with: formatter.string(from: now))
        }

        if result.contains("{{uuid}}") {
            result = result.replacingOccurrences(of: "{{uuid}}", with: UUID().uuidString)
        }

        if result.contains("{{clipboard}}") {
            let current = clipboardProvider() ?? ""
            result = result.replacingOccurrences(of: "{{clipboard}}", with: current)
        }

        return result
    }
}

