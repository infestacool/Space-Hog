#!/usr/bin/env python3
"""
Disk Goblin — a small, hungry creature that lives in your Mac and tells you
where all your gigabytes went.

    python3 disk_goblin.py            # scan your home folder
    python3 disk_goblin.py ~/Code     # scan somewhere specific
    python3 disk_goblin.py --port 9000 --no-open

Only the Python standard library is used. Nothing is ever permanently
deleted: "Feed to goblin" moves things to the macOS Trash (with Put Back
when Finder allows it). You still have to empty the Trash yourself.
"""

import argparse
import hashlib
import heapq
import json
import os
import secrets
import shutil
import stat
import subprocess
import sys
import threading
import time
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

HERE = os.path.dirname(os.path.abspath(__file__))
HOME = os.path.realpath(os.path.expanduser("~"))
TOKEN = secrets.token_urlsafe(24)
USE_FINDER = True

FILES_KEPT_PER_DIR = 40          # individual files remembered per folder
BIG_FILE_LIST = 300              # global "treasure hoard" size
TWIN_MIN_BYTES = 20 * 1024 ** 2  # only look for duplicates >= 20 MB
PACKAGE_EXTS = (".app", ".photoslibrary", ".musiclibrary", ".tvlibrary",
                ".bundle", ".framework", ".xcarchive", ".fcpbundle",
                ".logicx", ".band", ".imovielibrary", ".sparsebundle")


# --------------------------------------------------------------------------
# Tree model
# --------------------------------------------------------------------------

class Node:
    __slots__ = ("name", "path", "size", "nfiles", "dirs", "files",
                 "loose", "mtime", "parent", "denied")

    def __init__(self, name, path, parent=None):
        self.name = name
        self.path = path
        self.size = 0          # total bytes on disk, recursive
        self.nfiles = 0        # files, recursive
        self.dirs = []         # child Nodes
        self.files = []        # heap of (size, name, mtime) — biggest kept
        self.loose = 0         # bytes of files in this dir not kept in .files
        self.mtime = 0
        self.parent = parent
        self.denied = False


def disk_bytes(st):
    # Real space used (sparse files / APFS compression aware).
    blocks = getattr(st, "st_blocks", None)
    return blocks * 512 if blocks is not None else st.st_size


