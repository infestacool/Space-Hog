import SwiftUI
import AppKit

extension NSColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(srgbRed: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255,
                  blue: CGFloat(hex & 0xff) / 255, alpha: alpha)
    }
}

extension Color {
    init(hex: UInt32) { self.init(nsColor: NSColor(hex: hex)) }

    /// A colour that follows the app's light/dark appearance.
    init(light: UInt32, dark: UInt32) {
        self.init(nsColor: NSColor(name: nil) { ap in
            ap.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(hex: dark) : NSColor(hex: light)
        })
    }
}

/// Palette for one skin.
struct Palette {
    let bg, paper, ink, muted, line, primary, primaryDk, accent, warn, danger, tileInk, onPrimary: Color
    let safe, think, care: Color

    /// 1950s atomic-age. Dark: midnight sky, cream type, turquoise, rocket red.
    /// Light ("Sunny"): butter-yellow daylight, cocoa type, burnt orange, sunset red.
    static let spaceHog = Palette(
        bg: Color(light: 0xffeec4, dark: 0x0c1626), paper: Color(light: 0xfffaea, dark: 0x14243b),
        ink: Color(light: 0x3b2412, dark: 0xf4ead0), muted: Color(light: 0x7f6146, dark: 0x97a8b4),
        line: Color(light: 0xecd29a, dark: 0x2a4260), primary: Color(light: 0xc25a08, dark: 0x4fd1c5),
        primaryDk: Color(light: 0x8f3f02, dark: 0x2a9d93), accent: Color(light: 0xb3262e, dark: 0xff6a45),
        warn: Color(light: 0xb7790a, dark: 0xf5b82e), danger: Color(light: 0xd2321f, dark: 0xff4b3a),
        tileInk: Color(light: 0x3b2412, dark: 0xfdf6e3),
        onPrimary: Color(light: 0xffffff, dark: 0x0c1626),
        safe: Color(light: 0x2f7d3a, dark: 0x7dd99a), think: Color(light: 0xa8700a, dark: 0xf5b82e),
        care: Color(light: 0xb3262e, dark: 0xff6a45))
}

/// Theme tokens.
enum T {
    static let p = Palette.spaceHog
    static var bg: Color { p.bg }
    static var paper: Color { p.paper }
    static var ink: Color { p.ink }
    static var muted: Color { p.muted }
    static var line: Color { p.line }
    static var primary: Color { p.primary }
    static var primaryDk: Color { p.primaryDk }
    static var accent: Color { p.accent }
    static var warn: Color { p.warn }
    static var danger: Color { p.danger }
    static var tileInk: Color { p.tileInk }
    static var onPrimary: Color { p.onPrimary }

    static func safety(_ s: Safety) -> Color {
        switch s {
        case .safe: return p.safe
        case .think: return p.think
        case .care: return p.care
        }
    }
}

/// Display font: space-age Futura.
func fun(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
    let heavy = weight == .bold || weight == .heavy || weight == .black
    return .custom(heavy ? "Futura-Bold" : "Futura-Medium", size: size)
}

/// Small all-caps labels: bold Futura.
func hud(_ size: CGFloat) -> Font { .custom("Futura-Bold", size: size) }

/// B-movie poster headline.
func poster(_ size: CGFloat) -> Font { .custom("Futura-CondensedExtraBold", size: size) }

/// Teletype for the robot's messages.
func typewriter(_ size: CGFloat, bold: Bool = false) -> Font {
    .custom(bold ? "AmericanTypewriter-Semibold" : "AmericanTypewriter", size: size)
}

func mono(_ size: CGFloat = 11) -> Font {
    .system(size: size, design: .monospaced)
}

// MARK: - Shapes

/// Soft, generously rounded "bakelite" corners.
struct Retro: Shape {
    var cut: CGFloat
    func path(in r: CGRect) -> Path {
        RoundedRectangle(cornerRadius: min(cut * 1.6, r.height / 2, r.width / 2), style: .continuous).path(in: r)
    }
}

/// Extra-round continuous corners used for every panel.
struct PanelShape: Shape {
    var radius: CGFloat
    func path(in r: CGRect) -> Path {
        RoundedRectangle(cornerRadius: min(radius * 1.25, r.height / 2), style: .continuous).path(in: r)
                          
    }
}

