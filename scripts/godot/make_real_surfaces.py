#!/usr/bin/env python3
"""The game's shared scanned surfaces (bible row 45 as changed 2 Jan 2027: photoreal). Downloads CC0 scans from Poly Haven and lays
them down as godot/CircleRoom/model/polish/tex/<key>/{albedo,normal,rough}.jpg, 1024 px, where

  albedo  the scan's colour, its brightness moved to a known mean so that a tint lands on the colour it names
  normal  OpenGL (green up), as Godot wants
  rough   the scan's own occlusion, roughness and metal in red, green and blue

and writes data/surfaces.json (what the pictures average to and how many metres one picture spans), which
scripts/real_surface.gd reads. Also gives every picture there import settings with mipmaps and GPU compression: without
them a floor shimmers and each picture costs four times the memory.

  python3 scripts/godot/make_real_surfaces.py [--cache DIR] [--imports]     (--imports: only the import settings)
"""
import argparse, json, re, subprocess
from pathlib import Path
import numpy as np
from PIL import Image

GAME = Path(__file__).resolve().parents[2] / "godot/CircleRoom"
TEX = GAME / "model/polish/tex"
URL = "https://dl.polyhaven.org/file/ph-assets/Textures/jpg/%s/%s/%s_%s_%s.jpg"
N = 1024
# key -> (scan, options). mean: linear RGB the picture averages to ("keep" = what the key's old picture averaged to, so
# every tint already chosen for it still holds). Pale enough that a tint never has to be over 1. chroma: how much of the scan's own colour variation stays. tile: the
# scan repeated inside the picture. turn: a quarter turn. metres: what one picture spans (the scan's real size if None).
GREY = (0.35, 0.35, 0.35)
SETS = {
    # drawn pictures the rooms already used, now scans
    "oak": ("oak_wood_planks", dict(mean=(0.458, 0.268, 0.108), chroma=0.7)),
    "oak_upright": ("oak_wood_planks", dict(mean=(0.458, 0.268, 0.108), chroma=0.7, turn=True)),
    "cedar_rafter": ("rough_wood", dict(mean=(0.198, 0.053, 0.021), chroma=0.5, turn=True)),
    "dressed_stone": ("rock_surface", dict(mean=(0.501, 0.432, 0.322), chroma=0.8, contrast=1.5)),
    "plaster_limewash": ("painted_plaster_wall", dict(mean=(0.753, 0.642, 0.465), chroma=0.5, contrast=0.8, even=0.9)),
    "flagstone_floor": ("stone_pathway", dict(mean=(0.137, 0.127, 0.112), chroma=0.5)),
    "cast_iron": ("metal_plate_02", dict(mean=(0.036, 0.035, 0.033), chroma=0.4, contrast=0.7)),
    "linen": ("rough_linen", dict(mean=(0.664, 0.619, 0.528), chroma=0.5, tile=2)),
    "book_leather": ("leather_white", dict(mean=(0.48, 0.48, 0.48), chroma=0.5, tile=2)),
    # the building styles' surfaces
    "granite": ("rock_boulder_dry", dict(mean=(0.45, 0.45, 0.45), chroma=0.8)),
    "cave_rock": ("rock_face_03", dict(mean=GREY, chroma=0.5)),
    "ashlar": ("sandstone_blocks_05", dict(mean=(0.5, 0.5, 0.5), chroma=0.7)),
    "limestone": ("stone_block_wall", dict(mean=(0.62, 0.62, 0.62), chroma=0.4)),
    "brick": ("large_red_bricks", dict(mean=GREY, chroma=0.35)),
    "boards": ("dark_wooden_planks", dict(mean=GREY, chroma=0.5)),
    "boards_turned": ("dark_wooden_planks", dict(mean=GREY, chroma=0.5, turn=True)),
    "panelling": ("wooden_panels", dict(mean=GREY, chroma=0.4)),
    "coffer": ("dark_paneled_wood", dict(mean=GREY, chroma=0.3)),
    "terracotta": ("terracotta_floor_tiles", dict(mean=(0.5, 0.5, 0.5), chroma=0.4)),
    "checker": ("checkered_pavement_tiles", dict(mean=(0.45, 0.45, 0.45), chroma=0.6)),
    "grate": ("metal_grate_rusty", dict(mean=GREY, chroma=0.35)),
    "pebbles": ("floor_pebbles_01", dict(mean=(0.45, 0.45, 0.45), chroma=0.9)),
}
# the same scans in plain grey, to take any tint; relief and roughness are the first set's own (colour picture only)
LIKE = {"plaster": ("plaster_limewash", dict(mean=0.72, chroma=0.3, contrast=0.7, even=0.9)), "timber": ("oak", dict(mean=0.5, chroma=0.45, contrast=1.25)),
    "timber_turned": ("oak_upright", dict(mean=0.5, chroma=0.45, contrast=1.25, turn=True)), "stone": ("dressed_stone", dict(mean=0.55, chroma=0.5, contrast=1.5)),
    "metal": ("cast_iron", dict(chroma=0.3, contrast=0.6)), "cloth": ("linen", dict(mean=0.7, chroma=0.3, tile=2))}
