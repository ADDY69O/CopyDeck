import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Sheet to create a new tag (with custom logo image or fallback color) or manage existing tags.
struct TagEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let tagStore: TagStore
    @State private var editingTagID: UUID?
    @State private var name = ""
    @State private var selectedColorHex = TagItem.presetColors[0]
    @State private var customColor: Color = Color(hex: TagItem.presetColors[0]) ?? .cyan
    @State private var imageData: Data?

    init(tagStore: TagStore, initialTag: TagItem? = nil) {
        self.tagStore = tagStore
        _editingTagID = State(initialValue: initialTag?.id)
        _name = State(initialValue: initialTag?.name ?? "")
        _selectedColorHex = State(initialValue: initialTag?.colorHex ?? TagItem.presetColors[0])
        _customColor = State(initialValue: initialTag?.color ?? (Color(hex: TagItem.presetColors[0]) ?? .cyan))
        _imageData = State(initialValue: initialTag?.imageData)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(editingTagID == nil ? "Create & Manage Tags" : "Edit Tag")
                    .font(.headline)
                Spacer()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }

            // Editor Form
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    TagLogoView(
                        tag: TagItem(name: name.isEmpty ? "T" : name, colorHex: selectedColorHex, imageData: imageData),
                        fallbackName: name.isEmpty ? "T" : name,
                        size: 42
                    )

                    TextField("Tag name (e.g. GitHub, AWS, Banking)", text: $name)
                        .textFieldStyle(.roundedBorder)
                }

                HStack(spacing: 10) {
                    Button("Choose Logo Image...") { pickImage() }
                    if imageData != nil {
                        Button("Remove Image") { imageData = nil }
                            .foregroundStyle(.red)
                    }
                    Spacer()
                }

                if imageData == nil {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Logo Color (used when no image is set)")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        HStack(spacing: 8) {
                            ForEach(TagItem.presetColors, id: \.self) { hex in
                                Circle()
                                    .fill(Color(hex: hex) ?? .cyan)
                                    .frame(width: 22, height: 22)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color.white, lineWidth: selectedColorHex == hex ? 2.5 : 0)
                                    )
                                    .onTapGesture {
                                        selectedColorHex = hex
                                        customColor = Color(hex: hex) ?? .cyan
                                    }
                            }

                            ColorPicker("", selection: $customColor, supportsOpacity: false)
                                .labelsHidden()
                                .onChange(of: customColor) { _, newColor in
                                    selectedColorHex = newColor.toHex()
                                }
                        }
                    }
                }

                HStack {
                    if editingTagID != nil {
                        Button("Cancel Edit") { resetForm() }
                    }
                    Spacer()
                    Button(editingTagID == nil ? "Add Tag" : "Save Tag") {
                        tagStore.upsert(
                            id: editingTagID,
                            name: name,
                            colorHex: selectedColorHex,
                            imageData: imageData
                        )
                        resetForm()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
            )

            // Existing Tags List
            if !tagStore.tags.isEmpty {
                Text("Existing Tags")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                List {
                    ForEach(tagStore.tags) { tag in
                        HStack(spacing: 10) {
                            TagLogoView(tag: tag, fallbackName: tag.name, size: 22)
                            Text(tag.name)
                                .font(.system(size: 13, weight: .medium))
                            Spacer()
                            Button("Edit") {
                                editingTagID = tag.id
                                name = tag.name
                                selectedColorHex = tag.colorHex
                                customColor = tag.color
                                imageData = tag.imageData
                            }
                            .buttonStyle(.borderless)

                            Button(role: .destructive) {
                                tagStore.delete(id: tag.id)
                                if editingTagID == tag.id { resetForm() }
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                }
                .listStyle(.inset)
                .frame(height: 170)
            }
        }
        .padding(20)
        .frame(width: 460)
    }

    private func pickImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .icns, .tiff, .gif]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        if let thumb = TagItem.makeThumbnailData(from: url) {
            imageData = thumb
        }
    }

    private func resetForm() {
        editingTagID = nil
        name = ""
        selectedColorHex = TagItem.presetColors[tagStore.tags.count % TagItem.presetColors.count]
        customColor = Color(hex: selectedColorHex) ?? .cyan
        imageData = nil
    }
}

