"""Fetch the bulk decor picks into CACHE_DIR, verifying every file's SHA-256 where a manifest gives one.
    python3 scripts/bulk-decor/fetch.py CACHE_DIR
Poly Haven 1k glTF folders come from the zuujis-cc0 CC0 mirror (MANIFEST.tsv). Khronos sample GLBs come from
KhronosGroup/glTF-Sample-Assets (licence per model is read from its README). Downloads are untrusted data:
they are only read by build.mjs as glTF/GLB/JPG, never executed."""
import hashlib, json, os, sys, urllib.request
HERE = os.path.dirname(os.path.abspath(__file__))
PH_RAW = "https://raw.githubusercontent.com/zuujis-cc0/{repo}/main/{path}"
KH_RAW = "https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/{name}/{path}"
def get(u):
    err = None
    for _ in range(4):
        try:
            with urllib.request.urlopen(u, timeout=120) as r: return r.read()
        except Exception as e: err = e
    raise err
def save(dest, data):
    os.makedirs(os.path.dirname(dest), exist_ok=True); open(dest, "wb").write(data)
cache = sys.argv[1]
man = {}
for p in json.load(open(os.path.join(HERE, "ph_picks.json"))):
    repo, asset = p["repo"], p["asset"]
    if repo not in man:
        man[repo] = [r.split("\t") for r in get(PH_RAW.format(repo=repo, path="MANIFEST.tsv")).decode().splitlines()[1:]]
    folder = f"{asset}/1k/"
    files = [r for r in man[repo] if r[0].startswith(folder)]
    if not any(f[0].endswith(".gltf") for f in files): print("MISSING", repo, asset); continue
    for path, size, sha, _m, src in files:
        dest = os.path.join(cache, "ph", asset, path[len(folder):])
        if os.path.exists(dest) and hashlib.sha256(open(dest, "rb").read()).hexdigest() == sha: continue
        data = get(PH_RAW.format(repo=repo, path=path))
        if hashlib.sha256(data).hexdigest() != sha: raise SystemExit("checksum mismatch " + path)
        save(dest, data)
    print("ok ph", asset, len(files))
for k in json.load(open(os.path.join(HERE, "khronos_picks.json"))):
    name = k["name"]
    readme = get(KH_RAW.format(name=name, path="README.md")).decode(errors="replace")
    glb = get(KH_RAW.format(name=name, path=f"glTF-Binary/{name}.glb"))
    save(os.path.join(cache, "kh", name, f"{name}.glb"), glb)
    save(os.path.join(cache, "kh", name, "README.md"), readme.encode())
    print("ok kh", name, len(glb))
