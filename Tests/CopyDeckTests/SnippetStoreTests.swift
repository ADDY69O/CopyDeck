import Foundation
import Testing
@testable import CopyDeck

@MainActor
struct SnippetStoreTests {
    private func makeTempStoreURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("CopyInfoTests-\(UUID().uuidString)", isDirectory: true)
            .appendingPathComponent("snippets.json")
    }

    @Test func addUpdateDeleteAndPersist() throws {
        let url = makeTempStoreURL()
        let store = SnippetStore(storageURL: url, seedDefaultsIfEmpty: false)

        #expect(store.snippets.isEmpty)

        store.add(title: "Docker PS", content: "docker ps", kind: .command, tag: "Docker", isPinned: true)
        #expect(store.snippets.count == 1)

        var item = try #require(store.snippets.first)
        #expect(item.title == "Docker PS")
        #expect(item.tag == "Docker")
        #expect(item.isPinned == true)

        item.title = "Docker Containers"
        store.update(item)
        #expect(store.snippets.first?.title == "Docker Containers")

        // Reload from disk to verify atomic persistence
        let reloaded = SnippetStore(storageURL: url, seedDefaultsIfEmpty: false)
        #expect(reloaded.snippets.count == 1)
        #expect(reloaded.snippets.first?.title == "Docker Containers")
        #expect(reloaded.snippets.first?.tag == "Docker")

        reloaded.delete(id: item.id)
        #expect(reloaded.snippets.isEmpty)
    }

    @Test func filteringTagsAndRecentsOrdering() {
        let url = makeTempStoreURL()
        let store = SnippetStore(storageURL: url, seedDefaultsIfEmpty: false)

        store.add(title: "API URL", content: "https://api.example.com", kind: .link, tag: "Backend")
        store.add(title: "Git Rebase", content: "git config --local pull.rebase false", kind: .command, tag: "Git")

        #expect(store.allTags == ["Backend", "Git"])

        let links = store.filteredSnippets(filter: .kind(.link), query: "")
        #expect(links.count == 1)
        #expect(links.first?.title == "API URL")

        let tagFiltered = store.filteredSnippets(filter: .all, tag: "Git", query: "")
        #expect(tagFiltered.count == 1)
        #expect(tagFiltered.first?.title == "Git Rebase")

        let searchResults = store.filteredSnippets(filter: .all, query: "rebase")
        #expect(searchResults.count == 1)
        #expect(searchResults.first?.title == "Git Rebase")

        if let apiSnippet = links.first {
            store.markCopied(id: apiSnippet.id)
            let recents = store.filteredSnippets(filter: .recents, query: "")
            #expect(recents.first?.id == apiSnippet.id)
        }
    }

    @Test func addFromClipboardInfersKind() {
        let url = makeTempStoreURL()
        let store = SnippetStore(storageURL: url, seedDefaultsIfEmpty: false)

        let added = store.addFromClipboard("https://github.com/example/repo")
        #expect(added == true)
        #expect(store.snippets.first?.kind == .link)

        let emptyAdded = store.addFromClipboard("   \n  ")
        #expect(emptyAdded == false)
    }

    @Test func placeholderExpansion() {
        let fixedDate = Date(timeIntervalSince1970: 1_700_000_000)
        let expanded = PlaceholderExpander.expand(
            "Date={{date}} Clip={{clipboard}} ID={{uuid}}",
            clipboardProvider: { "hello" },
            now: fixedDate
        )
        #expect(expanded.contains("Clip=hello"))
        #expect(!expanded.contains("{{date}}"))
        #expect(!expanded.contains("{{uuid}}"))
    }

    @Test func exportAndImportJSON() throws {
        let url = makeTempStoreURL()
        let store = SnippetStore(storageURL: url, seedDefaultsIfEmpty: false)
        store.add(title: "VPN", content: "201301", kind: .secret, tag: "Work")

        let data = try store.exportJSON()

        let otherStore = SnippetStore(storageURL: makeTempStoreURL(), seedDefaultsIfEmpty: false)
        let importedCount = try otherStore.importJSON(data, merge: true)
        #expect(importedCount == 1)
        #expect(otherStore.snippets.first?.title == "VPN")
        #expect(otherStore.snippets.first?.tag == "Work")
    }

    @Test func tagStoreWithColorAndImagePersistence() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("CopyInfoTagTests-\(UUID().uuidString)", isDirectory: true)
        let url = dir.appendingPathComponent("tags.json")

        let tagStore = TagStore(storageURL: url, seedDefaultsIfEmpty: false)
        let fakePNG = Data([0x89, 0x50, 0x4E, 0x47])
        tagStore.upsert(name: "GitHub", colorHex: "#6366F1", imageData: fakePNG)
        tagStore.ensureTagExists(named: "AWS")

        #expect(tagStore.tags.count == 2)
        #expect(tagStore.tag(named: "github")?.imageData == fakePNG)
        #expect(tagStore.tag(named: "AWS")?.imageData == nil)

        let reloaded = TagStore(storageURL: url, seedDefaultsIfEmpty: false)
        #expect(reloaded.tags.count == 2)
        #expect(reloaded.tag(named: "GitHub")?.colorHex == "#6366F1")
    }

    @Test func vaultStoreManagesPasswordsByTag() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("CopyInfoVaultTests-\(UUID().uuidString)", isDirectory: true)
        let url = dir.appendingPathComponent("vault.json")

        let vault = VaultStore(storageURL: url)
        let generated = PasswordEntry.generateStrongPassword(length: 20)
        #expect(generated.count == 20)

        vault.add(title: "GitHub", username: "aditya", password: generated, url: "https://github.com", tag: "GitHub", notes: "")
        vault.add(title: "AWS", username: "admin", password: "secret", url: "", tag: "Cloud", notes: "")

        let githubEntries = vault.filteredEntries(tag: "GitHub", query: "")
        #expect(githubEntries.count == 1)
        #expect(githubEntries.first?.username == "aditya")

        let reloaded = VaultStore(storageURL: url)
        #expect(reloaded.entries.count == 2)
    }

    @Test func clipboardHistoryDeduplicatesAndCaps() {
        let history = ClipboardHistoryStore(maxItems: 3, startMonitoring: false)
        history.clearAll()

        history.record("first")
        history.record("second")
        history.record("third")
        history.record("first") // moves to front without duplicating
        #expect(history.items.count == 3)
        #expect(history.items.first?.content == "first")

        history.record("fourth")
        #expect(history.items.count == 3)
        #expect(history.filteredItems(query: "four").count == 1)

        history.clearAll()
        #expect(history.items.isEmpty)
    }
}
