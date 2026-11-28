"""Fetch Poly Haven nature models (CC0) from the zuujis-cc0 GitHub mirror, 1K glTF + textures, verifying SHA-256.
    python3 scripts/model-packs/bulk-nature/fetch_nature.py CACHE_DIR
Writes CACHE_DIR/<slug>/... (untrusted data: only read as glTF/JPG by build_nature.mjs, never executed)
and CACHE_DIR/_index.json (slug, display name, authors, source URL).
"""
import hashlib, json, os, re, sys, urllib.request

RAW = "https://raw.githubusercontent.com/zuujis-cc0/{repo}/main/{path}"
REPOS = ["polyhaven-models-nature", "polyhaven-models-nature-2", "polyhaven-models-nature-3",
         "polyhaven-models-nature-4", "polyhaven-models-nature-5"]
# Not nature or landscape (an animal model), so left out of this pack.
SKIP = {"street_rat"}


def get(url):
    err = None
    for _ in range(4):
        try:
            with urllib.request.urlopen(url, timeout=120) as r:
                return r.read()
        except Exception as e:  # retry transient proxy/network errors
            err = e
    raise err


def main():
    cache = sys.argv[1]
    os.makedirs(cache, exist_ok=True)
    index = []
    for repo in REPOS:
        manifest = get(RAW.format(repo=repo, path="MANIFEST.tsv")).decode().splitlines()[1:]
        readme = get(RAW.format(repo=repo, path="README.md")).decode()
        # README rows look like: <b><a href="slug">Name</a></b><br><sub>by Author, Author · <a href="https://polyhaven.com/a/slug">
        meta = {m.group(1): (m.group(2), m.group(3)) for m in re.finditer(
            r'<a href="([a-z0-9_]+)">([^<]+)</a></b><br><sub>by ([^<·]+?) ·', readme)}
        rows = [r.split("\t") for r in manifest]
        slugs = sorted({r[0].split("/")[0] for r in rows if "/1k/" in r[0] and r[0].endswith(".gltf")})
        for slug in slugs:
            if slug in SKIP:
                continue
            files = [r for r in rows if r[0].startswith(slug + "/1k/")]
            for path, size, sha, _md5, _src in files:
                dest = os.path.join(cache, slug, path[len(slug) + 1:])
                if os.path.exists(dest) and hashlib.sha256(open(dest, "rb").read()).hexdigest() == sha:
                    continue
                data = get(RAW.format(repo=repo, path=path))
                if hashlib.sha256(data).hexdigest() != sha:
                    raise SystemExit("checksum mismatch " + path)
                os.makedirs(os.path.dirname(dest), exist_ok=True)
                open(dest, "wb").write(data)
            display, authors = meta.get(slug, (slug.replace("_", " ").title(), "Poly Haven artists"))
            index.append({"slug": slug, "repo": repo, "authors": authors,
                          "source": f"https://polyhaven.com/a/{slug}", "dir": slug, "display": display})
            print("ok", repo, slug, len(files))
    json.dump(index, open(os.path.join(cache, "_index.json"), "w"), indent=1)
    print("assets:", len(index))


if __name__ == "__main__":
    main()