/// Four little rivets in the corners of a panel.
struct Rivets: View {
    var inset: CGFloat = 9
    var body: some View {
        Canvas { ctx, size in
            guard size.width > 60, size.height > 40 else { return }
            for (x, y) in [(inset, inset), (size.width - inset, inset), (inset, size.height - inset), (size.width - inset, size.height - inset)] {
                let r = CGRect(x: x - 2.2, y: y - 2.2, width: 4.4, height: 4.4)
                ctx.fill(Path(ellipseIn: r), with: .color(T.ink.opacity(0.28)))
                ctx.fill(Path(ellipseIn: r.insetBy(dx: 1.1, dy: 1.1).offsetBy(dx: -0.5, dy: -0.5)), with: .color(T.ink.opacity(0.35)))
            }
        }
        .allowsHitTesting(false)
    }
}

extension View {
    /// A hard, printed-poster drop shadow.
    func retroShadow(_ d: CGFloat = 2) -> some View {
        shadow(color: .black.opacity(0.45), radius: 0, x: d, y: d)
    }
}

extension View {
    /// A riveted console panel with a hard drop shadow.
    func panel(fill: Color = T.paper, radius: CGFloat = 16, strong: Bool = true) -> some View {
        let shape = PanelShape(radius: radius)
        return Group {
            self
                .background(shape.fill(fill.opacity(0.96)))
                .overlay(shape.stroke(T.ink.opacity(strong ? 0.38 : 0.2), lineWidth: 1.5))
                .overlay(PanelShape(radius: max(4, radius - 4)).stroke(T.ink.opacity(strong ? 0.08 : 0), lineWidth: 1).padding(4))
                .overlay { if strong { Rivets() } }
                .background(shape.fill(Color.black.opacity(strong ? 0.35 : 0)).offset(x: 0, y: 4))
        }
    }
}

// MARK: - Buttons

struct ChunkyButtonStyle: ButtonStyle {
    enum Kind { case plain, primary, feed }
    var kind: Kind = .plain
    var small = false
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        Group {
            hog(configuration)
        }
        .opacity(enabled ? 1 : 0.4)
        .contentShape(Rectangle())
    }

    /// Glossy bakelite pill buttons, like a 1950s control console.
    private func hog(_ c: Configuration) -> some View {
        let fill: Color = kind == .feed ? T.accent : kind == .primary ? T.primary : T.paper
        let fg: Color = kind == .feed ? Color(hex: 0xfff6e0) : kind == .primary ? T.onPrimary : T.ink
        let drop: CGFloat = small ? 2 : 3
        return c.label
            .font(hud(small ? 11 : 13))
            .textCase(.uppercase)
            .tracking(small ? 0.6 : 1.2)
            .foregroundStyle(fg)
            .padding(.horizontal, small ? 10 : 16)
            .padding(.vertical, small ? 4 : 8)
            .background(Capsule().fill(fill))
            .overlay(Capsule().fill(LinearGradient(colors: [.white.opacity(0.28), .clear], startPoint: .top, endPoint: .center)).padding(2))
            .overlay(Capsule().stroke(T.ink.opacity(kind == .plain ? 0.45 : 0.25), lineWidth: 1.5))
            .background(Capsule().fill(Color.black.opacity(0.45)).offset(y: c.isPressed ? 0 : drop))
            .offset(y: c.isPressed ? drop : 0)
    }
}

extension ButtonStyle where Self == ChunkyButtonStyle {
    static var chunky: ChunkyButtonStyle { ChunkyButtonStyle() }
    static var chunkyGreen: ChunkyButtonStyle { ChunkyButtonStyle(kind: .primary) }
    static var chunkyFeed: ChunkyButtonStyle { ChunkyButtonStyle(kind: .feed) }
    static var chunkySmall: ChunkyButtonStyle { ChunkyButtonStyle(small: true) }
    static var chunkySmallFeed: ChunkyButtonStyle { ChunkyButtonStyle(kind: .feed, small: true) }
}

struct ChipButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        return configuration.label
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(configuration.isPressed ? T.ink : (T.ink.opacity(0.7)))
            .padding(.horizontal, 10).padding(.vertical, 4)
            .overlay(
                Group {
                    Capsule().stroke(T.ink.opacity(0.35), style: StrokeStyle(lineWidth: 1.2, dash: [2, 3]))
                }
            )
            .contentShape(Rectangle())
    }
}

