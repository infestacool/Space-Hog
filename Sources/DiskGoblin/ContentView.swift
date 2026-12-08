import SwiftUI

struct ContentView: View {
    @EnvironmentObject var m: AppModel

    var body: some View {
        ZStack(alignment: .bottom) {
            SkinBackground().ignoresSafeArea()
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
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .sheet(isPresented: $m.showExcludes) { ExcludesSheet() }
                Text(S.footer).font(.system(size: 11)).foregroundStyle(T.muted)
            }
            .padding(.horizontal, 22)
            .padding(.top, 30)
            .padding(.bottom, 10)

            if let t = m.toast {
                ToastView(text: t)
                    .padding(.bottom, 34)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .foregroundStyle(T.ink)
        .frame(minWidth: 940, minHeight: 700)
        .sheet(item: $m.pendingFeed) { FeedSheet(item: $0) }
    }
}

struct ToastView: View {
    let text: String
    var body: some View {
        let hog = Skin.current.isHog
        Text(text)
            .font(hog ? mono(13) : fun(14, .medium))
            .foregroundStyle(hog ? T.ink : T.paper)
            .padding(.horizontal, 18).padding(.vertical, 10)
            .background(SkinShape(radius: 14).fill(hog ? T.paper : T.ink))
            .overlay { if hog { Chamfer(cut: 8).stroke(T.goblin, lineWidth: 1.2) } }
            .shadow(color: hog ? T.goblin.opacity(0.35) : .clear, radius: 10)
    }
}

// MARK: - Header

struct HeaderView: View {
    @EnvironmentObject var m: AppModel
    @AppStorage("appearance") private var appearance = "dark"
    // (State used directly: the @State macro plugin ships only with full Xcode.)
    private let bounceState = State(initialValue: false)
    private var bounce: Bool { bounceState.wrappedValue }

