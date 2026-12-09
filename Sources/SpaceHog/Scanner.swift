import Foundation
import Darwin

// MARK: - Paths

/// The home folder Space Hog considers "home". Overridable for testing.
let hogHome: String = {
    let raw = ProcessInfo.processInfo.environment["SPACE_HOG_HOME"] ?? NSHomeDirectory()
    return realPath(raw) ?? raw
}()
/// When a fake home is used, trashing goes to <fake home>/.Trash instead of the real Trash.
let isTestHome = ProcessInfo.processInfo.environment["SPACE_HOG_HOME"] != nil

func H(_ parts: String...) -> String {
    parts.reduce(hogHome) { $0 + "/" + $1 }
}

func realPath(_ p: String) -> String? {
    guard let r = Darwin.realpath(p, nil) else { return nil }
    defer { free(r) }
    return String(cString: r)
}

func expandTilde(_ p: String) -> String {
    let t = p.trimmingCharacters(in: .whitespacesAndNewlines)
    if t == "~" || t.isEmpty { return hogHome }
    if t.hasPrefix("~/") { return hogHome + t.dropFirst(1) }
    return t
}

func shortPath(_ p: String) -> String {
    if p == hogHome { return "~" }
    if p.hasPrefix(hogHome + "/") { return "~" + p.dropFirst(hogHome.count) }
    return p
}

let packageExts = [".app", ".photoslibrary", ".musiclibrary", ".tvlibrary", ".bundle",
                   ".framework", ".xcarchive", ".fcpbundle", ".logicx", ".band",
                   ".imovielibrary", ".sparsebundle"]

func isPackageName(_ n: String) -> Bool {
    let l = n.lowercased()
    return packageExts.contains { l.hasSuffix($0) }
}

// MARK: - Tree

struct FileEntry {
    let name: String
    let size: Int64
    let mtime: TimeInterval
}

struct BigFile {
    let path: String
    let size: Int64
    let mtime: TimeInterval
}

struct TwinCandidate {
    let size: Int64   // logical size
    let path: String
    let ino: UInt64
    let mtime: Int64  // nanoseconds, to tell when a remembered fingerprint is stale
}

final class Node {
    let name: String
    let path: String
    weak var parent: Node?
    var size: Int64 = 0
    var nfiles = 0
    var dirs: [Node] = []
    var files: [FileEntry] = []   // only the biggest are kept
    var mtime: TimeInterval = 0
    var denied = false

    init(name: String, path: String, parent: Node?) {
        self.name = name
        self.path = path
        self.parent = parent
    }

    var isPackage: Bool { isPackageName(name) }
}

final class ScanResult {
    let rootPath: String
    let root: Node
    var index: [String: Node] = [:]
    var bigFiles: [BigFile] = []
    var twinPool: [TwinCandidate] = []
    var regenNodes: [Node] = []
    var denied: [String] = []
    var skipped: [String] = []   // excluded folders the scan stepped over
    var elapsed: TimeInterval = 0

    init(rootPath: String, root: Node) {
        self.rootPath = rootPath
        self.root = root
    }

    /// Subtract a trashed item from the in-memory tree. Returns the bytes removed.
    @discardableResult
    func forget(_ path: String) -> Int64 {
        let parentPath = (path as NSString).deletingLastPathComponent
        guard let parent = index[parentPath] else { return 0 }
        var removed: Int64 = 0
        var removedFiles = 0
        if let node = index[path] {
            removed = node.size
            removedFiles = node.nfiles
            parent.dirs.removeAll { $0 === node }
            let prefix = path + "/"
            for key in index.keys where key == path || key.hasPrefix(prefix) {
                index.removeValue(forKey: key)
            }
            regenNodes.removeAll { $0.path == path || $0.path.hasPrefix(prefix) }
        } else {
            let name = (path as NSString).lastPathComponent
            if let i = parent.files.firstIndex(where: { $0.name == name }) {
                removed = parent.files[i].size
                removedFiles = 1
                parent.files.remove(at: i)
            }
        }
        var n: Node? = parent
        while let cur = n {
            cur.size -= removed
            cur.nfiles -= removedFiles
            n = cur.parent
        }
        let prefix = path + "/"
        bigFiles.removeAll { $0.path == path || $0.path.hasPrefix(prefix) }
        twinPool.removeAll { $0.path == path || $0.path.hasPrefix(prefix) }
        return removed
    }
}

// MARK: - Scanner

struct ScanProgress {
    var files = 0
    var dirs = 0
    var bytes: Int64 = 0
    var current = ""
    var started = Date()
}