class Scan:
    def __init__(self, root):
        self.root_path = os.path.realpath(os.path.expanduser(root))
        self.root = Node(os.path.basename(self.root_path) or self.root_path,
                         self.root_path)
        self.index = {self.root_path: self.root}
        self.state = "scanning"   # scanning | done | error
        self.error = None
        self.started = time.time()
        self.finished = None
        self.files_seen = 0
        self.dirs_seen = 0
        self.bytes_seen = 0
        self.denied = []
        self.current = self.root_path
        self.big_files = []       # min-heap of (size, path, mtime)
        self.twin_pool = []       # (size, path, ino) for files >= TWIN_MIN_BYTES
        self.seen_inodes = set()
        self.lock = threading.Lock()
        self.twins = {"state": "idle"}

    # -- scanning -----------------------------------------------------------
    def run(self):
        try:
            self._walk()
            self._finalize(self.root)
            self.state = "done"
        except Exception as e:  # pragma: no cover - surfaced in UI
            self.state = "error"
            self.error = repr(e)
        self.finished = time.time()

    def _walk(self):
        try:
            root_dev = os.lstat(self.root_path).st_dev
        except OSError as e:
            raise RuntimeError("Can't read %s: %s" % (self.root_path, e))
        stack = [self.root]
        while stack:
            node = stack.pop()
            self.current = node.path
            self.dirs_seen += 1
            try:
                it = os.scandir(node.path)
            except PermissionError:
                node.denied = True
                self.denied.append(node.path)
                continue
            except OSError:
                continue
            with it:
                for entry in it:
                    try:
                        st = entry.stat(follow_symlinks=False)
                    except OSError:
                        continue
                    mode = st.st_mode
                    if stat.S_ISDIR(mode):
                        if st.st_dev != root_dev:
                            continue  # don't wander onto other volumes
                        child = Node(entry.name, entry.path, node)
                        child.mtime = st.st_mtime
                        node.dirs.append(child)
                        self.index[entry.path] = child
                        stack.append(child)
                    elif stat.S_ISREG(mode):
                        if st.st_nlink > 1:
                            key = (st.st_dev, st.st_ino)
                            if key in self.seen_inodes:
                                continue  # hard link already counted
                            self.seen_inodes.add(key)
                        size = disk_bytes(st)
                        node.size += size
                        node.nfiles += 1
                        self.files_seen += 1
                        self.bytes_seen += size
                        item = (size, entry.name, st.st_mtime)
                        if len(node.files) < FILES_KEPT_PER_DIR:
                            heapq.heappush(node.files, item)
                        else:
                            dropped = heapq.heappushpop(node.files, item)
                            node.loose += dropped[0]
                        big = (size, entry.path, st.st_mtime)
                        if len(self.big_files) < BIG_FILE_LIST:
                            heapq.heappush(self.big_files, big)
                        elif size > self.big_files[0][0]:
                            heapq.heapreplace(self.big_files, big)
                        if size >= TWIN_MIN_BYTES:
                            self.twin_pool.append((st.st_size, entry.path, st.st_ino))
                    # symlinks & others: ignored, they take ~no space

    def _finalize(self, root):
        # post-order: roll sizes up the tree
        order = []
        stack = [root]
        while stack:
            n = stack.pop()
            order.append(n)
            stack.extend(n.dirs)
        for n in reversed(order):
            for c in n.dirs:
                n.size += c.size
                n.nfiles += c.nfiles
            n.dirs.sort(key=lambda c: c.size, reverse=True)

    # -- removal bookkeeping -------------------------------------------------
    def forget(self, path):
        """Subtract a trashed item from the in-memory tree."""
        parent_path = os.path.dirname(path)
        parent = self.index.get(parent_path)
        node = self.index.get(path)
        removed = 0
        if node is not None and parent is not None:
            removed = node.size
            parent.dirs = [d for d in parent.dirs if d is not node]
            for p in list(self.index):
                if p == path or p.startswith(path + "/"):
                    del self.index[p]
        elif parent is not None:
            name = os.path.basename(path)
            for f in parent.files:
                if f[1] == name:
                    removed = f[0]
                    parent.files = [x for x in parent.files if x is not f]
                    heapq.heapify(parent.files)
                    break
        if removed:
            n = parent
            while n is not None:
                n.size -= removed
                n = n.parent
        self.big_files = [b for b in self.big_files
                          if not (b[1] == path or b[1].startswith(path + "/"))]
        heapq.heapify(self.big_files)
        return removed

    # -- duplicate hunting ----------------------------------------------------
    def find_twins(self):
        self.twins = {"state": "hunting", "checked": 0, "total": 0, "groups": []}
        try:
            by_size = {}
            for size, path, ino in self.twin_pool:
                by_size.setdefault(size, []).append((path, ino))
            candidates = {s: v for s, v in by_size.items()
                          if len({ino for _, ino in v}) > 1}
            total = sum(len(v) for v in candidates.values())
            self.twins["total"] = total
            groups = []
            for size, items in candidates.items():
                # first pass: hash first+last 64 KB
                quick = {}
                for path, _ in items:
                    h = _quick_hash(path)
                    self.twins["checked"] += 1
                    if h:
                        quick.setdefault(h, []).append(path)
                for paths in quick.values():
                    if len(paths) < 2:
                        continue
                    full = {}
                    for p in paths:
                        h = _full_hash(p)
                        if h:
                            full.setdefault(h, []).append(p)
                    for same in full.values():
                        if len(same) > 1:
                            groups.append({"size": size, "paths": sorted(same)})
            groups.sort(key=lambda g: g["size"] * (len(g["paths"]) - 1), reverse=True)
            self.twins["groups"] = groups
            self.twins["state"] = "done"
        except Exception as e:  # pragma: no cover
            self.twins["state"] = "error"
            self.twins["error"] = repr(e)


def _quick_hash(path, chunk=65536):
    try:
        h = hashlib.blake2b(digest_size=16)
        with open(path, "rb") as f:
            h.update(f.read(chunk))
            f.seek(0, 2)
            end = f.tell()
            if end > chunk:
                f.seek(max(chunk, end - chunk))
                h.update(f.read(chunk))
        return h.hexdigest()
    except OSError:
        return None


