import AppKit
import SwiftUI

/// Tag-organized Password Manager view with optional Touch ID lock and 1-click credential copying.
struct PasswordVaultView: View {
    let theme: AppTheme
    let vaultStore: VaultStore
    let tagStore: TagStore
    let selectedTag: String?
    let searchText: String
    let isCompact: Bool
    let secretClearSeconds: Int
    let requireAuth: Bool
    let onAddEntry: () -> Void
    let onEditEntry: (PasswordEntry) -> Void
    let onCopiedFeedback: (String) -> Void

    private let columns = [
        GridItem(.adaptive(minimum: 235, maximum: 330), spacing: 14)
    ]

    var body: some View {
        if requireAuth && !vaultStore.isUnlocked {
            lockedView
        } else {
            let entries = vaultStore.filteredEntries(tag: selectedTag, query: searchText)
            if entries.isEmpty {
                emptyView
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(entries) { entry in
                            PasswordCardView(
                                entry: entry,
                                tagItem: tagStore.tag(named: entry.tag),
                                theme: theme,
                                isCompact: isCompact,
                                onCopyPassword: {
                                    let clearTimeout: TimeInterval? = secretClearSeconds > 0
                                        ? TimeInterval(secretClearSeconds)
                                        : nil
                                    ClipboardService.copy(entry.password, clearAfter: clearTimeout)
                                    onCopiedFeedback("Copied password for \(entry.title)")
                                },
                                onCopyUsername: {
                                    ClipboardService.copy(entry.username)
                                    onCopiedFeedback("Copied username for \(entry.title)")
                                },
                                onEdit: { onEditEntry(entry) },
                                onDelete: { vaultStore.delete(id: entry.id) }
                            )
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 12)
                }
            }
        }
    }

    private var lockedView: some View {
        VStack(spacing: 14) {
            Spacer()
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 42))
                .foregroundStyle(theme.accentColor)

            Text("Password Vault Locked")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(theme.primaryText)

            Text("Unlock with Touch ID or your Mac password to view and copy saved credentials.")
                .font(.system(size: 12.5))
                .foregroundStyle(theme.secondaryText)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 320)

            Button("Unlock Vault") {
                vaultStore.authenticateWithBiometricsOrPassword()
            }
            .buttonStyle(.borderedProminent)

            if let error = vaultStore.authErrorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyView: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "key.fill")
                .font(.system(size: 34))
                .foregroundStyle(theme.mutedText)
            Text(searchText.isEmpty ? "No saved passwords in this tag" : "No matching passwords")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(theme.primaryText.opacity(0.85))
            Button("+ Add Password", action: onAddEntry)
                .buttonStyle(.borderedProminent)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct PasswordCardView: View {
    let entry: PasswordEntry
    let tagItem: TagItem?
    let theme: AppTheme
    let isCompact: Bool
    let onCopyPassword: () -> Void
    let onCopyUsername: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    @State private var isHovering = false
    @State private var showPassword = false

    var body: some View {
        VStack(alignment: .leading, spacing: isCompact ? 6 : 8) {
            HStack(spacing: 8) {
                if !entry.tag.isEmpty {
                    TagLogoView(tag: tagItem, fallbackName: entry.tag, size: 26)
                } else {
                    Image(systemName: "key.fill")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 26, height: 26)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Color.orange.gradient)
                        )
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text(entry.title)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(theme.primaryText)
                        .lineLimit(1)

                    if !entry.username.isEmpty {
                        Text(entry.username)
                            .font(.system(size: 11))
                            .foregroundStyle(theme.secondaryText)
                            .lineLimit(1)
                    }
                }

                Spacer()

                Button {
                    showPassword.toggle()
                } label: {
                    Image(systemName: showPassword ? "eye.slash" : "eye")
                        .font(.system(size: 11.5))
                        .foregroundStyle(theme.secondaryText)
                }
                .buttonStyle(.plain)

                Menu {
                    Button("Copy Password", systemImage: "key", action: onCopyPassword)
                    if !entry.username.isEmpty {
                        Button("Copy Username", systemImage: "person", action: onCopyUsername)
                    }
                    if let url = URL(string: entry.url), !entry.url.isEmpty {
                        Button("Open URL", systemImage: "safari") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    Button("Edit", systemImage: "pencil", action: onEdit)
                    Divider()
                    Button("Delete", systemImage: "trash", role: .destructive, action: onDelete)
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(theme.secondaryText)
                        .frame(width: 22, height: 22)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
            }

            Text(showPassword ? entry.password : "••••••••••••")
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(theme.secondaryText)
                .lineLimit(1)

            Spacer(minLength: 0)

            HStack(spacing: 6) {
                if !entry.tag.isEmpty {
                    Text(entry.tag)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(theme.secondaryText)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(theme.pillBackground))
                }

                Spacer()

                if !entry.username.isEmpty {
                    Button("User") {
                        onCopyUsername()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(theme.secondaryText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(theme.pillBackground))
                }

                Button("Copy Pass") {
                    onCopyPassword()
                }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(theme.activePillForeground)
                .padding(.horizontal, 9)
                .padding(.vertical, 3)
                .background(Capsule().fill(theme.accentColor))
            }
        }
        .padding(isCompact ? 10 : 12)
        .frame(height: isCompact ? 114 : 144)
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
        .onHover { isHovering = $0 }
        .onTapGesture { onCopyPassword() }
    }
}

