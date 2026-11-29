import AppKit
import SwiftUI

enum WorkspaceMode: String, CaseIterable, Identifiable {
    case snippets = "Snippets"
    case passwords = "Passwords"
    case history = "History"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .snippets: return "doc.on.clipboard"
        case .passwords: return "key.fill"
        case .history: return "clock.arrow.circlepath"
        }
    }
}

/// Main 3-column snippet, password, and clipboard history board with theming and 1-click copy.
struct MainWindowView: View {
    let store: SnippetStore
    let tagStore: TagStore
    let vaultStore: VaultStore
    let historyStore: ClipboardHistoryStore
    let onToggleWindowFromHotKey: () -> Void

    @AppStorage("selectedTheme") private var selectedThemeRaw = AppTheme.oceanTeal.rawValue
    @AppStorage("autoPasteEnabled") private var autoPasteEnabled = false
    @AppStorage("hideAfterCopy") private var hideAfterCopy = false
    @AppStorage("showAutoPasteTip") private var showAutoPasteTip = true
    @AppStorage("isAlwaysOnTop") private var isAlwaysOnTop = false
    @AppStorage("isCompactMode") private var isCompactMode = false
    @AppStorage("maskSecrets") private var maskSecrets = true
    @AppStorage("secretClearSeconds") private var secretClearSeconds = 30
    @AppStorage("requireVaultAuth") private var requireVaultAuth = true
    @AppStorage("hotKeyPreset") private var hotKeyPresetRaw = HotKeyPreset.optionSpace.rawValue

    @State private var workspaceMode: WorkspaceMode = .snippets
    @State private var selectedFilter: SnippetFilter = .recents
    @State private var selectedTag: String?
    @State private var searchText = ""
    @State private var isSearchExpanded = false
    @FocusState private var isSearchFocused: Bool

    @State private var selectedIndex: Int?
    @State private var copiedSnippetID: UUID?
    @State private var copiedHistoryID: UUID?
    @State private var editingSnippet: Snippet?
    @State private var showingAddSnippetSheet = false
    @State private var editingPasswordEntry: PasswordEntry?
    @State private var showingAddPasswordSheet = false
    @State private var showingTagEditor = false
    @State private var showingSettings = false
    @State private var toastMessage: String?

    private var theme: AppTheme {
        AppTheme(rawValue: selectedThemeRaw) ?? .oceanTeal
    }

    private let columns = [
        GridItem(.adaptive(minimum: 225, maximum: 320), spacing: 14)
    ]

