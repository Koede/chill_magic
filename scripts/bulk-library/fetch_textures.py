#!/usr/bin/env python3
"""Pull ~95 CC0 PBR texture sets (1K) from the zuujis-cc0 mirror of ambientCG and Poly Haven.

Source: https://raw.githubusercontent.com/zuujis-cc0/<repo>/main/<path>, verified against the
SHA-256 in each repo's MANIFEST.tsv. Downloads are untrusted: they are only ever decoded as
images with Pillow and never executed. Raw downloads go to --dl (outside the repo).

Output per set: <out>/<category>/<slug>/{albedo,normal,rough,ao}.jpg  (normal is OpenGL-style,
green up, as three.js expects). Ambient occlusion is optional. Poly Haven ARM maps are split
into rough (G) and ao (R) when no separate maps are published.

Usage:
  python3 scripts/bulk-library/fetch_textures.py --out web/assets/bulk-textures --dl /home/claude/dl/textures
"""
import argparse, concurrent.futures as cf, hashlib, io, json, os, re, subprocess, sys, time, urllib.parse
from collections import defaultdict
from PIL import Image

MIRROR = "https://raw.githubusercontent.com/zuujis-cc0/{repo}/main/{path}"
LICENCE = "CC0-1.0"

# (category, [(repo, max sets)]). Repos are the mirror names; categories follow the brief.
PLAN = [
    ("wood", [("ambientcg-materials-wood-floor-2", 3), ("ambientcg-materials-wood-floor", 3),
              ("ambientcg-materials-wood", 2), ("ambientcg-materials-wood-2", 2), ("ambientcg-materials-planks-2", 2)]),
    ("bark", [("ambientcg-materials-bark", 4)]),
    ("stone", [("ambientcg-materials-granite", 2), ("ambientcg-materials-rock", 3), ("ambientcg-materials-rock-2", 2),
               ("ambientcg-materials-rocks", 2), ("ambientcg-materials-marble", 2),
               ("polyhaven-textures-stone", 1), ("polyhaven-textures-stone-2", 1)]),
    ("brick-plaster", [("ambientcg-materials-bricks-5", 2), ("ambientcg-materials-bricks-4", 2), ("ambientcg-materials-bricks", 2),
                       ("ambientcg-materials-painted-plaster", 2), ("ambientcg-materials-concrete", 1)]),
    ("cobble-paving", [("ambientcg-materials-paving-stones", 2), ("ambientcg-materials-paving-stones-2", 2),
                       ("ambientcg-materials-paving-stones-5", 2)]),
    ("metal", [("ambientcg-materials-metal-2", 3), ("ambientcg-materials-metal", 2), ("ambientcg-materials-metal-3", 2),
               ("ambientcg-materials-rust", 1), ("ambientcg-materials-metal-plates", 2)]),
    ("leather", [("ambientcg-materials-leather", 2), ("ambientcg-materials-leather-2", 2)]),
    ("fabric", [("ambientcg-materials-fabric", 3), ("ambientcg-materials-fabric-2", 2), ("ambientcg-materials-fabric-3", 2),
                ("ambientcg-materials-fabric-4", 2), ("ambientcg-materials-carpet", 1)]),
    ("wicker", [("ambientcg-materials-wicker", 2)]),
    ("roof-tiles", [("ambientcg-materials-roofing-tiles", 3), ("ambientcg-materials-tiles", 2),
                    ("ambientcg-materials-tiles-4", 2), ("ambientcg-materials-tiles-3", 1)]),
    ("paper", [("polyhaven-textures-paper-and-card", 3)]),
    ("ground", [("ambientcg-materials-ground", 2), ("ambientcg-materials-ground-2", 2), ("ambientcg-materials-ground-5", 2),
                ("ambientcg-materials-gravel", 2), ("ambientcg-materials-ground-3", 1)]),
    ("grass", [("ambientcg-materials-grass", 3)]),
    ("snow", [("ambientcg-materials-snow", 3)]),
]


def classify(base):
    b = base.lower()
    if not b.endswith(".jpg") or "1k" not in b:
        return None
    if re.search(r"nor_gl|normalgl|normal_gl", b):
        return "normal"
    if re.search(r"color|diff_1k|diffuse|albedo|basecolor", b):
        return "albedo"
    if "rough" in b:
        return "rough"
    if re.search(r"_arm_", b):
        return "arm"
    if re.search(r"ambientocclusion|_ao_|_ao_1k", b):
        return "ao"
    return None


def read_manifest(repo, cache):
    path = os.path.join(cache, repo + ".tsv")
    with open(path, encoding="utf-8") as f:
        rows = [l.rstrip("\n").split("\t") for l in f]
    return [r for r in rows[1:] if len(r) >= 3]


def pick_sets(repo, cap, cache):
    sets = defaultdict(dict)
    for row in read_manifest(repo, cache):
        rel, sha = row[0], row[2]
        parts = rel.split("/")
        if len(parts) < 2:
            continue
        role = classify(parts[-1])
        if role:
            sets[parts[0]].setdefault(role, (rel, sha))
    usable = []
    for name in sorted(sets):
        s = sets[name]
        if "albedo" in s and "normal" in s and ("rough" in s or "arm" in s):
            usable.append((name, s))
    return usable[:cap]


