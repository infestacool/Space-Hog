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
                Text("Click a folder to dive in. Bigger box = more gigabytes. Striped = lots of tiny files lumped together. Right-click anything for more.")
                    .font(.system(size: 11.5)).foregroundStyle(T.muted)
            }
            Inspector()
                .frame(width: 280)
        }
    }
}

struct CrumbBar: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        HStack(spacing: 4) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(Array(m.crumbs.enumerated()), id: \.element.id) { i, c in
                        if i > 0 { Text("›").foregroundStyle(T.muted) }
                        let last = i == m.crumbs.count - 1
                        Button { if let p = c.path { m.navigate(to: p) } } label: {
                            Text(c.name).font(fun(13, .medium))
                                .foregroundStyle(last ? T.onGoblin : T.ink)
                                .padding(.horizontal, 8).padding(.vertical, 2)
                                .background(RoundedRectangle(cornerRadius: 8).fill(last ? T.goblin : T.line))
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
                    .font(fun(18, .bold)).lineLimit(3)
                Text(fmt(it.size)).font(fun(34, .bold)).foregroundStyle(T.accent)
                Text(shortPath(it.path ?? "")).font(mono(10.5)).foregroundStyle(T.muted)
                    .lineLimit(4).textSelection(.enabled)
                if it.isDir { Text("\(it.nfiles.formatted()) files inside").font(.system(size: 13)) }
                if it.mtime > 0 { Text(age(it.mtime)).font(.system(size: 12)).foregroundStyle(T.muted) }
                HStack(spacing: 8) {
                    Button("👀 Show in Finder") { revealInFinder(it.path) }.buttonStyle(.chunkySmall)
                    if !folderView { Button("🍴 Feed to goblin") { m.feed(it) }.buttonStyle(.chunkySmallFeed) }
                }
                .padding(.top, 8)
                if !folderView && m.canExclude(it) {
                    Button("🚫 Exclude from scans") { m.exclude(it) }.buttonStyle(.chunkySmall)
                        .padding(.top, 4)
                }
                Text(folderView
                     ? "You're looking inside this folder. Click a file to inspect it, or right-click a folder box to inspect the whole folder."
                     : verdict(it))
                    .font(fun(13.5, .medium))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 10).fill(T.bg))
                    .padding(.top, 8)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [6, 4])).foregroundStyle(T.line))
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
                    ZStack(alignment: .leading) {
                        Capsule().fill(T.line)
                        Capsule().fill(T.accent)
                            .frame(width: max(3, g.size.width * CGFloat(Double(item.size) / Double(max(maxSize, 1)))))
                    }
                }
                .frame(width: 120, height: 6)
            }
            HStack(spacing: 6) {
                Button("👀 Show") { revealInFinder(item.path) }.buttonStyle(.chunkySmall)
                Button("🍴 Eat") { m.feed(item) }.buttonStyle(.chunkySmallFeed)
                    .disabled(gone || !canEat)
            }
        }
        .padding(.vertical, 7).padding(.horizontal, 6)
        .opacity(gone ? 0.35 : 1)
        .strikethrough(gone)
        .overlay(alignment: .bottom) {
            Rectangle().fill(T.line).frame(height: 1)
        }
    }
}

struct EmptyState: View {
    let text: String
    var body: some View {
        Text(text).font(fun(18, .medium)).foregroundStyle(T.muted)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity).padding(.vertical, 60)
    }
}

// MARK: - Hoard