struct HogError: LocalizedError {
    let message: String
    init(_ m: String) { message = m }
    var errorDescription: String? { message }
}

let regenDirNames: [String: (title: String, blurb: String)] = [
    "node_modules": ("node_modules", "Reinstalls with npm/yarn/pnpm install."),
    ".venv": ("Python virtualenvs", "Recreate with your requirements file."),
    "venv": ("Python virtualenvs", "Recreate with your requirements file."),
    "__pycache__": ("__pycache__", "Python regenerates these instantly."),
    ".next": ("Next.js build caches", "Regrows on next build."),
    ".gradle": ("Project .gradle dirs", "Regrows on next build."),
    "DerivedData": ("Xcode DerivedData", "Regrows on next build."),
    ".parcel-cache": ("Parcel caches", "Regrows on next build."),
    ".turbo": ("Turborepo caches", "Regrows on next build."),
    "Pods": ("CocoaPods Pods dirs", "Reinstalls with pod install."),
]

final class Scanner {
    static let filesKeptPerDir = 40
    static let bigFileCount = 300
    static let twinMinBytes: Int64 = 20_000_000

    let rootPath: String
    let excludes: Set<String>
    private let lock = NSLock()
    private var _progress = ScanProgress()
    private var _cancelled = false

    init(path: String, excludes: Set<String> = []) {
        let expanded = expandTilde(path)
        rootPath = realPath(expanded) ?? expanded
        self.excludes = excludes
    }

    var progress: ScanProgress {
        lock.lock(); defer { lock.unlock() }
        return _progress
    }

    func cancel() {
        lock.lock(); _cancelled = true; lock.unlock()
    }

    private var isCancelled: Bool {
        lock.lock(); defer { lock.unlock() }
        return _cancelled
    }

