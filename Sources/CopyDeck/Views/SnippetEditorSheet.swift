import SwiftUI

/// Modal sheet for creating or editing a snippet with tag dropdown (with logos) and dynamic placeholders.
struct SnippetEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let existingSnippet: Snippet?
    let tagStore: TagStore
    let onSave: (String, String, SnippetKind, String, Bool) -> Void

    @State private var title: String
    @State private var content: String
    @State private var kind: SnippetKind
    @State private var tag: String
    @State private var isPinned: Bool
    @State private var showingTagEditor = false

    init(
        existingSnippet: Snippet?,
        tagStore: TagStore,
        onSave: @escaping (String, String, SnippetKind, String, Bool) -> Void
    ) {
        self.existingSnippet = existingSnippet
        self.tagStore = tagStore
        self.onSave = onSave
        _title = State(initialValue: existingSnippet?.title ?? "")
        _content = State(initialValue: existingSnippet?.content ?? "")
        _kind = State(initialValue: existingSnippet?.kind ?? .text)
        _tag = State(initialValue: existingSnippet?.tag ?? "")
        _isPinned = State(initialValue: existingSnippet?.isPinned ?? false)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(existingSnippet == nil ? "New Snippet" : "Edit Snippet")
                    .font(.headline)
                Spacer()
                Toggle("Pin", isOn: $isPinned)
                    .toggleStyle(.switch)
                    .controlSize(.small)
            }

            HStack(spacing: 10) {
                TextField("Title (e.g. Docker PS, Git Rebase)", text: $title)
                    .textFieldStyle(.roundedBorder)

                Menu {
                    Button("No Tag") { tag = "" }
                    if !tagStore.tags.isEmpty {
                        Divider()
                        ForEach(tagStore.tags) { item in
                            Button {
                                tag = item.name
                            } label: {
                                HStack {
                                    Image(nsImage: TagLogoView.menuIcon(for: item))
                                    Text(item.name)
                                }
                            }
                        }
                    }
                    Divider()
                    Button("New Tag...", systemImage: "plus.circle") {
                        showingTagEditor = true
                    }
                } label: {
                    HStack(spacing: 6) {
                        if !tag.isEmpty {
                            TagLogoView(tag: tagStore.tag(named: tag), fallbackName: tag, size: 15)
                            Text(tag)
                        } else {
                            Image(systemName: "tag")
                            Text("Select Tag")
                        }
                    }
                    .frame(minWidth: 120)
                }
            }

            Picker("Type", selection: $kind) {
                ForEach(SnippetKind.allCases) { item in
                    Label(item.displayName, systemImage: item.systemImage)
                        .tag(item)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Snippet Content")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("Placeholders: {{date}}, {{time}}, {{uuid}}, {{clipboard}}")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                TextEditor(text: $content)
                    .font(.system(size: 12.5, design: .monospaced))
                    .frame(minHeight: 140)
                    .padding(6)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color(nsColor: .textBackgroundColor))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Color.secondary.opacity(0.25), lineWidth: 1)
                    )
            }

            HStack {
                Spacer()
                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button(existingSnippet == nil ? "Add Snippet" : "Save Changes") {
                    if !tag.isEmpty {
                        tagStore.ensureTagExists(named: tag)
                    }
                    onSave(title, content, kind, tag, isPinned)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
                .disabled(content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(20)
        .frame(width: 470)
        .sheet(isPresented: $showingTagEditor) {
            TagEditorSheet(tagStore: tagStore)
        }
    }
}
