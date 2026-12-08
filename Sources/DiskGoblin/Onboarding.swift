import SwiftUI

/// First-run walkthrough for turning on Full Disk Access.
struct OnboardingView: View {
    @EnvironmentObject var m: AppModel

    var body: some View {
        Card {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("First, give the goblin the keys 🔑").font(fun(28, .bold))
                            Spacer()
                            Button("Skip for now") { m.showOnboarding = false }
                                .buttonStyle(.chunkySmall)
                                .help("You can come back any time from the Goblin menu")
                        }
                        Text("macOS hides some folders from apps (Mail, Messages, Safari, other apps' data and more) unless you turn on **Full Disk Access**. Without it, the goblin's map has holes and big hogs can hide. Disk Goblin only reads file sizes. It never uploads anything, and it only moves things to the Trash when you say so.")
                            .font(.system(size: 13.5)).foregroundStyle(T.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    StepRow(number: 1, title: "Open the Full Disk Access settings",
                            detail: "This jumps straight to System Settings → Privacy & Security → Full Disk Access. macOS may ask for your password or Touch ID to make changes.") {
                        Button("Open Full Disk Access settings") { m.openFullDiskAccessSettings() }
                            .buttonStyle(.chunkyGreen)
                    }

                    StepRow(number: 2, title: "Switch on “Disk Goblin”",
                            detail: "Find Disk Goblin in the list and flip its switch on. Not in the list? Click the + button under the list and choose Disk Goblin, or drag it into the list from the Finder window this button opens.") {
                        VStack(alignment: .leading, spacing: 6) {
                            Button("👀 Show Disk Goblin in Finder") { revealInFinder(m.appBundlePath) }
                                .buttonStyle(.chunky)
                            if !m.isInApplications {
                                Text("Heads up: you're running the copy at \(shortPath(m.appBundlePath)). macOS gives the permission to that exact copy, so use the one in /Applications if that's the one you'll keep.")
                                    .font(.system(size: 11.5)).foregroundStyle(T.warn)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }

                    StepRow(number: 3, title: "Quit & reopen",
                            detail: "macOS will offer to quit and reopen Disk Goblin. Say yes, or use this button. The new permission takes effect after the restart.") {
                        Button("↻ Quit & Reopen Disk Goblin") { m.relaunch() }
                            .buttonStyle(.chunky)
                    }

                    StatusRow()

                    Text("You can come back to this any time from the Goblin menu → Set Up Full Disk Access…")
                        .font(.system(size: 12)).foregroundStyle(T.muted)
                }
                .padding(26)
                .frame(maxWidth: 760, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
        }
        .task {
            // Notice the switch being flipped while we wait.
            while !Task.isCancelled {
                m.refreshFullDiskAccess()
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
        }
    }
}

private struct StepRow<Action: View>: View {
    let number: Int
    let title: String
    let detail: String
    @ViewBuilder var action: Action

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Text("\(number)")
                .font(fun(18, .bold)).foregroundStyle(T.onGoblin)
                .frame(width: 34, height: 34)
                .background(Circle().fill(T.goblin))
                .overlay(Circle().stroke(T.ink, lineWidth: 2))
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(fun(17, .semibold))
                Text(detail).font(.system(size: 13)).foregroundStyle(T.muted)
                    .fixedSize(horizontal: false, vertical: true)
                action.padding(.top, 2)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14).fill(T.bg))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(T.line, lineWidth: 2))
    }
}

private struct StatusRow: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        HStack(spacing: 12) {
            if m.hasFullDiskAccess {
                Text("✅ Full Disk Access is on. Nothing is hidden from the goblin now.")
                    .font(fun(15, .semibold))
                Spacer()
                Button("🔍 Sniff my home folder") { m.startScan("~") }.buttonStyle(.chunkyGreen)
            } else {
                ProgressView().controlSize(.small)
                Text("Waiting for Full Disk Access… this updates by itself once the switch is on (after the quit & reopen).")
                    .font(.system(size: 13)).foregroundStyle(T.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14).fill(m.hasFullDiskAccess ? T.goblin.opacity(0.18) : T.line.opacity(0.5)))
    }
}

// MARK: - Excluded folders

struct ExcludesSheet: View {
    @EnvironmentObject var m: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("🚫 Excluded folders").font(fun(22, .bold))
            Text("The goblin steps right over these when it sniffs. Handy for backup drives, virtual machines, or anything you just don't want to see. You can also right-click any folder on the map and choose Exclude.")
                .font(.system(size: 12.5)).foregroundStyle(T.muted)
                .fixedSize(horizontal: false, vertical: true)
            Group {
                if m.excludes.isEmpty {
                    Text("Nothing excluded yet.").font(fun(15, .medium)).foregroundStyle(T.muted)
                        .frame(maxWidth: .infinity, minHeight: 120)
                } else {
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(m.excludes, id: \.self) { p in
                                HStack {
                                    Text("📁").font(.system(size: 16))
                                    Text(shortPath(p)).font(mono(12)).lineLimit(1).truncationMode(.middle)
                                    Spacer()
                                    Button("Remove") { m.removeExclude(p) }.buttonStyle(.chunkySmall)
                                }
                                .padding(.vertical, 6).padding(.horizontal, 4)
                                .overlay(alignment: .bottom) { Rectangle().fill(T.line).frame(height: 1) }
                            }
                        }
                    }
                    .frame(minHeight: 120, maxHeight: 260)
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 12).fill(T.bg))
            HStack {
                Button("＋ Add folders…") { m.addExcludes() }.buttonStyle(.chunky)
                Spacer()
                if m.result != nil {
                    Text("Changes apply on the next sniff.").font(.system(size: 11.5)).foregroundStyle(T.muted)
                }
                Button("Done") { dismiss() }.buttonStyle(.chunkyGreen).keyboardShortcut(.defaultAction)
            }
        }
        .foregroundStyle(T.ink)
        .padding(24)
        .frame(width: 540)
        .background(T.paper)
    }
}