# scans that came without their occlusion: their own colour stays, rough.jpg becomes the full set
ARM = ["castle_wall_slates", "herringbone_brick", "velour_velvet", "slate_floor", "dark_wood", "monastery_stone_floor", "old_wood_floor",
    "rough_linen", "interior_tiles", "poly_wool_herringbone", "marble_01", "wooden_panels", "stone_wall", "red_brick", "clay_plaster",
    "rough_pine_door", "rustic_stone_wall", "jersey_melange", "caban", "crepe_satin"]


def lin(a):
    return np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)


def srgb(a):
    a = np.clip(a, 0, 1)
    return np.where(a <= 0.0031308, a * 12.92, 1.055 * a ** (1 / 2.4) - 0.055)


def fetch(cache, scan, kind, res="1k"):
    p = cache / f"{scan}_{kind}_{res}.jpg"
    if not p.exists():
        subprocess.run(["curl", "-sfL", "--retry", "3", "-o", str(p), URL % (res, scan, scan, kind, res)], check=True)
    return p


def picture(p):
    return np.asarray(Image.open(p).convert("RGB"), dtype=np.float64) / 255.0


def half(a):        # averaged in light, not in the picture's own steps
    return (a[0::2, 0::2] + a[1::2, 0::2] + a[0::2, 1::2] + a[1::2, 1::2]) / 4


def tiled(a, k):
    im = [np.asarray(Image.fromarray((np.clip(a[..., c], 0, 1) * 65535).astype(np.uint16).astype(np.int32), "I").resize((N // k, N // k), Image.BOX),
        dtype=np.float64) / 65535 for c in range(3)]
    return np.tile(np.stack(im, -1), (k, k, 1))


def evened(a, k, across=0.02):      # wide clouds taken down by k (0..1), the fine grain kept; still tiles
    h, w = a.shape[:2]
    y = a @ np.array([0.2126, 0.7152, 0.0722])
    fy, fx = np.fft.fftfreq(h)[:, None] * h, np.fft.rfftfreq(w)[None] * w
    wide = np.fft.irfft2(np.fft.rfft2(y) * np.exp(-2 * (np.pi * across) ** 2 * (fx ** 2 + fy ** 2)), s=(h, w))
    return a * ((y.mean() / np.clip(wide, 0.01, None)) ** k)[..., None]


def toned(a, mean, chroma, contrast):
    m = a.reshape(-1, 3).mean(0)
    rel = a / m                                            # 1 everywhere on average, in each colour
    lum = rel @ np.array([0.2126, 0.7152, 0.0722])
    rel = lum[..., None] + (rel - lum[..., None]) * chroma
    rel = np.clip(rel, 0.02, None) ** contrast
    out = rel / rel.reshape(-1, 3).mean(0) * np.array(mean)
    return np.clip(out, 0, 1)


def turned_normal(a):
    v = np.rot90(a) * 2 - 1
    return np.stack([-v[..., 1], v[..., 0], v[..., 2]], -1) * 0.5 + 0.5


def normal_of(h, metres, strength=1.0):      # h in metres
    px = metres / N
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * px) * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * px) * strength
    n = np.stack([-dx, dy, np.ones_like(h)], -1)
    return n / np.linalg.norm(n, axis=-1, keepdims=True)


