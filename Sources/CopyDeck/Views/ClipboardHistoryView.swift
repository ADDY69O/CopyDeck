import SwiftUI

/// Displays recent clipboard items in a 3-column grid for 1-click re-copy or saving as a snippet.
struct ClipboardHistoryView: View {
    let theme: AppTheme
    let historyStore: ClipboardHistoryStore
    let searchText: String
    let isCompact: Bool
    let copiedID: UUID?
    let onCopyEntry: (ClipboardHistoryEntry) -> Void
    let onSaveAsSnippet: (ClipboardHistoryEntry) -> Void

    private let columns = [
        GridItem(.adaptive(minimum: 225, maximum: 320), spacing: 14)
    ]

    var body: some View {
        let entries = historyStore.filteredItems(query: searchText)

        if entries.isEmpty {
            emptyState
        } else {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                        ClipboardHistoryCardView(
                            entry: entry,
                            theme: theme,
                            shortcutNumber: index < 9 ? index + 1 : nil,
                            isCopied: copiedID == entry.id,
                            isCompact: isCompact,
                            onCopy: { onCopyEntry(entry) },
                            onSaveAsSnippet: { onSaveAsSnippet(entry) },
                            onDelete: { historyStore.delete(id: entry.id) }
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 12)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 36))
                .foregroundStyle(theme.mutedText)
            Text(searchText.isEmpty ? "Clipboard history is empty" : "No matching clipboard items")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(theme.primaryText.opacity(0.85))
            Text(searchText.isEmpty ? "Copy anything on your Mac and it will appear here automatically." : "Try a different search term.")
                .font(.system(size: 12.5))
                .foregroundStyle(theme.secondaryText)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct ClipboardHistoryCardView: View {
    let entry: ClipboardHistoryEntry
    let theme: AppTheme
    let shortcutNumber: Int?
    let isCopied: Bool
    let isCompact: Bool
    let onCopy: () -> Void
    let onSaveAsSnippet: () -> Void
    let onDelete: () -> Void

    @State private var isHovering = false

    private var relativeTime: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: entry.copiedAt, relativeTo: Date())
    }

    var body: some View {
        ZStack {
            cardContent
                .opacity(isCopied ? 0.22 : 1.0)

            if isCopied {
                VStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(theme.accentColor)
                    Text("Copied")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(theme.accentColor)
                }
                .transition(.scale(scale: 0.85).combined(with: .opacity))
            }
        }
        .frame(height: isCompact ? 106 : 138)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            theme.cardFillTop(highlighted: isHovering),
                            theme.cardFillBottom
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    isHovering ? theme.accentColor.opacity(0.55) : theme.cardBorder,
                    lineWidth: 1
                )
        )
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.15)) {
                isHovering = hovering
            }
        }
        .onTapGesture {
            onCopy()
        }
        .contextMenu {
            Button("Copy", systemImage: "doc.on.doc", action: onCopy)
            Button("Save as Snippet", systemImage: "plus.square.on.square", action: onSaveAsSnippet)
            Divider()
            Button("Remove from History", systemImage: "trash", role: .destructive, action: onDelete)
        }
        .animation(.spring(response: 0.25, dampingFraction: 0.8), value: isCopied)
    }

    private var cardContent: some View {
        VStack(alignment: .leading, spacing: isCompact ? 6 : 8) {
            HStack(spacing: 6) {
                Image(systemName: entry.kind.systemImage)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(entry.kind.badgeColor.gradient)
                    )

                Text(relativeTime)
                    .font(.system(size: 10.5))
                    .foregroundStyle(theme.mutedText)

                Spacer()

                Button {
                    onSaveAsSnippet()
                } label: {
                    Image(systemName: "bookmark.circle")
                        .font(.system(size: 13.5))
                        .foregroundStyle(theme.secondaryText)
                }
                .buttonStyle(.plain)
                .help("Save as Snippet")
            }

            Text(entry.content)
                .font(.system(size: 12, design: entry.kind == .command ? .monospaced : .default))
                .foregroundStyle(theme.primaryText.opacity(0.92))
                .lineLimit(isCompact ? 2 : 4)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 0)

            HStack {
                Text("\(entry.content.count) chars")
                    .font(.system(size: 10))
                    .foregroundStyle(theme.mutedText)
                Spacer()
                if let shortcutNumber {
                    Text("⌘\(shortcutNumber)")
                        .font(.system(size: 10.5, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.mutedText)
                }
            }
        }
        .padding(isCompact ? 10 : 12)
    }
}

