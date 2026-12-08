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

    static let goblin = Palette(
        bg: Color(light: 0xf4eedd, dark: 0x16180f), paper: Color(light: 0xfffaf0, dark: 0x21241a),
        ink: Color(light: 0x2a2822, dark: 0xece8da), muted: Color(light: 0x6f6a5c, dark: 0xa39f8f),
        line: Color(light: 0xe3d9bf, dark: 0x353a2a), primary: Color(light: 0x6aa84f, dark: 0x86c96a),
        primaryDk: Color(light: 0x3f7a2b, dark: 0x5f9c47), accent: Color(light: 0x7c4ddf, dark: 0xa78bfa),
        warn: Color(hex: 0xe0a526), danger: Color(hex: 0xd9534f), tileInk: Color(light: 0x1f1d18, dark: 0xf4f1e6),
        onPrimary: Color(hex: 0x10200a),
        safe: Color(hex: 0x3f9b4a), think: Color(hex: 0xc9921c), care: Color(hex: 0xc94f4f))

    /// 1950s atomic-age: midnight sky, cream type, turquoise, rocket red, mustard.
    static let spaceHog = Palette(
        bg: Color(light: 0xf1e6cc, dark: 0x0c1626), paper: Color(light: 0xfbf5e6, dark: 0x14243b),
        ink: Color(light: 0x1b2738, dark: 0xf4ead0), muted: Color(light: 0x66727f, dark: 0x97a8b4),
        line: Color(light: 0xdccfae, dark: 0x2a4260), primary: Color(light: 0x1c8c84, dark: 0x4fd1c5),
        primaryDk: Color(light: 0x136760, dark: 0x2a9d93), accent: Color(light: 0xd63a22, dark: 0xff6a45),
        warn: Color(hex: 0xf5b82e), danger: Color(hex: 0xff4b3a), tileInk: Color(light: 0x1b2738, dark: 0xfdf6e3),
        onPrimary: Color(light: 0xffffff, dark: 0x0c1626),
        safe: Color(light: 0x2f8f57, dark: 0x7dd99a), think: Color(light: 0xc98a0c, dark: 0xf5b82e),
        care: Color(light: 0xd63a22, dark: 0xff6a45))
}

/// Theme tokens for the current skin.
enum T {
    static var p: Palette { Skin.current.isHog ? .spaceHog : .goblin }
    static var bg: Color { p.bg }
    static var paper: Color { p.paper }
    static var ink: Color { p.ink }
    static var muted: Color { p.muted }
    static var line: Color { p.line }
    static var goblin: Color { p.primary }      // primary accent
    static var goblinDk: Color { p.primaryDk }
    static var accent: Color { p.accent }
    static var warn: Color { p.warn }
    static var danger: Color { p.danger }
    static var tileInk: Color { p.tileInk }
    static var onGoblin: Color { p.onPrimary }

    static func safety(_ s: Safety) -> Color {
        switch s {
        case .safe: return p.safe
        case .think: return p.think
        case .care: return p.care
        }
    }
}

/// Display font: rounded for the goblin, space-age Futura for the hog.
func fun(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
    guard Skin.current.isHog else { return .system(size: size, weight: weight, design: .rounded) }
    let heavy = weight == .bold || weight == .heavy || weight == .black
    return .custom(heavy ? "Futura-Bold" : "Futura-Medium", size: size)
}

/// Small all-caps labels (hog): bold Futura.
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

/// Soft, generously rounded "bakelite" corners for the hog.
struct Retro: Shape {
    var cut: CGFloat
    func path(in r: CGRect) -> Path {
        RoundedRectangle(cornerRadius: min(cut * 1.6, r.height / 2, r.width / 2), style: .continuous).path(in: r)
    }
}

/// Rounded for the goblin, extra-round continuous corners for the hog.
struct SkinShape: Shape {
    var radius: CGFloat
    func path(in r: CGRect) -> Path {
        Skin.current.isHog ? RoundedRectangle(cornerRadius: min(radius * 1.25, r.height / 2), style: .continuous).path(in: r)
                           : RoundedRectangle(cornerRadius: radius).path(in: r)
    }
}

