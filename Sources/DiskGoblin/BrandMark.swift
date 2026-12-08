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

/// The Space Hog mark: 1950s B-movie poster letters "SH" with an orbit ring around them,
/// on a midnight tile with a couple of twinkles. While scanning, a little moon orbits the ring.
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

    private let cream = Color(hex: 0xf6ecd0), red = Color(hex: 0xe8452c), mustard = Color(hex: 0xf5b82e)
    private let teal = Color(hex: 0x4fd1c5)

    private func tile(t: Double?) -> some View {
        let s = size / 824
        let corner = RoundedRectangle(cornerRadius: 186 * s, style: .continuous)
        let moonAngle = t.map { $0 * 2.2 } ?? 0.55
        return ZStack {
            corner.fill(LinearGradient(colors: [Color(hex: 0x1d4466), Color(hex: 0x0c1626)], startPoint: .top, endPoint: .bottom))
            corner.strokeBorder(cream.opacity(0.14), lineWidth: max(1, 6 * s))
            // twinkles
            Canvas { ctx, sz in
                for (x, y, L) in [(0.18, 0.2, 34.0), (0.84, 0.16, 24.0), (0.8, 0.84, 30.0), (0.14, 0.8, 18.0)] {
                    let c = CGPoint(x: x * sz.width, y: y * sz.height)
                    let l = L * s
                    var p = Path()
                    p.move(to: CGPoint(x: c.x, y: c.y - l))
                    p.addQuadCurve(to: CGPoint(x: c.x + l, y: c.y), control: c)
                    p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + l), control: c)
                    p.addQuadCurve(to: CGPoint(x: c.x - l, y: c.y), control: c)
                    p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - l), control: c)
                    ctx.fill(p, with: .color(mustard.opacity(0.85)))
                }
            }
            orbit(s: s, front: false, moon: moonAngle)
            HStack(spacing: -4 * s) {
                letter("S", s: s)
                letter("H", s: s)
            }
            .rotationEffect(.degrees(-6))
            .offset(x: -6 * s, y: 4 * s)
            orbit(s: s, front: true, moon: moonAngle)
        }
        .frame(width: size, height: size)
        .clipShape(corner)
    }

    /// One half of the tilted ring (back half behind the letters, front half over them).
    private func orbit(s: CGFloat, front: Bool, moon: Double) -> some View {
        Canvas { ctx, sz in
            let c = CGPoint(x: sz.width / 2, y: sz.height / 2 + 10 * s)
            var g = ctx
            g.translateBy(x: c.x, y: c.y)
            g.rotate(by: .degrees(-18))
            let rx = 360 * s, ry = 96 * s
            g.clip(to: Path(CGRect(x: -sz.width, y: front ? 0 : -sz.height, width: sz.width * 2, height: sz.height)))
            let ell = Path(ellipseIn: CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2))
            g.stroke(ell, with: .color(Color.black.opacity(0.35)), lineWidth: 30 * s)
            g.stroke(ell, with: .color(teal), lineWidth: 18 * s)
            let p = CGPoint(x: cos(moon) * rx, y: sin(moon) * ry)
            if (p.y >= 0) == front {
                let r = 34 * s
                g.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)), with: .color(mustard))
                g.fill(Path(ellipseIn: CGRect(x: p.x - r * 0.35, y: p.y - r * 0.55, width: r * 0.5, height: r * 0.5)),
                       with: .color(.white.opacity(0.45)))
            }
        }
    }

    private func letter(_ text: String, s: CGFloat) -> some View {
        let font = Font.custom("Futura-CondensedExtraBold", size: 520 * s)
        return ZStack {
            Text(text).font(font).foregroundStyle(red).offset(x: 22 * s, y: 22 * s)            // poster drop
            Text(text).font(font).foregroundStyle(Color(hex: 0x0c1626)).offset(x: 10 * s, y: 10 * s)
            Text(text).font(font).foregroundStyle(
                LinearGradient(colors: [Color(hex: 0xfffbea), cream, mustard.opacity(0.9)], startPoint: .top, endPoint: .bottom))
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