struct HoardPane: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Note("The biggest single files in the scan. Most disks are 80% a handful of these.")
            if m.hoard.isEmpty {
                EmptyState(text: "No treasure. Suspiciously clean.")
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
                EmptyState(text: "No obvious suspects! Try the Treasure Hoard tab.")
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
        var t = Text("Known space hogs, sorted by size. ") + Text(fmt(snackable)).bold() + Text(" of it is marked 🟢 snackable.")
        if let trash = m.trashBytes, trash > 100_000_000 {
            t = t + Text(" Your Trash is already holding ") + Text(fmt(trash)).bold() + Text(" — empty it in Finder to actually get that back.")
        }
        if let denied = m.result?.denied.count, denied > 0 {
            t = t + Text("\n🔒 \(denied) folder\(denied == 1 ? " was" : "s were") off-limits (macOS privacy). Turn on Full Disk Access (Goblin menu → Set Up Full Disk Access…) to sniff those too.")
        }
        return t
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
                Text(s.safety.label).font(fun(11.5, .semibold)).foregroundStyle(.white)
                    .padding(.horizontal, 9).padding(.vertical, 2)
                    .background(Capsule().fill(T.safety(s.safety)))
                Text(s.title).font(fun(18, .bold))
                Spacer()
                Text(fmt(s.size)).font(fun(22, .bold))
                if s.whole, let p = s.path {
                    Button("👀") { revealInFinder(p) }.buttonStyle(.chunkySmall)
                    Button("🍴 Feed all") {
                        m.feed(Item(id: p, name: s.title, path: p, size: s.size, isDir: true))
                    }.buttonStyle(.chunkySmallFeed)
                }
            }
            if !s.blurb.isEmpty {
                Text(s.blurb).font(.system(size: 13)).foregroundStyle(T.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let cmd = s.cmd {
                HStack(spacing: 8) {
                    Text("$").foregroundStyle(T.paper.opacity(0.6))
                    Text(cmd).textSelection(.enabled).foregroundStyle(T.paper)
                    Spacer()
                    Button("copy") { m.copy(cmd) }
                        .buttonStyle(.plain).foregroundStyle(T.paper)
                        .padding(.horizontal, 8).padding(.vertical, 2)
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(T.paper.opacity(0.7), lineWidth: 1))
                }
                .font(mono(12))
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 10).fill(T.ink))
                Text("↑ The tidier way to do it — run this in Terminal yourself.").font(.system(size: 11)).foregroundStyle(T.muted)
            }
            if !s.items.isEmpty {
                Button {
                    withAnimation(.easeOut(duration: 0.15)) { openState.wrappedValue.toggle() }
                } label: {
                    Text("\(open ? "▾ Hide" : "▸ Show") \(s.items.count) item\(s.items.count == 1 ? "" : "s")")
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
        .background(RoundedRectangle(cornerRadius: 14).fill(T.bg))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(T.ink, lineWidth: 2))
    }
}

// MARK: - Twins

struct TwinsPane: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Note("Finds identical files over 20 MB by comparing their contents. APFS sometimes stores copies as space-sharing \"clones\", so eating one twin may free less than shown.")
            switch m.twins {
            case .idle:
                VStack {
                    Button("👯 Hunt for evil twins") { m.startTwinHunt() }.buttonStyle(.chunkyGreen)
                }
                .frame(maxWidth: .infinity).padding(.vertical, 60)
            case .hunting(let checked, let total):
                VStack(spacing: 10) {
                    ProgressView(value: Double(checked), total: Double(max(total, 1))).frame(width: 300).tint(T.accent)
                    Text("🔎 Comparing… \(checked) / \(total) candidates").font(fun(16, .medium)).foregroundStyle(T.muted)
                }
                .frame(maxWidth: .infinity).padding(.vertical, 60)
            case .done(let groups):
                if groups.isEmpty {
                    EmptyState(text: "No evil twins over 20 MB. Every file is a unique snowflake. ❄️")
                } else {
                    let wasted = groups.reduce(Int64(0)) { $0 + $1.wasted }
                    Note(Text("Up to ") + Text(fmt(wasted)).bold() + Text(" spent on copies. The goblin won't let you eat the last copy."))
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
            (Text("👯 \((g.paths[0] as NSString).lastPathComponent)").bold()
             + Text(" — \(g.paths.count) copies × \(fmt(g.size))").foregroundColor(T.muted))
                .font(fun(15))
            ForEach(g.paths, id: \.self) { p in
                ItemRow(item: Item.file(path: p, size: g.size, mtime: 0), maxSize: g.size, canEat: alive > 1)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14).fill(T.bg))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(T.ink, lineWidth: 2))
    }
}
