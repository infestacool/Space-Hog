import SwiftUI

// MARK: - Map

struct MapPane: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                CrumbBar()
                if let item = m.currentItem {
                    TreemapView(root: item)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                Text(S.mapLegend).font(.system(size: 11.5)).foregroundStyle(T.muted)
            }
            Inspector()
                .frame(width: 280)
        }
    }
}

struct CrumbBar: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        let hog = Skin.current.isHog
        HStack(spacing: 4) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(Array(m.crumbs.enumerated()), id: \.element.id) { i, c in
                        if i > 0 { Text(hog ? "/" : "›").foregroundStyle(T.muted) }
                        let last = i == m.crumbs.count - 1
                        Button { if let p = c.path { m.navigate(to: p) } } label: {
                            Text(c.name).font(hog ? mono(12.5).weight(.medium) : fun(13, .medium))
                                .foregroundStyle(last ? T.onGoblin : T.ink)
                                .padding(.horizontal, 8).padding(.vertical, 2)
                                .background(SkinShape(radius: 8).fill(last ? T.goblin : (hog ? T.goblin.opacity(0.1) : T.line)))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Spacer()
            Text(fmt(m.currentItem?.size)).font(fun(13)).foregroundStyle(T.muted)
        }
    }
}

struct Inspector: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        let folderView = m.selected == nil
        let it = m.selected ?? m.currentItem
        VStack(alignment: .leading, spacing: 6) {
            if let it {
                Text("\(kindEmoji(it.name, isDir: it.isDir)) \(it.name)")
                    .font(fun(Skin.current.isHog ? 16 : 18, .bold)).lineLimit(3)
                Text(fmt(it.size)).font(fun(34, .bold)).foregroundStyle(T.accent)
                    .shadow(color: Skin.current.isHog ? T.accent.opacity(0.45) : .clear, radius: 8)
                Text(shortPath(it.path ?? "")).font(mono(10.5)).foregroundStyle(T.muted)
                    .lineLimit(4).textSelection(.enabled)
                if it.isDir { Text("\(it.nfiles.formatted()) files inside").font(.system(size: 13)) }
                if it.mtime > 0 { Text(age(it.mtime)).font(.system(size: 12)).foregroundStyle(T.muted) }
                HStack(spacing: 8) {
                    Button(S.showInFinder) { revealInFinder(it.path) }.buttonStyle(.chunkySmall)
                    if !folderView { Button(S.feedButton) { m.feed(it) }.buttonStyle(.chunkySmallFeed) }
                }
                .padding(.top, 8)
                if !folderView && m.canExclude(it) {
                    Button(S.excludeFromScans) { m.exclude(it) }.buttonStyle(.chunkySmall)
                        .padding(.top, 4)
                }
                Text(folderView ? S.folderNote : verdict(it))
                    .font(fun(13, .medium))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(SkinShape(radius: 10).fill(Skin.current.isHog ? T.goblin.opacity(0.07) : T.bg))
                    .padding(.top, 8)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(
            Group {
                if Skin.current.isHog {
                    Chamfer(cut: 10).stroke(T.goblin.opacity(0.3), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                } else {
                    RoundedRectangle(cornerRadius: 12).strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [6, 4])).foregroundStyle(T.line)
                }
            }
        )
    }
}

// MARK: - Rows

struct ItemRow: View {
    @EnvironmentObject var m: AppModel
    let item: Item
    let maxSize: Int64
    var canEat = true