def over(a, b):      # two normal pictures laid one on the other (-1..1)
    n = np.stack([a[..., 0] + b[..., 0], a[..., 1] + b[..., 1], a[..., 2] * b[..., 2]], -1)
    return n / np.linalg.norm(n, axis=-1, keepdims=True)


def soft(size, seed, falloff=2.2, low=2):      # tiling cloud, 0..1
    rng = np.random.default_rng(seed)
    f = np.hypot(*np.meshgrid(np.fft.fftfreq(size) * size, np.fft.fftfreq(size) * size))
    amp = np.where(f < low, 0, 1 / np.maximum(f, 1) ** (falloff / 2 + 0.5))
    a = np.fft.ifft2(np.fft.fft2(rng.standard_normal((size, size))) * amp).real
    r = a.argsort(axis=None).argsort().reshape(a.shape) / a.size
    return r


def save(key, albedo, normal, arm, q=90):
    d = TEX / key
    d.mkdir(parents=True, exist_ok=True)
    Image.fromarray((srgb(albedo) * 255 + 0.5).astype(np.uint8)).save(d / "albedo.jpg", quality=q)
    Image.fromarray((np.clip(normal, 0, 1) * 255 + 0.5).astype(np.uint8)).save(d / "normal.jpg", quality=q, subsampling=0)
    Image.fromarray((np.clip(arm, 0, 1) * 255 + 0.5).astype(np.uint8)).save(d / "rough.jpg", quality=q, subsampling=0)


IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="%s"

[params]

