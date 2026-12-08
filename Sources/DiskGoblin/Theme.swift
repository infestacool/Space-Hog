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

    static let spaceHog = Palette(
        bg: Color(light: 0xe9eff9, dark: 0x050913), paper: Color(light: 0xffffff, dark: 0x0b1326),
        ink: Color(light: 0x0b1630, dark: 0xd4ecff), muted: Color(light: 0x56688a, dark: 0x6f88ab),
        line: Color(light: 0xc9d6ec, dark: 0x1a2a4a), primary: Color(light: 0x0090b8, dark: 0x3ee6ff),
        primaryDk: Color(light: 0x006b8a, dark: 0x1795b8), accent: Color(light: 0xc21f9c, dark: 0xff4fd8),
        warn: Color(hex: 0xffb020), danger: Color(hex: 0xff4560), tileInk: Color(light: 0x0b1630, dark: 0xeaf7ff),
        onPrimary: Color(light: 0xffffff, dark: 0x02111a),
        safe: Color(light: 0x0f9e74, dark: 0x2ee6a6), think: Color(hex: 0xe39a12), care: Color(hex: 0xff4560))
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

/// Display font: rounded for the goblin, monospaced HUD type for the hog.
func fun(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
    .system(size: size, weight: weight, design: Skin.current.isHog ? .monospaced : .rounded)
}

func mono(_ size: CGFloat = 11) -> Font {
    .system(size: size, design: .monospaced)
}

// MARK: - Shapes

/// A rectangle with its corners cut off — the sci-fi HUD frame.
struct Chamfer: Shape {
    var cut: CGFloat
    func path(in r: CGRect) -> Path {
        let c = min(cut, r.width / 2, r.height / 2)
        var p = Path()
        p.move(to: CGPoint(x: r.minX + c, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - c, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY + c))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - c))
        p.addLine(to: CGPoint(x: r.maxX - c, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + c, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY - c))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + c))
        p.closeSubpath()
        return p
    }
}

/// Rounded for the goblin, chamfered for the hog.
struct SkinShape: Shape {
    var radius: CGFloat
    func path(in r: CGRect) -> Path {
        Skin.current.isHog ? Chamfer(cut: max(4, radius * 0.6)).path(in: r)
                           : RoundedRectangle(cornerRadius: radius).path(in: r)
    }
}

extension View {
    /// A themed container: cartoon outline (goblin) or glowing HUD frame (hog).
    func skinPanel(fill: Color = T.paper, radius: CGFloat = 16, strong: Bool = true) -> some View {
        let shape = SkinShape(radius: radius)
        return Group {
            if Skin.current.isHog {
                self
                    .background(shape.fill(fill.opacity(0.92)))
                    .overlay(shape.stroke(T.goblin.opacity(strong ? 0.55 : 0.3), lineWidth: 1.2))
                    .shadow(color: T.goblin.opacity(strong ? 0.16 : 0.0), radius: 10)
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

    private func hog(_ c: Configuration) -> some View {
        let color: Color = kind == .feed ? T.accent : T.goblin
        let filled = kind != .plain
        let shape = Chamfer(cut: small ? 5 : 8)
        return c.label
            .font(.system(size: small ? 11 : 13, weight: .semibold, design: .monospaced))
            .textCase(.uppercase)
            .tracking(small ? 0.6 : 1.1)
            .foregroundStyle(filled ? T.onGoblin : color)
            .padding(.horizontal, small ? 9 : 14)
            .padding(.vertical, small ? 3 : 7)
            .background(shape.fill(filled ? color.opacity(c.isPressed ? 0.75 : 1) : color.opacity(c.isPressed ? 0.25 : 0.08)))
            .overlay(shape.stroke(color, lineWidth: 1.2))
            .shadow(color: color.opacity(filled ? 0.45 : 0.2), radius: c.isPressed ? 2 : 7)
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
            .font(hog ? mono(11.5) : .system(size: 12))
            .foregroundStyle(configuration.isPressed ? T.ink : (hog ? T.goblin.opacity(0.8) : T.muted))
            .padding(.horizontal, 10).padding(.vertical, 4)
            .overlay(
                Group {
                    if hog {
                        Chamfer(cut: 5).stroke(T.goblin.opacity(0.45), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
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
            .background(SkinShape(radius: 10).fill(Skin.current.isHog ? T.goblin.opacity(0.06) : T.bg))
            .overlay(alignment: .leading) {
                if Skin.current.isHog { Rectangle().fill(T.goblin.opacity(0.6)).frame(width: 2) }
            }
    }
}

// MARK: - Background

/// Window background: flat paper for the goblin, a quiet twinkling starfield for the hog.
struct SkinBackground: View {
    var body: some View {
        if Skin.current.isHog {
            ZStack {
                T.bg
                RadialGradient(colors: [T.goblin.opacity(0.07), .clear], center: .topLeading, startRadius: 0, endRadius: 900)
                RadialGradient(colors: [T.accent.opacity(0.06), .clear], center: .bottomTrailing, startRadius: 0, endRadius: 800)
                Starfield()
            }
        } else {
            T.bg
        }
    }
}

struct Starfield: View {
    private struct Star { let x, y, r, phase: Double }
    private static let stars: [Star] = {
        var g = SeededRandom(seed: 42)
        return (0..<170).map { _ in Star(x: g.next(), y: g.next(), r: 0.4 + g.next() * 1.2, phase: g.next() * 6.28) }
    }()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 6)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                for s in Starfield.stars {
                    let a = 0.25 + 0.55 * (0.5 + 0.5 * sin(t * 0.8 + s.phase))
                    let rect = CGRect(x: s.x * size.width, y: s.y * size.height, width: s.r * 2, height: s.r * 2)
                    ctx.fill(Path(ellipseIn: rect), with: .color(T.ink.opacity(a * 0.7)))
                }
            }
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