def _full_hash(path):
    try:
        h = hashlib.blake2b(digest_size=20)
        with open(path, "rb") as f:
            for block in iter(lambda: f.read(1024 * 1024), b""):
                h.update(block)
        return h.hexdigest()
    except OSError:
        return None


# --------------------------------------------------------------------------
# Suspects: known space hogs, ranked by how safe they are to toss
#   safe  = regenerates by itself / caches
#   think = probably fine, but check first
#   care  = could be precious; look closely
# --------------------------------------------------------------------------

def H(*parts):
    return os.path.join(HOME, *parts)


KNOWN_SPOTS = [
    # path, title, safety, blurb, optional command tip
    (H("Library", "Caches"), "App cache crumbs", "safe",
     "Apps stash temporary stuff here and rebuild it when needed. Toss individual app folders inside rather than the whole thing.", None),
    (H("Library", "Developer", "Xcode", "DerivedData"), "Xcode DerivedData", "safe",
     "Build leftovers. Xcode regrows it next time you build. Pure goblin snack.", None),
    (H("Library", "Developer", "Xcode", "iOS DeviceSupport"), "iOS DeviceSupport", "safe",
     "Debug symbols for every iPhone you've ever plugged in. Old iOS versions are dead weight.", None),
    (H("Library", "Developer", "CoreSimulator", "Devices"), "iOS Simulators", "think",
     "Simulator devices and their apps. Let Xcode clean up the dead ones.", "xcrun simctl delete unavailable"),
    (H("Library", "Developer", "CoreSimulator", "Caches"), "Simulator caches", "safe",
     "Simulator runtime caches.", None),
    (H("Library", "Developer", "Xcode", "Archives"), "Xcode Archives", "care",
     "App builds you archived for release. Keep the ones you shipped if you need their crash symbols.", None),
    (H("Library", "Application Support", "MobileSync", "Backup"), "iPhone/iPad backups", "care",
     "Local device backups. Manage them in Finder → your device → Manage Backups.", None),
    (H("Library", "Containers", "com.docker.docker"), "Docker's VM disk", "think",
     "Docker Desktop's virtual disk. Prune images instead of deleting this.", "docker system prune -a"),
    (H("Library", "Caches", "Homebrew"), "Homebrew downloads", "safe",
     "Old bottles and downloads.", "brew cleanup --prune=all"),
    (H(".npm"), "npm cache", "safe", "Package cache, refills on demand.", "npm cache clean --force"),
    (H("Library", "Caches", "Yarn"), "Yarn cache", "safe", "Package cache.", "yarn cache clean"),
    (H("Library", "pnpm"), "pnpm store", "safe", "Shared package store.", "pnpm store prune"),
    (H(".cache"), "~/.cache", "safe", "Generic CLI tool caches (pip, huggingface, etc).", None),
    (H(".cache", "huggingface"), "Hugging Face models", "think",
     "Downloaded ML models. Huge, but you'll re-download whatever you delete.", None),
    (H(".ollama", "models"), "Ollama models", "think", "Local LLM weights.", "ollama list   # then: ollama rm <name>"),
    (H("Library", "Caches", "pip"), "pip cache", "safe", "Python package downloads.", "pip cache purge"),
    (H(".gradle", "caches"), "Gradle caches", "safe", "Rebuilt on next build.", None),
    (H(".m2", "repository"), "Maven repository", "safe", "Re-downloaded on demand.", None),
    (H(".cargo", "registry"), "Cargo registry", "safe", "Rust crate downloads.", None),
    (H("go", "pkg", "mod"), "Go module cache", "safe", "", "go clean -modcache"),
    (H(".cocoapods"), "CocoaPods cache", "safe", "", "pod cache clean --all"),
    (H("Library", "Android", "sdk", "system-images"), "Android emulator images", "think",
     "Emulator system images — keep only the API levels you use.", None),
    (H("Library", "Logs"), "Logs", "safe", "Old diagnostic logs nobody reads.", None),
    (H("Library", "Application Support", "Steam", "steamapps"), "Steam games", "think",
     "Installed games. Uninstall from Steam to keep your library.", None),
    (H("Library", "Group Containers", "group.com.apple.coreservices.useractivityd"), "Handoff leftovers", "safe", "", None),
    (H("Movies"), "Movies folder", "care", "Video files are the heaviest things most people own.", None),
    (H(".Trash"), "The Trash itself", "safe",
     "Already thrown away, still taking space. Empty it in Finder to actually free this up.", None),
]

