import AppKit
import SwiftUI

/// Compact Menu Bar popover for 1-click copying and clipboard capture from anywhere.
struct MenuBarView: View {
    let store: SnippetStore
    let onOpenMainWindow: () -> Void

    @AppStorage("secretClearSeconds") private var secretClearSeconds = 30
    @State private var copiedID: UUID?
    @State private var capturedFeedback = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("CopyDeck")
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
                Button(capturedFeedback ? "Saved!" : "Save Clipboard") {
                    if store.addFromClipboard(ClipboardService.currentString()) {
                        capturedFeedback = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                            capturedFeedback = false
                        }
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)

                Button("Open") {
                    onOpenMainWindow()
                }
                .buttonStyle(.link)
                .font(.system(size: 12))
            }
            .padding(.horizontal, 10)
            .padding(.top, 8)

            Divider()

            let topSnippets = Array(store.filteredSnippets(filter: .recents, query: "").prefix(8))
            if topSnippets.isEmpty {
                Text("No snippets yet")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(12)
            } else {
                ForEach(topSnippets) { snippet in
                    Button {
                        let expanded = PlaceholderExpander.expand(
                            snippet.content,
                            clipboardProvider: { ClipboardService.currentString() }
                        )
                        let clearTimeout: TimeInterval? = (snippet.kind == .secret && secretClearSeconds > 0)
                            ? TimeInterval(secretClearSeconds)
                            : nil
                        ClipboardService.copy(expanded, clearAfter: clearTimeout)
                        store.markCopied(id: snippet.id)
                        copiedID = snippet.id
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                            if copiedID == snippet.id { copiedID = nil }
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: copiedID == snippet.id ? "checkmark.circle.fill" : snippet.kind.systemImage)
                                .foregroundStyle(copiedID == snippet.id ? .green : snippet.kind.badgeColor)
                                .frame(width: 16)

                            VStack(alignment: .leading, spacing: 1) {
                                Text(snippet.title)
                                    .font(.system(size: 12.5, weight: .medium))
                                    .lineLimit(1)
                                Text(snippet.kind == .secret ? "••••••••••••" : snippet.content)
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }

            Divider()

            HStack {
                Spacer()
                Button("Quit CopyDeck") {
                    NSApp.terminate(nil)
                }
                .buttonStyle(.plain)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 10)
                .padding(.bottom, 8)
            }
        }
        .frame(width: 300)
    }
}
