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
        DiskGoblinApp.main()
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

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

struct DiskGoblinApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var model = AppModel()
    @AppStorage("appearance") private var appearance = "dark"

    init() {
        let forced = CommandLine.arguments.contains("--light") ? "light" : nil
        applyAppearance(forced ?? UserDefaults.standard.string(forKey: "appearance") ?? "dark")
    }

    var body: some Scene {
        Window("Disk Goblin", id: "main") {
            ContentView()
                .environmentObject(model)
                .onChange(of: appearance) { _, new in applyAppearance(new) }
                .task { await model.runAutomationIfRequested() }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1220, height: 900)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Sniff Home Folder") { model.startScan("~") }
                    .keyboardShortcut("n")
                    .disabled(model.isScanning)
                Button("Sniff Folder…") { model.chooseFolder() }
                    .keyboardShortcut("o")
                    .disabled(model.isScanning)
            }
            CommandMenu("Goblin") {
                Button("Set Up Full Disk Access…") { model.showOnboarding = true }
                Button("Excluded Folders…") { model.showExcludes = true }
                    .keyboardShortcut("e", modifiers: [.command, .shift])
            }
            CommandGroup(after: .toolbar) {
                Picker("Appearance", selection: $appearance) {
                    Text("Dark (Goblin Default)").tag("dark")
                    Text("Light").tag("light")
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
    var body: some View {
        Form {
            Picker("Appearance", selection: $appearance) {
                Text("Dark (Goblin Default)").tag("dark")
                Text("Light").tag("light")
                Text("Match System").tag("system")
            }
            .pickerStyle(.radioGroup)
            Text("Goblins prefer the dark. You do you.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 360)
    }
}
