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
                            Text(S.obTitle).font(fun(Skin.current.isHog ? 24 : 28, .bold))
                            Spacer()
                            Button(S.obSkip) { m.showOnboarding = false }
                                .buttonStyle(.chunkySmall)
                                .help(S.obComeBack)
                        }
                        Text(LocalizedStringKey(S.obBody))
                            .font(.system(size: 13.5)).foregroundStyle(T.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    StepRow(number: 1, title: S.ob1Title, detail: S.ob1Detail) {
                        Button(S.ob1Button) { m.openFullDiskAccessSettings() }
                            .buttonStyle(.chunkyGreen)
                    }

                    StepRow(number: 2, title: S.ob2Title, detail: S.ob2Detail) {
                        VStack(alignment: .leading, spacing: 6) {
                            Button(S.ob2Button) { revealInFinder(m.appBundlePath) }
                                .buttonStyle(.chunky)
                            if !m.isInApplications {
                                Text(S.ob2Warn(shortPath(m.appBundlePath)))
                                    .font(.system(size: 11.5)).foregroundStyle(T.warn)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }

                    StepRow(number: 3, title: S.ob3Title, detail: S.ob3Detail) {
                        Button(S.ob3Button) { m.relaunch() }
                            .buttonStyle(.chunky)
                    }

                    StatusRow()

                    Text(S.obComeBack)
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
            if Skin.current.isHog {
                Text(String(format: "%02d", number))
                    .font(mono(15).weight(.bold)).foregroundStyle(T.goblin)
                    .frame(width: 38, height: 34)
                    .background(Chamfer(cut: 6).fill(T.goblin.opacity(0.12)))
                    .overlay(Chamfer(cut: 6).stroke(T.goblin, lineWidth: 1))
                    .shadow(color: T.goblin.opacity(0.5), radius: 6)
            } else {
                Text("\(number)")
                    .font(fun(18, .bold)).foregroundStyle(T.onGoblin)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(T.goblin))
                    .overlay(Circle().stroke(T.ink, lineWidth: 2))
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(fun(17, .semibold))
                Text(detail).font(.system(size: 13)).foregroundStyle(T.muted)
                    .fixedSize(horizontal: false, vertical: true)
                action.padding(.top, 2)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .skinPanel(fill: T.bg, radius: 14, strong: false)
    }
}

private struct StatusRow: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        HStack(spacing: 12) {
            if m.hasFullDiskAccess {
                Text(S.obOn)
                    .font(fun(15, .semibold))
                Spacer()
                Button(S.obScan) { m.startScan("~") }.buttonStyle(.chunkyGreen)
            } else {
                ProgressView().controlSize(.small)
                Text(S.obWaiting)
                    .font(.system(size: 13)).foregroundStyle(T.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
            }
        }
        .padding(14)
        .background(SkinShape(radius: 14).fill(m.hasFullDiskAccess ? T.goblin.opacity(0.18) : T.line.opacity(0.5)))
    }
}

// MARK: - Excluded folders

struct ExcludesSheet: View {
    @EnvironmentObject var m: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(S.exTitle).font(fun(22, .bold))
            Text(S.exBody)
                .font(.system(size: 12.5)).foregroundStyle(T.muted)
                .fixedSize(horizontal: false, vertical: true)
            Group {
                if m.excludes.isEmpty {
                    Text(S.exEmpty).font(fun(15, .medium)).foregroundStyle(T.muted)
                        .frame(maxWidth: .infinity, minHeight: 120)
                } else {
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(m.excludes, id: \.self) { p in
                                HStack {
                                    Text("📁").font(.system(size: 16))
                                    Text(shortPath(p)).font(mono(12)).lineLimit(1).truncationMode(.middle)
                                    Spacer()
                                    Button(S.exRemove) { m.removeExclude(p) }.buttonStyle(.chunkySmall)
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
            .background(SkinShape(radius: 12).fill(T.bg))
            HStack {
                Button(S.exAdd) { m.addExcludes() }.buttonStyle(.chunky)
                Spacer()
                if m.result != nil {
                    Text(S.exApplies).font(.system(size: 11.5)).foregroundStyle(T.muted)
                }
                Button(S.done) { dismiss() }.buttonStyle(.chunkyGreen).keyboardShortcut(.defaultAction)
            }
        }
        .foregroundStyle(T.ink)
        .padding(24)
        .frame(width: 540)
        .background(T.paper)
    }
}
