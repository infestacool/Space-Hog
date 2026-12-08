<p align="center"><img src="docs/icon.png" width="128" alt="Space Hog icon">&nbsp;&nbsp;<img src="docs/icon-classic.png" width="128" alt="Disk Goblin classic icon"></p>

# Disk Goblin / Space Hog

A native macOS app (SwiftUI) that shows you where all your gigabytes went and helps you clear them out. It uses dark mode by default and comes with two themes:

- **Space Hog** (default): 1950s atomic-age sci-fi. Robo-Hog charts your disk, finds space menaces, and zaps junk with a ray gun.
- **Disk Goblin** (classic): the original small, hungry goblin that sniffs your disk and eats your junk.

Switch between them in **Settings (⌘,) → Theme** or **View → Theme**. The change is instant, keeps your current scan, and swaps the Dock icon too.

## Download

1. Grab **Disk-Goblin-x.y.z.zip** from the [latest release](https://github.com/infestacool/Disk-Goblin/releases/latest). It's a universal app that runs on Apple Silicon and Intel Macs with macOS 14 or later.
2. Unzip it and drag **Disk Goblin** into your **Applications** folder.
3. **First launch:** the app isn't notarized by Apple, so macOS will say it "can't check it for malicious software". Right-click Disk Goblin → **Open** → **Open**. On recent macOS versions you may instead need to go to System Settings → Privacy & Security, scroll down, and click **Open Anyway**.
4. Disk Goblin walks you through turning on **Full Disk Access** so nothing is hidden from it.

## Build from source

You need macOS 14+ and the Xcode Command Line Tools (`xcode-select --install`). Full Xcode isn't required.

```bash
git clone https://github.com/infestacool/Disk-Goblin.git
cd Disk-Goblin
scripts/build-app.sh             # builds dist/Disk Goblin.app (universal) + dist/Disk-Goblin-<version>.zip
open "dist/Disk Goblin.app"
```

`scripts/build-app.sh --install` also copies it to `/Applications`.

## What it does

- **🗺️ Map** (Star Chart): a clickable treemap of the folder you scan. Click a folder to dive in, click a file to inspect it, and right-click anything to show it in Finder or feed it to the goblin.
- **💰 Treasure Hoard** (Cargo Hold): the 100 biggest single files.
- **🕵️ Suspects** (Menaces): known space hogs (app caches, Xcode DerivedData and simulators, node_modules and virtualenvs, Docker, iPhone backups, old installers and archives in Downloads, and fossils untouched for 2+ years). Each has a safety rating:
  - 🟢 **Snack** / **Harmless**: regenerates by itself
  - 🟡 **Sniff first** / **Caution**: probably fine, but check it
  - 🔴 **Precious?** / **Danger!**: could matter, so look closely

  Where there's a tidier way to clean something (`brew cleanup`, `docker system prune`, …), the app shows the command with a copy button.
- **👯 Evil Twins** (Twin Planets): duplicate files over 20 MB, compared by content. It won't let you eat the last copy.
- **🚫 Excluded folders**: folders the goblin never sniffs, such as backup drives, VMs, or anything you'd rather not see. Add them with the **Exclude…** button (or the Goblin / Space Hog menu → Excluded Folders, ⇧⌘E), or right-click a folder on the map → **Exclude from Scans**. They're remembered between launches.
- **Goblin belly** (Zapped): a running total of what you've fed it this session.

The disk gauge (Hog-O-Meter) gives you a rank based on how full your disk is.

## Safety

- **Nothing is permanently deleted.** Eating something moves it to the macOS Trash, and **Put Back** works. You only get the space back after you empty the Trash.
- It refuses to eat your home folder, top-level folders (Documents, Library, Downloads, …), anything inside app or photo-library bundles, keychains, `~/.ssh`, symlinked paths, or anything outside the folder you scanned.
- Every eat asks for confirmation first.

## Tips

- **Full Disk Access:** on launch, Disk Goblin checks for it and, if it's missing, walks you through turning it on: open the settings pane, switch on Disk Goblin, then quit and reopen. You can skip it and come back later from the Goblin / Space Hog menu. In System Settings the app is always listed as **Disk Goblin**, whichever theme you use. Without it, some folders show up 🔒 locked. If you rebuild the app from source, macOS treats the new build as a different app, so you'll need to switch the permission on again.
- Sizes are real on-disk usage in base-10 units, the way Finder counts them. APFS clones and snapshots can make freed space smaller than expected.
- **Appearance:** dark is the default in both themes. Switch with the moon button in the corner, View → Appearance, or Settings (⌘,).
- **Shortcuts:** ⌘N sniffs your home folder, ⌘O picks a folder, ⌘↩ re-sniffs.

## Project layout

```
Sources/DiskGoblin/   SwiftUI app: scanner (fts), suspects, twins, treemap, UI
Support/Info.plist    app bundle metadata
scripts/build-app.sh  build + icon + ad-hoc sign → dist/Disk Goblin.app
python/               the original browser-based version (python3 python/disk_goblin.py)
```

### Developer hooks

```bash
BIN="$(swift build -c release --show-bin-path)/DiskGoblin"
DISK_GOBLIN_HOME=/tmp/fakehome $BIN --selftest /tmp/fakehome     # headless engine check
DISK_GOBLIN_HOME=/tmp/fakehome $BIN --selftest /tmp/fakehome --exclude "~/VM Backups"   # ...with an excluded folder
DISK_GOBLIN_HOME=/tmp/fakehome $BIN --snapshot-dir /tmp/shots --scan "~" --onboarding --eat   # screenshot every screen
# add --skin goblin|spaceHog to preview a theme, or --then-skin <other> to test live switching (neither is saved)
$BIN --render-icon icon.png --skin goblin                    # render an app icon
```

When `DISK_GOBLIN_HOME` is set, eaten items go to `<fake home>/.Trash` instead of your real Trash.
