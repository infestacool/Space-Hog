import Foundation

/// The app's two personalities. Space Hog (sci-fi) is the default; Disk Goblin is the classic look.
enum Skin: String, CaseIterable, Identifiable {
    case spaceHog, goblin

    var id: String { rawValue }

    /// Set at launch and whenever the setting changes. Views read it through `S` and `T`.
    static var current: Skin = Skin(rawValue: UserDefaults.standard.string(forKey: "skin") ?? "") ?? .spaceHog

    var isHog: Bool { self == .spaceHog }

    var copy: Copy {
        switch self {
        case .spaceHog: return .spaceHog
        case .goblin: return .goblin
        }
    }
}

/// The current skin's words.
var S: Copy { Skin.current.copy }

/// Every user-facing string, per skin.
struct Copy {
    // identity
    var appName: String
    var titleA: String
    var titleB: String
    var subtitle: String?
    var pokeHelp: String
    var speaker: String?          // label shown above the speech line

    // belly
    var bellyLabel: String
    var bellyNone: String
    var bellyCount: (Int) -> String
    var bellyHelp: String

    // chatter
    var quipsScan: [String]
    var quipsIdle: [String]
    var quipsEat: [String]
    var quipsSpare: [String]
    var quipsBig: [String]

    // gauge
    var gaugeLabel: String?
    var tier: (Double) -> String
    var usedOf: String
    var freeWord: String

    // scan bar
    var scanPlaceholder: String
    var scanButton: String
    var chooseButton: String
    var stopButton: String
    var excludeButton: (Int) -> String
    var excludeHelp: String
    var homeChip: String

    // idle / scanning
    var idleTitle: String
    var idleBody: String
    var idleHome: String
    var idlePick: String
    var idleFDA: String
    var errorTitle: String
    var scanningLine: (Int, Int, Int) -> String

    // tabs
    var tabMap: String
    var tabHoard: String
    var tabSuspects: String
    var tabTwins: String

    // map
    var mapLegend: String
    var folderNote: String
    var showInFinder: String
    var feedButton: String
    var excludeFromScans: String
    var crumbsName: String
    var tipCrumbs: String
    var tipDir: (Int) -> String
    var tipFile: String
    var ctxInspect: (String) -> String
    var ctxOpen: String
    var ctxShow: String
    var ctxExclude: String
    var ctxFeed: String

    // rows
    var rowShow: String
    var rowEat: String

    // hoard
    var hoardNote: String
    var hoardEmpty: String

    // suspects
    var suspectsLead: String
    var suspectsTail: String
    var trashLead: String
    var trashTail: String
    var locked: (Int) -> String
    var suspectsEmpty: String
    var feedAll: String
    var cmdHint: String
    var showItems: (Bool, Int) -> String
    var safety: (Safety) -> String

    // twins
    var twinsNote: String
    var twinsHunt: String
    var twinsHunting: (Int, Int) -> String
    var twinsNone: String
    var twinsWastedLead: String
    var twinsWastedTail: String
    var twinsHeader: (Int, String) -> String
    var twinsStartMsg: String
    var twinsFoundMsg: (Int, String) -> String
    var twinsNoneMsg: String

    // feed sheet
    var feedTitle: String
    var feedSub: String
    var feedNo: String
    var feedYes: String
    var footer: String

    // model messages
    var doneMsg: (String, Int, Double) -> String
    var skippedMsg: (Int) -> String
    var lockedMsg: (Int) -> String
    var doneHint: String
    var failPrefix: String
    var refusedPrefix: String
    var moveFailed: String
    var ateTail: (String, Bool) -> String
    var toastAte: (String) -> String
    var toastExcluded: (String) -> String
    var toastCopied: String
    var pickPrompt: String
    var pickMessage: String
    var excludePrompt: String
    var excludeMessage: String

    // verdicts
    var vCache: String
    var vBuild: String
    var vInstaller: String
    var vBackup: String
    var vLibrary: String
    var vApp: String
    var vVideo: String
    var vFossil: String
    var vUnsure: String

