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
            .font(hog ? typewriter(14, bold: true) : fun(14, .medium))
            .foregroundStyle(hog ? T.ink : T.paper)
            .padding(.horizontal, 18).padding(.vertical, 10)
            .background(SkinShape(radius: 14).fill(hog ? T.paper : T.ink))
            .overlay { if hog { SkinShape(radius: 14).stroke(T.ink.opacity(0.4), lineWidth: 1.5) } }
            .retroShadow(3)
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
                .shadow(color: .black.opacity(Skin.current.isHog ? 0.5 : 0.25),
                        radius: 0, x: Skin.current.isHog ? 3 : 0, y: 4)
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
                        .font(Skin.current.isHog ? hud(10.5) : .system(size: 11))
                        .tracking(Skin.current.isHog ? 1.5 : 0)
                        .foregroundStyle(T.muted)
                    Text(fmt(m.freed)).font(Skin.current.isHog ? poster(30) : fun(26, .bold)).foregroundStyle(T.accent)
                        .retroShadow()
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
            HStack(alignment: .lastTextBaseline, spacing: 14) {
                (Text(S.titleA).foregroundColor(T.ink)
                 + Text(S.titleB).foregroundColor(T.accent))
                    .font(poster(44))
                    .tracking(1.5)
                    .shadow(color: .black.opacity(0.55), radius: 0, x: 3, y: 3)
                    .rotationEffect(.degrees(-2), anchor: .leading)
                if let sub = S.subtitle {
                    Text(sub).font(hud(11)).tracking(2.2).foregroundStyle(T.warn)
                        .padding(.bottom, 6)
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

/// Hog: the robot's teletype, with a blinking "on air" lamp.
struct CommsPanel: View {
    let text: String
    private let shownState = State(initialValue: 0)
    private var shown: Int { shownState.wrappedValue }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let speaker = S.speaker {
                HStack(spacing: 6) {
                    TimelineView(.periodic(from: .now, by: 0.6)) { tl in
                        let on = Int(tl.date.timeIntervalSinceReferenceDate / 0.6) % 2 == 0
                        Circle().fill(T.accent.opacity(on ? 1 : 0.3)).frame(width: 7, height: 7)
                    }
                    Text(speaker).font(hud(10)).tracking(1.8).foregroundStyle(T.goblin)
                }
            }
            ZStack(alignment: .topLeading) {
                Text(text).opacity(0)   // reserves the final size, so nothing jumps while typing
                Text(String(text.prefix(shown))) + Text(shown < text.count ? "▌" : "").foregroundColor(T.accent)
            }
            .font(typewriter(15))
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: 600, alignment: .leading)
        .padding(.horizontal, 16).padding(.vertical, 10)
        .skinPanel(radius: 12, strong: false)
        .task(id: text) {
            shownState.wrappedValue = 0
            let n = text.count
            let step = max(1, n / 70)
            var i = 0
            while i < n && !Task.isCancelled {
                i = min(n, i + step)
                shownState.wrappedValue = i
                try? await Task.sleep(nanoseconds: 14_000_000)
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
                            Text(label).font(hud(11)).tracking(2).foregroundStyle(T.warn)
                        }
                        Text(tierFor(v.fraction * 100)).font(fun(Skin.current.isHog ? 15 : 18))
                        Spacer()
                        (Text(fmt(v.used)).bold() + Text(S.usedOf + fmt(v.total) + " · ") + Text(fmt(v.free)).bold() + Text(S.freeWord))
                            .font(Skin.current.isHog ? fun(13, .medium) : .system(size: 13))
                    }
                    Group {
                        if Skin.current.isHog {
                            AtomicGauge(fraction: v.fraction)
                        } else {
                            StripeBar(fraction: v.fraction, hot: v.fraction > 0.85)
                        }
                    }
                    .frame(height: Skin.current.isHog ? 30 : 20)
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

/// Hog: a glass tube gauge with tick marks, like a dial on a rocket console.
/// Turquoise when there's room, mustard as it fills, rocket red near the top.
struct AtomicGauge: View {
    let fraction: Double
    var body: some View {
        Canvas { ctx, size in
            let tubeH: CGFloat = 16
            let tube = CGRect(x: 1, y: 1, width: size.width - 2, height: tubeH)
            let shape = Path(roundedRect: tube, cornerRadius: tubeH / 2)
            ctx.fill(shape, with: .color(Color.black.opacity(0.35)))
            var c = ctx
            c.clip(to: shape)
            let w = tube.width * fraction
            c.clip(to: Path(CGRect(x: tube.minX, y: 0, width: w, height: size.height)))
            c.fill(shape, with: .linearGradient(Gradient(stops: [
                .init(color: T.goblin, location: 0), .init(color: T.goblin, location: 0.55),
                .init(color: T.warn, location: 0.78), .init(color: T.danger, location: 0.95)]),
                startPoint: CGPoint(x: tube.minX, y: 0), endPoint: CGPoint(x: tube.maxX, y: 0)))
            // glass highlight
            ctx.fill(Path(roundedRect: CGRect(x: tube.minX + 8, y: tube.minY + 3, width: tube.width - 16, height: 3.5), cornerRadius: 2),
                     with: .color(.white.opacity(0.22)))
            ctx.stroke(shape, with: .color(T.ink.opacity(0.45)), lineWidth: 1.5)
            // ticks
            for i in 0...20 {
                let x = tube.minX + tubeH / 2 + (tube.width - tubeH) * CGFloat(i) / 20
                let major = i % 5 == 0
                var t = Path()
                t.move(to: CGPoint(x: x, y: tube.maxY + 3))
                t.addLine(to: CGPoint(x: x, y: tube.maxY + (major ? 11 : 6)))
                ctx.stroke(t, with: .color(T.ink.opacity(major ? 0.55 : 0.3)), lineWidth: major ? 1.5 : 1)
            }
        }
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
                    .font(Skin.current.isHog ? poster(40) : fun(28, .bold))
                    .tracking(Skin.current.isHog ? 1.5 : 0)
                    .retroShadow(3)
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
            Group {
                if Skin.current.isHog {
                    HStack(spacing: 40) {
                        RadarScope().frame(width: 230, height: 230)
                        VStack(alignment: .leading, spacing: 8) { readout(align: .leading) }
                            .frame(maxWidth: 520, alignment: .leading)
                    }
                } else {
                    VStack(spacing: 8) {
                        FallingCrumbs().frame(height: 60)
                        readout(align: .center)
                    }
                }
            }
            .padding(.horizontal, 30).padding(.vertical, 20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder private func readout(align: HorizontalAlignment) -> some View {
        if Skin.current.isHog {
            Text("SCANNING…").font(hud(13)).tracking(4).foregroundStyle(T.warn)
        }
        Text(fmt(m.progress.bytes)).font(Skin.current.isHog ? poster(56) : fun(44, .bold)).monospacedDigit()
            .retroShadow(3)
        Text(S.scanningLine(m.progress.files, m.progress.dirs, Int(Date().timeIntervalSince(m.progress.started))))
            .font(.system(size: 14)).foregroundStyle(T.muted)
        Text(shortPath(m.progress.current))
            .font(mono(11)).foregroundStyle(T.muted)
            .lineLimit(1).truncationMode(.middle).frame(maxWidth: 760, alignment: align == .leading ? .leading : .center)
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

/// Hog: a round radar scope with a sweeping beam and blips that light up as it passes.
struct RadarScope: View {
    private static let blips: [(a: Double, r: Double)] = {
        var g = SeededRandom(seed: 7)
        return (0..<14).map { _ in (g.next() * 2 * .pi, 0.2 + g.next() * 0.75) }
    }()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                let R = min(size.width, size.height) / 2 - 4
                let c = CGPoint(x: size.width / 2, y: size.height / 2)
                let disc = Path(ellipseIn: CGRect(x: c.x - R, y: c.y - R, width: 2 * R, height: 2 * R))
                ctx.fill(disc, with: .radialGradient(Gradient(colors: [T.goblin.opacity(0.22), Color.black.opacity(0.35)]),
                                                     center: c, startRadius: 0, endRadius: R))
                for f in [0.33, 0.66] {
                    ctx.stroke(Path(ellipseIn: CGRect(x: c.x - R * f, y: c.y - R * f, width: 2 * R * f, height: 2 * R * f)),
                               with: .color(T.goblin.opacity(0.35)), lineWidth: 1)
                }
                var cross = Path()
                cross.move(to: CGPoint(x: c.x - R, y: c.y)); cross.addLine(to: CGPoint(x: c.x + R, y: c.y))
                cross.move(to: CGPoint(x: c.x, y: c.y - R)); cross.addLine(to: CGPoint(x: c.x, y: c.y + R))
                ctx.stroke(cross, with: .color(T.goblin.opacity(0.3)), lineWidth: 1)

                let sweep = (t * 1.6).truncatingRemainder(dividingBy: 2 * .pi)
                var g = ctx
                g.clip(to: disc)
                for i in 0..<28 {
                    let a0 = sweep - Double(i) * 0.03
                    var w = Path()
                    w.move(to: c)
                    w.addArc(center: c, radius: R, startAngle: .radians(a0 - 0.03), endAngle: .radians(a0), clockwise: false)
                    w.closeSubpath()
                    g.fill(w, with: .color(T.goblin.opacity(0.5 * (1 - Double(i) / 28))))
                }
                for b in RadarScope.blips {
                    var d = (sweep - b.a).truncatingRemainder(dividingBy: 2 * .pi)
                    if d < 0 { d += 2 * .pi }
                    let glow = max(0, 1 - d / 2.5)
                    guard glow > 0 else { continue }
                    let p = CGPoint(x: c.x + cos(b.a) * R * b.r, y: c.y + sin(b.a) * R * b.r)
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x - 3.5, y: p.y - 3.5, width: 7, height: 7)),
                             with: .color(T.warn.opacity(glow)))
                }
                ctx.stroke(disc, with: .color(T.ink.opacity(0.5)), lineWidth: 3)
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - R - 4, y: c.y - R - 4, width: 2 * R + 8, height: 2 * R + 8)),
                           with: .color(T.ink.opacity(0.2)), lineWidth: 1.5)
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
            HStack(spacing: 10) {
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
            HStack(spacing: 7) {
                Text(tab.title).font(hud(13)).textCase(.uppercase).tracking(1.4)
                if let badge {
                    Text("\(badge)").font(hud(11))
                        .foregroundStyle(Color(hex: 0xfff6e0))
                        .frame(minWidth: 20, minHeight: 20)
                        .background(Circle().fill(T.accent))
                }
            }
            .foregroundStyle(on ? T.onGoblin : T.ink.opacity(0.75))
            .padding(.horizontal, 16).padding(.vertical, 7)
            .background(Capsule().fill(on ? T.goblin : Color.clear))
            .overlay(Capsule().stroke(T.ink.opacity(on ? 0.3 : 0.18), lineWidth: 1.5))
            .background(Capsule().fill(Color.black.opacity(on ? 0.45 : 0)).offset(y: 3))
            .contentShape(Capsule())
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
                .retroShadow(3)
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
