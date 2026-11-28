"""Fetch the bulk environment picks (picks.json) from the zuujis-cc0 CC0 mirrors on GitHub.
Every file is checked against the SHA-256 in its repo's MANIFEST.tsv before it is kept.

    python3 scripts/bulk-environment/fetch.py CACHE_DIR

Downloaded files are untrusted data: they are only parsed as glTF/GLB/PNG/JPG by build.mjs, never executed.
Run this with a CACHE_DIR that is empty or new."""
import hashlib, json, os, sys, urllib.parse, urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = "https://raw.githubusercontent.com/zuujis-cc0/{repo}/main/{path}"


def get(url):
    err = None
    for _ in range(4):
        try:
            with urllib.request.urlopen(url, timeout=180) as r:
                return r.read()
        except Exception as e:  # network retry only
            err = e
    raise err


def raw_url(repo, path):
    return RAW.format(repo=repo, path=urllib.parse.quote(path))


def manifest(cache_man, repo):
    if repo not in cache_man:
        text = get(raw_url(repo, "MANIFEST.tsv")).decode("utf-8")
        cache_man[repo] = [line.split("\t") for line in text.splitlines()[1:] if line]
    return cache_man[repo]


def fetch_file(cache, repo, rows, path, dest_rel):
    row = next((r for r in rows if r[0] == path), None)
    if row is None:
        raise SystemExit(f"not in manifest: {repo}/{path}")
    sha = row[2]
    data = get(raw_url(repo, path))
    if hashlib.sha256(data).hexdigest() != sha:
        raise SystemExit(f"checksum mismatch: {path}")
    dest = os.path.join(cache, dest_rel)
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    with open(dest, "wb") as f:
        f.write(data)
    return dest


def main():
    cache = sys.argv[1]
    picks = json.load(open(os.path.join(HERE, "picks.json")))
    kits, models = picks["kits"], picks["models"]
    man = {}
    for m in models:
        kit = kits[m["kit"]]
        repo = m.get("repo", kit["repo"])
        rows = manifest(man, repo)
        if m["kit"] == "polyhaven":
            folder = f"{m['asset']}/1k/"
            files = [r[0] for r in rows if r[0].startswith(folder)]
            if not files:
                print("MISSING", m["id"]); continue
            for path in files:
                fetch_file(cache, repo, rows, path, os.path.join(m["id"], path[len(folder):]))
            print("ok", m["id"], len(files), "files")
        else:
            root = kit["root"]
            glb = f"{root}Models/GLB format/{m['glb']}.glb"
            fetch_file(cache, kit["repo"], rows, glb, os.path.join(m["id"], "model.glb"))
            tex = [r[0] for r in rows if r[0].startswith(root) and r[0].endswith("Models/GLB format/Textures/colormap.png")]
            if not tex:
                tex = [r[0] for r in rows if r[0].startswith(root) and r[0].endswith("Models/Textures/colormap.png")]
            for path in tex[:1]:
                fetch_file(cache, kit["repo"], rows, path, os.path.join(m["id"], "Textures", "colormap.png"))
            print("ok", m["id"], "glb" if not tex else "glb+tex")
    # licence texts for the record
    for key, kit in kits.items():
        rows = manifest(man, kit["repo"])
        lic = [r[0] for r in rows if r[0].startswith(kit.get("root", "") ) and r[0].endswith("License.txt")]
        if lic:
            fetch_file(cache, kit["repo"], rows, lic[0], os.path.join("licences", key + "-License.txt"))


if __name__ == "__main__":
    main()
