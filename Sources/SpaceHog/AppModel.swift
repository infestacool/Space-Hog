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
            case .map: return S.tabMap
            case .hoard: return S.tabHoard
            case .suspects: return S.tabSuspects
            case .twins: return S.tabTwins
            }
        }
    }
    enum TwinState { case idle, hunting(Int64, Int64), done([TwinGroup]) }

    @Published var phase: Phase = .idle
    @Published var progress = ScanProgress()
    @Published var pathText = "~"
    @Published var tab: Tab = .map
    @Published var currentItem: Item?
    @Published var crumbs: [Item] = []
    @Published var selected: Item?
    @Published var quip = Quips.pick(S.quipsIdle)
    @Published var freed: Int64 = 0
    @Published var eaten = 0
    @Published var eatenPaths: Set<String> = []
    @Published var suspects: [Suspect] = []
    @Published var hoard: [Item] = []
    @Published var twins: TwinState = .idle
    private var twinCancel: TwinCancel?
    @Published var trashBytes: Int64?
    @Published var volume: VolumeInfo? = VolumeInfo.current()
    @Published var pendingFeed: Item?
    @Published var toast: String?
    @Published var happyTick = 0
    @Published var hasFullDiskAccess = checkFullDiskAccess()
    @Published var update: UpdateInfo?
    @Published var showOnboarding = false
    @Published var showExcludes = false
    @Published var excludes: [String] = [] {
        didSet { if !isAutomation { UserDefaults.standard.set(excludes, forKey: "excludes") } }
    }

    /// Running under the screenshot harness: don't touch saved settings.
    let isAutomation = argValue("--snapshot-dir") != nil

    init() {
        if isAutomation {
            excludes = CommandLine.arguments.indices
                .filter { CommandLine.arguments[$0] == "--exclude" && $0 + 1 < CommandLine.arguments.count }
                .map { realPath(expandTilde(CommandLine.arguments[$0 + 1])) ?? CommandLine.arguments[$0 + 1] }
            showOnboarding = CommandLine.arguments.contains("--onboarding")
        } else {
            excludes = UserDefaults.standard.stringArray(forKey: "excludes") ?? []
            showOnboarding = !hasFullDiskAccess && !isTestHome
        }
    }

    private(set) var result: ScanResult?
    private var scanner: Scanner?
    private var timer: Timer?
    private var toastTask: Task<Void, Never>?

    var isScanning: Bool { phase == .scanning }

    // MARK: Scanning

    func startScan(_ raw: String? = nil) {
        guard !isScanning else { return }
        let path = raw ?? pathText
        let scanner = Scanner(path: path, excludes: Set(excludes))
        showOnboarding = false
        self.scanner = scanner
        pathText = shortPath(scanner.rootPath)
        phase = .scanning
        progress = ScanProgress()
        selected = nil
        twinCancel?.cancel(); twinCancel = nil
        twins = .idle
        say(Quips.pick(S.quipsScan))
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
        if Int.random(in: 0..<25) == 0 { say(Quips.pick(S.quipsScan)) }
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
            var msg = S.doneMsg(fmt(r.root.size), r.root.nfiles, r.elapsed)
            if !r.skipped.isEmpty { msg += S.skippedMsg(r.skipped.count) }
            if !r.denied.isEmpty { msg += S.lockedMsg(r.denied.count) }
            say(msg + S.doneHint)
            happyTick += 1
        case .failure(let e):
            phase = result == nil ? .failed(e.localizedDescription) : .done
            say(S.failPrefix + e.localizedDescription)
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
        say(Quips.pick(S.quipsSpare))
    }

    func confirmFeed() {
        guard let item = pendingFeed, let path = item.path, let r = result else { pendingFeed = nil; return }
        pendingFeed = nil
        if let why = refusalReason(path, in: r) {
            say(S.refusedPrefix + why)
            return
        }
        do {
            let putBack = try moveToTrash(path)
            let removed = r.forget(path)
            freed += removed > 0 ? removed : item.size
            eaten += 1
            eatenPaths.insert(path)
            say(Quips.pick(S.quipsEat) + S.ateTail(fmt(removed > 0 ? removed : item.size), putBack))
            showToast(S.toastAte(item.name))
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
            say(S.moveFailed + error.localizedDescription)
        }
    }

    // MARK: Excluded folders

    func canExclude(_ item: Item) -> Bool {
        guard item.isDir, let p = item.path else { return false }
        return p != result?.rootPath && !excludes.contains(p)
    }

    /// Exclude a folder from future scans and hide it from the current results.
    func exclude(_ item: Item) {
        guard canExclude(item), let p = item.path else { return }
        excludes.append(p)
        if let r = result {
            r.forget(p)
            if selected?.path == p { selected = nil }
            let cur = currentItem?.path ?? r.rootPath
            navigate(to: (cur == p || cur.hasPrefix(p + "/")) ? (p as NSString).deletingLastPathComponent : cur)
            suspects = findSuspects(r)
            refreshHoard()
        }
        showToast(S.toastExcluded(item.name))
    }

    func addExcludes() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = true
        panel.prompt = S.excludePrompt
        panel.message = S.excludeMessage
        panel.directoryURL = URL(fileURLWithPath: hogHome)
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            let p = realPath(url.path) ?? url.path
            if !excludes.contains(p) { excludes.append(p) }
        }
    }

    func removeExclude(_ path: String) {
        excludes.removeAll { $0 == path }
    }

    // MARK: Full Disk Access

    func refreshFullDiskAccess() {
        let now = checkFullDiskAccess()
        if now != hasFullDiskAccess { hasFullDiskAccess = now }
    }

    func openFullDiskAccessSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
    }

    var appBundlePath: String { Bundle.main.bundlePath }
    var isInApplications: Bool { appBundlePath.hasPrefix("/Applications/") }

    /// Quit and start again, so macOS applies the new permission.
    func relaunch() {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", "sleep 1; /usr/bin/open \"$0\"", appBundlePath]
        try? p.run()
        NSApp.terminate(nil)
    }

    // MARK: Twins

    func startTwinHunt() {
        guard let r = result else { return }
        if case .hunting = twins { return }
        let cancel = TwinCancel()
        twinCancel = cancel
        twins = .hunting(0, 0)
        say(S.twinsStartMsg)
        let pool = r.twinPool
        // Utility priority: a long hunt shouldn't make the rest of the Mac sluggish.
        DispatchQueue.global(qos: .utility).async {
            var last = Date.distantPast
            let found = huntTwins(pool, cancel: cancel) { done, total in
                if Date().timeIntervalSince(last) > 0.15 {
                    last = Date()
                    Task { @MainActor in
                        guard self.twinCancel === cancel else { return }
                        self.twins = .hunting(done, total)
                    }
                }
            }
            Task { @MainActor in
                guard self.twinCancel === cancel, let groups = found else { return }
                self.twinCancel = nil
                self.twins = .done(groups)
                if groups.isEmpty {
                    self.say(S.twinsNoneMsg)
                } else {
                    let wasted = groups.reduce(Int64(0)) { $0 + $1.wasted }
                    self.say(S.twinsFoundMsg(groups.count, fmt(wasted)))
                }
            }
        }
    }

    func cancelTwinHunt() {
        guard let c = twinCancel else { return }
        c.cancel()
        twinCancel = nil
        twins = .idle
        say(S.twinsCancelMsg)
    }

    // MARK: Misc

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = S.pickPrompt
        panel.message = S.pickMessage
        panel.directoryURL = URL(fileURLWithPath: expandTilde(pathText))
        if panel.runModal() == .OK, let url = panel.url {
            startScan(url.path)
        }
    }

    func poke() {
        say(Quips.pick(S.quipsIdle))
        happyTick += 1
    }

    func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        showToast(S.toastCopied)
    }

    func say(_ s: String) { quip = s }

    /// Called when the skin changes: refresh anything that captured the old skin's words.
    func reskin() {
        say(Quips.pick(isScanning ? S.quipsScan : S.quipsIdle))
        if let p = currentItem?.path { let sel = selected; navigate(to: p); selected = sel }
        if let r = result { suspects = findSuspects(r) }
    }

    func showToast(_ s: String) {
        toastTask?.cancel()
        withAnimation(.spring(duration: 0.3)) { toast = s }
        toastTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            if !Task.isCancelled { withAnimation(.easeIn(duration: 0.25)) { self.toast = nil } }
        }
    }
}