    var body: some View {
        let visibleSnippets = store.filteredSnippets(filter: selectedFilter, tag: selectedTag, query: searchText)

        ZStack {
            backdropGradient

            VStack(spacing: 8) {
                HeaderBarView(
                    theme: theme,
                    selectedThemeRaw: $selectedThemeRaw,
                    selectedFilter: $selectedFilter,
                    searchText: $searchText,
                    autoPasteEnabled: $autoPasteEnabled,
                    isAlwaysOnTop: $isAlwaysOnTop,
                    isCompactMode: $isCompactMode,
                    isSearchExpanded: $isSearchExpanded,
                    isSearchFocused: $isSearchFocused,
                    onOpenSettings: { showingSettings = true },
                    onResetFilters: {
                        selectedFilter = .recents
                        selectedTag = nil
                        searchText = ""
                        isSearchExpanded = false
                        selectedIndex = nil
                    },
                    onSaveClipboard: { saveFromClipboard() },
                    onAddSnippet: {
                        if workspaceMode == .snippets {
                            showingAddSnippetSheet = true
                        } else {
                            showingAddPasswordSheet = true
                        }
                    }
                )

                subToolbarBar

                if workspaceMode == .snippets && showAutoPasteTip && !autoPasteEnabled {
                    tipBanner
                }

                if workspaceMode == .snippets {
                    snippetsContent(visibleSnippets: visibleSnippets)
                } else if workspaceMode == .passwords {
                    PasswordVaultView(
                        theme: theme,
                        vaultStore: vaultStore,
                        tagStore: tagStore,
                        selectedTag: selectedTag,
                        searchText: searchText,
                        isCompact: isCompactMode,
                        secretClearSeconds: secretClearSeconds,
                        requireAuth: requireVaultAuth,
                        onAddEntry: { showingAddPasswordSheet = true },
                        onEditEntry: { editingPasswordEntry = $0 },
                        onCopiedFeedback: { showToast($0) }
                    )
                } else {
                    ClipboardHistoryView(
                        theme: theme,
                        historyStore: historyStore,
                        searchText: searchText,
                        isCompact: isCompactMode,
                        copiedID: copiedHistoryID,
                        onCopyEntry: { copyHistoryEntry($0) },
                        onSaveAsSnippet: { entry in
                            if store.addFromClipboard(entry.content) {
                                showToast("Saved to Snippets")
                            }
                        }
                    )
                }

                footerBar(
                    count: workspaceMode == .snippets
                        ? visibleSnippets.count
                        : (workspaceMode == .passwords
                            ? vaultStore.filteredEntries(tag: selectedTag, query: searchText).count
                            : historyStore.filteredItems(query: searchText).count)
                )
            }

            if let toastMessage {
                VStack {
                    Spacer()
                    Text(toastMessage)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(Color.black.opacity(0.75)))
                        .padding(.bottom, 34)
                }
                .transition(.opacity)
            }

            keyboardShortcutsOverlay(for: visibleSnippets)
        }
        .preferredColorScheme(theme.colorScheme)
        .frame(minWidth: 740, minHeight: 500)
        .onAppear {
            SystemIntegrationService.setMainWindowFloating(isAlwaysOnTop)
            let preset = HotKeyPreset(rawValue: hotKeyPresetRaw) ?? .optionSpace
            HotKeyService.shared.register(preset: preset, onTrigger: onToggleWindowFromHotKey)
        }
        .onChange(of: isAlwaysOnTop) { _, floating in
            SystemIntegrationService.setMainWindowFloating(floating)
        }
        .onKeyPress(.rightArrow) {
            moveSelection(delta: 1, count: visibleSnippets.count)
        }
        .onKeyPress(.leftArrow) {
            moveSelection(delta: -1, count: visibleSnippets.count)
        }
        .onKeyPress(.downArrow) {
            moveSelection(delta: 3, count: visibleSnippets.count)
        }
        .onKeyPress(.upArrow) {
            moveSelection(delta: -3, count: visibleSnippets.count)
        }
        .onKeyPress(.return) {
            guard workspaceMode == .snippets,
                  !isSearchFocused,
                  let index = selectedIndex,
                  visibleSnippets.indices.contains(index) else {
                return .ignored
            }
            copySnippet(visibleSnippets[index])
            return .handled
        }
        .onKeyPress(.escape) {
            if isSearchExpanded || !searchText.isEmpty {
                searchText = ""
                isSearchExpanded = false
                isSearchFocused = false
                return .handled
            }
            if selectedIndex != nil {
                selectedIndex = nil
                return .handled
            }
            return .ignored
        }
        .sheet(isPresented: $showingAddSnippetSheet) {
            SnippetEditorSheet(existingSnippet: nil, tagStore: tagStore) { title, content, kind, tag, isPinned in
                store.add(title: title, content: content, kind: kind, tag: tag, isPinned: isPinned)
            }
        }
        .sheet(item: $editingSnippet) { snippet in
            SnippetEditorSheet(existingSnippet: snippet, tagStore: tagStore) { title, content, kind, tag, isPinned in
                var updated = snippet
                updated.title = title
                updated.content = content
                updated.kind = kind
                updated.tag = tag
                updated.isPinned = isPinned
                store.update(updated)
            }
        }
        .sheet(isPresented: $showingAddPasswordSheet) {
            PasswordEditorSheet(existingEntry: nil, tagStore: tagStore) { title, username, password, url, tag, notes in
                vaultStore.add(title: title, username: username, password: password, url: url, tag: tag, notes: notes)
            }
        }
        .sheet(item: $editingPasswordEntry) { entry in
            PasswordEditorSheet(existingEntry: entry, tagStore: tagStore) { title, username, password, url, tag, notes in
                var updated = entry
                updated.title = title
                updated.username = username
                updated.password = password
                updated.url = url
                updated.tag = tag
                updated.notes = notes
                vaultStore.update(updated)
            }
        }
        .sheet(isPresented: $showingTagEditor) {
            TagEditorSheet(tagStore: tagStore)
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(
                store: store,
                tagStore: tagStore,
                vaultStore: vaultStore,
                selectedThemeRaw: $selectedThemeRaw,
                autoPasteEnabled: $autoPasteEnabled,
                hideAfterCopy: $hideAfterCopy,
                maskSecrets: $maskSecrets,
                secretClearSeconds: $secretClearSeconds,
                requireVaultAuth: $requireVaultAuth,
                hotKeyPresetRaw: $hotKeyPresetRaw
            ) { newPreset in
                HotKeyService.shared.register(preset: newPreset, onTrigger: onToggleWindowFromHotKey)
            }
        }
    }

    private var backdropGradient: some View {
        LinearGradient(
            colors: theme.backdropColors,
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }

    private var subToolbarBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 4) {
                ForEach(WorkspaceMode.allCases) { mode in
                    Button {
                        withAnimation(.easeOut(duration: 0.15)) {
                            workspaceMode = mode
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: mode.systemImage)
                                .font(.system(size: 11, weight: .semibold))
                            Text(mode.rawValue)
                                .font(.system(size: 12, weight: .medium))
                        }
                        .foregroundStyle(workspaceMode == mode ? theme.activePillForeground : theme.secondaryText)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(workspaceMode == mode ? theme.accentColor : Color.clear)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(Capsule(style: .continuous).fill(theme.pillBackground))
            .overlay(Capsule(style: .continuous).strokeBorder(theme.pillBorder, lineWidth: 1))

            if workspaceMode != .history {
                TagDropdownView(
                    theme: theme,
                    tagStore: tagStore,
                    selectedTag: $selectedTag,
                    onAddTag: { showingTagEditor = true },
                    onManageTags: { showingTagEditor = true }
                )
            }

            Spacer()

            if workspaceMode == .history && !historyStore.items.isEmpty {
                Button {
                    historyStore.clearAll()
                    showToast("Cleared clipboard history")
                } label: {
                    Label("Clear History", systemImage: "trash")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(theme.secondaryText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule(style: .continuous).fill(theme.pillBackground))
                        .overlay(Capsule(style: .continuous).strokeBorder(theme.pillBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)
            } else if workspaceMode == .passwords && requireVaultAuth && vaultStore.isUnlocked {
                Button {
                    vaultStore.lock()
                } label: {
                    Label("Lock Vault", systemImage: "lock.fill")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(theme.secondaryText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule(style: .continuous).fill(theme.pillBackground))
                        .overlay(Capsule(style: .continuous).strokeBorder(theme.pillBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
    }

    @ViewBuilder
    private func snippetsContent(visibleSnippets: [Snippet]) -> some View {
        if visibleSnippets.isEmpty {
            emptyStateView
        } else {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(Array(visibleSnippets.enumerated()), id: \.element.id) { index, snippet in
                        SnippetCardView(
                            snippet: snippet,
                            tagItem: tagStore.tag(named: snippet.tag),
                            theme: theme,
                            shortcutNumber: index < 9 ? index + 1 : nil,
                            isCopied: copiedSnippetID == snippet.id,
                            isSelected: selectedIndex == index,
                            isCompact: isCompactMode,
                            maskSecrets: maskSecrets,
                            onCopy: {
                                selectedIndex = index
                                copySnippet(snippet)
                            },
                            onEdit: { editingSnippet = snippet },
                            onTogglePin: { store.togglePin(id: snippet.id) },
                            onDuplicate: { store.duplicate(id: snippet.id) },
                            onDelete: { store.delete(id: snippet.id) }
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 12)
            }
        }
    }

    private var tipBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "sparkles")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(theme.accentColor)

            Text("Turn on Paste mode and clicking a card types it straight into whatever you're writing.")
                .font(.system(size: 12))
                .foregroundStyle(theme.primaryText.opacity(0.85))
                .lineLimit(1)

            Spacer(minLength: 8)

            Button("Enable") {
                autoPasteEnabled = true
                _ = ClipboardService.hasAccessibilityPermission(prompt: true)
            }
            .buttonStyle(.plain)
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundStyle(theme.accentColor)

            Button {
                withAnimation(.easeOut(duration: 0.15)) {
                    showAutoPasteTip = false
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(theme.mutedText)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(Capsule(style: .continuous).fill(theme.pillBackground))
        .overlay(Capsule(style: .continuous).strokeBorder(theme.pillBorder, lineWidth: 1))
        .padding(.horizontal, 24)
    }

    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 36))
                .foregroundStyle(theme.mutedText)
            Text(searchText.isEmpty ? "No snippets in this view" : "No matching snippets")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(theme.primaryText.opacity(0.85))
            Text(searchText.isEmpty ? "Click + Add, press ⌘N, or press ⌘⇧V to save your clipboard." : "Try a different search term or reset filters.")
                .font(.system(size: 12.5))
                .foregroundStyle(theme.secondaryText)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func footerBar(count: Int) -> some View {
        let label: String
        switch workspaceMode {
        case .snippets: label = "snippet"
        case .passwords: label = "password"
        case .history: label = "history item"
        }
        return HStack {
            Text("\(count) \(label)\(count == 1 ? "" : "s") • \(theme.displayName)")
                .font(.system(size: 10.5))
                .foregroundStyle(theme.mutedText)

            Spacer()

            Text("Developed by Aditya")
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(theme.mutedText)
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 8)
        .padding(.top, 2)
    }

    @ViewBuilder
    private func keyboardShortcutsOverlay(for visibleSnippets: [Snippet]) -> some View {
        Group {
            Button("") {
                if workspaceMode == .snippets {
                    showingAddSnippetSheet = true
                } else {
                    showingAddPasswordSheet = true
                }
            }
            .keyboardShortcut("n", modifiers: .command)

            Button("") { saveFromClipboard() }
                .keyboardShortcut("v", modifiers: [.command, .shift])

            Button("") {
                isSearchExpanded = true
                isSearchFocused = true
            }
            .keyboardShortcut("f", modifiers: .command)

            ForEach(0..<9, id: \.self) { index in
                let key = KeyEquivalent(Character("\(index + 1)"))
                Button("") {
                    if workspaceMode == .snippets, visibleSnippets.indices.contains(index) {
                        copySnippet(visibleSnippets[index])
                    } else if workspaceMode == .history {
                        let items = historyStore.filteredItems(query: searchText)
                        if items.indices.contains(index) {
                            copyHistoryEntry(items[index])
                        }
                    }
                }
                .keyboardShortcut(key, modifiers: .command)
            }
        }
        .frame(width: 0, height: 0)
        .opacity(0.001)
        .accessibilityHidden(true)
    }

    private func moveSelection(delta: Int, count: Int) -> KeyPress.Result {
        guard workspaceMode == .snippets, !isSearchFocused, count > 0 else { return .ignored }
        let current = selectedIndex ?? -1
        let next = max(0, min(count - 1, current + delta))
        selectedIndex = next
        return .handled
    }

    private func saveFromClipboard() {
        if store.addFromClipboard(ClipboardService.currentString()) {
            showToast("Saved clipboard as snippet")
        } else {
            showToast("Clipboard is empty")
        }
    }

    private func showToast(_ message: String) {
        withAnimation(.easeOut(duration: 0.15)) {
            toastMessage = message
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            if toastMessage == message {
                withAnimation(.easeOut(duration: 0.2)) {
                    toastMessage = nil
                }
            }
        }
    }

    private func copySnippet(_ snippet: Snippet) {
        let expanded = PlaceholderExpander.expand(
            snippet.content,
            clipboardProvider: { ClipboardService.currentString() }
        )
        let clearTimeout: TimeInterval? = (snippet.kind == .secret && secretClearSeconds > 0)
            ? TimeInterval(secretClearSeconds)
            : nil

        ClipboardService.copy(expanded, clearAfter: clearTimeout)
        if snippet.kind != .secret {
            historyStore.record(expanded)
        }
        store.markCopied(id: snippet.id)
        copiedSnippetID = snippet.id

        if autoPasteEnabled {
            ClipboardService.pasteIntoPreviousApp()
        } else if hideAfterCopy {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                NSApp.hide(nil)
            }
        }

        let targetID = snippet.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) {
            if copiedSnippetID == targetID {
                copiedSnippetID = nil
            }
        }
    }

    private func copyHistoryEntry(_ entry: ClipboardHistoryEntry) {
        ClipboardService.copy(entry.content)
        historyStore.record(entry.content)
        copiedHistoryID = entry.id

        if autoPasteEnabled {
            ClipboardService.pasteIntoPreviousApp()
        } else if hideAfterCopy {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                NSApp.hide(nil)
            }
        }

        let targetID = entry.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) {
            if copiedHistoryID == targetID {
                copiedHistoryID = nil
            }
        }
    }
}
