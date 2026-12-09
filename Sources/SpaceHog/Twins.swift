import Foundation
import CryptoKit
import Darwin

struct TwinGroup: Identifiable {
    var id: String { paths.joined(separator: "|") }
    let size: Int64
    /// One path per physical copy (hard links and space-sharing clones collapsed).
    let paths: [String]
    /// Bytes you'd get back by keeping one copy (the cheapest to keep), using APFS's own count of unshared bytes.
    let wasted: Int64
    /// Extra paths that are space-sharing APFS clones of a copy above (zapping them frees nothing).
    let clones: Int
}

/// Lets the UI stop a hunt that's in progress.
final class TwinCancel: @unchecked Sendable {
    private let lock = NSLock()
    private var flag = false
    var isCancelled: Bool { lock.lock(); defer { lock.unlock() }; return flag }
    func cancel() { lock.lock(); flag = true; lock.unlock() }
}

/// Where fingerprints are remembered between hunts.
let twinCachePath = H("Library", "Caches", "io.github.infestacool.SpaceHog", "twin-fingerprints.plist")

/// Find identical files among the large-file pool.
///
/// - Collapses hard links and APFS clones that share all their blocks, so they're never read twice
///   and never counted as wasted space.
/// - Reuses fingerprints remembered from earlier hunts for files whose size, inode and
///   modification time haven't changed.
/// - Otherwise reads the head and tail of each candidate, then reads files that still match
///   side by side, dropping any file the moment it differs from all the others.
/// - Reads bypass the system file cache and use small fixed buffers.
///
/// `progress(bytesRead, bytesToRead)` is called as it goes. Returns nil if cancelled.
func huntTwins(_ pool: [TwinCandidate], cachePath: String? = twinCachePath, cancel: TwinCancel? = nil,
               progress: (Int64, Int64) -> Void) -> [TwinGroup]? {
    // Never download online-only cloud files while hunting: reading one fails at once instead.
    let prevPolicy = getiopolicy_np(IOPOL_TYPE_VFS_MATERIALIZE_DATALESS_FILES, IOPOL_SCOPE_THREAD)
    setiopolicy_np(IOPOL_TYPE_VFS_MATERIALIZE_DATALESS_FILES, IOPOL_SCOPE_THREAD, IOPOL_MATERIALIZE_DATALESS_FILES_OFF)
    defer {
        setiopolicy_np(IOPOL_TYPE_VFS_MATERIALIZE_DATALESS_FILES, IOPOL_SCOPE_THREAD,
                       prevPolicy >= 0 ? prevPolicy : IOPOL_MATERIALIZE_DATALESS_FILES_DEFAULT)
    }

    let cache = FingerprintCache(path: cachePath)
    defer { cache.save() }

    // 1. Same size, more than one physical copy.
    var bySize: [Int64: [TwinCandidate]] = [:]
    for c in pool { bySize[c.size, default: []].append(c) }

    struct Copy { let c: TwinCandidate; let info: BlockInfo; var clones: Int }
    var sizeGroups: [(Int64, [Copy])] = []
    for (size, items) in bySize where Set(items.map(\.ino)).count > 1 {
        var byKey: [String: Copy] = [:]
        var order: [String] = []
        for c in items.sorted(by: { $0.path < $1.path }) {
            let info = blockInfo(c.path)
            let key = info.sharesAll && info.cloneID != 0 ? "c\(info.cloneID)" : "i\(c.ino)"
            if byKey[key] != nil {
                // A hard link (dropped, as before) or a full clone (counted, but never read).
                if info.sharesAll && !key.hasPrefix("i") { byKey[key]!.clones += 1 }
            } else {
                byKey[key] = Copy(c: c, info: info, clones: 0)
                order.append(key)
            }
        }
        if order.count > 1 { sizeGroups.append((size, order.map { byKey[$0]! })) }
    }

    // Progress is measured in bytes actually read.
    var done: Int64 = 0
    var total: Int64 = 0
    for (_, copies) in sizeGroups {
        for cp in copies where cache.quick(cp.c) == nil { total += Int64(2 * quickChunk) }
    }
    progress(0, total)

    // 2. Quick fingerprint: head + tail.
    var quickGroups: [(Int64, [Copy])] = []
    for (size, copies) in sizeGroups {
        var byQuick: [Data: [Copy]] = [:]
        for cp in copies {
            if cancel?.isCancelled == true { return nil }
            let q: Data
            if let hit = cache.quick(cp.c) {
                q = hit
            } else {
                guard let h = quickHash(cp.c.path, size: size) else { continue }
                cache.setQuick(cp.c, h)
                q = h
                done += Int64(2 * quickChunk)
                progress(done, total)
            }
            byQuick[q, default: []].append(cp)
        }
        for g in byQuick.values where g.count > 1 { quickGroups.append((size, g)) }
    }

    // 3. Full comparison. A file is already settled if its full fingerprint is remembered, or if
    //    it was found to differ from every other file in this group (unchanged since) last time.
    struct Plan { let size: Int64; let copies: [Copy]; var fullOf: [String: Data]; var unknown: [Copy] }
    var plans: [Plan] = []
    for (size, copies) in quickGroups {
        var plan = Plan(size: size, copies: copies, fullOf: [:], unknown: [])
        for cp in copies {
            if let f = cache.full(cp.c) {
                plan.fullOf[cp.c.path] = f
            } else if let vs = cache.uniqueVs(cp.c),
                      copies.allSatisfy({ $0.c.path == cp.c.path || vs[$0.c.path] == $0.c.mtime }) {
                continue   // still one of a kind
            } else {
                plan.unknown.append(cp)
            }
        }
        total += size * Int64(plan.unknown.count)
        plans.append(plan)
    }
    progress(done, total)

    var groups: [TwinGroup] = []
    for var plan in plans {
        if cancel?.isCancelled == true { return nil }
        let size = plan.size, copies = plan.copies
        if !plan.unknown.isEmpty {
            // With no remembered fingerprints in the group, a file that differs from every
            // other one can be dropped early. Otherwise each unknown file has to be read in
            // full so it can be matched against the remembered ones.
            let allowDrop = plan.fullOf.isEmpty
            let read = readSideBySide(plan.unknown.map(\.c.path), size: size, allowDrop: allowDrop, cancel: cancel) { n in
                done += n
                progress(done, total)
            }
            guard let read else { return nil }
            for cp in plan.unknown {
                if let f = read.full[cp.c.path] {
                    plan.fullOf[cp.c.path] = f
                    cache.setFull(cp.c, f)
                } else {
                    // Dropped early: remember it differs from the others as they are now.
                    if allowDrop {
                        var vs: [String: Int64] = [:]
                        for o in copies where o.c.path != cp.c.path { vs[o.c.path] = o.c.mtime }
                        cache.setUniqueVs(cp.c, vs)
                    }
                    total -= size - (read.bytesRead[cp.c.path] ?? 0)   // it was read less than in full
                }
            }
            progress(done, total)
        }
        let fullOf = plan.fullOf
        var byFull: [Data: [Copy]] = [:]
        for cp in copies { if let f = fullOf[cp.c.path] { byFull[f, default: []].append(cp) } }
        for same in byFull.values where same.count > 1 {
            // Bytes each physical copy holds on its own. A family of full clones holds one whole
            // copy between them; a file that shares only some blocks holds just its private part.
            let own = same.map { cp -> Int64 in
                if cp.info.sharesAll || !cp.info.mayShare { return size }
                return min(size, cp.info.privateSize ?? size)
            }
            // Keep the copy that holds the least on its own; the rest is what zapping frees.
            let wasted = own.reduce(0, +) - (own.min() ?? 0)
            guard wasted > 0 else { continue }
            groups.append(TwinGroup(size: size, paths: same.map(\.c.path).sorted(), wasted: wasted,
                                    clones: same.reduce(0) { $0 + $1.clones }))
        }
    }
    return groups.sorted { $0.wasted > $1.wasted }
}