// MARK: - Containers

struct Card<Content: View>: View {
    var fill: Color = T.paper
    var radius: CGFloat = 16
    @ViewBuilder var content: Content
    var body: some View {
        content
            .panel(fill: fill, radius: radius)
            .shadow(color: .black.opacity(0), radius: 0, x: 0, y: 2)
    }
}

struct Note: View {
    let text: Text
    init(_ s: String) { text = Text(s) }
    init(_ t: Text) { text = t }
    var body: some View {
        text.font(.system(size: 12.5)).foregroundStyle(T.muted)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(PanelShape(radius: 10).fill(T.primary.opacity(0.08)))
    }
}

// MARK: - Background

/// Window background: a 1950s night sky with a ringed planet, or, in light mode,
/// a sunny day with an atomic-age sunburst.
struct SpaceBackground: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        if scheme == .dark {
            ZStack {
                T.bg
                LinearGradient(colors: [T.primary.opacity(0.10), .clear, T.accent.opacity(0.06)], startPoint: .top, endPoint: .bottom)
                Starfield()
                RingedPlanet()
            }
        } else {
            ZStack {
                T.bg
                LinearGradient(colors: [Color(hex: 0xffd46b).opacity(0.55), Color(hex: 0xfff3d6).opacity(0.2), Color(hex: 0xffb38a).opacity(0.22)],
                               startPoint: .top, endPoint: .bottom)
                SunburstSky()
            }
        }
    }
}

/// Where the sun (or the planet, at night) hangs: over the header, right of centre.
func skyAnchor(_ size: CGSize) -> CGPoint { CGPoint(x: size.width - 360, y: 96) }

/// Mid-century sunburst: faint rays fanning out across the window from a
/// spiky atomic-age sun. Turns very slowly.
struct SunburstSky: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 6)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                let c = skyAnchor(size)
                let reach = hypot(max(c.x, size.width - c.x), max(c.y, size.height - c.y)) + 40
                let spin = Angle.degrees((t * 0.8).truncatingRemainder(dividingBy: 360))

                // Background rays: alternating wide wedges.
                let n = 24
                for i in 0..<n where i % 2 == 0 {
                    let a0 = Angle.degrees(Double(i) * 360 / Double(n)) + spin
                    let a1 = a0 + .degrees(360 / Double(n))
                    var w = Path()
                    w.move(to: c)
                    w.addArc(center: c, radius: reach, startAngle: a0, endAngle: a1, clockwise: false)
                    w.closeSubpath()
                    ctx.fill(w, with: .radialGradient(Gradient(colors: [Color(hex: 0xffffff).opacity(0.55), Color(hex: 0xffe9a8).opacity(0.0)]),
                                                     center: c, startRadius: 40, endRadius: reach))
                }

                // Glow.
                let glowR: CGFloat = 150
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - glowR, y: c.y - glowR, width: glowR * 2, height: glowR * 2)),
                         with: .radialGradient(Gradient(colors: [Color(hex: 0xffe27a).opacity(0.75), Color(hex: 0xffe27a).opacity(0)]),
                                               center: c, startRadius: 30, endRadius: glowR))

                // Starburst spikes: long and short, gold and orange, turning the other way.
                let r: CGFloat = 38
                var g = ctx
                g.translateBy(x: c.x, y: c.y)
                g.rotate(by: .degrees(-(t * 3).truncatingRemainder(dividingBy: 360)))
                let spikes = 16
                for i in 0..<spikes {
                    let long = i % 2 == 0
                    let len: CGFloat = long ? r + 30 : r + 15
                    let half: Double = long ? 7 : 6
                    let a = Double(i) * 360 / Double(spikes)
                    func pt(_ deg: Double, _ rad: CGFloat) -> CGPoint {
                        CGPoint(x: cos(deg * .pi / 180) * rad, y: sin(deg * .pi / 180) * rad)
                    }
                    var sp = Path()
                    sp.move(to: pt(a - half, r - 4))
                    sp.addLine(to: pt(a, len))
                    sp.addLine(to: pt(a + half, r - 4))
                    sp.closeSubpath()
                    g.fill(sp, with: .color(Color(hex: long ? 0xf2a516 : 0xe86a1a)))
                }

                // The sun itself.
                let disc = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - r + 3, y: c.y - r + 4, width: r * 2, height: r * 2)),
                         with: .color(Color(hex: 0xb84a0c).opacity(0.35)))
                ctx.fill(disc, with: .radialGradient(Gradient(colors: [Color(hex: 0xfff6c2), Color(hex: 0xffcf3d), Color(hex: 0xf08a12)]),
                                                     center: CGPoint(x: c.x - r * 0.3, y: c.y - r * 0.35), startRadius: 2, endRadius: r * 1.5))
                ctx.stroke(disc, with: .color(Color(hex: 0xb84a0c).opacity(0.6)), lineWidth: 1.5)
                var shine = ctx
                shine.clip(to: disc)
                shine.fill(Path(ellipseIn: CGRect(x: c.x - r * 0.62, y: c.y - r * 0.72, width: r * 0.62, height: r * 0.4)),
                           with: .color(.white.opacity(0.55)))
            }
        }
        .allowsHitTesting(false)
    }
}