REGEN_DIR_NAMES = {
    "node_modules": ("node_modules", "Reinstalls with npm/yarn/pnpm install."),
    ".venv": ("Python virtualenvs", "Recreate with your requirements file."),
    "venv": ("Python virtualenvs", "Recreate with your requirements file."),
    "__pycache__": ("__pycache__", "Python regenerates these instantly."),
    ".next": ("Next.js build caches", "Regrows on next build."),
    ".gradle": ("Project .gradle dirs", "Regrows on next build."),
    "DerivedData": ("Xcode DerivedData", "Regrows on next build."),
    ".parcel-cache": ("Parcel caches", "Regrows on next build."),
    ".turbo": ("Turborepo caches", "Regrows on next build."),
    "Pods": ("CocoaPods Pods dirs", "Reinstalls with pod install."),
}
INSTALLER_EXTS = (".dmg", ".pkg", ".iso", ".xip", ".mpkg")
ARCHIVE_EXTS = (".zip", ".tar", ".gz", ".tgz", ".rar", ".7z", ".bz2", ".xz")


def node_json(n, depth=0):
    d = {"name": n.name, "path": n.path, "size": n.size, "nfiles": n.nfiles,
         "dir": True, "denied": n.denied, "mtime": n.mtime,
         "pkg": n.name.lower().endswith(PACKAGE_EXTS)}
    if depth > 0:
        kids = [node_json(c, depth - 1) for c in n.dirs[:60]]
        rest_dirs = sum(c.size for c in n.dirs[60:])
        files = sorted(n.files, reverse=True)
        kids += [{"name": f[1], "path": os.path.join(n.path, f[1]), "size": f[0],
                  "dir": False, "mtime": f[2]} for f in files]
        own_files = n.size - sum(c.size for c in n.dirs)
        kept = sum(f[0] for f in files)
        loose = max(0, own_files - kept) + rest_dirs
        if loose > 0:
            kids.append({"name": "…everything else", "path": None, "size": loose,
                         "dir": False, "crumbs": True})
        kids.sort(key=lambda k: k["size"], reverse=True)
        d["children"] = kids
    return d