/// Four little rivets in the corners of a hog panel.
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
    /// Hog: a hard, printed-poster drop shadow instead of a neon glow. Goblin: nothing.
    func retroShadow(_ d: CGFloat = 2) -> some View {
        shadow(color: Skin.current.isHog ? .black.opacity(0.45) : .clear, radius: 0, x: d, y: d)
    }
}

extension View {
    /// A themed container: cartoon outline (goblin) or glowing HUD frame (hog).
    func skinPanel(fill: Color = T.paper, radius: CGFloat = 16, strong: Bool = true) -> some View {
        let shape = SkinShape(radius: radius)
        return Group {
            if Skin.current.isHog {
                self
                    .background(shape.fill(fill.opacity(0.96)))
                    .overlay(shape.stroke(T.ink.opacity(strong ? 0.38 : 0.2), lineWidth: 1.5))
                    .overlay(SkinShape(radius: max(4, radius - 4)).stroke(T.ink.opacity(strong ? 0.08 : 0), lineWidth: 1).padding(4))
                    .overlay { if strong { Rivets() } }
                    .background(shape.fill(Color.black.opacity(strong ? 0.35 : 0)).offset(x: 0, y: 4))
            } else {
                self
                    .background(shape.fill(fill))
                    .overlay(shape.stroke(strong ? T.ink : T.line, lineWidth: 2))
            }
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
            if Skin.current.isHog { hog(configuration) } else { goblin(configuration) }
        }
        .opacity(enabled ? 1 : 0.4)
        .contentShape(Rectangle())
    }

    private func goblin(_ c: Configuration) -> some View {
        let r: CGFloat = small ? 8 : 11
        let drop: CGFloat = small ? 2 : 3
        let fill: Color = kind == .primary ? T.goblin : kind == .feed ? T.accent : T.paper
        let fg: Color = kind == .primary ? T.onGoblin : kind == .feed ? .white : T.ink
        return c.label
            .font(fun(small ? 12 : 14, .medium))
            .foregroundStyle(fg)
            .padding(.horizontal, small ? 9 : 14)
            .padding(.vertical, small ? 3 : 7)
            .background(RoundedRectangle(cornerRadius: r).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: r).stroke(T.ink, lineWidth: 2))
            .background(RoundedRectangle(cornerRadius: r).fill(T.ink).offset(y: c.isPressed ? 0 : drop))
            .offset(y: c.isPressed ? drop : 0)
    }

    /// Hog: glossy bakelite pill buttons, like a 1950s control console.
    private func hog(_ c: Configuration) -> some View {
        let fill: Color = kind == .feed ? T.accent : kind == .primary ? T.goblin : T.paper
        let fg: Color = kind == .feed ? Color(hex: 0xfff6e0) : kind == .primary ? T.onGoblin : T.ink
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
        let hog = Skin.current.isHog
        return configuration.label
            .font(.system(size: 12, weight: hog ? .medium : .regular))
            .foregroundStyle(configuration.isPressed ? T.ink : (hog ? T.ink.opacity(0.7) : T.muted))
            .padding(.horizontal, 10).padding(.vertical, 4)
            .overlay(
                Group {
                    if hog {
                        Capsule().stroke(T.ink.opacity(0.35), style: StrokeStyle(lineWidth: 1.2, dash: [2, 3]))
                    } else {
                        Capsule().strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])).foregroundStyle(T.muted)
                    }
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
            .skinPanel(fill: fill, radius: radius)
            .shadow(color: .black.opacity(Skin.current.isHog ? 0 : 0.18), radius: 0, x: 0, y: 2)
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
            .background(SkinShape(radius: 10).fill(Skin.current.isHog ? T.goblin.opacity(0.08) : T.bg))
    }
}

// MARK: - Background

/// Window background: flat paper for the goblin; a 1950s night sky with a ringed planet for the hog.
struct SkinBackground: View {
    var body: some View {
        if Skin.current.isHog {
            ZStack {
                T.bg
                LinearGradient(colors: [T.goblin.opacity(0.10), .clear, T.accent.opacity(0.06)], startPoint: .top, endPoint: .bottom)
                Starfield()
                RingedPlanet()
            }
        } else {
            T.bg
        }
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
            let c = CGPoint(x: size.width - 360, y: 96)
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
            ctx.fill(body, with: .linearGradient(Gradient(colors: [T.goblin.opacity(0.75), T.goblinDk.opacity(0.35)]),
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
