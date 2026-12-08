import Foundation
import AppKit
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    enum Phase: Equatable { case idle, scanning, done, failed(String) }
    enum Tab: String, CaseIterable, Identifiable {
        case map, hoard, suspects, twins
        var id: String { rawValue }
        var title: String {
            switch self {
            case .map: return "🗺️ Map"
            case .hoard: return "💰 Treasure Hoard"
            case .suspects: return "🕵️ Suspects"
            case .twins: return "👯 Evil Twins"
            }
        }
    }
    enum TwinState { case idle, hunting(Int, Int), done([TwinGroup]) }

    @Published var phase: Phase = .idle
    @Published var progress = ScanProgress()
    @Published var pathText = "~"
    @Published var tab: Tab = .map
    @Published var currentItem: Item?
    @Published var crumbs: [Item] = []
    @Published var selected: Item?
    @Published var quip = Quips.pick(Quips.idle)
    @Published var freed: Int64 = 0
    @Published var eaten = 0
    @Published var eatenPaths: Set<String> = []
    @Published var suspects: [Suspect] = []
    @Published var hoard: [Item] = []
    @Published var twins: TwinState = .idle
    @Published var trashBytes: Int64?
    @Published var volume: VolumeInfo? = VolumeInfo.current()
    @Published var pendingFeed: Item?
    @Published var toast: String?
    @Published var happyTick = 0

    private(set) var result: ScanResult?
    private var scanner: Scanner?
    private var timer: Timer?
    private var toastTask: Task<Void, Never>?

    var isScanning: Bool { phase == .scanning }

    // MARK: Scanning

    func startScan(_ raw: String? = nil) {
        guard !isScanning else { return }
        let path = raw ?? pathText
        let scanner = Scanner(path: path)
        self.scanner = scanner
        pathText = shortPath(scanner.rootPath)
        phase = .scanning
        progress = ScanProgress()
        selected = nil
        twins = .idle
        say(Quips.pick(Quips.scan))
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        DispatchQueue.global(qos: .userInitiated).async {
            let outcome: Result<(ScanResult, [Suspect], Int64?), Error> = Result {
                let r = try scanner.run()
                return (r, findSuspects(r), folderSize(H(".Trash")))
            }
            Task { @MainActor in self.finish(outcome, scanner: scanner) }
        }
    }

    func cancelScan() { scanner?.cancel() }

    private func tick() {
        guard let s = scanner, isScanning else { return }
        progress = s.progress
        if Int.random(in: 0..<25) == 0 { say(Quips.pick(Quips.scan)) }
    }

    private func finish(_ outcome: Result<(ScanResult, [Suspect], Int64?), Error>, scanner: Scanner) {
        guard scanner === self.scanner else { return }
        timer?.invalidate()
        progress = scanner.progress
        volume = VolumeInfo.current()
        switch outcome {
        case .success(let (r, sus, trash)):
            result = r
            suspects = sus
            trashBytes = trash
            refreshHoard()
            navigate(to: r.rootPath)
            phase = .done
            var msg = "Done! \(fmt(r.root.size)) in \(r.root.nfiles.formatted()) files, sniffed in \(String(format: "%.1f", r.elapsed))s."
            if !r.denied.isEmpty {
                msg += r.denied.count == 1 ? " (1 folder was locked — macOS privacy rules.)"
                                           : " (\(r.denied.count) folders were locked — macOS privacy rules.)"
            }
            say(msg + " Check Suspects for easy snacks.")
            happyTick += 1
        case .failure(let e):
            phase = result == nil ? .failed(e.localizedDescription) : .done
            say("Ack! " + e.localizedDescription)
        }
    }

    // MARK: Navigation

    func navigate(to path: String) {
        guard let r = result, let node = r.index[path] else { return }
        currentItem = itemFor(node, depth: 2)
        var c: [Item] = []
        var n: Node? = node
        while let cur = n {
            c.append(Item.folder(cur, name: cur === r.root ? shortPath(cur.path) : cur.name))
            n = cur.parent
        }
        crumbs = c.reversed()
        selected = nil
    }

    func refreshHoard() {
        hoard = (result?.bigFiles ?? []).prefix(100).map {
            Item.file(path: $0.path, size: $0.size, mtime: $0.mtime)
        }
    }

    // MARK: Feeding

    func feed(_ item: Item) {
        guard item.path != nil, !item.isCrumbs else { return }
        pendingFeed = item
    }

    func spare() {
        pendingFeed = nil
        say(Quips.pick(Quips.spare))
    }

    func confirmFeed() {
        guard let item = pendingFeed, let path = item.path, let r = result else { pendingFeed = nil; return }
        pendingFeed = nil
        if let why = refusalReason(path, in: r) {
            say("Blech, can't eat that: " + why)
            return
        }
        do {
            let putBack = try moveToTrash(path)
            let removed = r.forget(path)
            freed += removed > 0 ? removed : item.size
            eaten += 1
            eatenPaths.insert(path)
            say(Quips.pick(Quips.eat) + " (\(fmt(removed > 0 ? removed : item.size)) → Trash\(putBack ? "" : "; no Put Back for this one"))")
            showToast("🍴 \(item.name) is in the Trash")
            happyTick += 1
            // refresh views
            if selected?.path == path { selected = nil }
            let cur = currentItem?.path ?? r.rootPath
            let target = (cur == path || cur.hasPrefix(path + "/")) ? (path as NSString).deletingLastPathComponent : cur
            navigate(to: target)
            suspects = findSuspects(r)
            refreshHoard()
            if let t = trashBytes { trashBytes = t + removed }
        } catch {
            say("Couldn't move it: \(error.localizedDescription)")
        }
    }

    // MARK: Twins

    func startTwinHunt() {
        guard let r = result else { return }
        if case .hunting = twins { return }
        twins = .hunting(0, 0)
        say("Squinting at files to see which ones look exactly alike…")
        let pool = r.twinPool
        DispatchQueue.global(qos: .userInitiated).async {
            var last = Date.distantPast
            let groups = huntTwins(pool) { checked, total in
                if Date().timeIntervalSince(last) > 0.15 {
                    last = Date()
                    Task { @MainActor in self.twins = .hunting(checked, total) }
                }
            }
            Task { @MainActor in
                self.twins = .done(groups)
                if groups.isEmpty {
                    self.say("No twins over 20 MB! Every file is a unique snowflake. ❄️")
                } else {
                    let wasted = groups.reduce(Int64(0)) { $0 + $1.wasted }
                    self.say("Found \(groups.count) set\(groups.count == 1 ? "" : "s") of twins wasting about \(fmt(wasted)). Keep one of each!")
                }
            }
        }
    }

    // MARK: Misc

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = "Sniff it"
        panel.message = "Which folder should the goblin sniff?"
        panel.directoryURL = URL(fileURLWithPath: expandTilde(pathText))
        if panel.runModal() == .OK, let url = panel.url {
            startScan(url.path)
        }
    }

    func poke() {
        say(Quips.pick(Quips.idle))
        happyTick += 1
    }

    func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        showToast("Copied! Paste it into Terminal.")
    }

    func say(_ s: String) { quip = s }

    func showToast(_ s: String) {
        toastTask?.cancel()
        withAnimation(.spring(duration: 0.3)) { toast = s }
        toastTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            if !Task.isCancelled { withAnimation(.easeIn(duration: 0.25)) { self.toast = nil } }
        }
    }
}
