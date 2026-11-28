#!/usr/bin/env python3
"""Pull cozy-fantasy sound effects and ambience from the CC0 mirror of OpenGameArt sound packs.

Files are matched by their basename in the mirror's MANIFEST.tsv, downloaded from
raw.githubusercontent.com, SHA-256 checked, then transcoded to Ogg Vorbis (q4, ~128 kbps) with
ffmpeg so the folder stays small. Downloads are untrusted: ffmpeg decodes them as audio only and
nothing is executed.

Usage:
  python3 scripts/bulk-library/fetch_sounds.py --out web/assets/bulk-sounds --dl /home/claude/dl/sounds
"""
import argparse, hashlib, json, os, shutil, subprocess, sys, time, urllib.parse

MIRROR = "https://raw.githubusercontent.com/zuujis-cc0/{repo}/main/{path}"
CACHE = "/tmp/claude-0/scratch/man"
LICENCE = "CC0-1.0 (per mirror README; upstream OpenGameArt pages not re-checked)"

# category, output slug, basename to match (exact), preferred repo
PLAN = [
    ("rain", "rain-loop-soft", "amb_rain2.ogg", "opengameart-sound-effect"),
    ("rain", "rain-loop-light", "amb_rain_loop_1.ogg", "opengameart-sound-effect"),
    ("rain", "rain-on-window-loop", "rain_on_window_loop.wav", None),
    ("wind", "wind-ambience", "windy_ambiance_0.ogg", "opengameart-sound-effect-3"),
    ("wind", "wind-park", "park_ambience_wind.wav", None),
    ("storm", "storm-ambience", "storm_arwen_2022.flac", None),
    ("forest", "birds-park", "park_ambience_birds.wav", None),
    ("forest", "river-park", "park_ambience_river.wav", None),
    ("fire", "fire-hearth-seamless", "fire seamless.wav", "opengameart-sound-effect-5"),
    ("door", "door-creak-hinge", "creaky_door_hinge.wav", "opengameart-sound-effect-3"),
    ("door", "door-stone", "stone_door.ogg", None),
    ("door", "door-creak-open", "door_creak_open.wav", None),
    ("door", "door-open-wood-kenney-1", "doorOpen_1.ogg", "opengameart-kenney-sound-effect"),
    ("door", "door-open-wood-kenney-2", "doorOpen_2.ogg", "opengameart-kenney-sound-effect"),
    ("door", "door-close-wood-kenney-1", "doorClose_1.ogg", "opengameart-kenney-sound-effect"),
    ("door", "door-close-wood-kenney-2", "doorClose_2.ogg", "opengameart-kenney-sound-effect"),
    ("page", "page-turn", "turn_page.wav", None),
    ("page", "book-flip-1", "bookFlip1.ogg", "opengameart-kenney-sound-effect"),
    ("page", "book-flip-2", "bookFlip2.ogg", "opengameart-kenney-sound-effect"),
    ("page", "book-flip-3", "bookFlip3.ogg", "opengameart-kenney-sound-effect"),
    ("page", "book-open", "bookOpen.ogg", "opengameart-kenney-sound-effect"),
    ("page", "book-close", "bookClose.ogg", "opengameart-kenney-sound-effect"),
    ("page", "book-place-1", "bookPlace1.ogg", "opengameart-kenney-sound-effect"),
    ("kettle", "kettle-boiling", "boiling.wav", None),
    ("kettle", "tea-pour", "pour_tea.wav", None),
    ("kettle", "teapot-turn-on", "teapot_turnon.wav", None),
    ("kettle", "water-to-teapot", "water_to_teapot.wav", None),
    ("footsteps", "footstep-kenney-00", "footstep00.ogg", "opengameart-kenney-sound-effect"),
    ("footsteps", "footstep-kenney-01", "footstep01.ogg", "opengameart-kenney-sound-effect"),
    ("footsteps", "footstep-kenney-02", "footstep02.ogg", "opengameart-kenney-sound-effect"),
    ("footsteps", "footstep-kenney-03", "footstep03.ogg", "opengameart-kenney-sound-effect"),
    ("footsteps", "footstep-kenney-04", "footstep04.ogg", "opengameart-kenney-sound-effect"),
    ("footsteps", "footstep-generic", "snd_footsteps1.wav", None),
    ("footsteps", "footstep-metal-01", "metal_steps_01.wav", None),
    ("footsteps", "footstep-metal-02", "metal_steps_02.wav", None),
    ("bells", "bell-single", "bell.wav", None),
    ("bells", "bell-tone-1", "bell1_0.mp3", None),
    ("bells", "bell-tone-2", "bell2_0.mp3", None),
    ("bells", "bell-tone-3", "bell3_0.mp3", None),
    ("bells", "chimes-soft", "chimes.ogg", None),
]


