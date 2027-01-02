#!/usr/bin/env python3
"""The rooms carried over from the web game share a few dozen generated pictures (wavy wood, clouded brass, plain plaster).
This lays Poly Haven scans in their place, file for file: same name, same laying-out, same average colour, so every tint and
scale already chosen still holds. Pictures of their own (rugs, books, portraits, tea sets, photographed props) stay.

  wings   model/wings/tex/<name>.jpg, rewritten where they are
  the circle room and the bath keep their pictures inside the .glb: those are rewritten inside it. Run this again after
  either .glb is exported afresh (it knows the old pictures by their look-alike in SAME, and skips what is already done).

It also gives every picture in wings/tex and roof/tex mipmaps and GPU compression, by what the models use it for.

  python3 scripts/godot/swap_room_pictures.py [--cache DIR] [--only wings|glb|imports]
"""
import argparse, hashlib, io, json, struct
from pathlib import Path
import numpy as np
from PIL import Image
import make_real_surfaces as R

WINGS = R.GAME / "model/wings"
OAK, IRON, BEAM = "oak_wood_planks", "metal_plate_02", "rough_wood"
# the generated picture's md5 (first 8) -> (scan, options)
SWAP = {
    "54f22505": (OAK, dict(turn=True)), "ba5937fb": (OAK, dict(turn=True)), "a54c0b55": (OAK, dict(turn=True)), "327cb450": (OAK, dict(turn=True)),
    "5ea1e365": (OAK, dict(turn=True)), "435d8df8": (OAK, dict(turn=True)), "ac16bc69": (OAK, {}), "55a3a336": ("rosewood_veneer1", {}),
    "a51b76ed": (IRON, dict(metal=True, chroma=0.25, contrast=0.35)), "f0d53fb9": (IRON, dict(metal=True, chroma=0.25, contrast=0.35)),
    "65f92741": (IRON, dict(metal=True, chroma=0.25, contrast=0.35)), "63c11a7f": (IRON, dict(metal=True, chroma=0.25, contrast=0.35)),
    "c914f7e7": (IRON, dict(metal=True, chroma=0.35, contrast=0.45)), "4faf7410": (IRON, dict(metal=True, chroma=0.35, contrast=0.45)),
    "3b2cd273": (IRON, dict(metal=True, chroma=0.3, contrast=0.6)), "f4320420": (IRON, dict(metal=True, chroma=0.3, contrast=0.6)),
    "2130e77f": (IRON, dict(metal=True, chroma=0.3, contrast=0.6)),
    "51e4301d": (BEAM, dict(turn=True)), "52a90bd9": (BEAM, dict(turn=True)), "22724f1c": (BEAM, dict(turn=True)),
    "c0c3420e": ("painted_plaster_wall", dict(contrast=0.7)), "b06cb192": ("painted_plaster_wall", dict(contrast=0.7)), "27d56c73": ("painted_plaster_wall", dict(contrast=0.7)),
    "21a35acb": ("rough_linen", dict(tile=2)), "a141f88a": ("rough_linen", dict(tile=2)),
    "a24cb51a": ("rock_wall_16", {}), "a447d4f7": ("fabric_leather_02", {}), "32cd0202": ("fabric_leather_02", {}), "03c524e1": ("brown_planks_03", {}),
}


def scan(cache, name, o, like, size):
    """(albedo, normal, arm) as pictures the size asked for, the albedo averaging to what `like` does"""
    al, no, arm = R.half(R.lin(R.picture(R.fetch(cache, name, "diff", "2k")))), R.picture(R.fetch(cache, name, "nor_gl")), R.picture(R.fetch(cache, name, "arm"))
    if o.get("tile", 1) > 1:
        al, no, arm = (R.tiled(x, o["tile"]) for x in (al, no, arm))
    if o.get("turn"):
        al, no, arm = np.rot90(al), R.turned_normal(no), np.rot90(arm)
    al = R.toned(al, R.lin(like).reshape(-1, 3).mean(0), o.get("chroma", 0.6), o.get("contrast", 1.0))
    im = [Image.fromarray((np.clip(x, 0, 1) * 255 + 0.5).astype(np.uint8)) for x in (R.srgb(al), no, arm)]
    return [i if i.width <= size else i.resize((size, size), Image.LANCZOS) for i in im]


def gloss(arm, old, metal):
    """the scan's roughness moved to the old picture's average, and its metal channel left as it was (glTF: G rough, B metal)"""
    a = np.asarray(arm, dtype=np.float64) / 255
    g = a[..., 1]
    o = R.picture(old)
    a = np.stack([a[..., 0], np.clip(g / g.mean() * o[..., 1].mean(), 0.05, 1), np.full_like(g, o[..., 2].mean())], -1)
    return Image.fromarray((a * 255 + 0.5).astype(np.uint8))


