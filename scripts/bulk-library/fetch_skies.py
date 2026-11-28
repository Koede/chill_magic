#!/usr/bin/env python3
"""Pull 1K HDRI skies from the CC0 mirror (ambientCG via EXR, Poly Haven pure skies via HDR).

Each sky keeps its native format (.exr or .hdr) for three.js EXRLoader / RGBELoader, plus a
1024 x 512 JPG fallback made with ffmpeg (tone-mapped) for browsers that cannot load HDR.
Downloads are untrusted: they are passed to ffmpeg/curl as data only and never executed.

Usage:
  python3 scripts/bulk-library/fetch_skies.py --out web/assets/bulk-skies --dl /home/claude/dl/skies
"""
import argparse, hashlib, json, os, shutil, subprocess, sys, time, urllib.parse

MIRROR = "https://raw.githubusercontent.com/zuujis-cc0/{repo}/main/{path}"
CACHE = "/tmp/claude-0/scratch/man"
LICENCE = "CC0-1.0"

# slug, time-of-day tag, repo, manifest path
PLAN = [
    ("dawn", "dawn", "polyhaven-hdris-pure-skies", "qwantani_dawn_puresky/qwantani_dawn_puresky_1k.hdr"),
    ("day", "day", "ambientcg-hdris-3", "DaySkyHDRI005B/1K/DaySkyHDRI005B_1K_HDR.exr"),
    ("golden-hour", "golden hour", "polyhaven-hdris-pure-skies", "qwantani_sunset_puresky/qwantani_sunset_puresky_1k.hdr"),
    ("dusk", "dusk", "polyhaven-hdris-pure-skies", "qwantani_dusk_1_puresky/qwantani_dusk_1_puresky_1k.hdr"),
    ("night", "night", "ambientcg-hdris-6", "NightSkyHDRI001/1K/NightSkyHDRI001_1K_HDR.exr"),
    ("starry", "starry", "ambientcg-hdris-6", "NightSkyHDRI003/1K/NightSkyHDRI003_1K_HDR.exr"),
    ("overcast", "overcast", "polyhaven-hdris-pure-skies", "overcast_soil_puresky/overcast_soil_puresky_1k.hdr"),
    ("storm-clouds", "storm (cloudy stand-in)", "polyhaven-hdris-pure-skies", "wasteland_clouds_puresky/wasteland_clouds_puresky_1k.hdr"),
]


def manifest_sha(repo, path):
    with open(os.path.join(CACHE, repo + ".tsv"), encoding="utf-8") as f:
        for line in f:
            cols = line.rstrip("\n").split("\t")
            if cols and cols[0] == path:
                return cols[2], int(cols[1])
    return None, None


def download(repo, path, sha, dl):
    dst = os.path.join(dl, repo, path.replace("/", "__"))
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    url = MIRROR.format(repo=repo, path=urllib.parse.quote(path))
    for attempt in range(4):
        subprocess.run(["curl", "-sSfL", "--max-time", "600", url, "-o", dst], capture_output=True)
        if os.path.exists(dst) and hashlib.sha256(open(dst, "rb").read()).hexdigest() == sha:
            return dst
        time.sleep(2 * (attempt + 1))
    raise RuntimeError(f"download/hash failed: {url}")


def fallback_jpg(src, dst):
    """Tone-mapped 1024x512 equirect JPG. Falls back to a plain conversion if zscale is missing."""
    vf_tm = "zscale=t=linear:npl=100,format=gbrpf32le,tonemap=hable:desat=0,zscale=t=bt709:m=bt709:r=tv,format=rgb24,scale=1024:512"
    vf_plain = "format=rgb24,scale=1024:512"
    for vf in (vf_tm, vf_plain):
        r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-vf", vf, "-frames:v", "1", "-q:v", "3", dst],
                           capture_output=True)
        if r.returncode == 0 and os.path.exists(dst):
            return "tonemapped" if vf is vf_tm else "plain"
    return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    ap.add_argument("--dl", required=True)
    args = ap.parse_args()
    os.makedirs(args.out, exist_ok=True)
    entries = []
    for slug, tod, repo, path in PLAN:
        sha, size = manifest_sha(repo, path)
        if not sha:
            print("MISSING in manifest:", repo, path)
            continue
        src = download(repo, path, sha, args.dl)
        ext = os.path.splitext(path)[1]
        out_hdr = os.path.join(args.out, slug + ext)
        shutil.copyfile(src, out_hdr)
        out_jpg = os.path.join(args.out, slug + "-fallback.jpg")
        mode = fallback_jpg(src, out_jpg)
        entries.append({
            "id": slug, "time_of_day": tod, "file": f"bulk-skies/{slug}{ext}",
            "format": "EXR (half float)" if ext == ".exr" else "Radiance RGBE (.hdr)",
            "fallback_jpg": f"bulk-skies/{slug}-fallback.jpg" if mode else None,
            "fallback_mode": mode, "resolution": "1K", "bytes": os.path.getsize(out_hdr),
            "licence": LICENCE, "source_repo": repo, "source_path": path, "source_sha256": sha,
            "source_url": f"https://github.com/zuujis-cc0/{repo}",
        })
        print("ok", slug, mode, flush=True)
    with open(os.path.join(args.out, "CATALOGUE.json"), "w", encoding="utf-8") as f:
        json.dump({"licence": LICENCE, "count": len(entries), "skies": entries}, f, indent=1)
    print(f"{len(entries)} skies, {sum(e['bytes'] for e in entries)/1e6:.1f} MB")


if __name__ == "__main__":
    sys.exit(main())
