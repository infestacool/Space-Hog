import SwiftUI

struct Tile {
    let item: Item
    let rect: CGRect
    let hue: Double
    let depth: Int
    let header: Bool
}

/// Squarified treemap layout (Bruls, Huizing, van Wijk).
func squarify(_ items: [Item], in bounds: CGRect) -> [(Item, CGRect)] {
    let total = items.reduce(0.0) { $0 + Double($1.size) }
    guard total > 0, bounds.width > 0, bounds.height > 0 else { return [] }
    let scale = Double(bounds.width * bounds.height) / total
    let nodes = items.filter { $0.size > 0 }.map { ($0, Double($0.size) * scale) }
    var r = bounds
    var out: [(Item, CGRect)] = []

    func worst(_ row: [(Item, Double)], _ side: Double) -> Double {
        let s = row.reduce(0) { $0 + $1.1 }
        let mx = row.map(\.1).max() ?? 0, mn = row.map(\.1).min() ?? 0
        guard s > 0, mn > 0 else { return .infinity }
        return max(side * side * mx / (s * s), (s * s) / (side * side * mn))
    }
    func place(_ row: [(Item, Double)]) {
        let s = row.reduce(0) { $0 + $1.1 }
        if r.width >= r.height {
            let cw = CGFloat(s) / r.height
            var y = r.minY
            for (it, a) in row {
                let h = CGFloat(a) / cw
                out.append((it, CGRect(x: r.minX, y: y, width: cw, height: h)))
                y += h
            }
            r = CGRect(x: r.minX + cw, y: r.minY, width: r.width - cw, height: r.height)
        } else {
            let rh = CGFloat(s) / r.width
            var x = r.minX
            for (it, a) in row {
                let w = CGFloat(a) / rh
                out.append((it, CGRect(x: x, y: r.minY, width: w, height: rh)))
                x += w
            }
            r = CGRect(x: r.minX, y: r.minY + rh, width: r.width, height: r.height - rh)
        }
    }

    var row: [(Item, Double)] = []
    var i = 0
    while i < nodes.count {
        let side = Double(min(r.width, r.height))
        let n = nodes[i]
        if row.isEmpty || worst(row + [n], side) <= worst(row, side) {
            row.append(n); i += 1
        } else {
            place(row); row = []
        }
    }
    if !row.isEmpty { place(row) }
    return out
}

private let goblinHues: [Double] = [140, 35, 265, 195, 345, 55, 95, 310, 15, 225]
private let hogHues: [Double] = [190, 300, 265, 165, 330, 45, 210, 280, 140, 20]

func layoutTiles(_ root: Item, size: CGSize) -> [Tile] {
    var tiles: [Tile] = []
    for (i, (it, r)) in squarify(root.children, in: CGRect(origin: .zero, size: size)).enumerated() {
        let hues = Skin.current.isHog ? hogHues : goblinHues
        let hue = hues[i % hues.count] / 360
        let header = it.isDir && !it.children.isEmpty && r.width > 70 && r.height > 46
        tiles.append(Tile(item: it, rect: r, hue: hue, depth: 0, header: header))
        if header {
            let inner = CGRect(x: r.minX + 2, y: r.minY + 20, width: r.width - 4, height: r.height - 22)
            for (ci, cr) in squarify(it.children, in: inner) {
                tiles.append(Tile(item: ci, rect: cr, hue: hue, depth: 1, header: false))
            }
        }
    }
    return tiles
}

struct TreemapView: View {
    @EnvironmentObject var m: AppModel
    @Environment(\.colorScheme) private var scheme
    let root: Item
    // (State used directly: the @State macro plugin ships only with full Xcode.)
    private let hoverState = State<Tile?>(initialValue: nil)
    private let pointState = State(initialValue: CGPoint.zero)
    private var hover: Tile? { hoverState.wrappedValue }
    private var hoverPoint: CGPoint { pointState.wrappedValue }

    var body: some View {
        GeometryReader { geo in
            let tiles = layoutTiles(root, size: geo.size)
            Canvas { ctx, _ in draw(tiles, in: &ctx) }
                .contentShape(Rectangle())
                .onContinuousHover(coordinateSpace: .local) { phase in
                    switch phase {
                    case .active(let p):
                        pointState.wrappedValue = p
                        hoverState.wrappedValue = hit(tiles, p)
                    case .ended:
                        hoverState.wrappedValue = nil
                    }
                }
                .gesture(SpatialTapGesture().onEnded { v in
                    guard let t = hit(tiles, v.location), !t.item.isCrumbs else { return }
                    if t.item.isDir && !t.item.isPackage, let p = t.item.path {
                        m.navigate(to: p)
                    } else {
                        m.selected = t.item
                    }
                })
                .contextMenu {
                    if let it = hover?.item, !it.isCrumbs {
                        Button(S.ctxInspect(it.name)) { m.selected = it }
                        if it.isDir, let p = it.path { Button(S.ctxOpen) { m.navigate(to: p) } }
                        Button(S.ctxShow) { revealInFinder(it.path) }
                        if m.canExclude(it) { Button(S.ctxExclude) { m.exclude(it) } }
                        Divider()
                        Button(S.ctxFeed) { m.feed(it) }
                    }
                }
                .overlay(alignment: .topLeading) {
                    if let h = hover {
                        TooltipView(tile: h, parentSize: root.size)
                            .fixedSize()
                            .offset(x: min(hoverPoint.x + 14, max(0, geo.size.width - 300)),
                                    y: min(hoverPoint.y + 14, max(0, geo.size.height - 60)))
                            .allowsHitTesting(false)
                    }
                }
        }
        .background(Skin.current.isHog ? Color.black.opacity(0.5) : T.line)
        .clipShape(SkinShape(radius: 12))
        .overlay(SkinShape(radius: 12).stroke(Skin.current.isHog ? T.goblin.opacity(0.55) : T.ink,
                                              lineWidth: Skin.current.isHog ? 1 : 2))
        .shadow(color: Skin.current.isHog ? T.goblin.opacity(0.18) : .clear, radius: 10)
    }

