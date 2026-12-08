import Foundation

/// The app's two personalities. Space Hog (1950s sci-fi) is the default; Disk Goblin is the classic look.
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

// MARK: - Space Hog (1950s sci-fi, default)

extension Copy {
    static let spaceHog = Copy(
        appName: "Space Hog",
        titleA: "SPACE ",
        titleB: "HOG!",
        subtitle: "THE DISK CLEANER FROM BEYOND!",
        pokeHelp: "Poke Robo-Hog",
        speaker: "ROBO-HOG ▸",

        bellyLabel: "ZAPPED",
        bellyNone: "nothing zapped yet",
        bellyCount: { "\($0) \(plural($0, "object", "objects")) atomized" },
        bellyHelp: "What you've zapped this session (it's in the Trash)",

        quipsScan: ["Beep boop. Scanning…", "Radar picking up node_modules… thousands of them!",
                    "Geiger counter clicking. Lots of cache out there.",
                    "Unidentified flying object… it's a 4 GB screen recording!",
                    "Warming up the atomic sizing ray…", "Charting the cosmos, one byte at a time."],
        quipsIdle: ["Greetings, Earthling! Point me at a folder.", "BEEP. BOOP. Robo-Hog awaiting orders.",
                    "The world of tomorrow needs more disk space today!", "Every byte you zap is a byte saved for the future!",
                    "Oink! (That's 'all systems go' in hog.)", "Big blobs on the star chart = big salvage!"],
        quipsEat: ["ZAP! Disintegrated.", "Kaboom! Off to the Trash.", "Atomized! Delicious.",
                   "Pew pew! Into the Trash it goes.", "Another menace vanquished!", "Oink! Lighter already."],
        quipsSpare: ["Ray gun holstered. It lives!", "Mercy granted. It stays.", "Very well, Commander. Cargo spared."],
        quipsBig: ["Great galaxies, that's enormous!", "It came from beyond… and it's HUGE!", "Monster-sized object detected!"],

        gaugeLabel: "HOG-O-METER",
        tier: { pct in
            switch pct {
            case ..<40: return "🛰️ Light as a satellite — practically weightless!"
            case ..<60: return "🚀 Smooth sailing to the Moon"
            case ..<75: return "🛸 A well-stocked flying saucer"
            case ..<88: return "🪐 Heavy as Jupiter — the hold is crowded"
            case ..<95: return "☄️ Meteor-sized mess — engines groaning!"
            default: return "🚨 RED ALERT! Critical mass!"
            }
        },
        usedOf: " used of ",
        freeWord: " free",

        scanPlaceholder: "where to, Commander? e.g. ~ or ~/Code",
        scanButton: "📡 Scan!",
        chooseButton: "🔭 Pick…",
        stopButton: "✋ Abort!",
        excludeButton: { $0 == 0 ? "🚧 Off-limits…" : "🚧 \($0) off-limits" },
        excludeHelp: "Folders the scanner never visits",
        homeChip: "~ home",

        idleTitle: "AWAITING ORDERS, COMMANDER!",
        idleBody: "Point the scanner at a folder and Robo-Hog will chart every byte. Your home planet is where the big space junk usually lurks.",
        idleHome: "📡 Scan home planet",
        idlePick: "🔭 Pick a planet…",
        idleFDA: "🔑 Get Full Disk Access clearance (recommended)",
        errorTitle: "MALFUNCTION!",
        scanningLine: { f, d, s in "\(f.formatted()) objects charted across \(d.formatted()) folders · \(s) seconds on the clock" },

        tabMap: "✦ Star Chart",
        tabHoard: "⚛ Cargo Hold",
        tabSuspects: "☢ Menaces",
        tabTwins: "◐◑ Twin Planets",

        mapLegend: "Click a planet to fly in. Bigger block = more mass. Striped = space dust (lots of tiny files). Right-click anything for options.",
        folderNote: "You're in orbit around this folder. Click a file to inspect it, or right-click a folder block to inspect the whole thing.",
        showInFinder: "🔭 Find it",
        feedButton: "⚡ Zap it",
        excludeFromScans: "🚧 Make off-limits",
        crumbsName: "…space dust",
        tipCrumbs: "space dust: lots of small files & folders, lumped together",
        tipDir: { "\($0.formatted()) files · click to fly in · right-click for options" },
        tipFile: "click to inspect · right-click for options",
        ctxInspect: { "Inspect “\($0)”" },
        ctxOpen: "Fly Into Folder",
        ctxShow: "Show in Finder",
        ctxExclude: "Make Off-Limits",
        ctxFeed: "Zap with Ray Gun…",

        rowShow: "Find",
        rowEat: "Zap",

        hoardNote: "The biggest single objects in your hold. Most disks are 80% a handful of these monsters.",
        hoardEmpty: "No monsters in the cargo hold. Swell!",

        suspectsLead: "Menaces to your disk space, sorted by size. ",
        suspectsTail: " of it is harmless to zap.",
        trashLead: " Your Trash is already holding ",
        trashTail: " — empty it in Finder to really get the space back.",
        locked: { "\n🔒 \($0) \(plural($0, "folder was", "folders were")) behind a force field (macOS privacy). Grant Full Disk Access (Space Hog menu → Full Disk Access Clearance…) to scan those too." },
        suspectsEmpty: "No menaces found. The galaxy is safe! Try the Cargo Hold tab.",
        feedAll: "⚡ Zap all",
        cmdHint: "↑ The tidier procedure. Run it in Terminal yourself.",
        showItems: { open, n in "\(open ? "▾ Hide" : "▸ Show") \(n) \(plural(n, "object", "objects"))" },
        safety: { s in
            switch s {
            case .safe: return "HARMLESS"
            case .think: return "CAUTION"
            case .care: return "DANGER!"
            }
        },

        twinsNote: "Finds identical files over 20 MB by comparing their contents. APFS sometimes stores copies as space-sharing \"clones\", so zapping one may free less than shown.",
        twinsHunt: "◐◑ Search for twin planets",
        twinsHunting: { c, t in "Comparing… \(c) / \(t) candidates" },
        twinsNone: "No twins over 20 MB. Every object is one of a kind! ✦",
        twinsWastedLead: "Up to ",
        twinsWastedTail: " spent on duplicates. The last copy is always spared.",
        twinsHeader: { n, size in " — \(n) copies × \(size)" },
        twinsStartMsg: "Scanning for identical twins…",
        twinsFoundMsg: { n, wasted in "Found \(n) twin \(plural(n, "group", "groups")) wasting about \(wasted). Keep one of each, Commander!" },
        twinsNoneMsg: "No twins over 20 MB. Every object is one of a kind! ✦",

        feedTitle: "Zap it with the ray gun?",
        feedSub: "It goes to the Trash. You can still Put Back from Finder.",
        feedNo: "Spare it",
        feedYes: "⚡ ZAP! (to Trash)",
        footer: "Nothing is permanently deleted. Zapped things go to your Trash (Put Back works). Empty the Trash to actually reclaim the space.",

        doneMsg: { size, files, secs in "Mission complete! \(size) across \(files.formatted()) objects, charted in \(String(format: "%.1f", secs))s." },
        skippedMsg: { " Skipped \($0) off-limits \(plural($0, "folder", "folders"))." },
        lockedMsg: { $0 == 1 ? " (1 folder was behind a force field — macOS privacy rules.)" : " (\($0) folders were behind a force field — macOS privacy rules.)" },
        doneHint: " Check Menaces for easy pickings.",
        failPrefix: "MALFUNCTION! ",
        refusedPrefix: "Robo-Hog refuses: ",
        moveFailed: "Zap failed: ",
        ateTail: { size, putBack in " (\(size) → Trash\(putBack ? "" : "; no Put Back for this one"))" },
        toastAte: { "⚡ \($0) zapped to the Trash" },
        toastExcluded: { "🚧 \($0) is off-limits — skipped in future scans" },
        toastCopied: "Copied! Paste it into Terminal.",
        pickPrompt: "Scan",
        pickMessage: "Which planet should Space Hog scan?",
        excludePrompt: "Make Off-Limits",
        excludeMessage: "Pick folders the scanner should never visit.",

        vCache: "🟢 A cache. Apps rebuild these. Harmless to zap.",
        vBuild: "🟢 Build leftovers. They grow right back.",
        vInstaller: "🟢 An installer. Already installed? Then it's just space junk.",
        vBackup: "🔴 A device backup! Check in Finder before zapping.",
        vLibrary: "🔴 A whole media library! Manage it inside its app instead.",
        vApp: "🟡 An app. Still using it? If not, zap away.",
        vVideo: "🟡 Video, the heaviest cargo in the galaxy. Keep a copy elsewhere?",
        vFossil: "🟡 Huge and untouched for years. A relic from a lost civilization!",
        vUnsure: "🤔 Robo-Hog's circuits are stumped. You know this one better, Commander.",

        rNothing: "there's nothing there",
        rGone: "it's already gone",
        rSymlink: "that path looks odd (a symlink?) — refusing",
        rProtected: "that's part of the ship's hull. Not zapping it.",
        rRoot: "can't zap the very folder you scanned",
        rOutside: "that's outside the scanned folder",
        rInTrash: "it's already in the Trash — empty it in Finder",
        rSecrets: "top-secret stuff lives there. Absolutely not.",
        rBundle: "that's inside an app/library bundle — removing parts can break it",
        rTooHigh: "too close to the core of your disk",

        obTitle: "CLEARANCE REQUIRED! 🔑",
        obBody: "macOS hides some folders from apps (Mail, Messages, Safari, other apps' data and more) behind a force field unless you turn on **Full Disk Access**. Without it, the star chart has blind spots and big junk can hide. Space Hog only reads file sizes. It never sends anything anywhere, and it only zaps things to the Trash when you say so.",
        obSkip: "Skip for now",
        ob1Title: "Open the Full Disk Access settings",
        ob1Detail: "This jumps straight to System Settings → Privacy & Security → Full Disk Access. macOS may ask for your password or Touch ID to make changes.",
        ob1Button: "Open Full Disk Access settings",
        ob2Title: "Switch on “Disk Goblin”",
        ob2Detail: "Space Hog is listed by its app name, Disk Goblin. Flip its switch on. Not in the list? Click the + button under the list and choose Disk Goblin, or drag it in from the Finder window this button opens.",
        ob2Button: "🔭 Show the app in Finder",
        ob2Warn: { "Heads up: you're running the copy at \($0). macOS grants clearance to that exact copy, so use the one in /Applications if that's the one you'll keep." },
        ob3Title: "Quit & relaunch",
        ob3Detail: "macOS will offer to quit and reopen the app. Say yes, or use this button. Clearance takes effect after the restart.",
        ob3Button: "↻ Quit & Relaunch",
        obOn: "✅ Clearance granted! No folder can hide from the scanner now.",
        obWaiting: "Awaiting clearance… this updates by itself once the switch is on (after the quit & relaunch).",
        obScan: "📡 Scan home planet",
        obComeBack: "You can come back to this any time: Space Hog menu → Full Disk Access Clearance…",

        exTitle: "🚧 Off-limits folders",
        exBody: "The scanner never visits these. Handy for backup drives, virtual machines, or anything you'd rather not see. You can also right-click any folder on the star chart and choose Make Off-Limits.",
        exEmpty: "Nothing is off-limits yet.",
        exAdd: "＋ Add folders…",
        exApplies: "Changes apply on the next scan.",
        exRemove: "Remove",
        done: "Done",

        menuName: "Space Hog",
        menuFDA: "Full Disk Access Clearance…",
        menuExcludes: "Off-Limits Folders…",
        menuScanHome: "Scan Home Planet",
        menuScanFolder: "Scan a Planet…"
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