    // refusals
    var rNothing: String
    var rGone: String
    var rSymlink: String
    var rProtected: String
    var rRoot: String
    var rOutside: String
    var rInTrash: String
    var rSecrets: String
    var rBundle: String
    var rTooHigh: String

    // onboarding
    var obTitle: String
    var obBody: String
    var obSkip: String
    var ob1Title: String
    var ob1Detail: String
    var ob1Button: String
    var ob2Title: String
    var ob2Detail: String
    var ob2Button: String
    var ob2Warn: (String) -> String
    var ob3Title: String
    var ob3Detail: String
    var ob3Button: String
    var obOn: String
    var obWaiting: String
    var obScan: String
    var obComeBack: String

    // excludes sheet
    var exTitle: String
    var exBody: String
    var exEmpty: String
    var exAdd: String
    var exApplies: String
    var exRemove: String
    var done: String

    // menus
    var menuName: String
    var menuFDA: String
    var menuExcludes: String
    var menuScanHome: String
    var menuScanFolder: String
}

private func plural(_ n: Int, _ one: String, _ many: String) -> String { n == 1 ? one : many }

// MARK: - Space Hog (sci-fi, default)

extension Copy {
    static let spaceHog = Copy(
        appName: "Space Hog",
        titleA: "SPACE ",
        titleB: "HOG",
        subtitle: "DISK SALVAGE UNIT · MK-I",
        pokeHelp: "Ping the ship's AI",
        speaker: "HOG-AI ▸",

        bellyLabel: "JETTISONED",
        bellyNone: "nothing vented yet",
        bellyCount: { "\($0) \(plural($0, "object", "objects")) → airlock" },
        bellyHelp: "What you've jettisoned this session (it's in the Trash)",

        quipsScan: ["Scanning sector…", "Long-range sensors detect node_modules.", "Cataloguing debris at warp 2.",
                    "Detecting a 4 GB screen recording in the asteroid belt.", "Hull sensors report: suspicious amounts of cache.",
                    "Mapping the cargo bay, one byte at a time."],
        quipsIdle: ["Awaiting coordinates, Captain.", "Feed me space junk. I am, after all, a space hog.",
                    "Every byte you jettison makes the ship lighter.", "Cargo manifest looks heavy. Shall we scan?",
                    "Oink. (That's 'systems nominal' in hog.)", "Big blips on the star map = big salvage."],
        quipsEat: ["Jettisoned. Oink.", "Airlock cycled. Delicious.", "Debris cleared from the sector.",
                   "Snorted it right up.", "Tasty space junk.", "Cargo bay lighter already."],
        quipsSpare: ["Abort confirmed. It stays aboard.", "Belay that. Cargo retained.", "Fine. Keep your space junk."],
        quipsBig: ["Massive object detected.", "That's no file. That's a moon.", "Gravitational anomaly: huge file."],

        gaugeLabel: "HULL CAPACITY",
        tier: { pct in
            switch pct {
            case ..<40: return "🛰️ Featherweight probe — cargo bay mostly empty"
            case ..<60: return "🚀 Cruising — plenty of room aboard"
            case ..<75: return "🛸 Loaded freighter — stowing a lot"
            case ..<88: return "🌌 Heavy cruiser — cargo bay crowded"
            case ..<95: return "☄️ Overloaded — engines straining"
            default: return "🚨 Hull breach imminent — critical mass"
            }
        },
        usedOf: " used of ",
        freeWord: " free",

        scanPlaceholder: "coordinates, e.g. ~ or ~/Code",
        scanButton: "◉ Scan",
        chooseButton: "⌖ Target…",
        stopButton: "■ Abort scan",
        excludeButton: { $0 == 0 ? "⊘ No-fly…" : "⊘ \($0) no-fly" },
        excludeHelp: "Sectors the sensors skip",
        homeChip: "~ home",

        idleTitle: "AWAITING COORDINATES",
        idleBody: "Pick a folder and I'll chart every byte in it. Your home sector is where the big salvage usually drifts.",
        idleHome: "◉ Scan home sector",
        idlePick: "⌖ Pick a sector…",
        idleFDA: "🔑 Request Full Disk Access clearance (recommended)",
        errorTitle: "SYSTEM FAULT",
        scanningLine: { f, d, s in "\(f.formatted()) objects catalogued across \(d.formatted()) sectors · T+\(s)s" },

        tabMap: "◎ Star Map",
        tabHoard: "◆ Big Cargo",
        tabSuspects: "⚠ Threats",
        tabTwins: "◐◑ Clones",

        mapLegend: "Click a sector to warp in. Bigger block = more mass. Striped = scattered micro-debris. Right-click anything for options.",
        folderNote: "You're orbiting inside this sector. Click a file to scan it, or right-click a folder block to inspect the whole sector.",
        showInFinder: "⌖ Locate",
        feedButton: "⇪ Jettison",
        excludeFromScans: "⊘ Mark no-fly",
        crumbsName: "…micro-debris",
        tipCrumbs: "lots of small files & folders, lumped together",
        tipDir: { "\($0.formatted()) objects · click to warp in · right-click for options" },
        tipFile: "click to scan · right-click for options",
        ctxInspect: { "Scan “\($0)”" },
        ctxOpen: "Warp Into Folder",
        ctxShow: "Locate in Finder",
        ctxExclude: "Mark as No-Fly Zone",
        ctxFeed: "Jettison…",

        rowShow: "Locate",
        rowEat: "Vent",

        hoardNote: "The most massive single objects aboard. Most hulls are 80% a handful of these.",
        hoardEmpty: "No heavy cargo detected. Suspiciously clean ship.",

        suspectsLead: "Threats to hull capacity, sorted by mass. ",
        suspectsTail: " of it is rated safe to vent.",
        trashLead: " The airlock (Trash) is already holding ",
        trashTail: " — empty the Trash in Finder to actually reclaim it.",
        locked: { "\n🔒 \($0) \(plural($0, "sector was", "sectors were")) shielded (macOS privacy). Grant Full Disk Access (Space Hog menu → Full Disk Access Clearance…) to scan those too." },
        suspectsEmpty: "No threats detected. Try the Big Cargo tab.",
        feedAll: "⇪ Vent all",
        cmdHint: "↑ The tidier procedure — run this in Terminal yourself.",
        showItems: { open, n in "\(open ? "▾ Hide" : "▸ Show") \(n) \(plural(n, "object", "objects"))" },
        safety: { s in
            switch s {
            case .safe: return "SAFE TO VENT"
            case .think: return "SCAN FIRST"
            case .care: return "PRECIOUS CARGO"
            }
        },

        twinsNote: "Finds identical files over 20 MB by comparing their contents. APFS sometimes stores copies as space-sharing \"clones\", so venting one may free less than shown.",
        twinsHunt: "◐◑ Scan for clones",
        twinsHunting: { c, t in "Cross-referencing… \(c) / \(t) candidates" },
        twinsNone: "No clones over 20 MB. Every object is one of a kind. ✦",
        twinsWastedLead: "Up to ",
        twinsWastedTail: " spent on duplicates. The last copy always stays aboard.",
        twinsHeader: { n, size in " — \(n) copies × \(size)" },
        twinsStartMsg: "Cross-referencing objects for exact duplicates…",
        twinsFoundMsg: { n, wasted in "Detected \(n) clone \(plural(n, "group", "groups")) wasting about \(wasted). Keep one of each, Captain." },
        twinsNoneMsg: "No clones over 20 MB. Every object is one of a kind. ✦",

        feedTitle: "Jettison through the airlock?",
        feedSub: "It drifts to the Trash — you can still Put Back from Finder.",
        feedNo: "Abort",
        feedYes: "⇪ Jettison (to Trash)",
        footer: "Nothing is permanently deleted. Jettisoned objects drift to your Trash (Put Back works). Empty the Trash to actually reclaim the space.",

        doneMsg: { size, files, secs in "Scan complete. \(size) across \(files.formatted()) objects, charted in \(String(format: "%.1f", secs))s." },
        skippedMsg: { " Skipped \($0) no-fly \(plural($0, "zone", "zones"))." },
        lockedMsg: { $0 == 1 ? " (1 sector was shielded — macOS privacy rules.)" : " (\($0) sectors were shielded — macOS privacy rules.)" },
        doneHint: " Check Threats for easy salvage.",
        failPrefix: "SYSTEM FAULT: ",
        refusedPrefix: "Jettison refused: ",
        moveFailed: "Airlock jammed: ",
        ateTail: { size, putBack in " (\(size) → Trash\(putBack ? "" : "; no Put Back for this one"))" },
        toastAte: { "🚀 \($0) jettisoned to the Trash" },
        toastExcluded: { "⊘ \($0) marked no-fly — skipped in future scans" },
        toastCopied: "Copied. Paste it into Terminal.",
        pickPrompt: "Scan",
        pickMessage: "Which sector should Space Hog scan?",
        excludePrompt: "Mark No-Fly",
        excludeMessage: "Pick folders the sensors should never scan.",

        vCache: "🟢 A cache. Apps rebuild these. Safe to vent.",
        vBuild: "🟢 Build debris. Regenerates on demand.",
        vInstaller: "🟢 An installer. Already installed? It's just ballast now.",
        vBackup: "🔴 A device backup. Check in Finder before venting.",
        vLibrary: "🔴 An entire media library! Manage it inside its app instead.",
        vApp: "🟡 An app. Still using it? Otherwise, out the airlock.",
        vVideo: "🟡 Video — the densest cargo there is. Keep a copy elsewhere?",
        vFossil: "🟡 Massive and untouched for years. Ancient derelict.",
        vUnsure: "🤔 Sensors inconclusive. You know this one better, Captain.",

        rNothing: "there's nothing there",
        rGone: "it's already gone",
        rSymlink: "that path looks odd (a symlink?) — refusing",
        rProtected: "that's a load-bearing bulkhead. Not venting it.",
        rRoot: "can't vent the very sector you scanned",
        rOutside: "that's outside the scanned sector",
        rInTrash: "it's already in the airlock — empty the Trash in Finder",
        rSecrets: "secrets live there. Absolutely not.",
        rBundle: "that's inside an app/library bundle — removing parts can break it",
        rTooHigh: "too close to the root of your disk",

        obTitle: "REQUESTING CLEARANCE 🔑",
        obBody: "macOS shields some sectors from apps (Mail, Messages, Safari, other apps' data and more) unless you grant **Full Disk Access**. Without it, the star map has blind spots and big hogs can hide. Space Hog only reads file sizes. It never transmits anything, and it only vents things to the Trash when you say so.",
        obSkip: "Skip for now",
        ob1Title: "Open the Full Disk Access settings",
        ob1Detail: "This jumps straight to System Settings → Privacy & Security → Full Disk Access. macOS may ask for your password or Touch ID to make changes.",
        ob1Button: "Open Full Disk Access settings",
        ob2Title: "Switch on “Disk Goblin”",
        ob2Detail: "Space Hog is listed by its app name, Disk Goblin. Flip its switch on. Not in the list? Click the + button under the list and choose Disk Goblin, or drag it in from the Finder window this button opens.",
        ob2Button: "⌖ Show the app in Finder",
        ob2Warn: { "Heads up: you're running the copy at \($0). macOS grants clearance to that exact copy, so use the one in /Applications if that's the one you'll keep." },
        ob3Title: "Quit & relaunch",
        ob3Detail: "macOS will offer to quit and reopen the app. Say yes, or use this button. Clearance takes effect after the restart.",
        ob3Button: "↻ Quit & Relaunch",
        obOn: "✅ Clearance granted. No sector is hidden from the sensors now.",
        obWaiting: "Awaiting clearance… this updates by itself once the switch is on (after the quit & relaunch).",
        obScan: "◉ Scan home sector",
        obComeBack: "You can come back to this any time: Space Hog menu → Full Disk Access Clearance…",

        exTitle: "⊘ No-fly zones",
        exBody: "The sensors skip these sectors entirely. Handy for backup drives, virtual machines, or anything you'd rather not see. You can also right-click any folder on the star map and choose Mark as No-Fly Zone.",
        exEmpty: "No no-fly zones yet.",
        exAdd: "＋ Add folders…",
        exApplies: "Changes apply on the next scan.",
        exRemove: "Remove",
        done: "Done",

        menuName: "Space Hog",
        menuFDA: "Full Disk Access Clearance…",
        menuExcludes: "No-Fly Zones…",
        menuScanHome: "Scan Home Sector",
        menuScanFolder: "Scan a Sector…"
    )
}

