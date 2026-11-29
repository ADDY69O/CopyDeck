import SwiftUI

/// Modal sheet for creating or editing a saved password entry, assigned to a tag.
struct PasswordEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let existingEntry: PasswordEntry?
    let tagStore: TagStore
    let onSave: (String, String, String, String, String, String) -> Void

    @State private var title: String
    @State private var username: String
    @State private var password: String
    @State private var url: String
    @State private var tag: String
    @State private var notes: String
    @State private var showPassword = false
    @State private var showingTagEditor = false

    init(
        existingEntry: PasswordEntry?,
        tagStore: TagStore,
        onSave: @escaping (String, String, String, String, String, String) -> Void
    ) {
        self.existingEntry = existingEntry
        self.tagStore = tagStore
        self.onSave = onSave
        _title = State(initialValue: existingEntry?.title ?? "")
        _username = State(initialValue: existingEntry?.username ?? "")
        _password = State(initialValue: existingEntry?.password ?? "")
        _url = State(initialValue: existingEntry?.url ?? "")
        _tag = State(initialValue: existingEntry?.tag ?? "")
        _notes = State(initialValue: existingEntry?.notes ?? "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(existingEntry == nil ? "New Password Entry" : "Edit Password Entry")
                .font(.headline)

            TextField("Title (e.g. GitHub Personal, AWS Console)", text: $title)
                .textFieldStyle(.roundedBorder)

            TextField("Username or Email", text: $username)
                .textFieldStyle(.roundedBorder)

            HStack(spacing: 8) {
                Group {
                    if showPassword {
                        TextField("Password", text: $password)
                    } else {
                        SecureField("Password", text: $password)
                    }
                }
                .textFieldStyle(.roundedBorder)

                Button {
                    showPassword.toggle()
                } label: {
                    Image(systemName: showPassword ? "eye.slash" : "eye")
                }
                .help("Show/Hide Password")

                Button("Generate") {
                    password = PasswordEntry.generateStrongPassword()
                    showPassword = true
                }
                .buttonStyle(.bordered)
            }

            HStack(spacing: 10) {
                TextField("URL (optional)", text: $url)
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

            VStack(alignment: .leading, spacing: 4) {
                Text("Notes (optional)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextEditor(text: $notes)
                    .font(.system(size: 12))
                    .frame(height: 70)
                    .padding(4)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color(nsColor: .textBackgroundColor))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(Color.secondary.opacity(0.25), lineWidth: 1)
                    )
            }

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)

                Button(existingEntry == nil ? "Save Password" : "Save Changes") {
                    if !tag.isEmpty {
                        tagStore.ensureTagExists(named: tag)
                    }
                    onSave(title, username, password, url, tag, notes)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
                .disabled(password.isEmpty)
            }
        }
        .padding(20)
        .frame(width: 460)
        .sheet(isPresented: $showingTagEditor) {
            TagEditorSheet(tagStore: tagStore)
        }
    }
}

