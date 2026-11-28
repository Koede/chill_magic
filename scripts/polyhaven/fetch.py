"""Download the Poly Haven (and a few ambientCG) picks in picks.json from the zuujis-cc0 GitHub mirror and check each file's SHA-256.

polyhaven.com is blocked in the cloud build environment, but raw.githubusercontent.com is not. The mirror's
MANIFEST.tsv records every file's checksum and its original dl.polyhaven.org URL.

    python3 scripts/polyhaven/fetch.py CACHE_DIR [--res 1k|2k]

Models land in CACHE_DIR/models/<asset>/ (glTF + bin + textures), textures in CACHE_DIR/textures/<asset>/.
"""
import hashlib, json, os, re, sys, urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = "https://raw.githubusercontent.com/zuujis-cc0/{repo}/main/{path}"
MAPS = ("_diff_", "_albedo_", "_col1_", "_coll1_", "_nor_gl_", "_rough_", "_ao_")


def get(url):
    for attempt in range(4):
        try:
            with urllib.request.urlopen(url, timeout=120) as r:
                return r.read()
        except Exception as e:  # network hiccup: retry
            err = e
    raise err


def main():
    cache = sys.argv[1]
    res = sys.argv[sys.argv.index("--res") + 1] if "--res" in sys.argv else "1k"
    picks = json.load(open(os.path.join(HERE, "picks.json")))
    manifests = {}
    for kind in ("models", "textures"):
        for repo, asset, *_ in picks[kind]:
            if repo not in manifests:
                rows = get(RAW.format(repo=repo, path="MANIFEST.tsv")).decode().splitlines()[1:]
                manifests[repo] = [r.split("\t") for r in rows]
            acg = repo.startswith("ambientcg")
            folder = f"{asset}/{res.upper()}-JPG/" if acg else f"{asset}/{res}/"
            files = [r for r in manifests[repo] if r[0].startswith(folder)]
            if acg:
                files = [r for r in files if re.search(r"_(Color|NormalGL|Roughness|AmbientOcclusion)\.jpg$", r[0])]
            if kind == "textures" and not acg:
                files = [r for r in files if any(m in r[0] for m in MAPS) and "_rough_ao_" not in r[0]]
            if not files:
                print("MISSING", repo, asset); continue
            for path, size, sha, _md5, src in files:
                dest = os.path.join(cache, kind, asset, path[len(folder):])
                if os.path.exists(dest) and hashlib.sha256(open(dest, "rb").read()).hexdigest() == sha:
                    continue
                data = get(RAW.format(repo=repo, path=path))
                if hashlib.sha256(data).hexdigest() != sha:
                    raise SystemExit(f"checksum mismatch: {path}")
                os.makedirs(os.path.dirname(dest), exist_ok=True)
                open(dest, "wb").write(data)
            print("ok", kind, asset, len(files), "files")


if __name__ == "__main__":
    main()