    var body: some View {
        HStack(alignment: .center, spacing: 18) {
            BrandMark(size: 92, munching: m.isScanning)
                .shadow(color: Skin.current.isHog ? T.goblin.opacity(0.35) : .black.opacity(0.25),
                        radius: Skin.current.isHog ? 12 : 0, x: 0, y: Skin.current.isHog ? 0 : 4)
                .offset(y: bounce ? -12 : 0)
                .rotationEffect(.degrees(bounce ? 6 : 0))
                .onTapGesture { m.poke() }
                .help(S.pokeHelp)
            VStack(alignment: .leading, spacing: 4) {
                TitleView()
                if Skin.current.isHog { CommsPanel(text: m.quip) } else { SpeechBubble(text: m.quip) }
            }
            Spacer(minLength: 10)
            VStack(alignment: .trailing, spacing: 10) {
                AppearanceButton(appearance: $appearance)
                VStack(alignment: .trailing, spacing: 0) {
                    Text(S.bellyLabel)
                        .font(Skin.current.isHog ? mono(10).weight(.semibold) : .system(size: 11))
                        .tracking(Skin.current.isHog ? 1.5 : 0)
                        .foregroundStyle(T.muted)
                    Text(fmt(m.freed)).font(fun(26, .bold)).foregroundStyle(T.accent)
                        .shadow(color: Skin.current.isHog ? T.accent.opacity(0.5) : .clear, radius: 8)
                    Text(m.eaten == 0 ? S.bellyNone : S.bellyCount(m.eaten))
                        .font(.system(size: 11)).foregroundStyle(T.muted)
                }
                .help(S.bellyHelp)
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

struct TitleView: View {
    var body: some View {
        if Skin.current.isHog {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                (Text(S.titleA).foregroundColor(T.ink) + Text(S.titleB).foregroundColor(T.accent))
                    .font(.system(size: 27, weight: .black).width(.expanded))
                    .tracking(3)
                    .shadow(color: T.goblin.opacity(0.35), radius: 8)
                if let sub = S.subtitle {
                    Text(sub).font(mono(10).weight(.medium)).tracking(2).foregroundStyle(T.goblin.opacity(0.75))
                }
            }
        } else {
            (Text(S.titleA) + Text(S.titleB).foregroundColor(T.goblinDk))
                .font(fun(30, .bold))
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

/// Goblin: a cartoon speech bubble.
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
    }
}

/// Hog: a ship's-computer comms line that types itself out.
struct CommsPanel: View {
    let text: String
    private let shownState = State(initialValue: 0)
    private var shown: Int { shownState.wrappedValue }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            if let speaker = S.speaker {
                Text(speaker).font(mono(9.5).weight(.bold)).tracking(1.5).foregroundStyle(T.goblin)
            }
            ZStack(alignment: .topLeading) {
                Text(text).opacity(0)   // reserves the final size, so nothing jumps while typing
                Text(String(text.prefix(shown))) + Text(shown < text.count ? "▌" : "").foregroundColor(T.goblin)
            }
            .font(.system(size: 14, weight: .medium, design: .monospaced))
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: 600, alignment: .leading)
        .padding(.horizontal, 14).padding(.vertical, 9)
        .background(Chamfer(cut: 9).fill(T.paper.opacity(0.9)))
        .overlay(Chamfer(cut: 9).stroke(T.goblin.opacity(0.5), lineWidth: 1.2))
        .overlay(alignment: .leading) { Rectangle().fill(T.goblin).frame(width: 3).padding(.vertical, 9) }
        .task(id: text) {
            shownState.wrappedValue = 0
            let n = text.count
            let step = max(1, n / 70)
            var i = 0
            while i < n && !Task.isCancelled {
                i = min(n, i + step)
                shownState.wrappedValue = i
                try? await Task.sleep(nanoseconds: 12_000_000)
            }
        }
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
                        if let label = S.gaugeLabel {
                            Text(label).font(mono(10).weight(.bold)).tracking(1.8).foregroundStyle(T.goblin)
                        }
                        Text(tierFor(v.fraction * 100)).font(fun(Skin.current.isHog ? 15 : 18))
                        Spacer()
                        (Text(fmt(v.used)).bold() + Text(S.usedOf + fmt(v.total) + " · ") + Text(fmt(v.free)).bold() + Text(S.freeWord))
                            .font(Skin.current.isHog ? mono(12) : .system(size: 13))
                    }
                    Group {
                        if Skin.current.isHog {
                            SegmentBar(fraction: v.fraction, hot: v.fraction > 0.85)
                        } else {
                            StripeBar(fraction: v.fraction, hot: v.fraction > 0.85)
                        }
                    }
                    .frame(height: Skin.current.isHog ? 16 : 20)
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

/// Hog: a segmented hull-capacity meter that shifts cyan → amber → red as it fills.
struct SegmentBar: View {
    let fraction: Double
    let hot: Bool
    var body: some View {
        Canvas { ctx, size in
            let gap: CGFloat = 3
            let n = max(10, Int(size.width / 14))
            let w = (size.width - gap * CGFloat(n - 1)) / CGFloat(n)
            let lit = Int((fraction * Double(n)).rounded())
            for i in 0..<n {
                let rect = CGRect(x: CGFloat(i) * (w + gap), y: 0, width: w, height: size.height)
                let pos = Double(i) / Double(n)
                let color: Color = pos > 0.88 ? T.danger : pos > 0.75 ? T.warn : T.goblin
                let path = Chamfer(cut: 3).path(in: rect)
                if i < lit {
                    ctx.fill(path, with: .color(color.opacity(0.9)))
                } else {
                    ctx.fill(path, with: .color(T.line.opacity(0.6)))
                }
            }
        }
        .shadow(color: (hot ? T.warn : T.goblin).opacity(0.35), radius: 6)
    }
}

// MARK: - Scan bar

struct ScanBar: View {
    @EnvironmentObject var m: AppModel
    private let presets = ["~", "~/Library", "~/Downloads", "/Applications"]

    var body: some View {
        HStack(spacing: 8) {
            TextField(S.scanPlaceholder, text: $m.pathText)
                .textFieldStyle(.plain)
                .font(mono(13))
                .padding(.horizontal, 12).padding(.vertical, 8)
                .skinPanel(radius: 11, strong: Skin.current.isHog ? false : true)
                .onSubmit { m.startScan() }
                .disabled(m.isScanning)
            if m.isScanning {
                Button(S.stopButton) { m.cancelScan() }.buttonStyle(.chunky)
            } else {
                Button(S.scanButton) { m.startScan() }.buttonStyle(.chunkyGreen)
                    .keyboardShortcut(.return, modifiers: .command)
                Button(S.chooseButton) { m.chooseFolder() }.buttonStyle(.chunky)
                Button(S.excludeButton(m.excludes.count)) { m.showExcludes = true }
                    .buttonStyle(.chunky)
                    .help(S.excludeHelp)
            }
            ForEach(presets, id: \.self) { p in
                Button(p == "~" ? S.homeChip : p) { m.startScan(p) }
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
                Text(error == nil ? S.idleTitle : S.errorTitle)
                    .font(Skin.current.isHog ? .system(size: 26, weight: .black).width(.expanded) : fun(28, .bold))
                    .tracking(Skin.current.isHog ? 3 : 0)
                Text(error ?? S.idleBody)
                    .font(.system(size: 14)).foregroundStyle(T.muted)
                    .multilineTextAlignment(.center).frame(maxWidth: 480)
                HStack(spacing: 10) {
                    Button(S.idleHome) { m.startScan("~") }.buttonStyle(.chunkyGreen)
                    Button(S.idlePick) { m.chooseFolder() }.buttonStyle(.chunky)
                }
                if !m.hasFullDiskAccess {
                    Button(S.idleFDA) { m.showOnboarding = true }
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
            ZStack {
                if Skin.current.isHog { WarpField().clipShape(SkinShape(radius: 16)) }
                VStack(spacing: 8) {
                    if !Skin.current.isHog { FallingCrumbs().frame(height: 60) }
                    if Skin.current.isHog {
                        Text("SCANNING").font(mono(12).weight(.bold)).tracking(4).foregroundStyle(T.goblin)
                    }
                    Text(fmt(m.progress.bytes)).font(fun(44, .bold)).monospacedDigit()
                        .shadow(color: Skin.current.isHog ? T.goblin.opacity(0.5) : .clear, radius: 10)
                    Text(S.scanningLine(m.progress.files, m.progress.dirs, Int(Date().timeIntervalSince(m.progress.started))))
                        .font(.system(size: 14)).foregroundStyle(T.muted)
                    Text(shortPath(m.progress.current))
                        .font(mono(11)).foregroundStyle(T.muted)
                        .lineLimit(1).truncationMode(.middle).frame(maxWidth: 760)
                }
                .padding(.horizontal, 30).padding(.vertical, 20)
                .background(Skin.current.isHog ? AnyView(Chamfer(cut: 10).fill(T.paper.opacity(0.75))) : AnyView(Color.clear))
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

/// Hog: stars streaking outward, like jumping to warp while the scan runs.
struct WarpField: View {
    private struct Streak { let angle, offset, speed: Double }
    private static let streaks: [Streak] = {
        var g = SeededRandom(seed: 7)
        return (0..<160).map { _ in Streak(angle: g.next() * 2 * .pi, offset: g.next(), speed: 0.25 + g.next() * 0.5) }
    }()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                let c = CGPoint(x: size.width / 2, y: size.height / 2)
                let maxR = hypot(size.width, size.height) / 2
                for (i, s) in WarpField.streaks.enumerated() {
                    let p = (t * s.speed + s.offset).truncatingRemainder(dividingBy: 1)
                    let r = p * p * maxR
                    let len = 6 + p * 40
                    var path = Path()
                    path.move(to: CGPoint(x: c.x + cos(s.angle) * r, y: c.y + sin(s.angle) * r))
                    path.addLine(to: CGPoint(x: c.x + cos(s.angle) * (r + len), y: c.y + sin(s.angle) * (r + len)))
                    let color = i % 5 == 0 ? T.accent : T.goblin
                    ctx.stroke(path, with: .color(color.opacity(0.15 + p * 0.7)), lineWidth: 0.8 + p * 1.4)
                }
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Results & tabs

struct ResultsView: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        if Skin.current.isHog { hogLayout } else { goblinLayout }
    }

    private var content: some View {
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
    }

    private var goblinLayout: some View {
        VStack(spacing: -2) {
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(AppModel.Tab.allCases) { tab in
                    TabButton(tab: tab, on: m.tab == tab, badge: tab == .suspects ? m.suspects.count : nil) { m.tab = tab }
                }
                Spacer()
            }
            .zIndex(1)
            content
                .background(UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 16,
                                                   bottomTrailingRadius: 16, topTrailingRadius: 16).fill(T.paper))
                .overlay(UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 16,
                                                bottomTrailingRadius: 16, topTrailingRadius: 16).stroke(T.ink, lineWidth: 2))
        }
    }

    private var hogLayout: some View {
        VStack(spacing: 8) {
            HStack(spacing: 4) {
                ForEach(AppModel.Tab.allCases) { tab in
                    HogTabButton(tab: tab, on: m.tab == tab, badge: tab == .suspects ? m.suspects.count : nil) { m.tab = tab }
                }
                Spacer()
            }
            content.skinPanel(radius: 16)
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

struct HogTabButton: View {
    let tab: AppModel.Tab
    let on: Bool
    let badge: Int?
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                HStack(spacing: 6) {
                    Text(tab.title).font(.system(size: 12.5, weight: .semibold, design: .monospaced))
                        .textCase(.uppercase).tracking(1.4)
                    if let badge {
                        Text("\(badge)").font(mono(10.5).weight(.bold))
                            .foregroundStyle(T.onGoblin)
                            .padding(.horizontal, 5).padding(.vertical, 1)
                            .background(Chamfer(cut: 3).fill(T.accent))
                    }
                }
                .foregroundStyle(on ? T.goblin : T.muted)
                Rectangle()
                    .fill(on ? T.goblin : Color.clear)
                    .frame(height: 2)
                    .shadow(color: on ? T.goblin : .clear, radius: 6)
            }
            .padding(.horizontal, 12).padding(.top, 6)
            .background(Chamfer(cut: 6).fill(on ? T.goblin.opacity(0.08) : Color.clear))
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
            BrandMark(size: 64, munching: true)
            Text(S.feedTitle).font(fun(Skin.current.isHog ? 19 : 22, .bold))
            Text(fmt(item.size)).font(fun(40, .bold)).foregroundStyle(T.accent)
                .shadow(color: Skin.current.isHog ? T.accent.opacity(0.5) : .clear, radius: 10)
            Text(shortPath(item.path ?? "")).font(mono(11)).foregroundStyle(T.muted)
                .multilineTextAlignment(.center).lineLimit(3)
            Text(verdict(item)).font(fun(14, .medium)).multilineTextAlignment(.center)
            Text(S.feedSub).font(.system(size: 11.5)).foregroundStyle(T.muted)
            HStack(spacing: 12) {
                Button(S.feedNo) { m.spare() }
                    .buttonStyle(.chunky)
                    .keyboardShortcut(.cancelAction)
                Button(S.feedYes) { m.confirmFeed() }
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