// MARK: - Reading

private let quickChunk = 65536

private func openUncached(_ path: String) -> Int32? {
    let fd = open(path, O_RDONLY | O_NOFOLLOW)
    guard fd >= 0 else { return nil }
    // Belt and braces: skip a file that went online-only after the scan.
    var st = stat()
    if fstat(fd, &st) != 0 || st.st_flags & UInt32(SF_DATALESS) != 0 { close(fd); return nil }
    _ = fcntl(fd, F_NOCACHE, 1)   // don't push the user's working set out of the file cache
    return fd
}

private func readFully(_ fd: Int32, _ buf: UnsafeMutableRawPointer, _ count: Int) -> Int {
    var got = 0
    while got < count {
        let r = read(fd, buf + got, count - got)
        if r < 0 { if errno == EINTR { continue }; return -1 }
        if r == 0 { break }
        got += r
    }
    return got
}

private func digestData(_ h: SHA256) -> Data { Data(h.finalize()) }

private func quickHash(_ path: String, size: Int64) -> Data? {
    guard let fd = openUncached(path) else { return nil }
    defer { close(fd) }
    let buf = UnsafeMutableRawPointer.allocate(byteCount: quickChunk, alignment: 16384)
    defer { buf.deallocate() }
    var h = SHA256()
    let head = pread(fd, buf, quickChunk, 0)
    guard head > 0 else { return nil }
    h.update(bufferPointer: UnsafeRawBufferPointer(start: buf, count: head))
    let tailAt = max(Int64(quickChunk), size - Int64(quickChunk))
    if size > Int64(quickChunk) {
        let tail = pread(fd, buf, quickChunk, off_t(tailAt))
        guard tail >= 0 else { return nil }
        h.update(bufferPointer: UnsafeRawBufferPointer(start: buf, count: tail))
    }
    return digestData(h)
}

