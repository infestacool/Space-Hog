import SwiftUI

struct GoblinPalette {
    var skin: Color
    var skinDark: Color
    var ink: Color
    var mouth = Color(hex: 0x5a1f1f)

    static let themed = GoblinPalette(skin: T.goblin, skinDark: T.goblinDk, ink: T.ink)
    static let icon = GoblinPalette(skin: Color(hex: 0x86c96a), skinDark: Color(hex: 0x4f8f39), ink: Color(hex: 0x15130e))
}

/// The goblin himself. Chomps while scanning, blinks when bored.
struct GoblinView: View {
    var chomping = false
    var palette = GoblinPalette.themed

    var body: some View {
        TimelineView(.animation(minimumInterval: chomping ? 1.0 / 30 : 1.0 / 12)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                drawGoblin(&ctx, size: size, t: t, chomping: chomping, palette: palette)
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

private func P(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

func drawGoblin(_ ctx: inout GraphicsContext, size: CGSize, t: Double, chomping: Bool, palette: GoblinPalette) {
    // Artwork lives in a 110×110 box (ears poke out past 0…100).
    let s = min(size.width, size.height) / 110
    ctx.translateBy(x: (size.width - 110 * s) / 2 + 5 * s, y: (size.height - 110 * s) / 2 + 5 * s)
    ctx.scaleBy(x: s, y: s)

    let ink = GraphicsContext.Shading.color(palette.ink)
    let thick = StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)

    // ears (wiggle a little while munching)
    let wiggle = chomping ? sin(t * 9) * 2.0 : 0
    for (tip, a, b) in [(P(-2, 26 + wiggle), P(18, 42), P(22, 34)), (P(102, 26 - wiggle), P(82, 42), P(78, 34))] {
        var ear = Path()
        ear.move(to: a); ear.addLine(to: tip); ear.addLine(to: b); ear.closeSubpath()
        ctx.fill(ear, with: .color(palette.skinDark))
        ctx.stroke(ear, with: ink, style: thick)
    }

    // head
    let head = Path(ellipseIn: CGRect(x: 16, y: 20, width: 68, height: 64))
    ctx.fill(head, with: .color(palette.skin))
    ctx.stroke(head, with: ink, style: thick)

    // tuft
    var tuft = Path()
    tuft.move(to: P(44, 21))
    tuft.addQuadCurve(to: P(52, 14), control: P(46, 10))
    tuft.addQuadCurve(to: P(58, 16), control: P(54, 6))
    ctx.stroke(tuft, with: ink, style: thick)

    // eyes — blink every ~5s, dart around while munching
    let phase = t.truncatingRemainder(dividingBy: 5.2)
    let lid: CGFloat = phase > 5.05 ? 0.12 : 1
    let dart = chomping ? CGFloat(sin(t * 3.1)) * 2 : 0
    func eye(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ pr: CGFloat, _ pdx: CGFloat, _ pdy: CGFloat) {
        var c = ctx
        c.translateBy(x: cx, y: cy)
        c.scaleBy(x: 1, y: lid)
        let e = Path(ellipseIn: CGRect(x: -rx, y: -ry, width: 2 * rx, height: 2 * ry))
        c.fill(e, with: .color(.white))
        c.stroke(e, with: ink, lineWidth: 2)
        c.fill(Path(ellipseIn: CGRect(x: pdx + dart - pr, y: pdy - pr, width: 2 * pr, height: 2 * pr)), with: ink)
    }
    eye(38, 46, 8, 9, 4, 2, 1)
    eye(63, 44, 10, 11, 4.5, 2, 2)

    // nose
    var nose = Path()
    nose.move(to: P(50, 52))
    nose.addQuadCurve(to: P(49, 60), control: P(55, 58))
    ctx.stroke(nose, with: ink, style: StrokeStyle(lineWidth: 2, lineCap: .round))

    // upper lip
    var lip = Path()
    lip.move(to: P(30, 65))
    lip.addQuadCurve(to: P(72, 63), control: P(50, 72))
    ctx.stroke(lip, with: ink, style: thick)

    // jaw + teeth
    let drop = chomping ? CGFloat(sin(t * 18) + 1) * 2.6 : 0
    var j = ctx
    j.translateBy(x: 0, y: drop)
    var jaw = Path()
    jaw.move(to: P(32, 66))
    jaw.addQuadCurve(to: P(70, 64), control: P(50, 82))
    jaw.closeSubpath()
    j.fill(jaw, with: .color(palette.mouth))
    j.stroke(jaw, with: ink, style: thick)
    var teeth = Path()
    teeth.move(to: P(40, 69)); teeth.addLine(to: P(43, 75)); teeth.addLine(to: P(46, 70)); teeth.closeSubpath()
    teeth.move(to: P(56, 70)); teeth.addLine(to: P(59, 76)); teeth.addLine(to: P(62, 68)); teeth.closeSubpath()
    j.fill(teeth, with: .color(.white))
    j.stroke(teeth, with: ink, lineWidth: 1.2)
}

/// 1024×1024 app icon: chunky stylized "DG" lettering (rendered by `--render-icon`).
struct AppIconArt: View {
    private let green = Color(hex: 0x86c96a)
    private let ink = Color(hex: 0x15130e)
    private let font = Font.system(size: 430, weight: .black, design: .rounded)

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 186, style: .continuous)
                .fill(Color(hex: 0x2c1f57))
                .frame(width: 824, height: 824)
            RoundedRectangle(cornerRadius: 186, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 6)
                .frame(width: 824, height: 824)
            HStack(spacing: -46) {
                letter("D", tilt: -9, lift: -22)
                letter("G", tilt: 8, lift: 26)
            }
            .offset(x: -6, y: -8)
        }
        .frame(width: 1024, height: 1024)
    }

    /// One cartoon letter: thick dark outline, chunky drop shadow, slight tilt.
    private func letter(_ s: String, tilt: Double, lift: CGFloat) -> some View {
        let outline: CGFloat = 16
        return ZStack {
            ForEach(0..<24, id: \.self) { i in
                let a = Double(i) / 24 * 2 * .pi
                Text(s).font(font).foregroundStyle(ink)
                    .offset(x: cos(a) * outline, y: sin(a) * outline + 26)   // shadow
            }
            ForEach(0..<24, id: \.self) { i in
                let a = Double(i) / 24 * 2 * .pi
                Text(s).font(font).foregroundStyle(ink)
                    .offset(x: cos(a) * outline, y: sin(a) * outline)       // outline
            }
            Text(s).font(font).foregroundStyle(green)
        }
        .rotationEffect(.degrees(tilt))
        .offset(y: lift)
    }
}
