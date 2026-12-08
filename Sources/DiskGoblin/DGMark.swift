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

/// 1024×1024 app icon (rendered by `--render-icon`).
struct AppIconArt: View {
    var body: some View {
        DGMark(size: 824).frame(width: 1024, height: 1024)
    }
}
