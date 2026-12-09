import Foundation
import AppKit

/// A newer Space Hog release on GitHub.
struct UpdateInfo: Equatable {
    let version: String
    let page: URL
}

/// Checks GitHub for the latest release. The only network request Space Hog makes: it asks for
/// the latest release's version number and sends nothing about you or your files.
enum UpdateChecker {
    static let latestAPI = URL(string: "https://api.github.com/repos/infestacool/Space-Hog/releases/latest")!
    static let releasesPage = URL(string: "https://github.com/infestacool/Space-Hog/releases/latest")!

    /// The running app's version, or nil when running outside an app bundle (e.g. `swift run`).
    /// `--pretend-version X` overrides it for testing.
    static var currentVersion: String? {
        argValue("--pretend-version") ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    }

    enum Outcome { case newer(UpdateInfo), upToDate(String), failed }

    static func check() async -> Outcome {
        if let fake = argValue("--fake-update") {   // screenshots and UI testing
            return .newer(UpdateInfo(version: fake, page: releasesPage))
        }
        guard let current = currentVersion else { return .failed }
        var req = URLRequest(url: latestAPI, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        req.setValue("SpaceHog/\(current)", forHTTPHeaderField: "User-Agent")
        let config = URLSessionConfiguration.ephemeral   // no cookies, no cache on disk
        config.httpCookieStorage = nil
        config.urlCache = nil
        do {
            let (data, resp) = try await URLSession(configuration: config).data(for: req)
            guard (resp as? HTTPURLResponse)?.statusCode == 200 else { return .failed }
            struct Release: Decodable { let tag_name: String; let html_url: String; let draft: Bool?; let prerelease: Bool? }
            let r = try JSONDecoder().decode(Release.self, from: data)
            guard r.draft != true, r.prerelease != true else { return .upToDate(current) }
            let latest = r.tag_name.hasPrefix("v") ? String(r.tag_name.dropFirst()) : r.tag_name
            guard isVersion(latest, newerThan: current) else { return .upToDate(current) }
            // Only ever send people to this repository's release pages.
            let page = URL(string: r.html_url).flatMap {
                $0.host == "github.com" && $0.path.hasPrefix("/infestacool/Space-Hog/releases/") ? $0 : nil
            } ?? releasesPage
            return .newer(UpdateInfo(version: latest, page: page))
        } catch {
            return .failed
        }
    }

    /// Compares dotted version numbers: 2.10.0 > 2.9.1, 2.1 == 2.1.0.
    static func isVersion(_ a: String, newerThan b: String) -> Bool {
        func parts(_ s: String) -> [Int] {
            s.split(separator: ".").map { Int($0.prefix { $0.isNumber }) ?? 0 }
        }
        let x = parts(a), y = parts(b)
        for i in 0..<max(x.count, y.count) {
            let p = i < x.count ? x[i] : 0, q = i < y.count ? y[i] : 0
            if p != q { return p > q }
        }
        return false
    }
}

extension AppModel {
    static let checkUpdatesKey = "checkForUpdates"
    static let skippedVersionKey = "skippedUpdateVersion"

    /// At launch: check quietly, and only show something if there's a newer version.
    func launchUpdateCheck() async {
        let fake = argValue("--fake-update") != nil
        guard fake || (!isAutomation && !isTestHome) else { return }
        guard fake || UserDefaults.standard.object(forKey: Self.checkUpdatesKey) as? Bool ?? true else { return }
        guard case .newer(let info) = await UpdateChecker.check() else { return }
        guard fake || UserDefaults.standard.string(forKey: Self.skippedVersionKey) != info.version else { return }
        update = info
        if phase == .idle { say(S.updateQuip(info.version)) }
    }

    /// From the menu: always report the result.
    func checkForUpdatesNow() async {
        switch await UpdateChecker.check() {
        case .newer(let info):
            update = info
            presentUpdate()
        case .upToDate(let v):
            update = nil
            alert(S.updateNoneTitle, S.updateNoneBody(v))
        case .failed:
            alert(S.updateFailedTitle, S.updateFailedBody)
        }
    }

    func presentUpdate() {
        guard let info = update else { return }
        let a = NSAlert()
        a.messageText = S.updateTitle(info.version)
        a.informativeText = S.updateBody(info.version, UpdateChecker.currentVersion ?? "?")
        a.addButton(withTitle: S.updateDownload)
        a.addButton(withTitle: S.updateLater)
        a.addButton(withTitle: S.updateSkip)
        switch a.runModal() {
        case .alertFirstButtonReturn:
            NSWorkspace.shared.open(info.page)
        case .alertThirdButtonReturn:
            UserDefaults.standard.set(info.version, forKey: Self.skippedVersionKey)
            update = nil
        default:
            break
        }
    }

    private func alert(_ title: String, _ body: String) {
        let a = NSAlert()
        a.messageText = title
        a.informativeText = body
        a.runModal()
    }
}
