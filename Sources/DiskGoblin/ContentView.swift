import SwiftUI

struct ContentView: View {
    @EnvironmentObject var m: AppModel

    var body: some View {
        ZStack(alignment: .bottom) {
            T.bg.ignoresSafeArea()
            VStack(spacing: 14) {
                HeaderView()
                if !m.showOnboarding { GaugeView() }
                ScanBar()
                Group {
                    if m.showOnboarding {
                        OnboardingView()
                    } else {
                    switch m.phase {
                    case .idle: IdleView()
                    case .scanning: ScanningView()
                    case .done: ResultsView()
                    case .failed(let msg): IdleView(error: msg)
                    }
                    }
                }
                .sheet(isPresented: $m.showExcludes) { ExcludesSheet() }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                Text("Nothing is permanently deleted. Eaten things go to your Trash (Put Back works). Empty the Trash to actually reclaim the space.")
                    .font(.system(size: 11)).foregroundStyle(T.muted)
            }
            .padding(.horizontal, 22)
            .padding(.top, 30)
            .padding(.bottom, 10)

            if let t = m.toast {
                Text(t)
                    .font(fun(14, .medium)).foregroundStyle(T.paper)
                    .padding(.horizontal, 18).padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 14).fill(T.ink))
                    .padding(.bottom, 34)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .foregroundStyle(T.ink)
        .frame(minWidth: 940, minHeight: 700)
        .sheet(item: $m.pendingFeed) { FeedSheet(item: $0) }
    }
}

// MARK: - Header

struct HeaderView: View {
    @EnvironmentObject var m: AppModel
    @AppStorage("appearance") private var appearance = "dark"
    private let bounceState = State(initialValue: false)
    private var bounce: Bool { bounceState.wrappedValue }

    var body: some View {
        HStack(alignment: .center, spacing: 18) {
            DGMark(size: 92, munching: m.isScanning)
                .shadow(color: .black.opacity(0.25), radius: 0, x: 0, y: 4)
                .offset(y: bounce ? -12 : 0)
                .rotationEffect(.degrees(bounce ? 6 : 0))
                .onTapGesture { m.poke() }
                .help("Poke the goblin")
            VStack(alignment: .leading, spacing: 4) {
                (Text("Disk ") + Text("Goblin").foregroundColor(T.goblinDk))
                    .font(fun(30, .bold))
                SpeechBubble(text: m.quip)
            }
            Spacer(minLength: 10)
            VStack(alignment: .trailing, spacing: 10) {
                AppearanceButton(appearance: $appearance)
                VStack(alignment: .trailing, spacing: 0) {
                    Text("goblin belly").font(.system(size: 11)).foregroundStyle(T.muted)
                    Text(fmt(m.freed)).font(fun(26, .bold)).foregroundStyle(T.accent)
                    Text(m.eaten == 0 ? "nothing eaten yet" : "\(m.eaten) snack\(m.eaten == 1 ? "" : "s") → Trash")
                        .font(.system(size: 11)).foregroundStyle(T.muted)
                }
                .help("Things you've fed to the goblin this session (they're in the Trash)")
            }
        }
        .onChange(of: m.happyTick) {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.35)) { bounceState.wrappedValue = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) { bounceState.wrappedValue = false }
            }
        }
    }
}

struct AppearanceButton: View {
    @Binding var appearance: String
    var body: some View {
        let (icon, next, label): (String, String, String) = {
            switch appearance {
            case "light": return ("sun.max.fill", "system", "Light")
            case "system": return ("circle.lefthalf.filled", "dark", "Match System")
            default: return ("moon.stars.fill", "light", "Dark")
            }
        }()
        Button { appearance = next } label: {
            Label(label, systemImage: icon).labelStyle(.iconOnly).font(.system(size: 13))
        }
        .buttonStyle(.chunkySmall)
        .help("Appearance: \(label) — click to switch")
    }
}

struct SpeechBubble: View {
    let text: String
    var body: some View {
        Text(text)
            .font(fun(16, .medium))
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: 560, alignment: .leading)
            .padding(.horizontal, 16).padding(.vertical, 11)
            .background(RoundedRectangle(cornerRadius: 18).fill(T.paper))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(T.ink, lineWidth: 2))
            .overlay(alignment: .topLeading) {
                Canvas { ctx, _ in
                    var fill = Path()
                    fill.move(to: CGPoint(x: 13.5, y: 2)); fill.addLine(to: CGPoint(x: 1, y: 10)); fill.addLine(to: CGPoint(x: 13.5, y: 18))
                    fill.closeSubpath()
                    ctx.fill(fill, with: .color(T.paper))
                    var edge = Path()
                    edge.move(to: CGPoint(x: 13, y: 1)); edge.addLine(to: CGPoint(x: 0, y: 10)); edge.addLine(to: CGPoint(x: 13, y: 19))
                    ctx.stroke(edge, with: .color(T.ink), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
                }
                .frame(width: 14, height: 20)
                .offset(x: -12, y: 16)
            }
            .shadow(color: .black.opacity(0.15), radius: 0, x: 0, y: 2)
            .animation(.easeOut(duration: 0.15), value: text)
    }
}