def find_suspects(scan):
    out = []
    now = time.time()
    for path, title, safety, blurb, cmd in KNOWN_SPOTS:
        n = scan.index.get(path)
        if n and n.size > 50 * 1024 ** 2:
            items = [{"path": c.path, "name": c.name, "size": c.size, "dir": True,
                      "mtime": c.mtime} for c in n.dirs[:25] if c.size > 0]
            items += [{"path": os.path.join(n.path, f[1]), "name": f[1], "size": f[0],
                       "dir": False, "mtime": f[2]} for f in n.files]
            items = sorted(items, key=lambda i: i["size"], reverse=True)[:25]
            nested = any(path.startswith(o["path"] + "/") for o in out if o.get("path"))
            out.append({"id": path, "title": title, "safety": safety, "blurb": blurb,
                        "cmd": cmd, "size": n.size, "path": path, "items": items,
                        "nested": nested,
                        "whole": path != H("Library", "Caches") and path != H("Movies")
                                 and path != H(".Trash")})

    # regenerable dev junk anywhere in the scan (outermost match only)
    groups = {}
    for path, n in scan.index.items():
        info = REGEN_DIR_NAMES.get(n.name)
        if not info or n.size < 1024 ** 2:
            continue
        if path.startswith(H("Library") + "/"):
            continue  # handled above / risky inside app containers
        p = n.parent
        nested = False
        while p is not None:
            if p.name in REGEN_DIR_NAMES:
                nested = True
                break
            p = p.parent
        if nested:
            continue
        g = groups.setdefault(info[0], {"blurb": info[1], "items": []})
        g["items"].append({"path": path, "name": _short(path), "size": n.size,
                           "dir": True, "mtime": n.mtime})
    for title, g in groups.items():
        items = sorted(g["items"], key=lambda i: i["size"], reverse=True)
        total = sum(i["size"] for i in items)
        if total < 50 * 1024 ** 2:
            continue
        out.append({"id": "regen:" + title, "title": "%s ×%d" % (title, len(items)),
                    "safety": "safe", "blurb": g["blurb"] + " Old projects you're not touching are prime snacks.",
                    "cmd": None, "size": total, "items": items[:60], "whole": False})

    # Downloads graveyard
    dl = scan.index.get(H("Downloads"))
    if dl:
        inst, arch, old = [], [], []
        stack = [dl]
        while stack:
            n = stack.pop()
            for f in n.files:
                size, name, mt = f
                item = {"path": os.path.join(n.path, name), "name": _short(os.path.join(n.path, name)),
                        "size": size, "dir": False, "mtime": mt}
                low = name.lower()
                if low.endswith(INSTALLER_EXTS):
                    inst.append(item)
                elif low.endswith(ARCHIVE_EXTS):
                    arch.append(item)
                elif now - mt > 180 * 86400:
                    old.append(item)
            stack.extend(n.dirs)
        for title, items, safety, blurb in (
            ("Installers in Downloads", inst, "safe", "Once the app is installed, the .dmg/.pkg is just a souvenir."),
            ("Archives in Downloads", arch, "think", "Zips you probably already unzipped."),
            ("Downloads older than 6 months", old, "think", "The forgotten. The abandoned. The goblin's favourite."),
        ):
            total = sum(i["size"] for i in items)
            if total > 20 * 1024 ** 2:
                items.sort(key=lambda i: i["size"], reverse=True)
                out.append({"id": "dl:" + title, "title": title, "safety": safety, "blurb": blurb,
                            "cmd": None, "size": total, "items": items[:60], "whole": False})

    # Ancient giants: big files untouched for 2+ years
    ancient = [{"path": p, "name": _short(p), "size": s, "dir": False, "mtime": m}
               for s, p, m in scan.big_files
               if s > 200 * 1024 ** 2 and now - m > 2 * 365 * 86400]
    if ancient:
        ancient.sort(key=lambda i: i["size"], reverse=True)
        out.append({"id": "ancient", "title": "Fossils (big & untouched 2+ yrs)", "safety": "care",
                    "blurb": "Large files nobody has modified in years. Maybe archive them to an external drive?",
                    "cmd": None, "size": sum(i["size"] for i in ancient), "items": ancient[:60], "whole": False})

    out.sort(key=lambda s: s["size"], reverse=True)
    return out


def _short(path):
    return "~" + path[len(HOME):] if path.startswith(HOME) else path


# --------------------------------------------------------------------------
# Trashing (never permanent delete)
# --------------------------------------------------------------------------

PROTECTED = {HOME, "/", H("Library"), H("Desktop"), H("Documents"), H("Downloads"),
             H("Pictures"), H("Movies"), H("Music"), H("Applications"), H("Public"),
             H("Library", "Caches"), H("Library", "Application Support"),
             H("Library", "Containers"), H("Library", "Group Containers"),
             H("Library", "Mobile Documents"), H("Library", "CloudStorage"),
             H(".Trash"), H(".ssh"), H(".gnupg"), H("Library", "Keychains")}


def check_trashable(scan, path):
    if not path or not isinstance(path, str):
        return "no path"
    real = os.path.realpath(path)
    if real != path.rstrip("/"):
        return "path looks funny (symlink?) — goblin refuses"
    if real in PROTECTED:
        return "that's a load-bearing folder. The goblin won't eat it."
    if not (real == scan.root_path or real.startswith(scan.root_path + "/")):
        return "outside the scanned area"
    if real == scan.root_path:
        return "can't trash the thing you scanned, silly"
    if real.startswith(H(".Trash") + "/"):
        return "already in the Trash — empty the Trash in Finder"
    if real.startswith(H("Library", "Keychains")) or real.startswith(H(".ssh")):
        return "secrets live there. Absolutely not."
    for part in real.split("/")[:-1]:
        if part.lower().endswith(PACKAGE_EXTS):
            return "that's inside an app/library bundle — removing bits can break it"
    if real.count("/") < 3:
        return "too close to the root of your disk"
    if not os.path.lexists(real):
        return "it's already gone"
    return None