/// Read several same-size files in lockstep, fingerprinting each one as it goes.
/// With `allowDrop`, a file stops being read as soon as its contents differ from every other file
/// still being read. Returns a full fingerprint for each file read to the end, or nil if cancelled.
private func readSideBySide(_ paths: [String], size: Int64, allowDrop: Bool, cancel: TwinCancel?,
                            onBytes: (Int64) -> Void) -> (full: [String: Data], bytesRead: [String: Int64])? {
    let n = paths.count
    // Keep total buffer memory around 16 MB no matter how many copies there are.
    let chunk = max(64 << 10, min(1 << 20, ((16 << 20) / max(n, 1)) & ~0x3fff))
    var fds: [Int32] = []
    var names: [String] = []
    for p in paths { if let fd = openUncached(p) { fds.append(fd); names.append(p) } }
    defer { fds.forEach { close($0) } }
    let bufs = fds.map { _ in UnsafeMutableRawPointer.allocate(byteCount: chunk, alignment: 16384) }
    defer { bufs.forEach { $0.deallocate() } }
    var hashers = [SHA256](repeating: SHA256(), count: fds.count)
    var bytesRead = [Int64](repeating: 0, count: fds.count)

    // Files still being read, in groups whose contents have matched so far.
    var active: [[Int]] = fds.isEmpty ? [] : [Array(0..<fds.count)]
    if allowDrop && fds.count < 2 { active = [] }
    var offset: Int64 = 0
    while offset < size, !active.isEmpty {
        if cancel?.isCancelled == true { return nil }
        let want = Int(min(Int64(chunk), size - offset))
        var next: [[Int]] = []
        for grp in active {
            var ok: [Int] = []
            for i in grp where readFully(fds[i], bufs[i], want) == want {
                hashers[i].update(bufferPointer: UnsafeRawBufferPointer(start: bufs[i], count: want))
                bytesRead[i] += Int64(want)
                ok.append(i)
            }
            onBytes(Int64(want * grp.count))
            guard allowDrop else { if !ok.isEmpty { next.append(ok) }; continue }
            var parts: [[Int]] = []
            for i in ok {
                if let k = parts.firstIndex(where: { memcmp(bufs[$0[0]], bufs[i], want) == 0 }) {
                    parts[k].append(i)
                } else {
                    parts.append([i])
                }
            }
            next += parts.filter { $0.count > 1 }
        }
        active = next
        offset += Int64(want)
    }
    var out: [String: Data] = [:]
    if offset >= size {
        for grp in active { for i in grp { out[names[i]] = digestData(hashers[i]) } }
    }
    var counts: [String: Int64] = [:]
    for (i, n) in names.enumerated() { counts[n] = bytesRead[i] }
    return (out, counts)
}

// MARK: - APFS clone info

struct BlockInfo {
    var cloneID: UInt64 = 0
    var sharesAll = false
    var mayShare = false
    var privateSize: Int64?
}

