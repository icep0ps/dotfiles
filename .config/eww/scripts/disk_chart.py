#!/usr/bin/env -S python3 -I
"""Pie charts of the folders using the most space, for the eww control center.

Prints JSON for / and the home folder from a cache. Measuring takes a minute
or more, so it runs in the background when the cache is over an hour old.
"""
import fcntl, hashlib, json, math, os, shutil, subprocess, sys, time

CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "eww-disk")
DATA = os.path.join(CACHE, "data.json")
VIEWS = {"home": os.path.expanduser("~"), "root": "/"}
COLORS = ["#3ddbd9", "#ee5396", "#42ff65", "#be95ff", "#5a5a5a"]


def human(n):
    return f"{n / 1e9:.1f}G" if n >= 1e9 else f"{n / 1e6:.0f}M"


def draw(sizes):
    total, angle, args = sum(sizes), -90.0, []
    for size, color in zip(sizes, COLORS):
        end = angle + 360 * min(size / total, 0.9999)
        x1, y1, x2, y2 = (f(math.radians(a)) * 47 + 48 for a in (angle, end) for f in (math.cos, math.sin))
        large = int(end - angle > 180)
        args += ["-fill", color, "-draw", f"path 'M 48,48 L {x1:.2f},{y1:.2f} A 47,47 0 {large},1 {x2:.2f},{y2:.2f} Z'"]
        angle = end
    name = hashlib.md5(str(args).encode()).hexdigest()[:10]
    path = os.path.join(CACHE, f"pie-{name}.png")  # new name, so eww reloads it
    subprocess.run(["magick", "-size", "96x96", "xc:none", "-stroke", "#1a1a1a", "-strokewidth", "1", *args, path], check=True)
    return path


def measure(top):
    # -x stays on one disk; unreadable system folders end up in "other"
    out = subprocess.run(["du", "-x", "-d1", "-B1", top], capture_output=True, text=True).stdout
    dirs = [(int(s), p) for s, p in (line.split("\t", 1) for line in out.splitlines()) if p != top]
    best = sorted(dirs, reverse=True)[:4]
    other = max(shutil.disk_usage(top).used if top == "/" else int(out.splitlines()[-1].split("\t")[0]), 0)
    other = max(other - sum(s for s, _ in best), 0)
    rows = [(os.path.basename(p), s) for s, p in best] + [("other", other)]
    return {
        "image": draw([s for _, s in rows]),
        "items": [{"name": n, "size": human(s), "color": c} for (n, s), c in zip(rows, COLORS)],
    }


def scan():
    with open(os.path.join(CACHE, "lock"), "w") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return
        data = {view: measure(top) for view, top in VIEWS.items()}
        with open(DATA + ".tmp", "w") as f:
            json.dump(data, f)
        os.replace(DATA + ".tmp", DATA)
        keep = {d["image"] for d in data.values()}
        for old in os.listdir(CACHE):
            if old.startswith("pie-") and os.path.join(CACHE, old) not in keep:
                os.remove(os.path.join(CACHE, old))


os.makedirs(CACHE, exist_ok=True)
if sys.argv[1:] == ["--scan"]:
    scan()
    sys.exit()

try:
    with open(DATA) as f:
        print(f.read())
    age = time.time() - os.path.getmtime(DATA)
except OSError:
    print(json.dumps({v: {"image": "", "items": []} for v in VIEWS}))
    age = math.inf
if age > 3600:
    subprocess.Popen(["nice", sys.executable, "-I", os.path.abspath(__file__), "--scan"],
                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