def index_rows():
    rows = {}
    for fn in os.listdir(CACHE):
        if not fn.endswith(".tsv") or fn.startswith("m_"):
            continue
        repo = fn[:-4]
        with open(os.path.join(CACHE, fn), encoding="utf-8") as f:
            for line in f:
                cols = line.rstrip("\n").split("\t")
                if len(cols) >= 3 and cols[0] != "path":
                    base = cols[0].rsplit("/", 1)[-1]
                    rows.setdefault(base, []).append((repo, cols[0], cols[2], int(cols[1])))
    return rows


def resolve(index, base, prefer):
    hits = index.get(base, [])
    if prefer:
        pref = [h for h in hits if h[0] == prefer]
        if pref:
            return pref[0]
    return hits[0] if hits else None


def fetch(repo, path, sha, dl):
    dst = os.path.join(dl, repo, path.replace("/", "__"))
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    url = MIRROR.format(repo=repo, path=urllib.parse.quote(path))
    for attempt in range(4):
        subprocess.run(["curl", "-sSfL", "--max-time", "300", url, "-o", dst], capture_output=True)
        if os.path.exists(dst) and hashlib.sha256(open(dst, "rb").read()).hexdigest() == sha:
            return dst
        time.sleep(2 * (attempt + 1))
    raise RuntimeError(f"download/hash failed: {url}")


def duration(path):
    r = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path],
                       capture_output=True, text=True)
    try:
        return round(float(r.stdout.strip()), 2)
    except ValueError:
        return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    ap.add_argument("--dl", required=True)
    args = ap.parse_args()
    index = index_rows()
    entries, missing = [], []
    for cat, slug, base, prefer in PLAN:
        hit = resolve(index, base, prefer)
        if not hit:
            missing.append(base)
            continue
        repo, path, sha, _ = hit
        src = fetch(repo, path, sha, args.dl)
        d = os.path.join(args.out, cat)
        os.makedirs(d, exist_ok=True)
        dst = os.path.join(d, slug + ".ogg")
        if os.path.splitext(src)[1].lower() == ".ogg":
            shutil.copyfile(src, dst)
        else:
            r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-vn", "-c:a", "libvorbis", "-q:a", "4", dst],
                               capture_output=True)
            if r.returncode != 0:
                missing.append(base + " (transcode failed)")
                continue
        entries.append({
            "id": slug, "category": cat, "file": f"bulk-sounds/{cat}/{slug}.ogg",
            "source_file": base, "source_repo": repo, "source_path": path,
            "source_url": f"https://github.com/zuujis-cc0/{repo}",
            "source_sha256": sha, "licence": LICENCE, "format": "Ogg Vorbis q4 (transcoded)",
            "duration_s": duration(dst), "bytes": os.path.getsize(dst),
            "loop_candidate": cat in ("rain", "wind", "storm", "forest", "fire"),
        })
        print("ok", cat, slug, flush=True)
    with open(os.path.join(args.out, "CATALOGUE.json"), "w", encoding="utf-8") as f:
        json.dump({"licence": LICENCE, "count": len(entries), "sounds": entries,
                   "not_found": missing}, f, indent=1)
    print(f"{len(entries)} sounds, {sum(e['bytes'] for e in entries)/1e6:.2f} MB, not found: {missing}")


if __name__ == "__main__":
    sys.exit(main())
