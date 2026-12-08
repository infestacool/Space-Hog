import SwiftUI
import AppKit

extension NSColor {
    convenience init(hex: UInt32) {
        self.init(srgbRed: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255,
                  blue: CGFloat(hex & 0xff) / 255, alpha: 1)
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

/// Theme tokens. Dark is the default appearance.
enum T {
    static let bg = Color(light: 0xf4eedd, dark: 0x16180f)
    static let paper = Color(light: 0xfffaf0, dark: 0x21241a)
    static let ink = Color(light: 0x2a2822, dark: 0xece8da)
    static let muted = Color(light: 0x6f6a5c, dark: 0xa39f8f)
    static let line = Color(light: 0xe3d9bf, dark: 0x353a2a)
    static let goblin = Color(light: 0x6aa84f, dark: 0x86c96a)
    static let goblinDk = Color(light: 0x3f7a2b, dark: 0x5f9c47)
    static let accent = Color(light: 0x7c4ddf, dark: 0xa78bfa)
    static let warn = Color(hex: 0xe0a526)
    static let danger = Color(hex: 0xd9534f)
    static let tileInk = Color(light: 0x1f1d18, dark: 0xf4f1e6)
    static let onGoblin = Color(hex: 0x10200a)

    static func safety(_ s: Safety) -> Color {
        switch s {
        case .safe: return Color(hex: 0x3f9b4a)
        case .think: return Color(hex: 0xc9921c)
        case .care: return Color(hex: 0xc94f4f)
        }
    }
}

func fun(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
    .system(size: size, weight: weight, design: .rounded)
}

func mono(_ size: CGFloat = 11) -> Font {
    .system(size: size, design: .monospaced)
}

// MARK: - Chunky cartoon button

struct ChunkyButtonStyle: ButtonStyle {
    var fill: Color = T.paper
    var fg: Color = T.ink
    var small = false
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        let r: CGFloat = small ? 8 : 11
        let drop: CGFloat = small ? 2 : 3
        let pressed = configuration.isPressed
        return configuration.label
            .font(fun(small ? 12 : 14, .medium))
            .foregroundStyle(fg)
            .padding(.horizontal, small ? 9 : 14)
            .padding(.vertical, small ? 3 : 7)
            .background(RoundedRectangle(cornerRadius: r).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: r).stroke(T.ink, lineWidth: 2))
            .background(RoundedRectangle(cornerRadius: r).fill(T.ink).offset(y: pressed ? 0 : drop))
            .offset(y: pressed ? drop : 0)
            .opacity(enabled ? 1 : 0.45)
            .contentShape(Rectangle())
    }
}

extension ButtonStyle where Self == ChunkyButtonStyle {
    static var chunky: ChunkyButtonStyle { ChunkyButtonStyle() }
    static var chunkyGreen: ChunkyButtonStyle { ChunkyButtonStyle(fill: T.goblin, fg: T.onGoblin) }
    static var chunkyFeed: ChunkyButtonStyle { ChunkyButtonStyle(fill: T.accent, fg: .white) }
    static var chunkySmall: ChunkyButtonStyle { ChunkyButtonStyle(small: true) }
    static var chunkySmallFeed: ChunkyButtonStyle { ChunkyButtonStyle(fill: T.accent, fg: .white, small: true) }
}

struct ChipButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12))
            .foregroundStyle(configuration.isPressed ? T.ink : T.muted)
            .padding(.horizontal, 10).padding(.vertical, 4)
            .overlay(Capsule().strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])).foregroundStyle(T.muted))
            .contentShape(Capsule())
    }
}

// MARK: - Cartoon card

struct Card<Content: View>: View {
    var fill: Color = T.paper
    var radius: CGFloat = 16
    @ViewBuilder var content: Content
    var body: some View {
        content
            .background(RoundedRectangle(cornerRadius: radius).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: radius).stroke(T.ink, lineWidth: 2))
            .shadow(color: .black.opacity(0.18), radius: 0, x: 0, y: 2)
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
            .background(RoundedRectangle(cornerRadius: 10).fill(T.bg))
    }
}
