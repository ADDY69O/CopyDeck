import SwiftUI

/// Top toolbar with settings, theme switcher, filter dropdown, quick clipboard capture, and search.
struct HeaderBarView: View {
    let theme: AppTheme
    @Binding var selectedThemeRaw: String
    @Binding var selectedFilter: SnippetFilter
    @Binding var searchText: String
    @Binding var autoPasteEnabled: Bool
    @Binding var isAlwaysOnTop: Bool
    @Binding var isCompactMode: Bool
    @Binding var isSearchExpanded: Bool
    @FocusState.Binding var isSearchFocused: Bool

    let onOpenSettings: () -> Void
    let onResetFilters: () -> Void
    let onSaveClipboard: () -> Void
    let onAddSnippet: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 7) {
                circleButton(systemImage: "gearshape", help: "Settings", action: onOpenSettings)
                circleButton(systemImage: "arrow.clockwise", help: "Reset Filter & Search", action: onResetFilters)
                circleToggle(
                    systemImage: isAlwaysOnTop ? "macwindow.on.rectangle" : "macwindow",
                    isActive: isAlwaysOnTop,
                    help: "Keep Window Always on Top"
                ) {
                    isAlwaysOnTop.toggle()
                }
                circleToggle(
                    systemImage: isCompactMode ? "rectangle.compress.vertical" : "square.grid.3x2",
                    isActive: isCompactMode,
                    help: "Toggle Compact Card Mode"
                ) {
                    isCompactMode.toggle()
                }

                Menu {
                    ForEach(AppTheme.allCases) { item in
                        Button {
                            selectedThemeRaw = item.rawValue
                        } label: {
                            if item.rawValue == selectedThemeRaw {
                                Label(item.displayName, systemImage: "checkmark")
                            } else {
                                Text(item.displayName)
                            }
                        }
                    }
                } label: {
                    Image(systemName: "paintpalette")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(theme.primaryText.opacity(0.88))
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(theme.pillBackground))
                        .overlay(Circle().strokeBorder(theme.pillBorder, lineWidth: 1))
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .help("Switch Theme")
            }

            Spacer(minLength: 6)

            Menu {
                ForEach(SnippetFilter.allCases) { filter in
                    Button {
                        selectedFilter = filter
                    } label: {
                        Label(filter.displayName, systemImage: filter.systemImage)
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: selectedFilter.systemImage)
                        .font(.system(size: 12, weight: .medium))
                    Text(selectedFilter.displayName)
                        .font(.system(size: 12.5, weight: .medium))
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9.5, weight: .semibold))
                        .opacity(0.7)
                }
                .foregroundStyle(theme.primaryText.opacity(0.92))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule(style: .continuous).fill(theme.pillBackground))
                .overlay(Capsule(style: .continuous).strokeBorder(theme.pillBorder, lineWidth: 1))
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()

            Spacer(minLength: 6)

            HStack(spacing: 7) {
                Button {
                    autoPasteEnabled.toggle()
                    if autoPasteEnabled {
                        _ = ClipboardService.hasAccessibilityPermission(prompt: true)
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: autoPasteEnabled ? "doc.on.clipboard.fill" : "doc.on.clipboard")
                            .font(.system(size: 12, weight: .medium))
                        Text("Paste")
                            .font(.system(size: 12.5, weight: .medium))
                    }
                    .foregroundStyle(autoPasteEnabled ? theme.activePillForeground : theme.primaryText.opacity(0.9))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(
                        Capsule(style: .continuous)
                            .fill(autoPasteEnabled ? theme.accentColor : theme.pillBackground)
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(autoPasteEnabled ? Color.clear : theme.pillBorder, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .help("Auto-Paste copies and pastes into the previous app (requires Accessibility)")

                circleButton(
                    systemImage: "arrow.down.doc",
                    help: "Save Current Clipboard as Snippet (⌘⇧V)",
                    action: onSaveClipboard
                )

                Button(action: onAddSnippet) {
                    HStack(spacing: 5) {
                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .semibold))
                        Text("Add")
                            .font(.system(size: 12.5, weight: .medium))
                    }
                    .foregroundStyle(theme.primaryText.opacity(0.95))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(Capsule(style: .continuous).fill(theme.pillBackground))
                    .overlay(Capsule(style: .continuous).strokeBorder(theme.pillBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .help("Add Snippet (⌘N)")

                searchControl
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 4)
    }

    @ViewBuilder
    private var searchControl: some View {
        if isSearchExpanded || !searchText.isEmpty {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(theme.secondaryText)

                TextField("Search...", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12.5))
                    .foregroundStyle(theme.primaryText)
                    .focused($isSearchFocused)
                    .frame(width: 130)

                Button {
                    searchText = ""
                    isSearchExpanded = false
                    isSearchFocused = false
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(theme.mutedText)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5.5)
            .background(Capsule(style: .continuous).fill(theme.pillBackground))
            .overlay(Capsule(style: .continuous).strokeBorder(theme.accentColor.opacity(0.6), lineWidth: 1))
        } else {
            circleButton(systemImage: "magnifyingglass", help: "Search (⌘F)") {
                withAnimation(.easeOut(duration: 0.18)) {
                    isSearchExpanded = true
                }
                isSearchFocused = true
            }
        }
    }

    private func circleButton(systemImage: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(theme.primaryText.opacity(0.88))
                .frame(width: 28, height: 28)
                .background(Circle().fill(theme.pillBackground))
                .overlay(Circle().strokeBorder(theme.pillBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .help(help)
    }

    private func circleToggle(systemImage: String, isActive: Bool, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(isActive ? theme.activePillForeground : theme.primaryText.opacity(0.88))
                .frame(width: 28, height: 28)
                .background(Circle().fill(isActive ? theme.accentColor : theme.pillBackground))
                .overlay(Circle().strokeBorder(isActive ? Color.clear : theme.pillBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .help(help)
    }
}