def jpg(im):
    b = io.BytesIO()
    im.save(b, "JPEG", quality=90, subsampling=0)
    return b.getvalue()


def read(f):
    d = f.read_bytes()
    n = struct.unpack("<I", d[12:16])[0]
    return json.loads(d[20:20 + n]), d[28 + n:]


def roles(j):
    """picture number -> what it is for, and albedo -> (normal, rough)"""
    def im(t):
        if not t:
            return None
        x = j["textures"][t["index"]]
        return x.get("source", x.get("extensions", {}).get("EXT_texture_webp", {}).get("source"))
    out, sets = {}, {}
    for m in j.get("materials", []):
        p = m.get("pbrMetallicRoughness", {})
        a, n, r = im(p.get("baseColorTexture")), im(m.get("normalTexture")), im(p.get("metallicRoughnessTexture"))
        for k, what in ((a, "albedo"), (n, "normal"), (r, "rough")):
            if k is not None:
                out.setdefault(k, what)
        if a is not None:
            s = sets.setdefault(a, [None, None])
            s[0] = s[0] if n is None else n
            s[1] = s[1] if r is None else r
    return out, sets


def wings(cache):
    made = {}
    for f in sorted(WINGS.glob("*.glb")):
        j, _ = read(f)
        uri = lambda k: None if k is None else WINGS / j["images"][k]["uri"] if "uri" in j["images"][k] else None
        for a, (n, r) in roles(j)[1].items():
            p = uri(a)
            if p is None or p in made:
                continue
            h = hashlib.md5(p.read_bytes()).hexdigest()[:8]
            if h not in SWAP:
                continue
            name, o = SWAP[h]
            al, no, arm = scan(cache, name, o, R.picture(p), 1024)
            old = uri(r)
            if old is not None:
                g = gloss(arm, old, o.get("metal"))
                old.write_bytes(jpg(g))
            p.write_bytes(jpg(al))
            if uri(n) is not None:
                uri(n).write_bytes(jpg(no))
            made[p] = name
    print("wings:", len(made), "picture sets")


def glb(cache, f):
    j, blob = read(f)
    def raw(k):
        v = j["bufferViews"][j["images"][k]["bufferView"]]
        return blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
    new, done = {}, 0
    for a, (n, r) in roles(j)[1].items():
        h = hashlib.md5(raw(a)).hexdigest()[:8]
        if h not in SWAP:
            continue
        name, o = SWAP[h]
        was = Image.open(io.BytesIO(raw(a)))
        al, no, arm = scan(cache, name, o, R.picture(io.BytesIO(raw(a))), max(was.width, 512))
        new[a] = jpg(al)
        if n is not None:
            new[n] = jpg(no)
        if r is not None:
            new[r] = jpg(gloss(arm, io.BytesIO(raw(r)), o.get("metal")))
        done += 1
    if not new:
        print(f.name, "nothing to swap")
        return
    views = {j["images"][k]["bufferView"]: v for k, v in new.items()}
    out = bytearray()
    for i, v in enumerate(j["bufferViews"]):
        b = views.get(i) or blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
        v["byteOffset"], v["byteLength"] = len(out), len(b)
        out += b
        out += b"\0" * (-len(out) % 4)
    for k in new:
        j["images"][k]["mimeType"] = "image/jpeg"
    j["buffers"][0]["byteLength"] = len(out)
    js = json.dumps(j, separators=(",", ":"), ensure_ascii=False).encode()
    js += b" " * (-len(js) % 4)
    f.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(out)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(out), 0x004E4942) + bytes(out))
    print(f.name, done, "picture sets, now %.1f MB" % (f.stat().st_size / 2 ** 20))


def imports():
    """mipmaps and GPU compression: normal maps known by what the models use them for"""
    normal = set()
    for f in WINGS.glob("*.glb"):
        j, _ = read(f)
        for k, what in roles(j)[0].items():
            if what == "normal" and "uri" in j["images"][k]:
                normal.add((WINGS / j["images"][k]["uri"]).name)
    R.imports(WINGS / "tex", normal)
    R.imports(R.GAME / "model/roof/tex", set())


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--cache", default="/tmp/polyhaven")
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    c = Path(a.cache)
    c.mkdir(parents=True, exist_ok=True)
    if a.only in ("", "wings"):
        wings(c)
    if a.only in ("", "glb"):
        glb(c, R.GAME / "model/CircleRoom.glb")
        glb(c, R.GAME / "model/LanternBath.glb")
    if a.only in ("", "imports"):
        imports()
