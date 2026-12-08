import Foundation

enum Safety: String {
    case safe, think, care
    var label: String {
        switch self {
        case .safe: return "🟢 Snack"
        case .think: return "🟡 Sniff first"
        case .care: return "🔴 Precious?"
        }
    }
}

struct Suspect: Identifiable {
    let id: String
    let title: String
    let safety: Safety
    let blurb: String
    let cmd: String?
    let size: Int64
    let path: String?
    let items: [Item]
    let whole: Bool    // can the whole folder be fed at once?
    let nested: Bool   // lives inside another suspect (don't double count)
}

private struct KnownSpot {
    let path: String, title: String, safety: Safety, blurb: String, cmd: String?
    init(_ path: String, _ title: String, _ safety: Safety, _ blurb: String, _ cmd: String? = nil) {
        self.path = path; self.title = title; self.safety = safety; self.blurb = blurb; self.cmd = cmd
    }
}

// Order matters: parents before children, so nested ones are flagged.
private let knownSpots: [KnownSpot] = [
    KnownSpot(H("Library", "Caches"), "App cache crumbs", .safe,
              "Apps stash temporary stuff here and rebuild it when needed. Toss individual app folders inside rather than the whole thing."),
    KnownSpot(H("Library", "Developer", "Xcode", "DerivedData"), "Xcode DerivedData", .safe,
              "Build leftovers. Xcode regrows it next time you build. Pure goblin snack."),
    KnownSpot(H("Library", "Developer", "Xcode", "iOS DeviceSupport"), "iOS DeviceSupport", .safe,
              "Debug symbols for every iPhone you've ever plugged in. Old iOS versions are dead weight."),
    KnownSpot(H("Library", "Developer", "CoreSimulator", "Devices"), "iOS Simulators", .think,
              "Simulator devices and their apps. Let Xcode clean up the dead ones.", "xcrun simctl delete unavailable"),
    KnownSpot(H("Library", "Developer", "CoreSimulator", "Caches"), "Simulator caches", .safe, "Simulator runtime caches."),
    KnownSpot(H("Library", "Developer", "Xcode", "Archives"), "Xcode Archives", .care,
              "App builds you archived for release. Keep the ones you shipped if you need their crash symbols."),
    KnownSpot(H("Library", "Application Support", "MobileSync", "Backup"), "iPhone/iPad backups", .care,
              "Local device backups. Manage them in Finder → your device → Manage Backups."),
    KnownSpot(H("Library", "Containers", "com.docker.docker"), "Docker's VM disk", .think,
              "Docker Desktop's virtual disk. Prune images instead of deleting this.", "docker system prune -a"),
    KnownSpot(H("Library", "Caches", "Homebrew"), "Homebrew downloads", .safe, "Old bottles and downloads.", "brew cleanup --prune=all"),
    KnownSpot(H(".npm"), "npm cache", .safe, "Package cache, refills on demand.", "npm cache clean --force"),
    KnownSpot(H("Library", "Caches", "Yarn"), "Yarn cache", .safe, "Package cache.", "yarn cache clean"),
    KnownSpot(H("Library", "pnpm"), "pnpm store", .safe, "Shared package store.", "pnpm store prune"),
    KnownSpot(H(".cache"), "~/.cache", .safe, "Generic CLI tool caches (pip, huggingface, etc)."),
    KnownSpot(H(".cache", "huggingface"), "Hugging Face models", .think,
              "Downloaded ML models. Huge, but you'll re-download whatever you delete."),
    KnownSpot(H(".ollama", "models"), "Ollama models", .think, "Local LLM weights.", "ollama list   # then: ollama rm <name>"),
    KnownSpot(H("Library", "Caches", "pip"), "pip cache", .safe, "Python package downloads.", "pip cache purge"),
    KnownSpot(H(".gradle", "caches"), "Gradle caches", .safe, "Rebuilt on next build."),
    KnownSpot(H(".m2", "repository"), "Maven repository", .safe, "Re-downloaded on demand."),
    KnownSpot(H(".cargo", "registry"), "Cargo registry", .safe, "Rust crate downloads."),
    KnownSpot(H("go", "pkg", "mod"), "Go module cache", .safe, "Go's downloaded modules.", "go clean -modcache"),
    KnownSpot(H(".cocoapods"), "CocoaPods cache", .safe, "Pod downloads.", "pod cache clean --all"),
    KnownSpot(H("Library", "Android", "sdk", "system-images"), "Android emulator images", .think,
              "Emulator system images — keep only the API levels you use."),
    KnownSpot(H("Library", "Logs"), "Logs", .safe, "Old diagnostic logs nobody reads."),
    KnownSpot(H("Library", "Application Support", "Steam", "steamapps"), "Steam games", .think,
              "Installed games. Uninstall from Steam to keep your library."),
    KnownSpot(H("Movies"), "Movies folder", .care, "Video files are the heaviest things most people own."),
    KnownSpot(H(".Trash"), "The Trash itself", .safe,
              "Already thrown away, still taking space. Empty it in Finder to actually free this up."),
]

