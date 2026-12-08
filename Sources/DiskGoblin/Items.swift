import Foundation

/// A display-ready snapshot of a file or folder (what the views render).
struct Item: Identifiable, Hashable {
    let id: String
    let name: String
    let path: String?
    let size: Int64
    let isDir: Bool
    var nfiles = 0
    var mtime: TimeInterval = 0
    var isPackage = false
    var isCrumbs = false
    var denied = false
    var children: [Item] = []

    static func file(path: String, size: Int64, mtime: TimeInterval, name: String? = nil) -> Item {
        Item(id: path, name: name ?? (path as NSString).lastPathComponent, path: path,
             size: size, isDir: false, mtime: mtime)
    }

    static func folder(_ n: Node, name: String? = nil) -> Item {
        Item(id: n.path, name: name ?? n.name, path: n.path, size: n.size, isDir: true,
             nfiles: n.nfiles, mtime: n.mtime, isPackage: n.isPackage, denied: n.denied)
    }
}

/// Build an Item for a node, including `depth` levels of children (for the treemap).
func itemFor(_ n: Node, depth: Int) -> Item {
    var it = Item.folder(n)
    guard depth > 0 else { return it }
    var kids: [Item] = n.dirs.prefix(60).map { itemFor($0, depth: depth - 1) }
    let restDirs = n.dirs.dropFirst(60).reduce(Int64(0)) { $0 + $1.size }
    kids += n.files.map { Item.file(path: n.path + "/" + $0.name, size: $0.size, mtime: $0.mtime, name: $0.name) }
    let ownFiles = n.size - n.dirs.reduce(Int64(0)) { $0 + $1.size }
    let kept = n.files.reduce(Int64(0)) { $0 + $1.size }
    let loose = max(0, ownFiles - kept) + restDirs
    if loose > 0 {
        kids.append(Item(id: "crumbs:" + n.path, name: "…everything else", path: nil, size: loose,
                         isDir: false, isCrumbs: true))
    }
    it.children = kids.filter { $0.size > 0 }.sorted { $0.size > $1.size }
    return it
}

// MARK: - Formatting

func fmt(_ bytes: Int64?) -> String {
    guard let bytes else { return "?" }
    var b = Double(bytes)
    let units = ["B", "KB", "MB", "GB", "TB"]
    var i = 0
    while b >= 1000 && i < units.count - 1 { b /= 1000; i += 1 }
    if i < 2 { return "\(Int(b.rounded())) \(units[i])" }
    return String(format: b < 10 ? "%.2f %@" : "%.1f %@", b, units[i])
}

func age(_ mtime: TimeInterval) -> String {
    guard mtime > 0 else { return "" }
    let d = (Date().timeIntervalSince1970 - mtime) / 86400
    if d < 2 { return "touched today-ish" }
    if d < 60 { return "touched \(Int(d.rounded())) days ago" }
    if d < 730 { return "untouched \(Int((d / 30).rounded())) months" }
    return String(format: "untouched %.1f years 🦴", d / 365)
}

func kindEmoji(_ name: String, isDir: Bool) -> String {
    if isDir {
        let l = name.lowercased()
        if l.hasSuffix(".app") { return "🧩" }
        if l.hasSuffix(".photoslibrary") { return "🖼️" }
        return "📁"
    }
    let ext = (name as NSString).pathExtension.lowercased()
    let kinds: [(Set<String>, String)] = [
        (["mov", "mp4", "m4v", "mkv", "avi", "webm", "braw", "r3d", "mxf"], "🎬"),
        (["jpg", "jpeg", "png", "heic", "gif", "tif", "tiff", "raw", "cr2", "cr3", "nef", "arw", "dng", "psd", "webp"], "🖼️"),
        (["dmg", "pkg", "iso", "xip", "mpkg"], "💿"),
        (["zip", "tar", "gz", "tgz", "rar", "7z", "bz2", "xz"], "📦"),
        (["mp3", "wav", "aif", "aiff", "flac", "m4a", "caf"], "🎵"),
        (["vmdk", "vdi", "qcow2", "img", "sparseimage", "vhdx"], "🖥️"),
        (["gguf", "safetensors", "bin", "pt", "ckpt", "onnx", "mlmodel"], "🧠"),
        (["sqlite", "db", "realm"], "🗃️"),
    ]
    return kinds.first { $0.0.contains(ext) }?.1 ?? "📄"
}

// MARK: - Personality

enum Quips {
    static let scan = ["Munch munch munch…", "Ooh, crunchy folders.", "So many files. So little time.",
                       "*sniff sniff* smells like node_modules.", "Don't mind me, just counting your bytes.",
                       "Is that a 4 GB screen recording I smell?"]
    static let idle = ["Feed me your caches.", "I accept .dmg files as tribute.", "What are we tossing today, boss?",
                       "Big boxes on the map = big snacks.", "Your Downloads folder is a buffet.",
                       "I've seen things. Old iPhone backups. Terrible things."]
    static let eat = ["NOM. Delicious.", "Crunchy! More please.", "Tastes like 2019.", "*burp* pardon me.",
                      "That one had a nice cache-y aftertaste.", "Mmm, regenerable."]
    static let spare = ["Fine. FINE. It lives.", "Mercy granted. This time.", "I wasn't hungry anyway. (I was.)"]
    static let big = ["THAT is a snack.", "Oh my. Look at the size of that thing.", "I'd need a bigger mouth."]

    static func pick(_ a: [String]) -> String { a.randomElement() ?? "" }
}

func tierFor(_ pct: Double) -> String {
    switch pct {
    case ..<40: return "🧘 Minimalist monk — barely anything here"
    case ..<60: return "🧺 Tidy-ish — a respectable amount of stuff"
    case ..<75: return "🐿️ Squirrel with a plan — stashing, but organized"
    case ..<88: return "🐉 Dragon on a gold pile — it's getting crowded"
    case ..<95: return "🚗🤡 Clown car — how is it all still fitting?"
    default: return "🔥 Critical hoard — the goblin is genuinely worried"
    }
}

func verdict(_ it: Item) -> String {
    let p = (it.path ?? "").lowercased()
    let n = it.name.lowercased()
    let ext = (n as NSString).pathExtension
    if p.contains("/library/caches/") { return "🟢 A cache. Apps rebuild these. Snackable." }
    if ["node_modules", "deriveddata", "__pycache__"].contains(where: { p.contains($0) })
        || p.hasSuffix("/.venv") || p.hasSuffix("/venv") { return "🟢 Build junk. Regrows on demand." }
    if ["dmg", "pkg", "iso", "xip"].contains(ext) { return "🟢 An installer. Already installed? It's a souvenir now." }
    if p.contains("mobilesync/backup") { return "🔴 A device backup. Check in Finder before tossing." }
    if n.hasSuffix(".photoslibrary") || n.hasSuffix(".musiclibrary") { return "🔴 A whole media library! Manage it inside its app instead." }
    if n.hasSuffix(".app") { return "🟡 An app. Still use it? Otherwise, off it goes." }
    if ["mov", "mp4", "m4v", "mkv"].contains(ext) { return "🟡 Video — the heaviest kind of memory. Keep a copy elsewhere?" }
    if it.mtime > 0 && Date().timeIntervalSince1970 - it.mtime > 2 * 365 * 86400 && it.size > 100_000_000 {
        return "🟡 Big and untouched for years. Fossil candidate."
    }
    if it.size > 5_000_000_000 { return Quips.pick(Quips.big) }
    return "🤔 The goblin has no strong opinion. You know this one better."
}
