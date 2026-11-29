# CopyDeck

**CopyDeck** is a fast, ultra-lightweight macOS utility for keeping your everyday snippets, passwords, and clipboard history one click away. Built natively with **SwiftUI + AppKit** (zero third-party dependencies, ~1.1 MB `.dmg`), it opens instantly whenever you need to grab a command, URL, template, or login without digging through notes.

---

## Features & Screenshots

### 1. 1-Click Snippet Cards
Click any card on the board and it copies straight to your macOS clipboard with an instant **"Copied"** confirmation. You can also press `⌘1` through `⌘9` to copy the first nine cards, or use arrow keys + `Return` without touching your mouse. Secret snippets automatically mask their preview with a quick reveal toggle.

![CopyDeck Snippets Board](docs/screenshots/01-snippets-board.png)

### 2. Custom Tag Logos & Dropdown Filtering
Group your snippets and passwords under tags like `Docker`, `Git`, `GitHub`, or `Work`. When creating a tag, you can upload a custom **logo image**—or pick a **color** if you don't have an image—and CopyDeck renders that logo in the tag dropdown and on every card.

![Custom Tag Logos and Colors](docs/screenshots/02-tag-logos.png)

### 3. Built-in Password Vault (Per Tag)
Switch to the **Passwords** tab to store usernames, passwords, URLs, and notes organized by your tags.
- **Touch ID / Mac Password Lock**: Keep credentials locked behind macOS authentication until you need them.
- **Strong Password Generator**: Generate random passwords right inside the editor.
- **Auto-Clear Clipboard**: Automatically wipes copied passwords and secrets from your clipboard after 15s, 30s, or 60s.

![CopyDeck Password Vault](docs/screenshots/03-password-vault.png)

### 4. Live Clipboard History
Switch to the **History** tab to browse the last 50 things you copied across your Mac. Click any history card (or press `⌘1`–`⌘9`) to copy it again, or click the bookmark icon to save it as a permanent snippet.

![CopyDeck Clipboard History](docs/screenshots/04-clipboard-history.png)

### 5. Themes, Compact Mode & Always-on-Top
Switch live between **Ocean Teal**, **Midnight Slate**, **Emerald Forest**, **Sunset Plum**, and **Light Frost** (light mode) from the toolbar palette or Settings. You can also pin CopyDeck **Always on Top** beside your terminal or switch to **Compact Mode** to fit more cards on screen.

![CopyDeck Built-in Themes](docs/screenshots/05-themes.png)

### 6. Auto-Paste, Dynamic Placeholders & Sync
- **Auto-Paste Mode**: Turn on **Paste** in the top toolbar and clicking a card copies it, hides CopyDeck, and pastes (`⌘V`) directly into whatever app you were typing in (requires macOS Accessibility permission).
- **Dynamic Placeholders**: Use `{{date}}`, `{{time}}`, `{{datetime}}`, `{{uuid}}`, or `{{clipboard}}` inside any snippet—expanded automatically when you copy.
- **Global Hotkey & Menu Bar**: Summon or hide CopyDeck from anywhere (`⌥Space`, `⌘⇧C`, or `⌃⌥C`), or quick-copy from the macOS menu bar.
- **Zero-Server Sync & Backup**: Point your data folder to iCloud Drive or Dropbox in Settings, or export/import JSON anytime.

---

## Keyboard Shortcuts

| Shortcut | Action |
| :--- | :--- |
| `⌥ Space` | Summon or hide CopyDeck from anywhere (configurable) |
| `⌘ 1` – `⌘ 9` | Copy the 1st–9th visible snippet or history item |
| `↑ ↓ ← →` + `Return` | Navigate cards with arrow keys and copy |
| `⌘ N` | Add a new snippet or password entry |
| `⌘ ⇧ V` | Save current clipboard text as a snippet |
| `⌘ F` | Search (`Esc` to clear) |

---

## Installation (DMG)

1. Download **`CopyDeck.dmg`** from [dist/CopyDeck.dmg](dist/CopyDeck.dmg) or GitHub Releases.
2. Open `CopyDeck.dmg` and drag **CopyDeck.app** into **Applications**.
3. On first launch, if macOS Gatekeeper shows a warning for an ad-hoc signed build, right-click **CopyDeck.app** → **Open** (or run `xattr -cr /Applications/CopyDeck.app`).

---

## Build from Source

Requires **macOS 14+** and **Swift 6 / Xcode 16+**.

```bash
# Run unit tests
swift test

# Build release app and CopyDeck.dmg
./scripts/build_dmg.sh
```

The compiled app and installer are saved to `dist/CopyDeck.app` and `dist/CopyDeck.dmg`.

---

## Project Structure

```text
├── Package.swift
├── README.md
├── .gitignore
├── docs/
│   ├── ARCHITECTURE.md
│   └── screenshots/
├── Resources/
│   ├── Info.plist
│   └── AppIcon.icns
├── scripts/
│   ├── generate_icon.swift
│   └── build_dmg.sh
├── Sources/CopyDeck/
│   ├── App/
│   ├── Models/
│   ├── Services/
│   └── Views/
├── Tests/CopyDeckTests/
└── dist/
    └── CopyDeck.dmg
```

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for architecture and design details.

---

Developed by **Aditya**