"""


def imports(folder, normals=()):
    """mipmaps and GPU compression for every surface picture (normals: names of those that are normal maps, beside normal.jpg)"""
    for p in sorted(p for p in folder.rglob("*") if p.suffix in (".jpg", ".png", ".webp")):
        f = Path(str(p) + ".import")
        normal = p.name == "normal.jpg" or p.name in normals
        want = {"compress/mode": "2", "compress/high_quality": "false", "compress/normal_map": "1" if normal else "2", "mipmaps/generate": "true",
            "mipmaps/limit": "-1", "roughness/mode": "1", "detect_3d/compress_to": "0"}
        t = f.read_text() if f.exists() else IMPORT % ("res://" + str(p.relative_to(GAME)))
        t = t.replace('"vram_texture": false', '"vram_texture": true')
        for k, v in want.items():
            line = f"{k}={v}"
            t = re.sub(rf"^{re.escape(k)}=.*$", line, t, flags=re.M) if re.search(rf"^{re.escape(k)}=", t, re.M) else t.rstrip("\n") + "\n" + line + "\n"
        f.write_text(t)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cache", default="/tmp/polyhaven")
    ap.add_argument("--imports", action="store_true")
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    if not a.imports:
        build(Path(a.cache), set(filter(None, a.only.split(","))))
    imports(TEX)


def build(cache, only):
    cache.mkdir(parents=True, exist_ok=True)
    sizes = cache / "list.json"
    if not sizes.exists():
        subprocess.run(["curl", "-sfL", "-o", str(sizes), "https://api.polyhaven.com/assets?type=textures"], check=True)
    sizes = json.loads(sizes.read_text())
    out = GAME / "data/surfaces.json"
    meta = json.loads(out.read_text()) if out.exists() else {}
    for key, (scan, o) in SETS.items():
        if only and key not in only:
            continue
        al = half(lin(picture(fetch(cache, scan, "diff", "2k"))))
        no = picture(fetch(cache, scan, "nor_gl"))
        arm = picture(fetch(cache, scan, "arm"))
        k = o.get("tile", 1)
        if k > 1:
            al, no, arm = tiled(al, k), tiled(no, k), tiled(arm, k)
        if o.get("turn"):
            al, no, arm = np.rot90(al), turned_normal(no), np.rot90(arm)
        save(key, toned(evened(al, o.get("even", 0)), o["mean"], o["chroma"], o.get("contrast", 1.0)), no, arm)
        meta[key] = {"metres": o.get("metres") or round(sizes[scan]["dimensions"][0] / 1000 * k, 3), "orm": True, "scan": scan}
    for key, (like, o) in LIKE.items():
        if only and key not in only:
            continue
        al = half(lin(picture(fetch(cache, SETS[like][0], "diff", "2k"))))
        al = tiled(al, o["tile"]) if "tile" in o else al
        al = np.rot90(al) if o.get("turn") else al
        (TEX / key).mkdir(exist_ok=True)
        Image.fromarray((srgb(toned(evened(al, o.get("even", 0)), (o.get("mean", 0.35),) * 3, o["chroma"], o.get("contrast", 1.0))) * 255 + 0.5).astype(np.uint8)).save(TEX / key / "albedo.jpg", quality=90)
        meta[key] = {"metres": meta[like]["metres"], "orm": True, "scan": SETS[like][0], "like": like}
    for key in ARM:
        if only and key not in only:
            continue
        arm = picture(fetch(cache, key, "arm"))
        Image.fromarray((arm * 255 + 0.5).astype(np.uint8)).save(TEX / key / "rough.jpg", quality=90, subsampling=0)
        meta[key] = {"metres": round(sizes[key]["dimensions"][0] / 1000, 3), "orm": True, "scan": key}
    if not only or "quilt" in only or "beams" in only:
        made(cache, meta)
    for d in sorted(TEX.iterdir()):        # what each picture averages to, in light
        if (d / "albedo.jpg").exists():
            m = meta.setdefault(d.name, {"metres": 1.0, "orm": False, "scan": ""})
            m["mean"] = [round(float(v), 4) for v in lin(picture(d / "albedo.jpg")).reshape(-1, 3).mean(0)]
            m["rough"] = round(float(picture(TEX / m.get("like", d.name) / "rough.jpg")[..., 1].mean()), 3)
    out.write_text("{\n" + ",\n".join(f"{json.dumps(k)}: {json.dumps(meta[k])}" for k in sorted(meta)) + "\n}\n")


def made(cache, meta):
    """two surfaces no scan has: a stitched quilt of real linen, and limewashed plaster between real oak beams"""
    g = (np.arange(N) + 0.5) / N
    x, y = np.meshgrid(g, g)
    # quilt: 1.02 m, diamonds 0.34 m across, puffed, with a stitched line along each seam
    p, q = (x + y) * 3, (x - y) * 3
    fp, fq = p % 1 - 0.5, q % 1 - 0.5
    puff = np.clip(np.cos(fp * np.pi) * np.cos(fq * np.pi), 0, 1) ** 0.45
    crumple = soft(N, 5, 2.6, 6)
    h = 0.022 * puff + 0.004 * crumple * (1 - 0.6 * puff)
    seam = np.maximum(np.abs(fp), np.abs(fq))
    stitch = (seam > 0.478) & ((np.where(np.abs(fp) > np.abs(fq), q, p) * 14 % 1) < 0.6)
    weave = tiled(lin(picture(fetch(cache, "rough_linen", "diff", "2k")))[::2, ::2], 4)
    weave_n = tiled(picture(fetch(cache, "rough_linen", "nor_gl")), 4) * 2 - 1
    al = toned(weave, GREY, 0.2, 1.0) * (0.72 + 0.28 * puff)[..., None] * np.where(stitch, 0.8, 1.0)[..., None]
    ao = 0.45 + 0.55 * puff
    no = over(normal_of(h, 1.02, 0.9), weave_n)
    save("quilt", toned(evened(al, o.get("even", 0)), (0.66,) * 3, 1.0, 1.0), no * 0.5 + 0.5, np.stack([ao, np.full_like(ao, 0.95), np.zeros_like(ao)], -1))
    meta["quilt"] = {"metres": 1.02, "orm": True, "scan": "rough_linen"}
    # beams: 1.9 m, two beams 0.15 m wide standing 3 cm proud; mask.jpg is where the beams are
    f = np.abs((x * 2) % 1 - 0.5) * 0.95
    wob = 0.006 * (soft(N, 9, 3.0, 1)[:, :1] - 0.5)
    beam = np.clip((0.078 + wob - f) / 0.006, 0, 1)
    def part(key, k):
        t = lin(picture(TEX / key / "albedo.jpg"))
        return toned(tiled(t, k), (0.6,) * 3, 0.5, 1.0), tiled(picture(TEX / key / "normal.jpg"), k) * 2 - 1, tiled(picture(TEX / key / "rough.jpg"), k)
    pl, ba = part("plaster_limewash", 1), part("oak_upright", 2)
    b = beam[..., None]
    shade = 1 - 0.45 * np.exp(-np.clip(f - 0.078, 0, None) / 0.02) * (1 - beam)
    al = (pl[0] * (1 - b) + ba[0] * b) * shade[..., None]
    no = over(normal_of(0.02 * beam, 1.9, 0.6), pl[1] * (1 - b) + ba[1] * b)
    arm = pl[2] * (1 - b) + ba[2] * b
    arm[..., 0] *= shade
    save("beams", al, no * 0.5 + 0.5, arm)
    Image.fromarray((beam * 255).astype(np.uint8)).save(TEX / "beams/mask.jpg", quality=92)
    meta["beams"] = {"metres": 1.9, "orm": True, "scan": "painted_plaster_wall, oak_wood_planks", "mask": True}
    # joinery for the Halls kit: two raised and fielded oak panels in a frame, 1.1 m
    oak, oak_n, oak_r = part("oak_upright", 1)
    def field(x0, x1, y0, y1):      # how far in from the panel's edge, in metres (0 outside)
        return np.clip(np.minimum(np.minimum(x - x0, x1 - x), np.minimum(y - y0, y1 - y)) * 1.1, 0, None)
    inn = field(0.09, 0.42, 0.09, 0.91) + field(0.58, 0.91, 0.09, 0.91)
    h = np.where(inn <= 0, 0.012, 0.012 - 0.012 * np.clip(inn / 0.008, 0, 1) + 0.014 * np.clip((inn - 0.02) / 0.03, 0, 1))
    dark = 1 - 0.5 * np.exp(-((inn - 0.012) / 0.009) ** 2) * (inn > 0)
    save("panel_oak", oak * dark[..., None], over(normal_of(h, 1.1, 0.8), oak_n) * 0.5 + 0.5, oak_r * np.stack([dark, np.ones_like(h), np.ones_like(h)], -1))
    meta["panel_oak"] = {"metres": 1.1, "orm": True, "scan": "oak_wood_planks"}
    # where age gathers: a soft patchy mask for moss and stains, laid over any surface
    a = soft(512, 21, 2.6, 1)
    fine = soft(512, 22, 1.4, 6)
    m = np.clip((a * 0.75 + fine * 0.25 - 0.48) / 0.3, 0, 1)
    (TEX / "age").mkdir(exist_ok=True)
    Image.fromarray((m * 255).astype(np.uint8)).save(TEX / "age/mask.jpg", quality=90)


if __name__ == "__main__":
    main()
