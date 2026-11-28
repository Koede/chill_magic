"""Fetch the bulk food and kitchen picks (picks.json) into CACHE_DIR.
    python3 fetch.py CACHE_DIR
Sources: Poly Haven and ambientCG via the zuujis-cc0 GitHub mirror (SHA-256 checked against MANIFEST.tsv),
and Khronos glTF samples (raw GitHub). Low-poly sets are excluded by request.
Downloads are untrusted data: they are only read as glTF/OBJ/JPG by build.mjs, never executed."""
import hashlib, io, json, os, sys, tarfile, urllib.request
HERE = os.path.dirname(os.path.abspath(__file__))
CACHE = sys.argv[1]
RAW = "https://raw.githubusercontent.com/zuujis-cc0/{repo}/main/{path}"
NPM = "https://registry.npmjs.org/@netforge/asset-library-files/-/asset-library-files-0.2.0.tgz"
def get(u):
    err = None
    for _ in range(4):
        try:
            with urllib.request.urlopen(u, timeout=180) as r: return r.read()
        except Exception as e: err = e
    raise err
picks = json.load(open(os.path.join(HERE, "picks.json")))
manifests = {}
def manifest(repo):
    if repo not in manifests:
        rows = get(RAW.format(repo=repo, path="MANIFEST.tsv")).decode().splitlines()[1:]
        manifests[repo] = [r.split("\t") for r in rows]
    return manifests[repo]
# Realistic: Poly Haven (1K glTF folder) and ambientCG (LQ 1K OBJ + colour and normal maps; no roughness map is published in LQ)
for e in picks["realistic"]:
    if e["src"] == "polyhaven":
        folder = f'{e["asset"]}/1k/'
        files = [r for r in manifest(e["repo"]) if r[0].startswith(folder)]
        dest_dir = os.path.join(CACHE, e["id"])
        for path, size, sha, _m, _s in files:
            dest = os.path.join(dest_dir, path[len(folder):])
            if os.path.exists(dest) and hashlib.sha256(open(dest, "rb").read()).hexdigest() == sha: continue
            data = get(RAW.format(repo=e["repo"], path=path))
            if hashlib.sha256(data).hexdigest() != sha: raise SystemExit("checksum mismatch " + path)
            os.makedirs(os.path.dirname(dest), exist_ok=True); open(dest, "wb").write(data)
        print("ok", e["id"], len(files))
    elif e["src"] == "ambientcg":
        wanted = ("_LQ-1K-JPG.obj", "_LQ-1K-JPG.mtl", "_LQ-1K-JPG_Color.jpg", "_LQ-1K-JPG_NormalGL.jpg")
        files = [r for r in manifest("ambientcg-models") if r[0].startswith(e["asset"] + "/LQ-1K-JPG/") and r[0].endswith(wanted)]
        dest_dir = os.path.join(CACHE, e["id"]); n = 0
        for path, size, sha, _m, _s in files:
            dest = os.path.join(dest_dir, os.path.basename(path))
            if os.path.exists(dest) and (not sha or hashlib.sha256(open(dest, "rb").read()).hexdigest() == sha): continue
            data = get(RAW.format(repo="ambientcg-models", path=path))
            if sha and hashlib.sha256(data).hexdigest() != sha: raise SystemExit("checksum mismatch " + path)
            os.makedirs(dest_dir, exist_ok=True); open(dest, "wb").write(data); n += 1
        print("ok", e["id"], len(files), "files")
    elif e["src"] == "khronos":
        d = os.path.join(CACHE, e["id"]); os.makedirs(d, exist_ok=True)
        open(os.path.join(d, "model.glb"), "wb").write(get(e["url"]))
        print("ok", e["id"])