// MARK: - Disk gauge

struct GaugeView: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        if let v = m.volume {
            Card {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(tierFor(v.fraction * 100)).font(fun(18))
                        Spacer()
                        (Text(fmt(v.used)).bold() + Text(" used of \(fmt(v.total)) · ") + Text(fmt(v.free)).bold() + Text(" free"))
                            .font(.system(size: 13))
                    }
                    StripeBar(fraction: v.fraction, hot: v.fraction > 0.85)
                        .frame(height: 20)
                }
                .padding(.horizontal, 16).padding(.vertical, 12)
            }
        }
    }
}

struct StripeBar: View {
    let fraction: Double
    let hot: Bool
    var body: some View {
        Canvas { ctx, size in
            let r = Path(roundedRect: CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1), cornerRadius: size.height / 2)
            ctx.fill(r, with: .color(T.line))
            var c = ctx
            c.clip(to: r)
            let w = size.width * fraction
            c.clip(to: Path(CGRect(x: 0, y: 0, width: w, height: size.height)))
            c.fill(Path(CGRect(origin: .zero, size: size)), with: .color(hot ? T.warn : T.goblin))
            var x = -size.height
            while x < w + size.height {
                var s = Path()
                s.move(to: CGPoint(x: x, y: size.height))
                s.addLine(to: CGPoint(x: x + size.height, y: 0))
                s.addLine(to: CGPoint(x: x + size.height + 10, y: 0))
                s.addLine(to: CGPoint(x: x + 10, y: size.height))
                s.closeSubpath()
                c.fill(s, with: .color(hot ? T.danger : T.goblinDk))
                x += 20
            }
            ctx.stroke(r, with: .color(T.ink), lineWidth: 2)
        }
    }
}

// MARK: - Scan bar

struct ScanBar: View {
    @EnvironmentObject var m: AppModel
    private let presets = ["~", "~/Library", "~/Downloads", "/Applications"]

    var body: some View {
        HStack(spacing: 8) {
            TextField("folder to scan, e.g. ~ or ~/Code", text: $m.pathText)
                .textFieldStyle(.plain)
                .font(mono(13))
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 11).fill(T.paper))
                .overlay(RoundedRectangle(cornerRadius: 11).stroke(T.ink, lineWidth: 2))
                .onSubmit { m.startScan() }
                .disabled(m.isScanning)
            if m.isScanning {
                Button("✋ Stop") { m.cancelScan() }.buttonStyle(.chunky)
            } else {
                Button("🔍 Sniff it out") { m.startScan() }.buttonStyle(.chunkyGreen)
                    .keyboardShortcut(.return, modifiers: .command)
                Button("📂 Choose…") { m.chooseFolder() }.buttonStyle(.chunky)
                Button(m.excludes.isEmpty ? "🚫 Exclude…" : "🚫 \(m.excludes.count) excluded") { m.showExcludes = true }
                    .buttonStyle(.chunky)
                    .help("Folders the goblin skips when sniffing")
            }
            ForEach(presets, id: \.self) { p in
                Button(p == "~" ? "~ home" : p) { m.startScan(p) }
                    .buttonStyle(ChipButtonStyle())
                    .disabled(m.isScanning)
            }
        }
    }
}

// MARK: - Idle & scanning

