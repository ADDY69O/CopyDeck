import SwiftUI

/// Single-click snippet card with secret masking, tag pill, keyboard selection, and "Copied" feedback.
struct SnippetCardView: View {
    let snippet: Snippet
    let tagItem: TagItem?
    let theme: AppTheme
    let shortcutNumber: Int?
    let isCopied: Bool
    let isSelected: Bool
    let isCompact: Bool
    let maskSecrets: Bool
    let onCopy: () -> Void
    let onEdit: () -> Void
    let onTogglePin: () -> Void
    let onDuplicate: () -> Void
    let onDelete: () -> Void

    @State private var isHovering = false
    @State private var isSecretRevealed = false

    private var shouldMaskContent: Bool {
        snippet.kind == .secret && maskSecrets && !isSecretRevealed
    }

    var body: some View {
        ZStack {
            cardContent
                .opacity(isCopied ? 0.22 : 1.0)

            if isCopied {
                copiedOverlay
                    .transition(.scale(scale: 0.85).combined(with: .opacity))
            }
        }
        .frame(height: isCompact ? 106 : 144)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            theme.cardFillTop(highlighted: isHovering || isSelected),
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
                    isSelected
                        ? theme.accentColor
                        : (isHovering ? theme.accentColor.opacity(0.55) : theme.cardBorder),
                    lineWidth: isSelected ? 1.8 : 1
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
            Button("Edit", systemImage: "pencil", action: onEdit)
            if snippet.kind == .secret && maskSecrets {
                Button(
                    isSecretRevealed ? "Hide Secret" : "Reveal Secret",
                    systemImage: isSecretRevealed ? "eye.slash" : "eye"
                ) {
                    isSecretRevealed.toggle()
                }
            }
            Button(
                snippet.isPinned ? "Unpin" : "Pin to Top",
                systemImage: snippet.isPinned ? "pin.slash" : "pin",
                action: onTogglePin
            )
            Button("Duplicate", systemImage: "plus.square.on.square", action: onDuplicate)
            Divider()
            Button("Delete", systemImage: "trash", role: .destructive, action: onDelete)
        }
        .animation(.spring(response: 0.25, dampingFraction: 0.8), value: isCopied)
    }

    private var cardContent: some View {
        VStack(alignment: .leading, spacing: isCompact ? 6 : 8) {
            HStack(spacing: 6) {
                Image(systemName: snippet.kind.systemImage)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 26, height: 26)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(snippet.kind.badgeColor.gradient)
                    )

                if snippet.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(theme.accentColor.opacity(0.9))
                }

                Spacer()

                if snippet.kind == .secret && maskSecrets {
                    Button {
                        isSecretRevealed.toggle()
                    } label: {
                        Image(systemName: isSecretRevealed ? "eye.slash" : "eye")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(theme.secondaryText)
                            .frame(width: 22, height: 22)
                    }
                    .buttonStyle(.plain)
                    .help(isSecretRevealed ? "Hide Secret" : "Reveal Secret")
                }

                Menu {
                    Button("Copy", systemImage: "doc.on.doc", action: onCopy)
                    Button("Edit", systemImage: "pencil", action: onEdit)
                    Button(
                        snippet.isPinned ? "Unpin" : "Pin to Top",
                        systemImage: snippet.isPinned ? "pin.slash" : "pin",
                        action: onTogglePin
                    )
                    Button("Duplicate", systemImage: "plus.square.on.square", action: onDuplicate)
                    Divider()
                    Button("Delete", systemImage: "trash", role: .destructive, action: onDelete)
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(theme.secondaryText)
                        .frame(width: 24, height: 22)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(theme.pillBackground.opacity(isHovering ? 1.0 : 0.0))
                        )
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
            }

            Text(snippet.title)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(theme.primaryText)
                .lineLimit(1)

            Text(shouldMaskContent ? "••••••••••••••••••••" : snippet.content)
                .font(.system(size: 11.5, design: (snippet.kind == .command || shouldMaskContent) ? .monospaced : .default))
                .foregroundStyle(theme.secondaryText)
                .lineLimit(isCompact ? 2 : 3)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 0)

            HStack(spacing: 6) {
                if !snippet.tag.isEmpty {
                    HStack(spacing: 4) {
                        TagLogoView(tag: tagItem, fallbackName: snippet.tag, size: 13)
                        Text(snippet.tag)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(theme.secondaryText)
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        Capsule(style: .continuous)
                            .fill(theme.pillBackground)
                    )
                }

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

    private var copiedOverlay: some View {
        VStack(spacing: 6) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(theme.accentColor)
            Text("Copied")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(theme.accentColor)
        }
    }
}