struct Starfield: View {
    private struct Star { let x, y, r, phase: Double; let sparkle: Bool }
    private static let stars: [Star] = {
        var g = SeededRandom(seed: 42)
        return (0..<130).map { i in
            Star(x: g.next(), y: g.next(), r: 0.4 + g.next() * 1.1, phase: g.next() * 6.28, sparkle: i % 13 == 0)
        }
    }()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 6)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                for s in Starfield.stars {
                    let a = 0.25 + 0.55 * (0.5 + 0.5 * sin(t * 0.8 + s.phase))
                    let c = CGPoint(x: s.x * size.width, y: s.y * size.height)
                    if s.sparkle {
                        // A four-point atomic-age twinkle.
                        let L = 5 + 3 * a
                        var p = Path()
                        p.move(to: CGPoint(x: c.x, y: c.y - L))
                        p.addQuadCurve(to: CGPoint(x: c.x + L, y: c.y), control: c)
                        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + L), control: c)
                        p.addQuadCurve(to: CGPoint(x: c.x - L, y: c.y), control: c)
                        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - L), control: c)
                        ctx.fill(p, with: .color(T.warn.opacity(0.35 + a * 0.4)))
                    } else {
                        let rect = CGRect(x: c.x, y: c.y, width: s.r * 2, height: s.r * 2)
                        ctx.fill(Path(ellipseIn: rect), with: .color(T.ink.opacity(a * 0.6)))
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// A Saturn-ish planet peeking over the header, drawn with plain shapes.
struct RingedPlanet: View {
    var body: some View {
        Canvas { ctx, size in
            let c = skyAnchor(size)
            let r: CGFloat = 40
            func ring(front: Bool) {
                var g = ctx
                g.translateBy(x: c.x, y: c.y)
                g.rotate(by: .degrees(-16))
                let ell = Path(ellipseIn: CGRect(x: -r * 1.9, y: -r * 0.42, width: r * 3.8, height: r * 0.84))
                g.clip(to: Path(CGRect(x: -r * 2, y: front ? 0 : -r, width: r * 4, height: r)))
                g.stroke(ell, with: .color(T.warn.opacity(0.55)), lineWidth: 4)
                g.stroke(ell.applying(CGAffineTransform(scaleX: 0.86, y: 0.8)), with: .color(T.warn.opacity(0.25)), lineWidth: 2)
            }
            ring(front: false)
            let body = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
            ctx.fill(body, with: .linearGradient(Gradient(colors: [T.primary.opacity(0.75), T.primaryDk.opacity(0.35)]),
                                                 startPoint: CGPoint(x: c.x - r, y: c.y - r), endPoint: CGPoint(x: c.x + r, y: c.y + r)))
            var bands = ctx
            bands.clip(to: body)
            for dy in stride(from: -r, through: r, by: 14) {
                bands.fill(Path(CGRect(x: c.x - r, y: c.y + dy, width: r * 2, height: 4)), with: .color(.white.opacity(0.08)))
            }
            ring(front: true)
        }
        .allowsHitTesting(false)
    }
}

/// Tiny deterministic RNG so the starfield is the same every launch.
struct SeededRandom {
    private var state: UInt64
    init(seed: UInt64) { state = seed &* 6364136223846793005 &+ 1442695040888963407 }
    mutating func next() -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Double((state >> 33) & 0xFFFFFF) / Double(0xFFFFFF)
    }
}
