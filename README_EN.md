# Bookmark Bridge

<p align="center">
  <a href="./README.md">简体中文</a> | <strong>English</strong>
</p>

This project was created to provide local, automatic, two-way bookmark synchronization between Safari and Chrome on macOS.

Apple's official iCloud extension for Chrome offers similar functionality, but users may encounter synchronization delays, duplicate bookmarks caused by mismatched folder hierarchies, or bookmarks scattered into folders such as **Other Bookmarks**.

Based on the author's practical needs, Bookmark Bridge defaults to Safari **Favorites** and Chrome **Bookmark Bar**. It keeps the contents of both browsers' top bookmark bars synchronized while preserving their native root folder hierarchies, which better matches everyday browsing habits.

Bookmark Bridge supports macOS only. Windows, Linux, and other operating systems are not supported because Safari and Chrome are generally used together only on a Mac.

<img width="1352" height="207" alt="Bookmark bars synchronized between Safari and Chrome" src="https://github.com/user-attachments/assets/9b3e132c-7760-4fb6-892f-077c242c4da2" />

## Features

- Synchronizes folders, bookmark titles, URLs, and ordering in both directions
- Maps Safari Favorites directly to Chrome Bookmark Bar without creating an extra nested root folder
- Lets users select any writable bookmark folder in Safari and Chrome; the default remains Favorites ↔ Bookmark Bar
- Reports Chrome changes through bookmark events and compares Safari's local bookmark data every 3 seconds
- Chrome to Safari usually takes about 1–4 seconds; Safari to Chrome usually takes about 2–6 seconds and may occasionally take tens of seconds
- Offers safe merge, use Safari, or use Chrome during initial setup
- Pauses instead of guessing when both sides contain different changes
- Deduplicates key recovery points and keeps at most one routine checkpoint per browser per hour
- Communicates only through `127.0.0.1:17315`; no data is uploaded to the cloud
- Supports both Apple silicon and Intel Macs running macOS 13 or later

## Sync Scope

| Safari | Chrome | Synchronized |
| --- | --- | --- |
| Favorites | Bookmark Bar | Yes |
| Reading List | - | No |
| - | Other Bookmarks | No |
| - | Mobile Bookmarks | No |

The table shows the default sync scope. Starting with `1.0.1`, other Safari and Chrome bookmark folders can be selected from the menu bar. Safari Reading List and managed Chrome folders are excluded from the available choices.

## Installation

