import Foundation
import AppKit

private let protectedPaths: Set<String> = [
    hogHome, "/", H("Library"), H("Desktop"), H("Documents"), H("Downloads"), H("Pictures"),
    H("Movies"), H("Music"), H("Applications"), H("Public"), H("Library", "Caches"),
    H("Library", "Application Support"), H("Library", "Containers"), H("Library", "Group Containers"),
    H("Library", "Mobile Documents"), H("Library", "CloudStorage"), H(".Trash"), H(".ssh"),
    H(".gnupg"), H("Library", "Keychains"),
]

/// Returns a reason Space Hog refuses to zap `path`, or nil if it's allowed.
func refusalReason(_ path: String?, in scan: ScanResult) -> String? {
    guard let path, !path.isEmpty else { return S.rNothing }
    guard let real = realPath(path) else { return S.rGone }
    let clean = path.count > 1 && path.hasSuffix("/") ? String(path.dropLast()) : path
    if real != clean { return S.rSymlink }
    if protectedPaths.contains(real) { return S.rProtected }
    if real == scan.rootPath { return S.rRoot }
    if !real.hasPrefix(scan.rootPath + "/") { return S.rOutside }
    if real.hasPrefix(H(".Trash") + "/") { return S.rInTrash }
    if real.hasPrefix(H("Library", "Keychains") + "/") || real.hasPrefix(H(".ssh") + "/") {
        return S.rSecrets
    }
    for part in real.split(separator: "/").dropLast() where isPackageName(String(part)) {
        return S.rBundle
    }
    if real.split(separator: "/").count < 3 { return S.rTooHigh }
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
        // Dev hook for screenshots: `--demo-disk USED,TOTAL` in GB shows made-up numbers.
        if let demo = argValue("--demo-disk")?.split(separator: ",").compactMap({ Int64($0) }), demo.count == 2 {
            return VolumeInfo(total: demo[1] * 1_000_000_000, free: (demo[1] - demo[0]) * 1_000_000_000)
        }
        let path = FileManager.default.fileExists(atPath: "/System/Volumes/Data") ? "/System/Volumes/Data" : "/"
        let keys: Set<URLResourceKey> = [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey,
                                         .volumeAvailableCapacityKey]
        guard let v = try? URL(fileURLWithPath: path).resourceValues(forKeys: keys),
              let total = v.volumeTotalCapacity else { return nil }
        let free = v.volumeAvailableCapacityForImportantUsage ?? Int64(v.volumeAvailableCapacity ?? 0)
        return VolumeInfo(total: Int64(total), free: free)
    }
}
