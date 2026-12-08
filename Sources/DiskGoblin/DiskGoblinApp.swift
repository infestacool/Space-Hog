import SwiftUI
import AppKit

@main
@MainActor
enum Entry {
    static func main() {
        let args = CommandLine.arguments
        // Dev hook: preview a skin without saving it.
        if let v = argValue("--skin"), let sk = Skin(rawValue: v) { Skin.current = sk }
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
        applyDockIcon()
        NSApp.activate(ignoringOtherApps: true)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

/// The bundle icon is Space Hog's; swap the Dock icon when the classic skin is on.
@MainActor
func applyDockIcon() {
    guard Skin.current == .goblin else { NSApp.applicationIconImage = nil; return }
    let r = ImageRenderer(content: AppIconArt(skin: .goblin).frame(width: 1024, height: 1024))
    r.scale = 0.5
    NSApp.applicationIconImage = r.nsImage
}

/// Switch skins everywhere: words, colors, menus, Dock icon.
@MainActor
func switchSkin(to raw: String, model: AppModel?) {
    guard let new = Skin(rawValue: raw), new != Skin.current else { return }
    Skin.current = new
    UserDefaults.standard.set(raw, forKey: "skin")
    applyDockIcon()
    model?.reskin()
}

/// Lets the Settings window reach the main model.
@MainActor
enum Shared { static weak var model: AppModel? }

struct DiskGoblinApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var model = AppModel()
    @AppStorage("appearance") private var appearance = "dark"
    @AppStorage("skin") private var skin = Skin.spaceHog.rawValue

    init() {
        let forced = CommandLine.arguments.contains("--light") ? "light" : nil
        applyAppearance(forced ?? UserDefaults.standard.string(forKey: "appearance") ?? "dark")
    }

    private var copy: Copy {
        // Read `skin` so menus refresh when it changes.
        _ = skin
        return S
    }

    var body: some Scene {
        Window(copy.appName, id: "main") {
            ContentView()
                .id("\(skin)|\(Skin.current.rawValue)")
                .environmentObject(model)
                .onAppear { Shared.model = model }
                .onChange(of: appearance) { _, new in applyAppearance(new) }
                .onChange(of: skin) { _, new in switchSkin(to: new, model: model) }
                .task { await model.runAutomationIfRequested() }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1220, height: 900)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button(copy.menuScanHome) { model.startScan("~") }
                    .keyboardShortcut("n")
                    .disabled(model.isScanning)
                Button(copy.menuScanFolder) { model.chooseFolder() }
                    .keyboardShortcut("o")
                    .disabled(model.isScanning)
            }
            CommandMenu(copy.menuName) {
                Button(copy.menuFDA) { model.showOnboarding = true }
                Button(copy.menuExcludes) { model.showExcludes = true }
                    .keyboardShortcut("e", modifiers: [.command, .shift])
            }
            CommandGroup(after: .toolbar) {
                Picker("Theme", selection: skinBinding) {
                    ForEach(Skin.allCases) { Text($0.themeName).tag($0.rawValue) }
                }
                Picker("Appearance", selection: $appearance) {
                    Text("Dark (Default)").tag("dark")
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

    /// Update the skin before SwiftUI re-renders, so the rebuilt views read the new one.
    private var skinBinding: Binding<String> {
        Binding(get: { skin }, set: { new in switchSkin(to: new, model: model); skin = new })
    }
}

extension Skin {
    var themeName: String {
        switch self {
        case .spaceHog: return "Space Hog (1950s sci-fi)"
        case .goblin: return "Disk Goblin (classic)"
        }
    }
}

struct SettingsView: View {
    @AppStorage("appearance") private var appearance = "dark"
    @AppStorage("skin") private var skin = Skin.spaceHog.rawValue

    var body: some View {
        Form {
            Picker("Theme", selection: Binding(get: { skin }, set: { new in
                switchSkin(to: new, model: Shared.model); skin = new
            })) {
                ForEach(Skin.allCases) { Text($0.themeName).tag($0.rawValue) }
            }
            .pickerStyle(.radioGroup)
            Text(skin == Skin.spaceHog.rawValue
                 ? "Atomic-age rocket console, ray gun included. The default."
                 : "The original hungry goblin, cozy and green.")
                .font(.caption).foregroundStyle(.secondary)
                .padding(.bottom, 8)
            Picker("Appearance", selection: $appearance) {
                Text("Dark (Default)").tag("dark")
                Text("Light").tag("light")
                Text("Match System").tag("system")
            }
            .pickerStyle(.radioGroup)
            Text("Both themes are designed dark-first. Light works too.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 400)
    }
}
