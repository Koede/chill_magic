"""Fetch the Poly Haven picks (picks.json) from the zuujis-cc0 CC0 mirror on GitHub, verifying each file's SHA-256.
    python3 scripts/model-packs/fetch.py CACHE_DIR [--res 1k]
Downloaded files are untrusted data: they are only read as glTF/JPG by build.mjs, never executed."""
import hashlib, json, os, sys, urllib.request
HERE = os.path.dirname(os.path.abspath(__file__))
RAW = "https://raw.githubusercontent.com/zuujis-cc0/{repo}/main/{path}"
def get(u):
    for _ in range(4):
        try:
            with urllib.request.urlopen(u, timeout=120) as r: return r.read()
        except Exception as e: err = e
    raise err
cache = sys.argv[1]; res = sys.argv[sys.argv.index("--res") + 1] if "--res" in sys.argv else "1k"
picks = json.load(open(os.path.join(HERE, "picks.json")))["polyhaven"]
man = {}
for repo, asset, cat in picks:
    if repo not in man:
        man[repo] = [r.split("\t") for r in get(RAW.format(repo=repo, path="MANIFEST.tsv")).decode().splitlines()[1:]]
    folder = f"{asset}/{res}/"
    files = [r for r in man[repo] if r[0].startswith(folder)]
    if not files: print("MISSING", asset); continue
    for path, size, sha, _m, src in files:
        dest = os.path.join(cache, asset, path[len(folder):])
        if os.path.exists(dest) and hashlib.sha256(open(dest, "rb").read()).hexdigest() == sha: continue
        data = get(RAW.format(repo=repo, path=path))
        if hashlib.sha256(data).hexdigest() != sha: raise SystemExit("checksum mismatch " + path)
        os.makedirs(os.path.dirname(dest), exist_ok=True); open(dest, "wb").write(data)
    print("ok", asset, len(files))