    var body: some View {
        let gone = item.path.map { m.eatenPaths.contains($0) } ?? false
        HStack(spacing: 10) {
            Text(kindEmoji(item.name, isDir: item.isDir)).font(.system(size: 22)).frame(width: 32)
            VStack(alignment: .leading, spacing: 1) {
                Text((item.name as NSString).lastPathComponent).font(.system(size: 13, weight: .semibold)).lineLimit(1)
                Text(shortPath(item.path ?? "") + (item.mtime > 0 ? " · " + age(item.mtime) : ""))
                    .font(mono(10.5)).foregroundStyle(T.muted).lineLimit(1).truncationMode(.middle)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .trailing, spacing: 3) {
                Text(fmt(item.size)).font(fun(13.5))
                GeometryReader { g in
                    let frac = CGFloat(Double(item.size) / Double(max(maxSize, 1)))
                    ZStack(alignment: .leading) {
                        SkinShape(radius: 3).fill(T.line)
                        SkinShape(radius: 3).fill(T.accent)
                            .frame(width: max(3, g.size.width * frac))
                            .shadow(color: Skin.current.isHog ? T.accent.opacity(0.6) : .clear, radius: 4)
                    }
                }
                .frame(width: 120, height: 6)
            }
            HStack(spacing: 6) {
                Button(S.rowShow) { revealInFinder(item.path) }.buttonStyle(.chunkySmall)
                Button(S.rowEat) { m.feed(item) }.buttonStyle(.chunkySmallFeed)
                    .disabled(gone || !canEat)
            }
        }
        .padding(.vertical, 7).padding(.horizontal, 6)
        .opacity(gone ? 0.35 : 1)
        .strikethrough(gone)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Skin.current.isHog ? T.goblin.opacity(0.12) : T.line).frame(height: 1)
        }
    }
}

struct EmptyState: View {
    let text: String
    var body: some View {
        Text(text).font(fun(17, .medium)).foregroundStyle(T.muted)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity).padding(.vertical, 60)
    }
}

// MARK: - Hoard

struct HoardPane: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Note(S.hoardNote)
            if m.hoard.isEmpty {
                EmptyState(text: S.hoardEmpty)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(m.hoard) { ItemRow(item: $0, maxSize: m.hoard.first?.size ?? 1) }
                    }
                }
            }
        }
    }
}

// MARK: - Suspects

struct SuspectsPane: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        let snackable = m.suspects.filter { $0.safety == .safe && !$0.nested && $0.id != H(".Trash") }
            .reduce(Int64(0)) { $0 + $1.size }
        VStack(alignment: .leading, spacing: 10) {
            Note(noteText(snackable))
            if m.suspects.isEmpty {
                EmptyState(text: S.suspectsEmpty)
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(m.suspects) { SuspectCard(s: $0) }
                    }
                    .padding(.bottom, 4)
                }
            }
        }
    }

    private func noteText(_ snackable: Int64) -> Text {
        var t = Text(S.suspectsLead) + Text(fmt(snackable)).bold() + Text(S.suspectsTail)
        if let trash = m.trashBytes, trash > 100_000_000 {
            t = t + Text(S.trashLead) + Text(fmt(trash)).bold() + Text(S.trashTail)
        }
        if let denied = m.result?.denied.count, denied > 0 {
            t = t + Text(S.locked(denied))
        }
        return t
    }
}

struct SafetyBadge: View {
    let safety: Safety
    var body: some View {
        let color = T.safety(safety)
        if Skin.current.isHog {
            Text(safety.label).font(mono(10).weight(.bold)).tracking(1.2).foregroundStyle(color)
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(Chamfer(cut: 4).fill(color.opacity(0.12)))
                .overlay(Chamfer(cut: 4).stroke(color, lineWidth: 1))
                .shadow(color: color.opacity(0.4), radius: 5)
        } else {
            Text(safety.label).font(fun(11.5, .semibold)).foregroundStyle(.white)
                .padding(.horizontal, 9).padding(.vertical, 2)
                .background(Capsule().fill(color))
        }
    }
}