    private func hit(_ tiles: [Tile], _ p: CGPoint) -> Tile? {
        tiles.last { $0.rect.contains(p) && $0.rect.width >= 1 && $0.rect.height >= 1 }
    }

    private func fill(_ t: Tile) -> Color {
        let dark = scheme == .dark
        if Skin.current.isHog {
            var bri = dark ? 0.30 : 0.80
            if t.depth == 1 { bri += t.item.isDir ? 0.05 : 0.10 }
            return Color(hue: t.hue, saturation: dark ? 0.78 : 0.42, brightness: min(bri, 0.95))
        }
        var bri = dark ? 0.50 : 0.84
        if t.depth == 1 { bri += t.item.isDir ? 0.06 : 0.11 }
        return Color(hue: t.hue, saturation: dark ? 0.48 : 0.40, brightness: min(bri, 0.97))
    }

    private func draw(_ tiles: [Tile], in ctx: inout GraphicsContext) {
        let border = GraphicsContext.Shading.color(.black.opacity(0.35))
        for t in tiles {
            let r = t.rect
            guard r.width >= 1, r.height >= 1 else { continue }
            let path = Path(r)
            if t.item.isCrumbs {
                ctx.fill(path, with: .color(.gray.opacity(0.18)))
                var c = ctx
                c.clip(to: path)
                var x = r.minX - r.height
                while x < r.maxX {
                    var s = Path()
                    s.move(to: CGPoint(x: x, y: r.maxY))
                    s.addLine(to: CGPoint(x: x + r.height, y: r.minY))
                    c.stroke(s, with: .color(.gray.opacity(0.35)), lineWidth: 3)
                    x += 8
                }
            } else {
                ctx.fill(path, with: .color(fill(t)))
            }
            if t.header {
                ctx.fill(Path(CGRect(x: r.minX, y: r.minY, width: r.width, height: 18)), with: .color(.black.opacity(0.14)))
            }
            if Skin.current.isHog && !t.item.isCrumbs {
                let neon = Color(hue: t.hue, saturation: 0.7, brightness: 1)
                ctx.stroke(Path(r.insetBy(dx: 0.5, dy: 0.5)),
                           with: .color(neon.opacity(t.depth == 1 ? (scheme == .dark ? 0.35 : 0.5) : 0.85)),
                           lineWidth: t.depth == 1 ? 0.75 : 1)
            } else {
                ctx.stroke(path, with: t.depth == 1 ? .color(.black.opacity(0.2)) : border, lineWidth: 1)
            }

            if r.width > 44 && r.height > 16 {
                var c = ctx
                c.clip(to: Path(r.insetBy(dx: 1, dy: 1)))
                var label = Text(t.item.name).font(.system(size: 11.5, weight: .semibold))
                if r.width > 110 {
                    label = label + Text("  " + fmt(t.item.size)).font(.system(size: 10.5)).foregroundColor(T.tileInk.opacity(0.75))
                }
                c.draw(label.foregroundColor(T.tileInk), at: CGPoint(x: r.minX + 5, y: r.minY + 2), anchor: .topLeading)
            }
        }
        if let h = hover, !h.item.isCrumbs {
            ctx.stroke(Path(h.rect.insetBy(dx: 1, dy: 1)), with: .color(T.tileInk.opacity(0.9)), lineWidth: 2)
        }
        if let sel = m.selected, let t = tiles.first(where: { $0.item.id == sel.id }) {
            ctx.stroke(Path(t.rect.insetBy(dx: 1.5, dy: 1.5)), with: .color(T.accent), lineWidth: 3)
        }
    }
}

private struct TooltipView: View {
    let tile: Tile
    let parentSize: Int64
    var body: some View {
        let it = tile.item
        VStack(alignment: .leading, spacing: 2) {
            Text("\(kindEmoji(it.name, isDir: it.isDir)) \(it.name) — \(fmt(it.size))"
                 + (parentSize > 0 ? String(format: " · %.1f%%", 100 * Double(it.size) / Double(parentSize)) : ""))
                .font(.system(size: 12, weight: .semibold))
            if it.isCrumbs {
                Text(S.tipCrumbs).font(.system(size: 11))
            } else if it.isDir {
                Text(S.tipDir(it.nfiles)).font(.system(size: 11))
            } else {
                Text(S.tipFile).font(.system(size: 11))
            }
        }
        .foregroundStyle(Skin.current.isHog ? T.ink : T.paper)
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(SkinShape(radius: 8).fill(Skin.current.isHog ? T.paper.opacity(0.96) : T.ink))
        .overlay(Skin.current.isHog ? AnyView(Chamfer(cut: 6).stroke(T.goblin.opacity(0.8), lineWidth: 1)) : AnyView(EmptyView()))
        .frame(maxWidth: 420, alignment: .leading)
    }
}
