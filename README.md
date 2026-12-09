<p align="center"><img src="docs/icon.png" width="128" alt="Space Hog icon"></p>

# Space Hog!

<p align="center"><img src="docs/screenshot-dark.png" width="900" alt="Space Hog showing a star chart (treemap) of a home folder, with a movie file selected and ready to zap"></p>

**The disk cleaner from beyond!** A native macOS app (SwiftUI) with a 1950s atomic-age sci-fi look. Robo-Hog charts where all your gigabytes went, finds the space menaces, and zaps the junk with a ray gun (into the Trash, where Put Back still works). Deep Space (dark) by default, or switch to Sunny for a sunburst daytime look.

📖 Guides, troubleshooting and FAQ live in the [wiki](https://github.com/infestacool/Space-Hog/wiki).

## Download

1. Grab **Space-Hog-x.y.z.dmg** from the [latest release](https://github.com/infestacool/Space-Hog/releases/latest). It's a universal app that runs on Apple Silicon and Intel Macs with macOS 14 or later.
2. Open the DMG and drag **Space Hog** onto **Applications**.
3. Open it. Space Hog is signed and notarized by Apple, so it opens like any other downloaded app. (A zip of the same app is on the release page too.)
4. Space Hog walks you through turning on **Full Disk Access** so nothing can hide from the scanner.

Upgrading from Disk Goblin (1.x)? Space Hog picks up your excluded folders and appearance setting automatically. You can delete the old Disk Goblin app, and you'll need to switch on Full Disk Access again for Space Hog.

## Build from source

You need macOS 14+ and the Xcode Command Line Tools (`xcode-select --install`). Full Xcode isn't required.

```bash
git clone https://github.com/infestacool/Space-Hog.git
cd Space-Hog
scripts/build-app.sh             # builds dist/Space Hog.app (universal) + .zip + .dmg
open "dist/Space Hog.app"
```

`scripts/build-app.sh --install` also copies it to `/Applications`. Maintainers: `--notarize` notarizes and staples the app and DMG (see [Building from Source](https://github.com/infestacool/Space-Hog/wiki/Building-from-Source)).

## What it does

- **✦ Star Chart**: a clickable treemap of the folder you scan. Click a folder to fly in, click a file to inspect it, and right-click anything to show it in Finder or zap it.
- **⚛ Cargo Hold**: the 100 biggest single files.
- **☢ Menaces**: known space hogs (app caches, Xcode DerivedData and simulators, node_modules and virtualenvs, Docker, iPhone backups, old installers and archives in Downloads, and relics untouched for 2+ years). Each has a safety rating:
  - 🟢 **Harmless**: regenerates by itself
  - 🟡 **Caution**: probably fine, but check it
  - 🔴 **Danger!**: could matter, so look closely

  Where there's a tidier way to clean something (`brew cleanup`, `docker system prune`, …), the app shows the command with a copy button.
- **◐◑ Twin Planets**: duplicate files over 20 MB, compared by content. It reads files side by side and stops at the first difference, counts space-sharing APFS clones once, and remembers what it has already checked, so searching again only reads new or changed files. Online-only cloud files (iCloud, OneDrive, Dropbox, …) are skipped, so nothing gets downloaded. It won't let you zap the last copy.
- **🚧 Off-limits folders**: folders the scanner never visits, such as backup drives, VMs, or anything you'd rather not see. Add them with the **Off-limits…** button (or Space Hog menu → Off-Limits Folders…, ⇧⌘E), or right-click a folder on the star chart → **Make Off-Limits**. They're remembered between launches.
- **Zapped**: a running total of what you've zapped this session.

The **Hog-O-Meter** shows how full your disk is, from "light as a satellite" to "RED ALERT! Critical mass!".

## Safety

- **Nothing is permanently deleted.** Zapping moves things to the macOS Trash, and **Put Back** works. You only get the space back after you empty the Trash.
- It refuses to zap your home folder, top-level folders (Documents, Library, Downloads, …), anything inside app or photo-library bundles, keychains, `~/.ssh`, symlinked paths, or anything outside the folder you scanned.
- Every zap asks for confirmation first.

## Tips

- **Full Disk Access:** on launch, Space Hog checks for it and, if it's missing, walks you through turning it on: open the settings pane, switch on Space Hog, then quit and reopen. You can skip it and come back later from the Space Hog menu. Without it, some folders show up 🔒 locked. If you rebuild the app from source, macOS treats the new build as a different app, so you'll need to switch the permission on again.
- Sizes are real on-disk usage in base-10 units, the way Finder counts them. APFS clones and snapshots can make freed space smaller than expected.
- **Appearance:** Deep Space (dark) is the default; Sunny is the light theme. Switch with the button in the corner, View → Appearance, or Settings (⌘,).
- **Updates:** at launch, Space Hog asks GitHub whether a newer version is out and shows a badge if so (that request is the only network access, and it sends nothing about you or your files). Check any time from Space Hog → Check for Updates…, or turn the launch check off in Settings.
- **Shortcuts:** ⌘N scans your home folder, ⌘O picks a folder, ⌘↩ scans again.

## Project layout

```
Sources/SpaceHog/     SwiftUI app: scanner (fts), menaces, twins, treemap, UI
Support/Info.plist    app bundle metadata
scripts/build-app.sh  build + icon + sign (+ notarize) → dist/Space Hog.app, .zip, .dmg
```

### Developer hooks

```bash
BIN="$(swift build -c release --show-bin-path)/SpaceHog"
SPACE_HOG_HOME=/tmp/fakehome $BIN --selftest /tmp/fakehome     # headless engine check
SPACE_HOG_HOME=/tmp/fakehome $BIN --selftest /tmp/fakehome --exclude "~/VM Backups"   # ...with an off-limits folder
SPACE_HOG_HOME=/tmp/fakehome $BIN --snapshot-dir /tmp/shots --scan "~" --onboarding --eat   # screenshot every screen
$BIN --render-icon icon.png                                      # render the app icon
```

Add `--demo-disk 612,1000` to show made-up disk numbers (used,total in GB) in screenshots.

When `SPACE_HOG_HOME` is set, zapped items go to `<fake home>/.Trash` instead of your real Trash.
