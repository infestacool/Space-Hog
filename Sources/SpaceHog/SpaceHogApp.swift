import SwiftUI
import AppKit

@main
@MainActor
enum Entry {
    static func main() {
        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "--render-icon"), i + 1 < args.count {
            exit(renderIcon(to: args[i + 1]) ? 0 : 1)
        }
        if let i = args.firstIndex(of: "--selftest"), i + 1 < args.count {
            exit(runSelfTest(args[i + 1], eat: argValue("--selftest-eat")) ? 0 : 1)
        }
        if args.contains("--check-updates") {   // print the update check result and exit
            let done = DispatchSemaphore(value: 0)
            Task.detached {
                switch await UpdateChecker.check() {
                case .newer(let u): print("newer: \(u.version) \(u.page)")
                case .upToDate(let v): print("up to date: \(v)")
                case .failed: print("failed")
                }
                done.signal()
            }
            done.wait()
            exit(0)
        }
        migrateOldSettings()
        SpaceHogApp.main()
    }
}

func argValue(_ flag: String) -> String? {
    let a = CommandLine.arguments
    guard let i = a.firstIndex(of: flag), i + 1 < a.count else { return nil }
    return a[i + 1]
}

/// Apply "dark" (default), "light" or "system" to the whole app.
@MainActor
func applyAppearance(_ value: String) {
    switch value {
    case "light": NSApplication.shared.appearance = NSAppearance(named: .aqua)
    case "system": NSApplication.shared.appearance = nil
    default: NSApplication.shared.appearance = NSAppearance(named: .darkAqua)
    }
}

/// One-time import of excluded folders and appearance from the app's old name (Disk Goblin).
func migrateOldSettings() {
    let d = UserDefaults.standard
    guard !d.bool(forKey: "migratedFromDiskGoblin"),
          let old = UserDefaults(suiteName: "io.github.infestacool.DiskGoblin") else { return }
    d.set(true, forKey: "migratedFromDiskGoblin")
    if d.object(forKey: "excludes") == nil, let ex = old.stringArray(forKey: "excludes"), !ex.isEmpty {
        d.set(ex, forKey: "excludes")
    }
    if d.object(forKey: "appearance") == nil, let ap = old.string(forKey: "appearance") {
        d.set(ap, forKey: "appearance")
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

struct SpaceHogApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var model = AppModel()
    @AppStorage("appearance") private var appearance = "dark"

    init() {
        let forced = CommandLine.arguments.contains("--light") ? "light" : nil
        applyAppearance(forced ?? UserDefaults.standard.string(forKey: "appearance") ?? "dark")
    }

    var body: some Scene {
        Window(S.appName, id: "main") {
            ContentView()
                .environmentObject(model)
                .onChange(of: appearance) { _, new in applyAppearance(new) }
                .task { await model.runAutomationIfRequested() }
                .task { await model.launchUpdateCheck() }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1220, height: 900)
        .commands {
            CommandGroup(after: .appInfo) {
                Button(S.menuCheckUpdates) { Task { await model.checkForUpdatesNow() } }
            }
            CommandGroup(replacing: .newItem) {
                Button(S.menuScanHome) { model.startScan("~") }
                    .keyboardShortcut("n")
                    .disabled(model.isScanning)
                Button(S.menuScanFolder) { model.chooseFolder() }
                    .keyboardShortcut("o")
                    .disabled(model.isScanning)
            }
            CommandMenu(S.menuName) {
                Button(S.menuFDA) { model.showOnboarding = true }
                Button(S.menuExcludes) { model.showExcludes = true }
                    .keyboardShortcut("e", modifiers: [.command, .shift])
            }
            CommandGroup(after: .toolbar) {
                Picker("Appearance", selection: $appearance) {
                    Text("Deep Space (Default)").tag("dark")
                    Text("Sunny").tag("light")
                    Text("Match System").tag("system")
                }
                Divider()
            }
        }

        Settings {
            SettingsView()
        }
    }
}

struct SettingsView: View {
    @AppStorage("appearance") private var appearance = "dark"
    @AppStorage(AppModel.checkUpdatesKey) private var checkUpdates = true
    var body: some View {
        Form {
            Picker("Appearance", selection: $appearance) {
                Text("Deep Space (Default)").tag("dark")
                Text("Sunny").tag("light")
                Text("Match System").tag("system")
            }
            .pickerStyle(.radioGroup)
            Text("Deep Space is dark. Sunny is the light theme, with the sun out.")
                .font(.caption).foregroundStyle(.secondary)
            Divider().padding(.vertical, 6)
            Toggle(S.settingsCheckUpdates, isOn: $checkUpdates)
            Text(S.settingsUpdatesNote)
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 360)
    }
}