def move_to_trash(path):
    """Try Finder (gives you Put Back), fall back to a plain move into ~/.Trash."""
    if not USE_FINDER:
        return _plain_trash(path)
    script = ['-e', 'on run argv',
              '-e', 'set f to POSIX file (item 1 of argv)',
              '-e', 'tell application "Finder" to delete f',
              '-e', 'end run']
    try:
        r = subprocess.run(["osascript"] + script + [path], capture_output=True,
                           text=True, timeout=60)
        if r.returncode == 0:
            return "finder"
    except Exception:
        pass
    return _plain_trash(path)


def _plain_trash(path):
    trash = H(".Trash")
    os.makedirs(trash, exist_ok=True)
    base = os.path.basename(path)
    dest = os.path.join(trash, base)
    i = 1
    while os.path.lexists(dest):
        stem, ext = os.path.splitext(base)
        dest = os.path.join(trash, "%s %s%s" % (stem, time.strftime("%H.%M.%S"), ext if i == 1 else "-%d%s" % (i, ext)))
        i += 1
    shutil.move(path, dest)
    return "moved"


# --------------------------------------------------------------------------
# HTTP
# --------------------------------------------------------------------------

STATE = {"scan": None, "freed": 0, "eaten": 0}


def volume_info():
    target = "/System/Volumes/Data" if os.path.exists("/System/Volumes/Data") else "/"
    try:
        u = shutil.disk_usage(target)
        return {"total": u.total, "used": u.total - u.free, "free": u.free}
    except OSError:
        return None


def trash_size():
    total = 0
    for dp, dn, fn in os.walk(H(".Trash")):
        for f in fn:
            try:
                total += disk_bytes(os.lstat(os.path.join(dp, f)))
            except OSError:
                pass
    return total


def start_scan(path):
    s = Scan(path)
    STATE["scan"] = s
    threading.Thread(target=s.run, daemon=True).start()
    return s


