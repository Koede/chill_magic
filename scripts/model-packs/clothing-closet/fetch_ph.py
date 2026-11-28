# Fetch Poly Haven 1k glTF folders from the zuujis-cc0 mirror, checking SHA-256 from each MANIFEST.tsv.
import hashlib, os, sys, urllib.request
MAN = "/home/claude/scratch-man"
CACHE = sys.argv[1]
PICKS = [  # asset, manifest repo
    ("rubber_boots", "polyhaven-models-apparel-and-personal-items"),
    ("garden_gloves_01", "polyhaven-models-apparel-and-personal-items"),
    ("fishermans_hat", "polyhaven-models-apparel-and-personal-items"),
    ("painted_wooden_bench", "polyhaven-models-furniture"),
    ("worn_metal_rack", "polyhaven-models-furniture"),
    ("treasure_chest", "polyhaven-models-containers-and-storage"),
]
RAW = "https://raw.githubusercontent.com/zuujis-cc0/{repo}/main/{path}"
def get(u):
    err = None
    for _ in range(4):
        try:
            with urllib.request.urlopen(u, timeout=180) as r: return r.read()
        except Exception as e: err = e
    raise err
for asset, repo in PICKS:
    rows = [l.split("\t") for l in open(f"{MAN}/{repo}.tsv").read().splitlines()[1:]]
    folder = f"{asset}/1k/"
    files = [r for r in rows if r[0].startswith(folder)]
    for path, size, sha, _m, src in files:
        dest = os.path.join(CACHE, asset, path[len(folder):])
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        data = get(RAW.format(repo=repo, path=path))
        if hashlib.sha256(data).hexdigest() != sha: raise SystemExit("checksum mismatch " + path)
        open(dest, "wb").write(data)
    print("ok", asset, len(files), flush=True)
