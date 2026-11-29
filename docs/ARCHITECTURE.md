# Architecture & Design

## Overview
**CopyDeck** is structured as a modular Swift Package (`Package.swift`) with zero external dependencies to keep binary size, memory usage, and startup latency minimal.

## Directory Structure
- `Sources/CopyDeck/App/` — Application entry point (`CopyDeckApp.swift`), window configuration, menu bar extra, and global hotkey toggle.
- `Sources/CopyDeck/Models/` — Value-type data models (`Snippet`, `TagItem`, `PasswordEntry`, `AppTheme`).
- `Sources/CopyDeck/Services/` — Isolated side-effect layers:
  - `SnippetStore`: `@Observable` `@MainActor` store backed by atomic JSON persistence in `~/Library/Application Support/CopyDeck/snippets.json` (or user-selected sync folder).
  - `TagStore`: Manages tags with custom 64×64 PNG logo thumbnails or fallback colors in `tags.json`.
  - `VaultStore`: Manages password entries in `vault.json` with `0600` POSIX permissions and `LocalAuthentication` (Touch ID / Mac password) unlock.
  - `ClipboardHistoryStore`: Lightweight `NSPasteboard.changeCount` monitor keeping the 50 most recent text copies.
  - `ClipboardService`: Instant `NSPasteboard` writes, optional secret auto-clear timer, and Accessibility-gated `CGEvent` auto-paste (`⌘V`).
  - `HotKeyService`: Carbon `RegisterEventHotKey` wrapper for system-wide summon/hide.
  - `PlaceholderExpander`: Expands `{{date}}`, `{{time}}`, `{{datetime}}`, `{{uuid}}`, and `{{clipboard}}` at copy time.
  - `SystemIntegrationService`: Native `SMAppService.mainApp` Launch-at-Login and floating window level control.
- `Sources/CopyDeck/Views/` — Declarative SwiftUI views (`MainWindowView`, `HeaderBarView`, `SnippetCardView`, `PasswordVaultView`, `ClipboardHistoryView`, `TagDropdownView`, `TagEditorSheet`, `SettingsView`, `MenuBarView`).
- `Tests/CopyDeckTests/` — Unit tests covering snippets, tags, password vault, placeholders, and clipboard history.
