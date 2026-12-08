import SwiftUI

/// The Disk Goblin mark: chunky "DG" letters on a purple tile. Used as the app icon
/// and in the app itself. While munching, the letters bob like a chewing jaw.
struct DGMark: View {
    var size: CGFloat
    var munching = false

    var body: some View {
        if munching {
            TimelineView(.animation(minimumInterval: 1.0 / 30)) { tl in
                tile(t: tl.date.timeIntervalSinceReferenceDate)
            }
        } else {
            tile(t: nil)
        }
    }

    // Designed on an 824pt tile (the icon's rounded square), scaled to `size`.
    private func tile(t: Double?) -> some View {
        let s = size / 824
        let chew = t.map { CGFloat(sin($0 * 9)) * 22 } ?? 0
        return ZStack {
            RoundedRectangle(cornerRadius: 186 * s, style: .continuous)
                .fill(Color(hex: 0x2c1f57))
            RoundedRectangle(cornerRadius: 186 * s, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: max(1, 6 * s))
            HStack(spacing: -46 * s) {
                DGLetter(text: "D", scale: s, tilt: -9, lift: -22 + chew)
                DGLetter(text: "G", scale: s, tilt: 8, lift: 26 - chew)
            }
            .offset(x: -6 * s, y: -8 * s)
        }
        .frame(width: size, height: size)
    }
}

/// One cartoon letter: thick dark outline, chunky drop shadow, slight tilt.
private struct DGLetter: View {
    let text: String
    let scale: CGFloat
    let tilt: Double
    let lift: CGFloat

    private let green = Color(hex: 0x86c96a)
    private let ink = Color(hex: 0x15130e)

    var body: some View {
        let font = Font.system(size: 430 * scale, weight: .black, design: .rounded)
        let outline = 16 * scale
        let rings = scale > 0.4 ? 24 : 12
        ZStack {
            ForEach(0..<rings, id: \.self) { i in
                let a = Double(i) / Double(rings) * 2 * .pi
                Text(text).font(font).foregroundStyle(ink)
                    .offset(x: cos(a) * outline, y: sin(a) * outline + 26 * scale)   // drop shadow
            }
            ForEach(0..<rings, id: \.self) { i in
                let a = Double(i) / Double(rings) * 2 * .pi
                Text(text).font(font).foregroundStyle(ink)
                    .offset(x: cos(a) * outline, y: sin(a) * outline)               // outline
            }
            Text(text).font(font).foregroundStyle(green)
        }
        .rotationEffect(.degrees(tilt))
        .offset(y: lift * scale)
    }
}

/// The Space Hog mark: neon "SH" letters on a deep-space tile. While scanning,
/// a sensor beam sweeps across and the glow pulses.
struct SHMark: View {
    var size: CGFloat
    var munching = false

    var body: some View {
        if munching {
            TimelineView(.animation(minimumInterval: 1.0 / 30)) { tl in
                tile(t: tl.date.timeIntervalSinceReferenceDate)
            }
        } else {
            tile(t: nil)
        }
    }

    private func tile(t: Double?) -> some View {
        let s = size / 824
        let cyan = Color(hex: 0x3ee6ff), magenta = Color(hex: 0xff4fd8)
        let pulse = t.map { 0.75 + 0.25 * sin($0 * 6) } ?? 1
        let beam = t.map { CGFloat(($0 * 0.9).truncatingRemainder(dividingBy: 1)) } ?? -1
        return ZStack {
            RoundedRectangle(cornerRadius: 186 * s, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0x0d1a3a), Color(hex: 0x03060f)], startPoint: .top, endPoint: .bottom))
            Chamfer(cut: 70 * s)
                .stroke(cyan.opacity(0.35), lineWidth: max(1, 5 * s))
                .padding(64 * s)
            // scanlines
            Canvas { ctx, sz in
                var y: CGFloat = 0
                while y < sz.height {
                    ctx.fill(Path(CGRect(x: 0, y: y, width: sz.width, height: max(0.5, 2 * s))), with: .color(.white.opacity(0.035)))
                    y += max(2, 9 * s)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 186 * s, style: .continuous))
            HStack(spacing: -10 * s) {
                neon("S", color: cyan, s: s, pulse: pulse)
                neon("H", color: magenta, s: s, pulse: pulse)
            }
            .offset(x: -8 * s, y: -6 * s)
            if beam >= 0 {
                Rectangle()
                    .fill(LinearGradient(colors: [.clear, cyan.opacity(0.55), .clear], startPoint: .top, endPoint: .bottom))
                    .frame(height: 70 * s)
                    .offset(y: (beam - 0.5) * 824 * s)
                    .clipShape(RoundedRectangle(cornerRadius: 186 * s, style: .continuous))
                    .blendMode(.screen)
            }
        }
        .frame(width: size, height: size)
    }

    private func neon(_ text: String, color: Color, s: CGFloat, pulse: Double) -> some View {
        let font = Font.system(size: 360 * s, weight: .black).width(.expanded).italic()
        return ZStack {
            Text(text).font(font).foregroundStyle(color.opacity(0.9 * pulse)).blur(radius: 26 * s)
            Text(text).font(font).foregroundStyle(color.opacity(0.8)).blur(radius: 8 * s)
            Text(text).font(font).foregroundStyle(
                LinearGradient(colors: [.white, color], startPoint: .top, endPoint: .bottom))
        }
    }
}

/// Whichever mark the current skin uses.
struct BrandMark: View {
    var size: CGFloat
    var munching = false
    var body: some View {
        if Skin.current.isHog { SHMark(size: size, munching: munching) } else { DGMark(size: size, munching: munching) }
    }
}

/// 1024×1024 app icon for a skin (rendered by `--render-icon`, and used for the Dock icon).
struct AppIconArt: View {
    var skin: Skin = .goblin
    var body: some View {
        Group {
            if skin.isHog { SHMark(size: 824) } else { DGMark(size: 824) }
        }
        .frame(width: 1024, height: 1024)
    }
}