struct IdleView: View {
    @EnvironmentObject var m: AppModel
    var error: String?
    var body: some View {
        Card {
            VStack(spacing: 14) {
                Text(error == nil ? "Where should I sniff?" : "Hmm, that didn't work.")
                    .font(fun(28, .bold))
                Text(error ?? "Pick a folder and I'll map out every byte in it. Your home folder is where the good snacks usually are.")
                    .font(.system(size: 14)).foregroundStyle(T.muted)
                    .multilineTextAlignment(.center).frame(maxWidth: 460)
                HStack(spacing: 10) {
                    Button("🔍 Sniff my home folder") { m.startScan("~") }.buttonStyle(.chunkyGreen)
                    Button("📂 Pick a folder…") { m.chooseFolder() }.buttonStyle(.chunky)
                }
                if !m.hasFullDiskAccess {
                    Button("🔑 Set up Full Disk Access (recommended)") { m.showOnboarding = true }
                        .buttonStyle(.plain).font(fun(13, .medium)).foregroundStyle(T.accent).padding(.top, 6)
                }
            }
            .padding(30)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct ScanningView: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        Card {
            VStack(spacing: 8) {
                FallingCrumbs().frame(height: 60)
                Text(fmt(m.progress.bytes)).font(fun(44, .bold)).monospacedDigit()
                Text("\(m.progress.files.formatted()) files munched across \(m.progress.dirs.formatted()) folders · \(Int(Date().timeIntervalSince(m.progress.started)))s")
                    .font(.system(size: 14)).foregroundStyle(T.muted)
                Text(shortPath(m.progress.current))
                    .font(mono(11)).foregroundStyle(T.muted)
                    .lineLimit(1).truncationMode(.middle).frame(maxWidth: 760)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct FallingCrumbs: View {
    private let crumbs = ["💾", "📁", "🍪", "📼", "🗂️"]
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            HStack(spacing: 22) {
                ForEach(crumbs.indices, id: \.self) { i in
                    let p = (t / 1.2 + Double(i) * 0.25).truncatingRemainder(dividingBy: 1)
                    Text(crumbs[i]).font(.system(size: 26))
                        .offset(y: CGFloat(p) * 50 - 22)
                        .rotationEffect(.degrees(p * 90))
                        .opacity(p < 0.3 ? p / 0.3 : 1 - (p - 0.3) / 0.7)
                }
            }
        }
    }
}

// MARK: - Results & tabs

struct ResultsView: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        VStack(spacing: -2) {
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(AppModel.Tab.allCases) { tab in
                    TabButton(tab: tab, on: m.tab == tab, badge: tab == .suspects ? m.suspects.count : nil) {
                        m.tab = tab
                    }
                }
                Spacer()
            }
            .zIndex(1)
            Group {
                switch m.tab {
                case .map: MapPane()
                case .hoard: HoardPane()
                case .suspects: SuspectsPane()
                case .twins: TwinsPane()
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 16,
                                               bottomTrailingRadius: 16, topTrailingRadius: 16).fill(T.paper))
            .overlay(UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 16,
                                            bottomTrailingRadius: 16, topTrailingRadius: 16).stroke(T.ink, lineWidth: 2))
        }
    }
}

struct TabButton: View {
    let tab: AppModel.Tab
    let on: Bool
    let badge: Int?
    let action: () -> Void
    var body: some View {
        let shape = UnevenRoundedRectangle(topLeadingRadius: 12, bottomLeadingRadius: 0,
                                           bottomTrailingRadius: 0, topTrailingRadius: 12)
        Button(action: action) {
            HStack(spacing: 6) {
                Text(tab.title).font(fun(14, .medium))
                if let badge {
                    Text("\(badge)").font(.system(size: 11, weight: .bold))
                        .foregroundStyle(T.paper)
                        .padding(.horizontal, 6).padding(.vertical, 1)
                        .background(Capsule().fill(T.ink))
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            .padding(.bottom, on ? 2 : 0)
            .background(shape.fill(on ? T.paper : T.line))
            .overlay(shape.stroke(T.ink, lineWidth: 2).padding(.bottom, -3).clipped())
            .overlay(alignment: .bottom) {
                if on { Rectangle().fill(T.paper).frame(height: 3).padding(.horizontal, 2) }
            }
            .padding(.bottom, on ? 0 : 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Feed confirmation

struct FeedSheet: View {
    @EnvironmentObject var m: AppModel
    let item: Item
    var body: some View {
        VStack(spacing: 10) {
            DGMark(size: 64, munching: true)
            Text("Feed this to the goblin?").font(fun(22, .bold))
            Text(fmt(item.size)).font(fun(40, .bold)).foregroundStyle(T.accent)
            Text(shortPath(item.path ?? "")).font(mono(11)).foregroundStyle(T.muted)
                .multilineTextAlignment(.center).lineLimit(3)
            Text(verdict(item)).font(fun(14, .medium)).multilineTextAlignment(.center)
            Text("It goes to the Trash — you can still Put Back from Finder.")
                .font(.system(size: 11.5)).foregroundStyle(T.muted)
            HStack(spacing: 12) {
                Button("No! Spare it") { m.spare() }
                    .buttonStyle(.chunky)
                    .keyboardShortcut(.cancelAction)
                Button("🍴 Nom nom (to Trash)") { m.confirmFeed() }
                    .buttonStyle(.chunkyFeed)
                    .keyboardShortcut(.defaultAction)
            }
            .padding(.top, 8)
        }
        .foregroundStyle(T.ink)
        .padding(26)
        .frame(width: 460)
        .background(T.paper)
    }
}