class Handler(BaseHTTPRequestHandler):
    server_version = "DiskGoblin/1.0"

    def log_message(self, fmt, *args):
        pass

    def _host_ok(self):
        host = (self.headers.get("Host") or "").split(":")[0]
        return host in ("127.0.0.1", "localhost")

    def _send(self, code, body, ctype="application/json"):
        if isinstance(body, (dict, list)):
            body = json.dumps(body).encode()
        elif isinstance(body, str):
            body = body.encode()
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if not self._host_ok():
            return self._send(403, {"error": "bad host"})
        u = urlparse(self.path)
        q = parse_qs(u.query)
        s = STATE["scan"]
        if u.path == "/":
            with open(os.path.join(HERE, "goblin.html"), encoding="utf-8") as f:
                html = f.read().replace("__TOKEN__", TOKEN).replace("__HOME__", json.dumps(HOME))
            return self._send(200, html, "text/html; charset=utf-8")
        if u.path == "/api/status":
            vol = volume_info()
            if s is None:
                return self._send(200, {"state": "idle", "volume": vol})
            return self._send(200, {
                "state": s.state, "error": s.error, "root": s.root_path,
                "files": s.files_seen, "dirs": s.dirs_seen, "bytes": s.bytes_seen,
                "current": _short(s.current), "elapsed": (s.finished or time.time()) - s.started,
                "denied": len(s.denied), "volume": vol, "freed": STATE["freed"],
                "eaten": STATE["eaten"], "total": s.root.size if s.state == "done" else None,
            })
        if s is None or s.state != "done":
            return self._send(409, {"error": "no finished scan yet"})
        if u.path == "/api/tree":
            path = q.get("path", [s.root_path])[0]
            n = s.index.get(path)
            if not n:
                return self._send(404, {"error": "not found"})
            crumbs, p = [], n
            while p is not None:
                crumbs.append({"name": p.name, "path": p.path})
                p = p.parent
            d = node_json(n, depth=2)
            d["crumbs"] = list(reversed(crumbs))
            return self._send(200, d)
        if u.path == "/api/big":
            items = sorted(s.big_files, reverse=True)
            return self._send(200, [{"path": p, "name": _short(p), "size": sz, "mtime": m,
                                     "dir": False} for sz, p, m in items])
        if u.path == "/api/suspects":
            return self._send(200, {"suspects": find_suspects(s), "trash": trash_size(),
                                    "denied": [_short(d) for d in s.denied[:50]]})
        if u.path == "/api/twins":
            return self._send(200, s.twins)
        return self._send(404, {"error": "nope"})

    def do_POST(self):
        if not self._host_ok() or self.headers.get("X-Goblin-Token") != TOKEN:
            return self._send(403, {"error": "the goblin does not know you"})
        length = int(self.headers.get("Content-Length") or 0)
        try:
            data = json.loads(self.rfile.read(length) or b"{}")
        except ValueError:
            return self._send(400, {"error": "bad json"})
        u = urlparse(self.path)
        s = STATE["scan"]
        if u.path == "/api/scan":
            if s is not None and s.state == "scanning":
                return self._send(409, {"error": "already munching"})
            path = os.path.expanduser(data.get("path") or "~")
            if not os.path.isdir(path):
                return self._send(400, {"error": "that's not a folder I can find"})
            start_scan(path)
            return self._send(200, {"ok": True})
        if u.path == "/api/twins":
            if s is None or s.state != "done":
                return self._send(409, {"error": "scan first"})
            if s.twins.get("state") != "hunting":
                threading.Thread(target=s.find_twins, daemon=True).start()
            return self._send(200, {"ok": True})
        if u.path == "/api/reveal":
            path = data.get("path")
            if s is None or not path or not (path == s.root_path or path.startswith(s.root_path + "/")):
                return self._send(400, {"error": "outside scan"})
            subprocess.run(["open", "-R", path])
            return self._send(200, {"ok": True})
        if u.path == "/api/trash":
            if s is None or s.state != "done":
                return self._send(409, {"error": "scan first"})
            path = data.get("path")
            why = check_trashable(s, path)
            if why:
                return self._send(400, {"error": why})
            try:
                how = move_to_trash(path)
            except Exception as e:
                return self._send(500, {"error": "couldn't move it: %s" % e})
            removed = s.forget(path)
            STATE["freed"] += removed
            STATE["eaten"] += 1
            return self._send(200, {"ok": True, "how": how, "size": removed,
                                    "freed": STATE["freed"], "eaten": STATE["eaten"]})
        return self._send(404, {"error": "nope"})


def main():
    ap = argparse.ArgumentParser(description="Disk Goblin: find what's eating your disk.")
    ap.add_argument("path", nargs="?", default="~", help="folder to scan (default: your home)")
    ap.add_argument("--port", type=int, default=8642)
    ap.add_argument("--no-open", action="store_true", help="don't open the browser")
    ap.add_argument("--no-finder", action="store_true",
                    help="move things straight into ~/.Trash instead of asking Finder "
                         "(no macOS Automation prompt, but no 'Put Back' either)")
    args = ap.parse_args()
    global USE_FINDER
    USE_FINDER = not args.no_finder

    server = None
    for port in range(args.port, args.port + 20):
        try:
            server = ThreadingHTTPServer(("127.0.0.1", port), Handler)
            break
        except OSError:
            continue
    if server is None:
        sys.exit("couldn't find a free port near %d" % args.port)

    start_scan(args.path)
    url = "http://localhost:%d/" % server.server_address[1]
    print(r"""
     ,      ,
    /(.-""-.)\      DISK GOBLIN is awake.
    |\  \/  /|      Munching: %s
    | \ /\ / |      Open: %s
     \ '  ' /
      '-..-'        (Ctrl+C to put it back to sleep)
""" % (_short(os.path.realpath(os.path.expanduser(args.path))), url))
    if not args.no_open:
        threading.Timer(0.6, lambda: webbrowser.open(url)).start()
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nThe goblin curls up and goes to sleep. 💤")


if __name__ == "__main__":
    main()