def fetch(repo, rel, sha, dl):
    dst = os.path.join(dl, repo, rel.replace("/", "__"))
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    if os.path.exists(dst) and hashlib.sha256(open(dst, "rb").read()).hexdigest() == sha:
        return dst
    url = MIRROR.format(repo=repo, path=urllib.parse.quote(rel))
    for attempt in range(4):
        r = subprocess.run(["curl", "-sSfL", "--max-time", "300", url, "-o", dst], capture_output=True)
        if r.returncode == 0 and hashlib.sha256(open(dst, "rb").read()).hexdigest() == sha:
            return dst
        time.sleep(2 * (attempt + 1))
    raise RuntimeError(f"failed or hash mismatch: {url}")


def save(img, path, quality, mode, max_side=1024):
    img = img.convert(mode)
    if max(img.size) > max_side:
        img = img.resize((max_side, max_side * img.size[1] // img.size[0]) if img.size[0] >= img.size[1]
                         else (max_side * img.size[0] // img.size[1], max_side), Image.LANCZOS)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, "JPEG", quality=quality, optimize=True, progressive=False)
    return os.path.getsize(path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    ap.add_argument("--dl", required=True)
    ap.add_argument("--cache", default="/tmp/claude-0/scratch/man")
    ap.add_argument("--only", default="", help="comma list of categories (debug)")
    args = ap.parse_args()
    os.makedirs(args.out, exist_ok=True)

    jobs = []
    for cat, repos in PLAN:
        if args.only and cat not in args.only.split(","):
            continue
        for repo, cap in repos:
            for name, roles in pick_sets(repo, cap, args.cache):
                jobs.append((cat, repo, name, roles))
    print(f"{len(jobs)} sets selected", flush=True)

    def work(job):
        cat, repo, name, roles = job
        needed = {r: roles[r] for r in ("albedo", "normal", "rough", "arm", "ao") if r in roles}
        files = {k: fetch(repo, v[0], v[1], args.dl) for k, v in needed.items()}
        return job, files

    entries, failures = [], []
    with cf.ThreadPoolExecutor(max_workers=8) as ex:
        futs = {ex.submit(work, j): j for j in jobs}
        for fut in cf.as_completed(futs):
            j = futs[fut]
            try:
                job, files = fut.result()
            except Exception as e:  # keep going; report at the end
                failures.append((j[1], j[2], str(e)[:160]))
                continue
            cat, repo, name, roles = job
            slug = re.sub(r"[^a-z0-9]+", "-", f"{repo.replace('ambientcg-materials-', 'acg-').replace('polyhaven-textures-', 'ph-')}-{name}".lower()).strip("-")
            d = os.path.join(args.out, cat, slug)
            sizes = {}
            sizes["albedo.jpg"] = save(Image.open(files["albedo"]), os.path.join(d, "albedo.jpg"), 85, "RGB")
            sizes["normal.jpg"] = save(Image.open(files["normal"]), os.path.join(d, "normal.jpg"), 90, "RGB")
            if "rough" in files:
                sizes["rough.jpg"] = save(Image.open(files["rough"]), os.path.join(d, "rough.jpg"), 85, "L")
                if "ao" in files:
                    sizes["ao.jpg"] = save(Image.open(files["ao"]), os.path.join(d, "ao.jpg"), 85, "L")
            else:  # ARM packed: R = AO, G = roughness, B = metal
                arm = Image.open(files["arm"]).convert("RGB")
                r, g, _ = arm.split()
                os.makedirs(d, exist_ok=True)
                sizes["rough.jpg"] = save(g, os.path.join(d, "rough.jpg"), 85, "L")
                sizes["ao.jpg"] = save(r, os.path.join(d, "ao.jpg"), 85, "L")
            entries.append({
                "id": slug, "category": cat, "name": name, "source_repo": repo,
                "source_url": f"https://github.com/zuujis-cc0/{repo}",
                "licence": LICENCE, "path": f"bulk-textures/{cat}/{slug}/",
                "maps": sorted(sizes), "bytes": sum(sizes.values()),
                "resolution": "1K (1024 px)",
                "source_sha256": {k: needed_sha for k, needed_sha in
                                  [(r, roles[r][1]) for r in roles]},
            })
    entries.sort(key=lambda e: (e["category"], e["id"]))
    with open(os.path.join(args.out, "CATALOGUE.json"), "w", encoding="utf-8") as f:
        json.dump({"licence": LICENCE, "count": len(entries), "sets": entries}, f, indent=1)
    print(f"done: {len(entries)} sets, {sum(e['bytes'] for e in entries)/1e6:.1f} MB, failures: {len(failures)}")
    for fl in failures:
        print("FAIL", *fl)


if __name__ == "__main__":
    sys.exit(main())
