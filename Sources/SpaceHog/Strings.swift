import Foundation

/// All of Space Hog's words.
let S = Copy.spaceHog

/// Every user-facing string.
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
    var twinsHunting: (Int64, Int64) -> String
    var twinsNone: String
    var twinsWastedLead: String
    var twinsWastedTail: String
    var twinsHeader: (Int, String) -> String
    var twinsStartMsg: String
    var twinsFoundMsg: (Int, String) -> String
    var twinsNoneMsg: String
    var twinsCancel: String
    var twinsCancelMsg: String
    var twinsClones: (Int) -> String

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
    var menuCheckUpdates: String

    // updates
    var updateBadge: (String) -> String
    var updateBadgeHelp: String
    var updateQuip: (String) -> String
    var updateTitle: (String) -> String
    var updateBody: (String, String) -> String
    var updateDownload: String
    var updateLater: String
    var updateSkip: String
    var updateNoneTitle: String
    var updateNoneBody: (String) -> String
    var updateFailedTitle: String
    var updateFailedBody: String
    var settingsCheckUpdates: String
    var settingsUpdatesNote: String
}

private func plural(_ n: Int, _ one: String, _ many: String) -> String { n == 1 ? one : many }

// MARK: - Space Hog (1950s sci-fi)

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

        twinsNote: "Finds identical files over 20 MB by comparing their contents. Space-sharing APFS clones count once, since zapping one frees nothing. Results are remembered, so the next search only reads new or changed files.",
        twinsHunt: "◐◑ Search for twin planets",
        twinsHunting: { done, total in total == 0 ? "Sizing up candidates…" : "Comparing… \(fmt(done)) of \(fmt(total)) read" },
        twinsNone: "No twins over 20 MB. Every object is one of a kind! ✦",
        twinsWastedLead: "Up to ",
        twinsWastedTail: " spent on duplicates. The last copy is always spared.",
        twinsHeader: { n, size in " — \(n) copies × \(size)" },
        twinsStartMsg: "Scanning for identical twins…",
        twinsFoundMsg: { n, wasted in "Found \(n) twin \(plural(n, "group", "groups")) wasting about \(wasted). Keep one of each, Commander!" },
        twinsNoneMsg: "No twins over 20 MB. Every object is one of a kind! ✦",
        twinsCancel: "Abort search",
        twinsCancelMsg: "Twin search called off. Ready when you are, Commander.",
        twinsClones: { n in " · +\(n) space-sharing \(plural(n, "clone", "clones")) (zapping frees nothing)" },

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
        obBody: "macOS hides some folders from apps (Mail, Messages, Safari, other apps' data and more) behind a force field unless you turn on **Full Disk Access**. Without it, the star chart has blind spots and big junk can hide. Space Hog only reads file sizes. It never sends your files or anything about them anywhere, and it only zaps things to the Trash when you say so.",
        obSkip: "Skip for now",
        ob1Title: "Open the Full Disk Access settings",
        ob1Detail: "This jumps straight to System Settings → Privacy & Security → Full Disk Access. macOS may ask for your password or Touch ID to make changes.",
        ob1Button: "Open Full Disk Access settings",
        ob2Title: "Switch on “Space Hog”",
        ob2Detail: "Find Space Hog in the list and flip its switch on. Not in the list? Click the + button under the list and choose Space Hog, or drag it in from the Finder window this button opens.",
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
        menuScanFolder: "Scan a Planet…",
        menuCheckUpdates: "Check for Updates…",

        updateBadge: { v in "⬆ \(v) is here!" },
        updateBadgeHelp: "A newer Space Hog is out. Click for details.",
        updateQuip: { v in "Incoming transmission! Space Hog \(v) has landed. Click the badge up top for details." },
        updateTitle: { v in "Space Hog \(v) has landed!" },
        updateBody: { new, cur in "You're flying \(cur). Get \(new) from the GitHub release page: download the DMG and drag the new Space Hog onto Applications." },
        updateDownload: "Open Release Page",
        updateLater: "Later",
        updateSkip: "Skip This Version",
        updateNoneTitle: "You're up to date",
        updateNoneBody: { v in "Space Hog \(v) is the newest version. Carry on, Commander!" },
        updateFailedTitle: "Couldn't check for updates",
        updateFailedBody: "GitHub didn't answer. Check your internet connection and try again, or visit github.com/infestacool/Space-Hog/releases.",
        settingsCheckUpdates: "Check for updates at launch",
        settingsUpdatesNote: "Asks GitHub for the latest version number. Nothing about you or your files is sent."
    )
}
