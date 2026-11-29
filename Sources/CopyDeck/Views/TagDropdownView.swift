import SwiftUI

/// Dropdown selector for tags showing each tag's logo/color plus quick tag creation & management.
struct TagDropdownView: View {
    let theme: AppTheme
    let tagStore: TagStore
    @Binding var selectedTag: String?
    let onAddTag: () -> Void
    let onManageTags: () -> Void

    private var activeTagItem: TagItem? {
        guard let selectedTag else { return nil }
        return tagStore.tag(named: selectedTag)
    }

    var body: some View {
        Menu {
            Button {
                selectedTag = nil
            } label: {
                Label("All Tags", systemImage: selectedTag == nil ? "checkmark" : "tag")
            }

            if !tagStore.tags.isEmpty {
                Divider()
                ForEach(tagStore.tags) { tag in
                    Button {
                        selectedTag = tag.name
                    } label: {
                        HStack {
                            Image(nsImage: TagLogoView.menuIcon(for: tag))
                            Text(tag.name)
                        }
                    }
                }
            }

            Divider()

            Button("New Tag...", systemImage: "plus.circle", action: onAddTag)
            Button("Manage Tags...", systemImage: "slider.horizontal.3", action: onManageTags)
        } label: {
            HStack(spacing: 6) {
                if let selectedTag {
                    TagLogoView(tag: activeTagItem, fallbackName: selectedTag, size: 15)
                    Text(selectedTag)
                        .font(.system(size: 12, weight: .medium))
                } else {
                    Image(systemName: "tag.fill")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(theme.accentColor)
                    Text("All Tags")
                        .font(.system(size: 12, weight: .medium))
                }

                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .semibold))
                    .opacity(0.7)
            }
            .foregroundStyle(theme.primaryText.opacity(0.92))
            .padding(.horizontal, 11)
            .padding(.vertical, 5.5)
            .background(Capsule(style: .continuous).fill(theme.pillBackground))
            .overlay(Capsule(style: .continuous).strokeBorder(theme.pillBorder, lineWidth: 1))
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .help("Filter by Tag or Add More Tags")
    }
}