/// Ask APFS which blocks a file shares with others (getattrlist extended attributes).
func blockInfo(_ path: String) -> BlockInfo {
    var al = attrlist()
    al.bitmapcount = u_short(ATTR_BIT_MAP_COUNT)
    al.commonattr = attrgroup_t(ATTR_CMN_RETURNED_ATTRS)
    al.forkattr = attrgroup_t(ATTR_CMNEXT_PRIVATESIZE | ATTR_CMNEXT_CLONEID | ATTR_CMNEXT_EXT_FLAGS)
    var buf = [UInt8](repeating: 0, count: 128)
    let rc = getattrlist(path, &al, &buf, buf.count, UInt32(FSOPT_ATTR_CMN_EXTENDED | FSOPT_NOFOLLOW))
    guard rc == 0 else { return BlockInfo() }
    return buf.withUnsafeBytes { b in
        var info = BlockInfo()
        let returned = b.loadUnaligned(fromByteOffset: 4, as: attribute_set_t.self).forkattr
        // Attributes follow in bit order: PRIVATESIZE (0x8), CLONEID (0x100), EXT_FLAGS (0x200).
        var off = 4 + MemoryLayout<attribute_set_t>.size
        if returned & attrgroup_t(ATTR_CMNEXT_PRIVATESIZE) != 0 {
            info.privateSize = b.loadUnaligned(fromByteOffset: off, as: Int64.self); off += 8
        }
        if returned & attrgroup_t(ATTR_CMNEXT_CLONEID) != 0 {
            info.cloneID = b.loadUnaligned(fromByteOffset: off, as: UInt64.self); off += 8
        }
        if returned & attrgroup_t(ATTR_CMNEXT_EXT_FLAGS) != 0 {
            let flags = b.loadUnaligned(fromByteOffset: off, as: UInt64.self)
            info.sharesAll = flags & UInt64(EF_SHARES_ALL_BLOCKS) != 0
            info.mayShare = flags & UInt64(EF_MAY_SHARE_BLOCKS) != 0
        }
        return info
    }
}

// MARK: - Fingerprint cache

/// Fingerprints remembered between hunts, keyed by path and checked against size, inode and
/// modification time. Lives in Library/Caches, so it's safe to delete.
final class FingerprintCache {
    struct Entry: Codable {
        var size: Int64
        var mtime: Int64
        var ino: UInt64
        var quick: Data?
        var full: Data?
        /// Other same-size files (path → mtime) this one was found to differ from.
        var uniqueVs: [String: Int64]?
        var seen: Double
    }
    private struct File: Codable { var version = 1; var entries: [String: Entry] }

    private let path: String?
    private var entries: [String: Entry] = [:]
    private var dirty = false
    private let now = Date().timeIntervalSince1970

    init(path: String?) {
        self.path = path
        guard let path, let data = FileManager.default.contents(atPath: path),
              let file = try? PropertyListDecoder().decode(File.self, from: data), file.version == 1 else { return }
        entries = file.entries
    }

    private func valid(_ c: TwinCandidate) -> Entry? {
        guard var e = entries[c.path], e.size == c.size, e.ino == c.ino, e.mtime == c.mtime else { return nil }
        if now - e.seen > 86_400 { e.seen = now; entries[c.path] = e; dirty = true }
        return e
    }

    func quick(_ c: TwinCandidate) -> Data? { valid(c)?.quick }
    func full(_ c: TwinCandidate) -> Data? { valid(c)?.full }
    func uniqueVs(_ c: TwinCandidate) -> [String: Int64]? { valid(c)?.uniqueVs }

    private func update(_ c: TwinCandidate, _ f: (inout Entry) -> Void) {
        var e = valid(c) ?? Entry(size: c.size, mtime: c.mtime, ino: c.ino, quick: nil, full: nil, uniqueVs: nil, seen: now)
        e.seen = now
        f(&e)
        entries[c.path] = e
        dirty = true
    }
    func setQuick(_ c: TwinCandidate, _ d: Data) { update(c) { $0.quick = d } }
    func setFull(_ c: TwinCandidate, _ d: Data) { update(c) { $0.full = d; $0.uniqueVs = nil } }
    func setUniqueVs(_ c: TwinCandidate, _ vs: [String: Int64]) { update(c) { $0.uniqueVs = vs } }

    func save() {
        guard dirty, let path else { return }
        // Forget files not seen for 90 days, and keep the newest 50,000 at most.
        var kept = entries.filter { now - $0.value.seen < 90 * 86_400 }
        if kept.count > 50_000 {
            kept = Dictionary(uniqueKeysWithValues: kept.sorted { $0.value.seen > $1.value.seen }.prefix(50_000).map { ($0.key, $0.value) })
        }
        let enc = PropertyListEncoder()
        enc.outputFormat = .binary
        guard let data = try? enc.encode(File(entries: kept)) else { return }
        try? FileManager.default.createDirectory(atPath: (path as NSString).deletingLastPathComponent,
                                                 withIntermediateDirectories: true)
        try? data.write(to: URL(fileURLWithPath: path), options: .atomic)
    }
}
