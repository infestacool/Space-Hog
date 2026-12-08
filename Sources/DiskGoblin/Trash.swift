import Foundation
import AppKit

private let protectedPaths: Set<String> = [
    goblinHome, "/", H("Library"), H("Desktop"), H("Documents"), H("Downloads"), H("Pictures"),
    H("Movies"), H("Music"), H("Applications"), H("Public"), H("Library", "Caches"),
    H("Library", "Application Support"), H("Library", "Containers"), H("Library", "Group Containers"),
    H("Library", "Mobile Documents"), H("Library", "CloudStorage"), H(".Trash"), H(".ssh"),
    H(".gnupg"), H("Library", "Keychains"),
]

/// Returns a reason the goblin refuses to eat `path`, or nil if it's allowed.
func refusalReason(_ path: String?, in scan: ScanResult) -> String? {
    guard let path, !path.isEmpty else { return "there's nothing there to eat" }
    guard let real = realPath(path) else { return "it's already gone" }
    let clean = path.count > 1 && path.hasSuffix("/") ? String(path.dropLast()) : path
    if real != clean { return "that path looks funny (a symlink?) — the goblin refuses" }
    if protectedPaths.contains(real) { return "that's a load-bearing folder. The goblin won't eat it." }
    if real == scan.rootPath { return "can't eat the very thing you scanned, silly" }
    if !real.hasPrefix(scan.rootPath + "/") { return "that's outside the scanned area" }
    if real.hasPrefix(H(".Trash") + "/") { return "it's already in the Trash — empty the Trash in Finder" }
    if real.hasPrefix(H("Library", "Keychains") + "/") || real.hasPrefix(H(".ssh") + "/") {
        return "secrets live there. Absolutely not."
    }
    for part in real.split(separator: "/").dropLast() where isPackageName(String(part)) {
        return "that's inside an app/library bundle — removing bits can break it"
    }
    if real.split(separator: "/").count < 3 { return "too close to the root of your disk" }
    return nil
}

/// Move to the Trash. Returns true when the macOS Trash was used (so Put Back works).
func moveToTrash(_ path: String) throws -> Bool {
    if isTestHome {
        // Fake home for testing: never touch the real Trash.
        let trash = H(".Trash")
        try FileManager.default.createDirectory(atPath: trash, withIntermediateDirectories: true)
        var dest = trash + "/" + (path as NSString).lastPathComponent
        var i = 2
        while FileManager.default.fileExists(atPath: dest) {
            dest = trash + "/" + (path as NSString).lastPathComponent + " \(i)"
            i += 1
        }
        try FileManager.default.moveItem(atPath: path, toPath: dest)
        return false
    }
    try FileManager.default.trashItem(at: URL(fileURLWithPath: path), resultingItemURL: nil)
    return true
}

/// True when this app can read TCC-protected places (i.e. has Full Disk Access).
func checkFullDiskAccess() -> Bool {
    let realHome = NSHomeDirectory()
    for probe in ["/Library/Application Support/com.apple.TCC/TCC.db",
                  realHome + "/Library/Application Support/com.apple.TCC/TCC.db"] {
        let fd = open(probe, O_RDONLY)
        if fd >= 0 { close(fd); return true }
    }
    return (try? FileManager.default.contentsOfDirectory(atPath: realHome + "/Library/Safari")) != nil
}

func revealInFinder(_ path: String?) {
    guard let path else { return }
    NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
}

struct VolumeInfo {
    let total: Int64
    let free: Int64
    var used: Int64 { total - free }
    var fraction: Double { total > 0 ? Double(used) / Double(total) : 0 }

    static func current() -> VolumeInfo? {
        let path = FileManager.default.fileExists(atPath: "/System/Volumes/Data") ? "/System/Volumes/Data" : "/"
        let keys: Set<URLResourceKey> = [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey,
                                         .volumeAvailableCapacityKey]
        guard let v = try? URL(fileURLWithPath: path).resourceValues(forKeys: keys),
              let total = v.volumeTotalCapacity else { return nil }
        let free = v.volumeAvailableCapacityForImportantUsage ?? Int64(v.volumeAvailableCapacity ?? 0)
        return VolumeInfo(total: Int64(total), free: free)
    }
}