1. Download and extract the latest archive from [Releases](https://github.com/FuLi001/bookmark-bridge/releases/latest).
2. Move the entire `Bookmark Bridge 1.1.0` folder into Applications.
3. Control-click `Bookmark Bridge.app` and choose **Open**. The app is self-signed, so its first launch may require choosing **Open Anyway** in **System Settings > Privacy & Security**.
4. Use the bookmark icon in the menu bar to open Full Disk Access settings, grant access to Bookmark Bridge, and restart the app.
5. Open `chrome://extensions`, enable **Developer mode**, choose **Load unpacked**, and select the `Bookmark Bridge Chrome Extension` folder.
6. After the menu shows bookmark counts for both browsers, choose **初始化：安全合并两边** (Initialize: Safely Merge Both), review the result, and enable **自动双向同步** (Automatic Two-Way Sync).

The release archive includes `使用说明.txt` with a complete Chinese guide covering setup, conflicts, backups, and removal.

## Custom Sync Folders

The default behavior is unchanged: Safari **Favorites** synchronizes with Chrome **Bookmark Bar**.

Choose **Safari：个人收藏** or **Chrome：书签栏** from the menu bar to select a different bookmark folder on either side. Bookmark Bridge stores the Safari UUID and Chrome bookmark node ID, so a selected folder remains identifiable after it is renamed. Changing either folder pauses automatic sync and clears the previous baseline without immediately modifying any bookmarks. Review the new paths shown in the menu, then initialize again by choosing safe merge, Safari, or Chrome.

If a selected folder is later deleted, automatic sync pauses with an error instead of silently falling back to the default. Choose **恢复默认目录（个人收藏 ↔ 书签栏）** (Restore Default Folders) to return to the original configuration, then initialize again.

## Runtime Requirements

- The Bookmark Bridge menu bar app must remain running. Adding it to macOS Login Items is recommended.
- Safari does not need to remain open.
- Chrome-side changes cannot be applied while Chrome is closed; synchronization resumes when Chrome is reopened.
- Synchronization pauses while the Mac is asleep and resumes after wake.

### Why Safari to Chrome Can Be Slower

Safari does not provide a public bookmark-change notification API. Bookmark Bridge must periodically read and compare Safari's local bookmark file, and Safari may delay writing an edit to disk. Safari-to-Chrome synchronization therefore usually takes a few seconds but can occasionally take tens of seconds. If Chrome's Manifest V3 background extension has been suspended, that can add up to about 30 seconds of waiting. Bookmark Bridge writes only after detecting a real change rather than repeatedly rewriting bookmark data for the sake of lower latency.

## Safety Design

Safari does not expose a public bookmark-writing extension API, so the desktop app reads and writes `~/Library/Safari/Bookmarks.plist` after receiving Full Disk Access. The Chrome side uses only the official `chrome.bookmarks` API.

Manual initialization, merging, and conflict resolution preserve a recovery point before writing. Routine synchronization creates at most one checkpoint per browser per hour. Identical bookmark content is stored once; Safari UUID and sync metadata changes do not create duplicates. Backups contain the full Safari plist or the Chrome sync folder as JSON.

Starting with 1.1.0, backups are retained forever by default, with no automatic deletion. You can optionally select 7, 14, 30, or 90 days in the retention menu. With a finite period selected, expired backups (including legacy backups) are removed on startup, daily, and after retention changes. Existing explicitly saved preferences are preserved; choose “Forever” in the menu to switch. Revisited content refreshes its backup retention date. Storage depends on bookmark size and activity and may exceed 500MB. Intermediate states from every routine sync are not individually retained.

### 1.0.2 Backup Fix

Fixes excessive backup creation and abnormal disk usage caused by repeated synchronization commands and writes without actual bookmark changes. Existing users are encouraged to upgrade. Legacy backups are not immediately deduplicated or removed in bulk: they expire according to the selected retention period. “Forever” disables automatic deletion.

“Back Up Now” saves the full Safari bookmark file and requests a fresh snapshot of the selected Chrome folder. If Chrome is disconnected, it waits up to 25 seconds and reports each browser's result separately. Manual backups bypass hourly checkpoint throttling, reuse identical existing files, and refresh their retention date.

Default backup directory:

```text
~/Library/Application Support/BookmarkBridge/Backups
```

Although the app includes backups and conflict protection, manually exporting bookmarks from both Safari and Chrome before the first synchronization is still recommended.

## Build from Source

Building requires macOS 13 or later, Swift 6, and a macOS SDK.

```bash
swift run BookmarkBridgeChecks
zsh scripts/package-app.sh
```

Generated files:

```text
outputs/Bookmark Bridge.app
outputs/Bookmark Bridge Chrome Extension/
```

Build a universal distribution for Apple silicon and Intel Macs:

```bash
zsh scripts/package-distribution.sh
```

## Project Structure

```text
Sources/BookmarkBridgeCore/   Bookmark model, merging, and Safari storage
Sources/BookmarkBridge/       Menu bar app and local HTTP service
ChromeExtension/              Chrome Manifest V3 extension
Sources/BookmarkBridgeChecks/ Safety checks that do not use real browser data
Distribution/                 Chinese guide included in the release archive
scripts/                      Build and packaging scripts
```

## Privacy

The project contains no telemetry, account system, or cloud service. Safari and Chrome bookmark data is processed only on the local Mac. Do not submit real bookmark files or backups in source code, issues, or logs.

## License

[MIT License](LICENSE)