// MARK: - Disk Goblin (classic)

extension Copy {
    static let goblin = Copy(
        appName: "Disk Goblin",
        titleA: "Disk ",
        titleB: "Goblin",
        subtitle: nil,
        pokeHelp: "Poke the goblin",
        speaker: nil,

        bellyLabel: "goblin belly",
        bellyNone: "nothing eaten yet",
        bellyCount: { "\($0) \(plural($0, "snack", "snacks")) → Trash" },
        bellyHelp: "Things you've fed to the goblin this session (they're in the Trash)",

        quipsScan: ["Munch munch munch…", "Ooh, crunchy folders.", "So many files. So little time.",
                    "*sniff sniff* smells like node_modules.", "Don't mind me, just counting your bytes.",
                    "Is that a 4 GB screen recording I smell?"],
        quipsIdle: ["Feed me your caches.", "I accept .dmg files as tribute.", "What are we tossing today, boss?",
                    "Big boxes on the map = big snacks.", "Your Downloads folder is a buffet.",
                    "I've seen things. Old iPhone backups. Terrible things."],
        quipsEat: ["NOM. Delicious.", "Crunchy! More please.", "Tastes like 2019.", "*burp* pardon me.",
                   "That one had a nice cache-y aftertaste.", "Mmm, regenerable."],
        quipsSpare: ["Fine. FINE. It lives.", "Mercy granted. This time.", "I wasn't hungry anyway. (I was.)"],
        quipsBig: ["THAT is a snack.", "Oh my. Look at the size of that thing.", "I'd need a bigger mouth."],

        gaugeLabel: nil,
        tier: { pct in
            switch pct {
            case ..<40: return "🧘 Minimalist monk — barely anything here"
            case ..<60: return "🧺 Tidy-ish — a respectable amount of stuff"
            case ..<75: return "🐿️ Squirrel with a plan — stashing, but organized"
            case ..<88: return "🐉 Dragon on a gold pile — it's getting crowded"
            case ..<95: return "🚗🤡 Clown car — how is it all still fitting?"
            default: return "🔥 Critical hoard — the goblin is genuinely worried"
            }
        },
        usedOf: " used of ",
        freeWord: " free",

        scanPlaceholder: "folder to scan, e.g. ~ or ~/Code",
        scanButton: "🔍 Sniff it out",
        chooseButton: "📂 Choose…",
        stopButton: "✋ Stop",
        excludeButton: { $0 == 0 ? "🚫 Exclude…" : "🚫 \($0) excluded" },
        excludeHelp: "Folders the goblin skips when sniffing",
        homeChip: "~ home",

        idleTitle: "Where should I sniff?",
        idleBody: "Pick a folder and I'll map out every byte in it. Your home folder is where the good snacks usually are.",
        idleHome: "🔍 Sniff my home folder",
        idlePick: "📂 Pick a folder…",
        idleFDA: "🔑 Set up Full Disk Access (recommended)",
        errorTitle: "Hmm, that didn't work.",
        scanningLine: { f, d, s in "\(f.formatted()) files munched across \(d.formatted()) folders · \(s)s" },

        tabMap: "🗺️ Map",
        tabHoard: "💰 Treasure Hoard",
        tabSuspects: "🕵️ Suspects",
        tabTwins: "👯 Evil Twins",

        mapLegend: "Click a folder to dive in. Bigger box = more gigabytes. Striped = lots of tiny files lumped together. Right-click anything for more.",
        folderNote: "You're looking inside this folder. Click a file to inspect it, or right-click a folder box to inspect the whole folder.",
        showInFinder: "👀 Show in Finder",
        feedButton: "🍴 Feed to goblin",
        excludeFromScans: "🚫 Exclude from scans",
        crumbsName: "…everything else",
        tipCrumbs: "lots of small files & folders, lumped together",
        tipDir: { "\($0.formatted()) files · click to dive in · right-click for more" },
        tipFile: "click to inspect · right-click for more",
        ctxInspect: { "Inspect “\($0)”" },
        ctxOpen: "Open Folder",
        ctxShow: "Show in Finder",
        ctxExclude: "Exclude from Scans",
        ctxFeed: "Feed to Goblin…",

        rowShow: "👀 Show",
        rowEat: "🍴 Eat",

        hoardNote: "The biggest single files in the scan. Most disks are 80% a handful of these.",
        hoardEmpty: "No treasure. Suspiciously clean.",

        suspectsLead: "Known space hogs, sorted by size. ",
        suspectsTail: " of it is marked 🟢 snackable.",
        trashLead: " Your Trash is already holding ",
        trashTail: " — empty it in Finder to actually get that back.",
        locked: { "\n🔒 \($0) \(plural($0, "folder was", "folders were")) off-limits (macOS privacy). Turn on Full Disk Access (Goblin menu → Set Up Full Disk Access…) to sniff those too." },
        suspectsEmpty: "No obvious suspects! Try the Treasure Hoard tab.",
        feedAll: "🍴 Feed all",
        cmdHint: "↑ The tidier way to do it — run this in Terminal yourself.",
        showItems: { open, n in "\(open ? "▾ Hide" : "▸ Show") \(n) \(plural(n, "item", "items"))" },
        safety: { s in
            switch s {
            case .safe: return "🟢 Snack"
            case .think: return "🟡 Sniff first"
            case .care: return "🔴 Precious?"
            }
        },

        twinsNote: "Finds identical files over 20 MB by comparing their contents. APFS sometimes stores copies as space-sharing \"clones\", so eating one twin may free less than shown.",
        twinsHunt: "👯 Hunt for evil twins",
        twinsHunting: { c, t in "🔎 Comparing… \(c) / \(t) candidates" },
        twinsNone: "No evil twins over 20 MB. Every file is a unique snowflake. ❄️",
        twinsWastedLead: "Up to ",
        twinsWastedTail: " spent on copies. The goblin won't let you eat the last copy.",
        twinsHeader: { n, size in " — \(n) copies × \(size)" },
        twinsStartMsg: "Squinting at files to see which ones look exactly alike…",
        twinsFoundMsg: { n, wasted in "Found \(n) \(plural(n, "set", "sets")) of twins wasting about \(wasted). Keep one of each!" },
        twinsNoneMsg: "No twins over 20 MB! Every file is a unique snowflake. ❄️",

        feedTitle: "Feed this to the goblin?",
        feedSub: "It goes to the Trash — you can still Put Back from Finder.",
        feedNo: "No! Spare it",
        feedYes: "🍴 Nom nom (to Trash)",
        footer: "Nothing is permanently deleted. Eaten things go to your Trash (Put Back works). Empty the Trash to actually reclaim the space.",

        doneMsg: { size, files, secs in "Done! \(size) in \(files.formatted()) files, sniffed in \(String(format: "%.1f", secs))s." },
        skippedMsg: { " Skipped \($0) excluded \(plural($0, "folder", "folders"))." },
        lockedMsg: { $0 == 1 ? " (1 folder was locked — macOS privacy rules.)" : " (\($0) folders were locked — macOS privacy rules.)" },
        doneHint: " Check Suspects for easy snacks.",
        failPrefix: "Ack! ",
        refusedPrefix: "Blech, can't eat that: ",
        moveFailed: "Couldn't move it: ",
        ateTail: { size, putBack in " (\(size) → Trash\(putBack ? "" : "; no Put Back for this one"))" },
        toastAte: { "🍴 \($0) is in the Trash" },
        toastExcluded: { "🚫 \($0) hidden — skipped in future scans" },
        toastCopied: "Copied! Paste it into Terminal.",
        pickPrompt: "Sniff it",
        pickMessage: "Which folder should the goblin sniff?",
        excludePrompt: "Exclude",
        excludeMessage: "Pick folders the goblin should never sniff.",

        vCache: "🟢 A cache. Apps rebuild these. Snackable.",
        vBuild: "🟢 Build junk. Regrows on demand.",
        vInstaller: "🟢 An installer. Already installed? It's a souvenir now.",
        vBackup: "🔴 A device backup. Check in Finder before tossing.",
        vLibrary: "🔴 A whole media library! Manage it inside its app instead.",
        vApp: "🟡 An app. Still use it? Otherwise, off it goes.",
        vVideo: "🟡 Video — the heaviest kind of memory. Keep a copy elsewhere?",
        vFossil: "🟡 Big and untouched for years. Fossil candidate.",
        vUnsure: "🤔 The goblin has no strong opinion. You know this one better.",

        rNothing: "there's nothing there to eat",
        rGone: "it's already gone",
        rSymlink: "that path looks funny (a symlink?) — the goblin refuses",
        rProtected: "that's a load-bearing folder. The goblin won't eat it.",
        rRoot: "can't eat the very thing you scanned, silly",
        rOutside: "that's outside the scanned area",
        rInTrash: "it's already in the Trash — empty the Trash in Finder",
        rSecrets: "secrets live there. Absolutely not.",
        rBundle: "that's inside an app/library bundle — removing bits can break it",
        rTooHigh: "too close to the root of your disk",

        obTitle: "First, give the goblin the keys 🔑",
        obBody: "macOS hides some folders from apps (Mail, Messages, Safari, other apps' data and more) unless you turn on **Full Disk Access**. Without it, the goblin's map has holes and big hogs can hide. Disk Goblin only reads file sizes. It never uploads anything, and it only moves things to the Trash when you say so.",
        obSkip: "Skip for now",
        ob1Title: "Open the Full Disk Access settings",
        ob1Detail: "This jumps straight to System Settings → Privacy & Security → Full Disk Access. macOS may ask for your password or Touch ID to make changes.",
        ob1Button: "Open Full Disk Access settings",
        ob2Title: "Switch on “Disk Goblin”",
        ob2Detail: "Find Disk Goblin in the list and flip its switch on. Not in the list? Click the + button under the list and choose Disk Goblin, or drag it into the list from the Finder window this button opens.",
        ob2Button: "👀 Show Disk Goblin in Finder",
        ob2Warn: { "Heads up: you're running the copy at \($0). macOS gives the permission to that exact copy, so use the one in /Applications if that's the one you'll keep." },
        ob3Title: "Quit & reopen",
        ob3Detail: "macOS will offer to quit and reopen Disk Goblin. Say yes, or use this button. The new permission takes effect after the restart.",
        ob3Button: "↻ Quit & Reopen Disk Goblin",
        obOn: "✅ Full Disk Access is on. Nothing is hidden from the goblin now.",
        obWaiting: "Waiting for Full Disk Access… this updates by itself once the switch is on (after the quit & reopen).",
        obScan: "🔍 Sniff my home folder",
        obComeBack: "You can come back to this any time from the Goblin menu → Set Up Full Disk Access…",

        exTitle: "🚫 Excluded folders",
        exBody: "The goblin steps right over these when it sniffs. Handy for backup drives, virtual machines, or anything you just don't want to see. You can also right-click any folder on the map and choose Exclude.",
        exEmpty: "Nothing excluded yet.",
        exAdd: "＋ Add folders…",
        exApplies: "Changes apply on the next sniff.",
        exRemove: "Remove",
        done: "Done",

        menuName: "Goblin",
        menuFDA: "Set Up Full Disk Access…",
        menuExcludes: "Excluded Folders…",
        menuScanHome: "Sniff Home Folder",
        menuScanFolder: "Sniff Folder…"
    )
}