struct SuspectCard: View {
    @EnvironmentObject var m: AppModel
    let s: Suspect
    private let openState = State(initialValue: false)
    private var open: Bool { openState.wrappedValue }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                SafetyBadge(safety: s.safety)
                Text(s.title).font(fun(Skin.current.isHog ? 16 : 18, .bold))
                Spacer()
                Text(fmt(s.size)).font(fun(22, .bold))
                if s.whole, let p = s.path {
                    Button(S.rowShow) { revealInFinder(p) }.buttonStyle(.chunkySmall)
                    Button(S.feedAll) {
                        m.feed(Item(id: p, name: s.title, path: p, size: s.size, isDir: true))
                    }.buttonStyle(.chunkySmallFeed)
                }
            }
            if !s.blurb.isEmpty {
                Text(s.blurb).font(.system(size: 13)).foregroundStyle(T.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let cmd = s.cmd {
                let hog = Skin.current.isHog
                HStack(spacing: 8) {
                    Text("$").foregroundStyle((hog ? T.goblin : T.paper).opacity(0.7))
                    Text(cmd).textSelection(.enabled).foregroundStyle(hog ? T.goblin : T.paper)
                    Spacer()
                    Button("copy") { m.copy(cmd) }
                        .buttonStyle(.plain).foregroundStyle(hog ? T.goblin : T.paper)
                        .padding(.horizontal, 8).padding(.vertical, 2)
                        .overlay(SkinShape(radius: 6).stroke((hog ? T.goblin : T.paper).opacity(0.7), lineWidth: 1))
                }
                .font(mono(12))
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(SkinShape(radius: 10).fill(hog ? Color.black.opacity(0.45) : T.ink))
                Text(S.cmdHint).font(.system(size: 11)).foregroundStyle(T.muted)
            }
            if !s.items.isEmpty {
                Button {
                    withAnimation(.easeOut(duration: 0.15)) { openState.wrappedValue.toggle() }
                } label: {
                    Text(S.showItems(open, s.items.count))
                        .font(fun(13, .medium)).foregroundStyle(T.accent)
                }
                .buttonStyle(.plain)
                if open {
                    VStack(spacing: 0) {
                        ForEach(s.items) { ItemRow(item: $0, maxSize: s.items.first?.size ?? 1) }
                    }
                }
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .skinPanel(fill: Skin.current.isHog ? T.bg : T.bg, radius: 14, strong: !Skin.current.isHog)
        .overlay(alignment: .leading) {
            if Skin.current.isHog { Rectangle().fill(T.safety(s.safety)).frame(width: 3).padding(.vertical, 10) }
        }
    }
}

// MARK: - Twins

struct TwinsPane: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Note(S.twinsNote)
            switch m.twins {
            case .idle:
                VStack {
                    Button(S.twinsHunt) { m.startTwinHunt() }.buttonStyle(.chunkyGreen)
                }
                .frame(maxWidth: .infinity).padding(.vertical, 60)
            case .hunting(let checked, let total):
                VStack(spacing: 10) {
                    ProgressView(value: Double(checked), total: Double(max(total, 1))).frame(width: 300).tint(T.accent)
                    Text(S.twinsHunting(checked, total)).font(fun(15, .medium)).foregroundStyle(T.muted)
                }
                .frame(maxWidth: .infinity).padding(.vertical, 60)
            case .done(let groups):
                if groups.isEmpty {
                    EmptyState(text: S.twinsNone)
                } else {
                    let wasted = groups.reduce(Int64(0)) { $0 + $1.wasted }
                    Note(Text(S.twinsWastedLead) + Text(fmt(wasted)).bold() + Text(S.twinsWastedTail))
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(groups.prefix(80)) { TwinGroupCard(g: $0) }
                        }
                    }
                }
            }
        }
    }
}

struct TwinGroupCard: View {
    @EnvironmentObject var m: AppModel
    let g: TwinGroup
    var body: some View {
        let alive = g.paths.filter { !m.eatenPaths.contains($0) }.count
        VStack(alignment: .leading, spacing: 4) {
            (Text("\(Skin.current.isHog ? "◐◑" : "👯") \((g.paths[0] as NSString).lastPathComponent)").bold()
             + Text(S.twinsHeader(g.paths.count, fmt(g.size))).foregroundColor(T.muted))
                .font(fun(15))
            ForEach(g.paths, id: \.self) { p in
                ItemRow(item: Item.file(path: p, size: g.size, mtime: 0), maxSize: g.size, canEat: alive > 1)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .skinPanel(fill: T.bg, radius: 14, strong: !Skin.current.isHog)
    }
}