private let notWhole: Set<String> = [H("Library", "Caches"), H("Movies"), H(".Trash")]
private let installerExts: Set<String> = ["dmg", "pkg", "iso", "xip", "mpkg"]
private let archiveExts: Set<String> = ["zip", "tar", "gz", "tgz", "rar", "7z", "bz2", "xz"]

private func childItems(_ n: Node, limit: Int = 25) -> [Item] {
    var items = n.dirs.prefix(limit).filter { $0.size > 0 }.map { Item.folder($0) }
    items += n.files.map { Item.file(path: n.path + "/" + $0.name, size: $0.size, mtime: $0.mtime, name: $0.name) }
    return Array(items.sorted { $0.size > $1.size }.prefix(limit))
}

func findSuspects(_ r: ScanResult) -> [Suspect] {
    var out: [Suspect] = []
    let now = Date().timeIntervalSince1970
    let MB: Int64 = 1_000_000

    for spot in knownSpots {
        guard let n = r.index[spot.path], n.size > 50 * MB else { continue }
        let nested = out.contains { s in s.path.map { spot.path.hasPrefix($0 + "/") } ?? false }
        out.append(Suspect(id: spot.path, title: spot.title, safety: spot.safety, blurb: spot.blurb,
                           cmd: spot.cmd, size: n.size, path: spot.path, items: childItems(n),
                           whole: !notWhole.contains(spot.path), nested: nested))
    }

    // Regenerable dev junk anywhere in the scan (outermost match only).
    var groups: [String: (blurb: String, items: [Item])] = [:]
    for n in r.regenNodes {
        guard r.index[n.path] != nil, let info = regenDirNames[n.name], n.size >= MB else { continue }
        if n.path.hasPrefix(H("Library") + "/") { continue }
        var p = n.parent
        var nestedInRegen = false
        while let cur = p {
            if regenDirNames[cur.name] != nil { nestedInRegen = true; break }
            p = cur.parent
        }
        if nestedInRegen { continue }
        groups[info.title, default: (info.blurb, [])].items.append(Item.folder(n, name: shortPath(n.path)))
    }
    for (title, g) in groups {
        let items = g.items.sorted { $0.size > $1.size }
        let total = items.reduce(Int64(0)) { $0 + $1.size }
        guard total >= 50 * MB else { continue }
        out.append(Suspect(id: "regen:" + title, title: "\(title) ×\(items.count)", safety: .safe,
                           blurb: g.blurb + " Old projects you're not touching are prime snacks.",
                           cmd: nil, size: total, path: nil, items: Array(items.prefix(60)), whole: false, nested: false))
    }

    // Downloads graveyard
    if let dl = r.index[H("Downloads")] {
        var inst: [Item] = [], arch: [Item] = [], old: [Item] = []
        var stack = [dl]
        while let n = stack.popLast() {
            for f in n.files {
                let path = n.path + "/" + f.name
                let item = Item.file(path: path, size: f.size, mtime: f.mtime, name: shortPath(path))
                let ext = (f.name as NSString).pathExtension.lowercased()
                if installerExts.contains(ext) { inst.append(item) }
                else if archiveExts.contains(ext) { arch.append(item) }
                else if now - f.mtime > 180 * 86400 { old.append(item) }
            }
            stack.append(contentsOf: n.dirs)
        }
        let dlGroups: [(String, [Item], Safety, String)] = [
            ("Installers in Downloads", inst, .safe, "Once the app is installed, the .dmg/.pkg is just a souvenir."),
            ("Archives in Downloads", arch, .think, "Zips you probably already unzipped."),
            ("Downloads older than 6 months", old, .think, "The forgotten. The abandoned. The goblin's favourite."),
        ]
        for (title, items, safety, blurb) in dlGroups {
            let total = items.reduce(Int64(0)) { $0 + $1.size }
            guard total > 20 * MB else { continue }
            out.append(Suspect(id: "dl:" + title, title: title, safety: safety, blurb: blurb, cmd: nil, size: total,
                               path: nil, items: Array(items.sorted { $0.size > $1.size }.prefix(60)),
                               whole: false, nested: false))
        }
    }

    // Fossils: big files untouched for 2+ years
    let ancient = r.bigFiles
        .filter { $0.size > 200 * MB && now - $0.mtime > 2 * 365 * 86400 }
        .map { Item.file(path: $0.path, size: $0.size, mtime: $0.mtime, name: shortPath($0.path)) }
    if !ancient.isEmpty {
        out.append(Suspect(id: "ancient", title: "Fossils (big & untouched 2+ yrs)", safety: .care,
                           blurb: "Large files nobody has modified in years. Maybe archive them to an external drive?",
                           cmd: nil, size: ancient.reduce(Int64(0)) { $0 + $1.size }, path: nil,
                           items: Array(ancient.prefix(60)), whole: false, nested: false))
    }

    return out.sorted { $0.size > $1.size }
}
