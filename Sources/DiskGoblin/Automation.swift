import SwiftUI
import AppKit

// Developer hooks used by scripts/ to render the icon, smoke-test the engine
// headlessly, and screenshot the app's own window. None of these run in normal use.

@MainActor
func renderIcon(to path: String) -> Bool {
    let skin = argValue("--skin").flatMap(Skin.init(rawValue:)) ?? .spaceHog
    let renderer = ImageRenderer(content: AppIconArt(skin: skin))
    renderer.scale = 1
    guard let cg = renderer.cgImage,
          let png = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:]) else { return false }
    return (try? png.write(to: URL(fileURLWithPath: path))) != nil
}

func runSelfTest(_ dir: String, eat: String?) -> Bool {
    do {
        let excl = CommandLine.arguments.indices
            .filter { CommandLine.arguments[$0] == "--exclude" && $0 + 1 < CommandLine.arguments.count }
            .map { realPath(expandTilde(CommandLine.arguments[$0 + 1])) ?? CommandLine.arguments[$0 + 1] }
        let r = try Scanner(path: dir, excludes: Set(excl)).run()
        print("full disk access: \(checkFullDiskAccess())")
        print("skipped (excluded): \(r.skipped.map(shortPath))")
        print("root \(r.rootPath): \(fmt(r.root.size)) in \(r.root.nfiles) files, \(r.index.count) folders, \(String(format: "%.2f", r.elapsed))s")
        print("denied: \(r.denied.map(shortPath))")
        for c in itemFor(r.root, depth: 1).children.prefix(8) { print("  \(c.isDir ? "📁" : "📄") \(c.name) \(fmt(c.size))") }
        print("biggest: " + r.bigFiles.prefix(3).map { "\(shortPath($0.path)) \(fmt($0.size))" }.joined(separator: ", "))
        print("suspects:")
        for s in findSuspects(r) { print("  [\(s.safety.rawValue)] \(s.title) \(fmt(s.size)) items=\(s.items.count) whole=\(s.whole) nested=\(s.nested)") }
        let twins = huntTwins(r.twinPool) { _, _ in }
        print("twins: " + twins.map { "\($0.paths.map(shortPath)) \(fmt($0.size))" }.joined(separator: "; "))
        print("guards:")
        for p in [r.rootPath, goblinHome, H("Documents"), "/etc/hosts", H("Downloads") + "/../Documents",
                  H("Downloads", "nope.dmg"), H("Applications", "Fake.app", "Contents", "MacOS", "x")] {
            print("  \(shortPath(p)) → \(refusalReason(p, in: r) ?? "ALLOWED")")
        }
        if let eat {
            let p = expandTilde(eat)
            if let why = refusalReason(p, in: r) { print("eat refused: \(why)"); return false }
            let before = r.root.size
            let putBack = try moveToTrash(p)
            let removed = r.forget(p)
            print("ate \(shortPath(p)): removed \(fmt(removed)), root \(fmt(before)) → \(fmt(r.root.size)), putBack=\(putBack)")
        }
        return true
    } catch {
        print("error: \(error.localizedDescription)")
        return false
    }
}

extension AppModel {
    /// `--snapshot-dir DIR [--scan PATH] [--light] [--eat]` : scan, screenshot every tab, quit.
    func runAutomationIfRequested() async {
        guard let dir = argValue("--snapshot-dir") else { return }
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        func wait(_ s: Double) async { try? await Task.sleep(nanoseconds: UInt64(s * 1_000_000_000)) }
        func snap(_ name: String) {
            guard let win = NSApp.windows.first(where: { $0.isVisible && $0.sheetParent == nil && $0.contentView != nil })
            else { return }
            let target = win.attachedSheet ?? win
            guard let view = target.contentView?.superview ?? target.contentView,
                  let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
            view.cacheDisplay(in: view.bounds, to: rep)
            if let png = rep.representation(using: .png, properties: [:]) {
                try? png.write(to: URL(fileURLWithPath: dir + "/" + name + ".png"))
            }
        }

        await wait(1.0)
        if showOnboarding {
            snap("0-onboarding")
            showExcludes = true; await wait(0.8); snap("0-excludes"); showExcludes = false
            await wait(0.5)
            showOnboarding = false
            await wait(0.4)
        }
        snap("0-idle")
        startScan(argValue("--scan") ?? "~")
        await wait(0.05)
        snap("1-scanning")
        while isScanning { await wait(0.1) }
        await wait(0.8)
        snap("2-map")
        tab = .hoard; await wait(0.6); snap("3-hoard")
        tab = .suspects; await wait(0.6); snap("4-suspects")
        tab = .map; selected = hoard.first; await wait(0.6); snap("5-map-selected")
        tab = .twins; startTwinHunt()
        while case .hunting = twins { await wait(0.1) }
        await wait(0.6); snap("6-twins")
        if CommandLine.arguments.contains("--eat"), let victim = hoard.first(where: { $0.name.hasSuffix(".dmg") }) ?? hoard.last {
            tab = .map
            feed(victim); await wait(1.0); snap("7-feed-sheet")
            confirmFeed(); await wait(0.8); snap("8-after-feed")
        }
        if let other = argValue("--then-skin") {
            // Exercise the live theme switch the Settings picker uses.
            tab = .map
            switchSkin(to: other, model: self)
            await wait(1.2); snap("9-switched")
            UserDefaults.standard.removeObject(forKey: "skin")
        }
        NSApp.terminate(nil)
    }
}
