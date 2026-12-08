import Foundation
import CryptoKit

struct TwinGroup: Identifiable {
    var id: String { paths.joined(separator: "|") }
    let size: Int64
    let paths: [String]
    var wasted: Int64 { size * Int64(paths.count - 1) }
}

/// Find identical files among the large-file pool. `progress(checked, total)` is called as it goes.
func huntTwins(_ pool: [TwinCandidate], progress: (Int, Int) -> Void) -> [TwinGroup] {
    var bySize: [Int64: [TwinCandidate]] = [:]
    for c in pool { bySize[c.size, default: []].append(c) }
    let candidates = bySize.filter { Set($0.value.map(\.ino)).count > 1 }
    let total = candidates.values.reduce(0) { $0 + $1.count }
    var checked = 0
    var groups: [TwinGroup] = []

    for (size, items) in candidates {
        var quick: [String: [String]] = [:]
        var seenIno = Set<UInt64>()
        for c in items {
            checked += 1
            progress(checked, total)
            guard seenIno.insert(c.ino).inserted, let h = quickHash(c.path) else { continue }
            quick[h, default: []].append(c.path)
        }
        for paths in quick.values where paths.count > 1 {
            var full: [String: [String]] = [:]
            for p in paths { if let h = fullHash(p) { full[h, default: []].append(p) } }
            for same in full.values where same.count > 1 {
                groups.append(TwinGroup(size: size, paths: same.sorted()))
            }
        }
    }
    return groups.sorted { $0.wasted > $1.wasted }
}

private func quickHash(_ path: String, chunk: Int = 65536) -> String? {
    guard let fh = FileHandle(forReadingAtPath: path) else { return nil }
    defer { try? fh.close() }
    var h = SHA256()
    do {
        if let head = try fh.read(upToCount: chunk) { h.update(data: head) }
        let end = try fh.seekToEnd()
        if end > UInt64(chunk) {
            try fh.seek(toOffset: max(UInt64(chunk), end - UInt64(chunk)))
            if let tail = try fh.read(upToCount: chunk) { h.update(data: tail) }
        }
    } catch { return nil }
    return h.finalize().map { String(format: "%02x", $0) }.joined()
}

private func fullHash(_ path: String) -> String? {
    guard let fh = FileHandle(forReadingAtPath: path) else { return nil }
    defer { try? fh.close() }
    var h = SHA256()
    do {
        while let block = try fh.read(upToCount: 1 << 20), !block.isEmpty {
            h.update(data: block)
        }
    } catch { return nil }
    return h.finalize().map { String(format: "%02x", $0) }.joined()
}