    func run() throws -> ScanResult {
        var st = stat()
        guard lstat(rootPath, &st) == 0, (st.st_mode & S_IFMT) == S_IFDIR else {
            throw HogError("I can't find a folder at \(shortPath(rootPath)).")
        }
        let started = Date()
        lock.lock(); _progress = ScanProgress(started: started); lock.unlock()

        var argv: [UnsafeMutablePointer<CChar>?] = [strdup(rootPath), nil]
        defer { free(argv[0]) }
        guard let fts = fts_open(&argv, FTS_PHYSICAL | FTS_XDEV | FTS_NOCHDIR, nil) else {
            throw HogError("Couldn't start scanning \(shortPath(rootPath)).")
        }
        defer { fts_close(fts) }

        let nameOffset = MemoryLayout<FTSENT>.offset(of: \FTSENT.fts_name)
        func entryName(_ e: UnsafeMutablePointer<FTSENT>) -> String {
            let len = Int(e.pointee.fts_namelen)
            if let off = nameOffset {
                let p = UnsafeRawPointer(e).advanced(by: off).assumingMemoryBound(to: UInt8.self)
                return String(decoding: UnsafeBufferPointer(start: p, count: len), as: UTF8.self)
            }
            return (String(cString: e.pointee.fts_path) as NSString).lastPathComponent
        }

        var result: ScanResult?
        var stack: [Node] = []
        var seenInodes = Set<UInt64>()
        var big: [BigFile] = []
        var bigThreshold: Int64 = 0
        var twins: [TwinCandidate] = []
        var regen: [Node] = []
        var skipped: [String] = []
        var files = 0, dirs = 0
        var bytes: Int64 = 0
        var tick = 0

        func trimFiles(_ n: Node) {
            n.files.sort { $0.size > $1.size }
            if n.files.count > Scanner.filesKeptPerDir {
                n.files.removeSubrange(Scanner.filesKeptPerDir...)
            }
        }

        while let e = fts_read(fts) {
            tick += 1
            if tick & 4095 == 0 && isCancelled { throw HogError("Scan cancelled.") }
            let info = Int32(e.pointee.fts_info)
            let level = Int(e.pointee.fts_level)

            switch info {
            case FTS_D:
                let path = String(cString: e.pointee.fts_path)
                if level > 0 && excludes.contains(path) {
                    // Excluded: don't descend. fts reports it once more as FTS_DP,
                    // which the stack-depth check below ignores (nothing was pushed).
                    fts_set(fts, e, FTS_SKIP)
                    skipped.append(path)
                    continue
                }
                let name = level == 0 ? (path as NSString).lastPathComponent : entryName(e)
                let node = Node(name: name.isEmpty ? path : name, path: path, parent: stack.last)
                if let sp = e.pointee.fts_statp {
                    node.mtime = TimeInterval(sp.pointee.st_mtimespec.tv_sec)
                }
                if let parent = stack.last {
                    parent.dirs.append(node)
                } else {
                    result = ScanResult(rootPath: path, root: node)
                }
                result?.index[path] = node
                if regenDirNames[node.name] != nil { regen.append(node) }
                stack.append(node)
                dirs += 1
                if dirs % 256 == 0 {
                    lock.lock()
                    _progress.files = files; _progress.dirs = dirs
                    _progress.bytes = bytes; _progress.current = path
                    lock.unlock()
                }

            case FTS_DP, FTS_DNR, FTS_ERR:
                // Post-order visit of a directory we pushed (or a failure to read it).
                guard stack.count == level + 1 else { continue }
                let node = stack.removeLast()
                if info == FTS_DNR {
                    node.denied = true
                    result?.denied.append(node.path)
                }
                trimFiles(node)
                node.dirs.sort { $0.size > $1.size }
                if let p = node.parent {
                    p.size += node.size
                    p.nfiles += node.nfiles
                }

            case FTS_F:
                guard let sp = e.pointee.fts_statp, let dir = stack.last else { continue }
                let s = sp.pointee
                if s.st_nlink > 1 {
                    if !seenInodes.insert(UInt64(s.st_ino)).inserted { continue } // hard link counted already
                }
                let size = Int64(s.st_blocks) * 512
                let mtime = TimeInterval(s.st_mtimespec.tv_sec)
                dir.size += size
                dir.nfiles += 1
                dir.files.append(FileEntry(name: entryName(e), size: size, mtime: mtime))
                if dir.files.count >= Scanner.filesKeptPerDir * 3 { trimFiles(dir) }

                if size > bigThreshold || big.count < Scanner.bigFileCount {
                    big.append(BigFile(path: String(cString: e.pointee.fts_path), size: size, mtime: mtime))
                    if big.count >= Scanner.bigFileCount * 2 {
                        big.sort { $0.size > $1.size }
                        big.removeSubrange(Scanner.bigFileCount...)
                        bigThreshold = big.last?.size ?? 0
                    }
                }
                // Online-only cloud files (iCloud, OneDrive, Dropbox…) report their full size but
                // aren't on this disk; reading them would download them. Leave them out.
                if Int64(s.st_size) >= Scanner.twinMinBytes && s.st_flags & UInt32(SF_DATALESS) == 0 {
                    twins.append(TwinCandidate(size: Int64(s.st_size),
                                               path: String(cString: e.pointee.fts_path),
                                               ino: UInt64(s.st_ino),
                                               mtime: Int64(s.st_mtimespec.tv_sec) * 1_000_000_000 + Int64(s.st_mtimespec.tv_nsec)))
                }
                files += 1
                bytes += size
                if files % 2048 == 0 {
                    lock.lock()
                    _progress.files = files; _progress.dirs = dirs; _progress.bytes = bytes
                    lock.unlock()
                }

            default:
                break // symlinks, cycles, unstat-able things: ~no space, skip
            }
        }

        guard let r = result else { throw HogError("Nothing to scan there.") }
        big.sort { $0.size > $1.size }
        if big.count > Scanner.bigFileCount { big.removeSubrange(Scanner.bigFileCount...) }
        r.bigFiles = big
        r.twinPool = twins
        r.regenNodes = regen
        r.skipped = skipped
        r.elapsed = Date().timeIntervalSince(started)
        lock.lock()
        _progress.files = files; _progress.dirs = dirs; _progress.bytes = bytes
        lock.unlock()
        return r
    }
}

/// Quick total of a folder (used for the Trash). Returns nil if unreadable.
func folderSize(_ path: String) -> Int64? {
    var argv: [UnsafeMutablePointer<CChar>?] = [strdup(path), nil]
    defer { free(argv[0]) }
    guard let fts = fts_open(&argv, FTS_PHYSICAL | FTS_XDEV | FTS_NOCHDIR, nil) else { return nil }
    defer { fts_close(fts) }
    var total: Int64 = 0
    var sawAny = false
    while let e = fts_read(fts) {
        let info = Int32(e.pointee.fts_info)
        if info == FTS_DNR && e.pointee.fts_level == 0 { return nil }
        if info == FTS_F, let sp = e.pointee.fts_statp {
            total += Int64(sp.pointee.st_blocks) * 512
        }
        sawAny = true
    }
    return sawAny ? total : nil
}
