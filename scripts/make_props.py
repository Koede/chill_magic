"""Procedural 3D props for the bedroom's clutter and the tea and pipe set (bible 5.3, 17).

Each prop is a small binary glTF (.glb) in assets/props/, in metres with y up, sitting on y = 0
and centred on x = z = 0. Materials are glTF PBR (metal/rough); paper, labels, spines and
the journal cover carry their own small textures, drawn here with the repo's own fonts.
All original, with no third-party material.

Needs NumPy and Pillow.   python3 scripts/make_props.py
"""
import io
import json
import math
import os
import struct
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

HERE = os.path.dirname(__file__)
ROOT = os.path.join(HERE, "..")
OUT = os.path.join(ROOT, "assets", "props")
FONTS = os.path.join(ROOT, "assets", "fonts")
rng = np.random.default_rng(1729)
INFO = []


# ======================================================================
# Mesh helpers. A mesh is a dict of float32 arrays: p (n,3), n (n,3), uv (n,2), i (m,) uint32.
# ======================================================================

def mesh(p, i, uv=None, n=None):
    p = np.asarray(p, np.float32)
    i = np.asarray(i, np.uint32).ravel()
    uv = np.zeros((len(p), 2), np.float32) if uv is None else np.asarray(uv, np.float32)
    m = {"p": p, "i": i, "uv": uv}
    m["n"] = smooth_normals(p, i) if n is None else np.asarray(n, np.float32)
    return m


def smooth_normals(p, i):
    tri = i.reshape(-1, 3)
    fn = np.cross(p[tri[:, 1]] - p[tri[:, 0]], p[tri[:, 2]] - p[tri[:, 0]])
    n = np.zeros_like(p)
    for k in range(3):
        np.add.at(n, tri[:, k], fn)
    l = np.linalg.norm(n, axis=1, keepdims=True)
    l[l == 0] = 1
    return (n / l).astype(np.float32)


def merge(*ms):
    p, n, uv, i, off = [], [], [], [], 0
    for m in ms:
        p.append(m["p"]); n.append(m["n"]); uv.append(m["uv"]); i.append(m["i"] + off); off += len(m["p"])
    return {"p": np.concatenate(p), "n": np.concatenate(n), "uv": np.concatenate(uv), "i": np.concatenate(i)}


def xform(m, scale=(1, 1, 1), rot=(0, 0, 0), move=(0, 0, 0)):
    """Scale, then rotate (x, y, z Euler, radians), then move."""
    rx, ry, rz = rot
    Rx = np.array([[1, 0, 0], [0, math.cos(rx), -math.sin(rx)], [0, math.sin(rx), math.cos(rx)]])
    Ry = np.array([[math.cos(ry), 0, math.sin(ry)], [0, 1, 0], [-math.sin(ry), 0, math.cos(ry)]])
    Rz = np.array([[math.cos(rz), -math.sin(rz), 0], [math.sin(rz), math.cos(rz), 0], [0, 0, 1]])
    R = Rz @ Ry @ Rx
    S = np.array(scale, float)
    p = (m["p"] * S) @ R.T + np.array(move)
    n = (m["n"] / S) @ R.T
    n /= np.linalg.norm(n, axis=1, keepdims=True)
    return {"p": p.astype(np.float32), "n": n.astype(np.float32), "uv": m["uv"], "i": m["i"]}


def lathe(profile, seg=48, rfun=None, cap_top=False, cap_bottom=False):
    """Revolve a profile [(r, y), ...] around the y axis. rfun(theta, y, r) may perturb the radius.
    u runs around, v runs along the profile (0 at the first point)."""
    prof = np.asarray(profile, float)
    L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(prof, axis=0), axis=1))])
    v = L / L[-1] if L[-1] > 0 else L
    ps, uvs = [], []
    for j in range(seg + 1):
        th = 2 * math.pi * j / seg
        for k, (r, y) in enumerate(prof):
            rr = rfun(th, y, r) if rfun else r
            ps.append((rr * math.cos(th), y, rr * math.sin(th)))
            uvs.append((1 - j / seg, v[k]))
    rows = len(prof)
    idx = []
    for j in range(seg):
        for k in range(rows - 1):
            a = j * rows + k; b = (j + 1) * rows + k
            idx += [a, a + 1, b, b, a + 1, b + 1]
    m = mesh(ps, idx, uvs)
    # weld the seam so normals are smooth across it
    first, last = np.arange(rows), np.arange(seg * rows, (seg + 1) * rows)
    avg = m["n"][first] + m["n"][last]
    avg /= np.maximum(np.linalg.norm(avg, axis=1, keepdims=True), 1e-9)
    m["n"][first] = avg; m["n"][last] = avg
    parts = [m]
    if cap_top:
        parts.append(disc(prof[-1][0], prof[-1][1], seg, up=True, rfun=rfun))
    if cap_bottom:
        parts.append(disc(prof[0][0], prof[0][1], seg, up=False, rfun=rfun))
    return merge(*parts)


def disc(r, y, seg=48, up=True, rfun=None):
    ps = [(0, y, 0)]; uvs = [(0.5, 0.5)]
    for j in range(seg + 1):
        th = 2 * math.pi * j / seg
        rr = rfun(th, y, r) if rfun else r
        ps.append((rr * math.cos(th), y, rr * math.sin(th)))
        uvs.append((0.5 + 0.5 * math.cos(th), 0.5 + 0.5 * math.sin(th)))
    idx = []
    for j in range(seg):
        idx += ([0, j + 2, j + 1] if up else [0, j + 1, j + 2])
    nrm = np.tile([0, 1 if up else -1, 0], (len(ps), 1))
    return mesh(ps, idx, uvs, nrm)


def box(w, h, d, uv_faces=None):
    """Box centred on the origin. uv_faces optionally maps face name -> (u0, v0, u1, v1)."""
    x, y, z = w / 2, h / 2, d / 2
    faces = {
        "px": ([x, -y, z], [x, -y, -z], [x, y, -z], [x, y, z], [1, 0, 0]),
        "nx": ([-x, -y, -z], [-x, -y, z], [-x, y, z], [-x, y, -z], [-1, 0, 0]),
        "py": ([-x, y, z], [x, y, z], [x, y, -z], [-x, y, -z], [0, 1, 0]),
        "ny": ([-x, -y, -z], [x, -y, -z], [x, -y, z], [-x, -y, z], [0, -1, 0]),
        "pz": ([-x, -y, z], [x, -y, z], [x, y, z], [-x, y, z], [0, 0, 1]),
        "nz": ([x, -y, -z], [-x, -y, -z], [-x, y, -z], [x, y, -z], [0, 0, -1]),
    }
    ps, ns, uvs, idx = [], [], [], []
    for name, (a, b, c, dd, nn) in faces.items():
        u0, v0, u1, v1 = (uv_faces or {}).get(name, (0, 0, 1, 1))
        base = len(ps)
        ps += [a, b, c, dd]; ns += [nn] * 4
        uvs += [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
        idx += [base, base + 1, base + 2, base, base + 2, base + 3]
    return mesh(ps, idx, uvs, ns)


def tube(path, radius, sides=12, cap=True):
    """Sweep a circle along a polyline. radius may be a number or a list per point."""
    P = np.asarray(path, float)
    R = np.full(len(P), radius, float) if np.isscalar(radius) else np.asarray(radius, float)
    T = np.gradient(P, axis=0)
    T /= np.linalg.norm(T, axis=1, keepdims=True)
    ref = np.array([0, 1, 0]) if abs(T[0][1]) < 0.9 else np.array([1, 0, 0])
    N0 = np.cross(T[0], ref); N0 /= np.linalg.norm(N0)
    ps, uvs = [], []
    Nk = N0
    for k in range(len(P)):
        Nk = Nk - T[k] * np.dot(Nk, T[k]); Nk /= np.linalg.norm(Nk)   # parallel transport
        Bk = np.cross(T[k], Nk)
        for s in range(sides + 1):
            a = 2 * math.pi * s / sides
            ps.append(P[k] + R[k] * (math.cos(a) * Nk + math.sin(a) * Bk))
            uvs.append((s / sides, k / (len(P) - 1)))
    idx = []
    for k in range(len(P) - 1):
        for s in range(sides):
            a = k * (sides + 1) + s; b = a + sides + 1
            idx += [a, b, a + 1, a + 1, b, b + 1]
    return mesh(ps, idx, uvs)


def sphere(r, seg=24, squash=(1, 1, 1)):
    prof = [(r * math.sin(t), -r * math.cos(t)) for t in np.linspace(0, math.pi, seg // 2 + 1)]
    return xform(lathe(prof, seg), scale=squash)


def grid(w, d, nx, nz, hfun=None):
    """A flat sheet in x-z, centred, with optional height function hfun(x, z)."""
    xs = np.linspace(-w / 2, w / 2, nx + 1); zs = np.linspace(-d / 2, d / 2, nz + 1)
    ps, uvs = [], []
    for j, z in enumerate(zs):
        for i, x in enumerate(xs):
            ps.append((x, hfun(x, z) if hfun else 0, z)); uvs.append((i / nx, j / nz))
    idx = []
    for j in range(nz):
        for i in range(nx):
            a = j * (nx + 1) + i; b = a + nx + 1
            idx += [a, b, a + 1, a + 1, b, b + 1]
    return mesh(ps, idx, uvs)


def bezier(p0, p1, p2, p3, n=24):
    t = np.linspace(0, 1, n)[:, None]
    p0, p1, p2, p3 = map(np.array, (p0, p1, p2, p3))
    return (1 - t) ** 3 * p0 + 3 * (1 - t) ** 2 * t * p1 + 3 * (1 - t) * t ** 2 * p2 + t ** 3 * p3


# ======================================================================
# GLB writer
# ======================================================================

def mat(name, color, rough=0.6, metal=0.0, tex=None, double=False, alpha=False, emissive=None):
    return {"name": name, "color": color, "rough": rough, "metal": metal, "tex": tex,
            "double": double, "alpha": alpha, "emissive": emissive}


def write_glb(path, parts):
    """parts: list of (mesh, material). One node, one mesh, one primitive per part."""
    buf = bytearray(); views, accs, prims, mats, images, textures = [], [], [], [], [], []

    def add_view(data, target=None):
        while len(buf) % 4:
            buf.append(0)
        off = len(buf); buf.extend(data)
        v = {"buffer": 0, "byteOffset": off, "byteLength": len(data)}
        if target:
            v["target"] = target
        views.append(v)
        return len(views) - 1

    def add_acc(arr, typ, comp, target, minmax=False):
        a = {"bufferView": add_view(arr.tobytes(), target), "componentType": comp, "count": len(arr), "type": typ}
        if minmax:
            a["min"] = arr.min(0).tolist(); a["max"] = arr.max(0).tolist()
        accs.append(a)
        return len(accs) - 1

    mat_index = {}
    for m, mt in parts:
        key = id(mt)
        if key not in mat_index:
            pbr = {"baseColorFactor": list(mt["color"]) + ([1.0] if len(mt["color"]) == 3 else []),
                   "metallicFactor": mt["metal"], "roughnessFactor": mt["rough"]}
            if mt["tex"] is not None:
                bio = io.BytesIO()
                fmt = "PNG" if mt["alpha"] or mt["tex"].mode == "RGBA" else "JPEG"
                mt["tex"].save(bio, fmt, **({} if fmt == "PNG" else {"quality": 90}))
                images.append({"bufferView": add_view(bio.getvalue()), "mimeType": "image/png" if fmt == "PNG" else "image/jpeg"})
                textures.append({"source": len(images) - 1, "sampler": 0})
                pbr["baseColorTexture"] = {"index": len(textures) - 1}
            md = {"name": mt["name"], "pbrMetallicRoughness": pbr}
            if mt["double"]:
                md["doubleSided"] = True
            if mt["alpha"] == "blend" or (len(mt["color"]) == 4 and mt["color"][3] < 1):
                md["alphaMode"] = "BLEND"
            elif mt["alpha"]:
                md["alphaMode"] = "MASK"; md["alphaCutoff"] = 0.5
            if mt["emissive"]:
                md["emissiveFactor"] = list(mt["emissive"])
            mats.append(md); mat_index[key] = len(mats) - 1
        prims.append({
            "attributes": {
                "POSITION": add_acc(m["p"].astype(np.float32), "VEC3", 5126, 34962, True),
                "NORMAL": add_acc(m["n"].astype(np.float32), "VEC3", 5126, 34962),
                "TEXCOORD_0": add_acc(m["uv"].astype(np.float32), "VEC2", 5126, 34962),
            },
            "indices": add_acc(m["i"].astype(np.uint32), "SCALAR", 5125, 34963),
            "material": mat_index[key],
        })
    name = os.path.splitext(os.path.basename(path))[0]
    gltf = {"asset": {"version": "2.0", "generator": "Wrenhaven make_props.py"},
            "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": name}],
            "meshes": [{"name": name, "primitives": prims}], "materials": mats,
            "buffers": [{"byteLength": 0}], "bufferViews": views, "accessors": accs}
    if images:
        gltf["images"] = images; gltf["textures"] = textures
        gltf["samplers"] = [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}]
    while len(buf) % 4:
        buf.append(0)
    gltf["buffers"][0]["byteLength"] = len(buf)
    js = json.dumps(gltf, separators=(",", ":")).encode()
    js += b" " * ((4 - len(js) % 4) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(buf)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A)); f.write(js)
        f.write(struct.pack("<II", len(buf), 0x004E4942)); f.write(bytes(buf))


def save(name, parts, desc, size_note=""):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".glb")
    write_glb(path, parts)
    allp = np.concatenate([m["p"] for m, _ in parts])
    ext = allp.max(0) - allp.min(0)
    tris = sum(len(m["i"]) // 3 for m, _ in parts)
    INFO.append((name, desc, "{:.1f} x {:.1f} x {:.1f} cm".format(*(ext * 100)), tris, os.path.getsize(path)))
    print(f"  {name}.glb  {tris} tris  {os.path.getsize(path) // 1024} KB")


# ======================================================================
# Textures drawn for props
# ======================================================================

def font(name, size):
    try:
        return ImageFont.truetype(os.path.join(FONTS, name), size)
    except OSError:
        return ImageFont.load_default()


def paper_tex(w, h, tint=(236, 226, 204)):
    n = rng.normal(0, 1, (h // 8 + 1, w // 8 + 1))
    n = np.array(Image.fromarray(((n - n.min()) / np.ptp(n) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)) / 255.0
    yy, xx = np.mgrid[0:h, 0:w]
    edge = np.minimum.reduce([xx, w - 1 - xx, yy, h - 1 - yy]) / (0.08 * min(w, h))
    t = 0.15 * n + 0.25 * np.clip(1 - edge, 0, 1) ** 2
    rgb = np.array(tint, float) * (1 - t[..., None]) + np.array((176, 140, 92)) * t[..., None]
    return Image.fromarray(rgb.astype(np.uint8))


def ink_blot(draw_img, cx, cy, r, color=(28, 32, 52), alpha=200):
    lay = Image.new("L", draw_img.size, 0)
    d = ImageDraw.Draw(lay)
    for _ in range(14):
        a = rng.uniform(0, 2 * math.pi); dist = rng.uniform(0, r * 0.8); rr = rng.uniform(r * 0.15, r * 0.5)
        x, y = cx + dist * math.cos(a), cy + dist * math.sin(a)
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=alpha)
    d.ellipse([cx - r * 0.55, cy - r * 0.55, cx + r * 0.55, cy + r * 0.55], fill=alpha)
    for _ in range(6):
        a = rng.uniform(0, 2 * math.pi); dist = rng.uniform(r * 1.1, r * 1.8); rr = rng.uniform(1.0, max(1.5, r * 0.12))
        x, y = cx + dist * math.cos(a), cy + dist * math.sin(a)
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=alpha)
    lay = lay.filter(ImageFilter.GaussianBlur(1.2))
    solid = Image.new("RGB", draw_img.size, color)
    draw_img.paste(solid, (0, 0), lay)


LETTER = """Dear Hollis,

It has rained for four days now, and I find I do
not mind it in the least. The roof is very loud up
here; you would laugh at how I have come to sleep
better for it.

The elf who keeps the castle brought me tea again
this morning, the smoky one, before I had even
asked. I have no idea how she knows. When I
thanked her she only said that the kettle"""


def letter_tex():
    w, h = 1024, 1400
    img = paper_tex(w, h, (240, 232, 212))
    d = ImageDraw.Draw(img)
    f = font("Caveat-Variable.ttf", 50)
    y = 110
    for line in LETTER.split("\n"):
        d.text((90 + rng.uniform(-3, 3), y), line, font=f, fill=(38, 42, 70))
        y += 64
    ink_blot(img, 820, y - 20, 9)   # where the pen rested when the writer stopped
    # faint fold lines
    arr = np.array(img).astype(float)
    for fy in (h // 3, 2 * h // 3):
        arr[fy - 1:fy + 2] *= 0.9
    return Image.fromarray(arr.astype(np.uint8))


def leather_tex(w, h, base=(64, 46, 34)):
    n = rng.normal(0, 1, (h // 3 + 1, w // 3 + 1))
    n = np.array(Image.fromarray(((n - n.min()) / np.ptp(n) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)) / 255.0
    b = rng.normal(0, 1, (h // 60 + 2, w // 60 + 2))
    b = np.array(Image.fromarray(((b - b.min()) / np.ptp(b) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)) / 255.0
    rgb = np.array(base, float) * (0.8 + 0.25 * n[..., None]) * (0.85 + 0.3 * b[..., None])
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8))


def journal_tex():
    """One texture strip: back cover | spine | front cover. The wren sigil is stamped in gold on the front."""
    W, H = 1024, 640
    cw = 460; sw = W - 2 * cw
    img = leather_tex(W, H)
    d = ImageDraw.Draw(img)
    sig_path = os.path.join(ROOT, "assets", "runes", "wren_sigil.png")
    if os.path.exists(sig_path):
        sig = Image.open(sig_path).convert("RGBA").resize((220, 220), Image.LANCZOS)
        gold = Image.new("RGB", sig.size, (196, 160, 86))
        img.paste(gold, (cw + sw + (cw - 220) // 2, (H - 220) // 2 - 20), sig.split()[3])
    # tooled border on both covers
    for x0 in (0, cw + sw):
        d.rectangle([x0 + 24, 24, x0 + cw - 24, H - 24], outline=(150, 118, 64), width=3)
    # spine bands
    for y in (90, 180, H - 180, H - 90):
        d.rectangle([cw, y, cw + sw, y + 10], fill=(40, 28, 20))
    # ink stains: a big old one on the front, drips on the back
    ink_blot(img, cw + sw + 120, H - 150, 34, alpha=170)
    ink_blot(img, 150, 140, 14, alpha=150)
    ink_blot(img, cw + sw // 2, 330, 8, alpha=140)
    return img


def pages_tex():
    w, h = 256, 256
    arr = np.zeros((h, w, 3)) + np.array((232, 220, 192))
    lines = rng.normal(0, 1, w)
    arr *= (0.9 + 0.06 * np.sign(np.sin(np.arange(w)[None, :, None] * 1.7)) + 0.04 * lines[None, :, None])
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))


BOOKS = [
    ("Rain Poems of the North Coast", (58, 84, 110)),
    ("The Tide and the Teacup", (120, 54, 46)),
    ("A Lamp for Every Window", (70, 96, 64)),
    ("Recipes for a Wet Week", (150, 110, 56)),
    ("A History of Wrenhaven, Abridged Somewhat", (86, 60, 92)),
]


def book_tex(title, color):
    """Strip: back | spine | front, with the title down the spine and on the front."""
    W, H = 1024, 640
    cw = 440; sw = W - 2 * cw
    img = leather_tex(W, H, color)
    d = ImageDraw.Draw(img)
    gold = (206, 172, 98)
    # front cover title, wrapped
    f = font("IMFellEnglish-Regular.ttf", 44)
    words = title.split(); lines = [""]
    for wd in words:
        if d.textlength((lines[-1] + " " + wd).strip(), font=f) > cw - 90:
            lines.append(wd)
        else:
            lines[-1] = (lines[-1] + " " + wd).strip()
    y = 150
    for ln in lines:
        d.text((cw + sw + cw / 2, y), ln, font=f, fill=gold, anchor="mm"); y += 56
    d.rectangle([cw + sw + 30, 30, W - 30, H - 30], outline=gold, width=2)
    # spine title, rotated
    sf = font("IMFellEnglish-Regular.ttf", 34)
    tw = int(d.textlength(title, font=sf)) + 20
    lab = Image.new("RGBA", (tw, 60), (0, 0, 0, 0))
    ImageDraw.Draw(lab).text((tw / 2, 30), title, font=sf, fill=gold + (255,), anchor="mm")
    scale = min(1.0, (H - 80) / tw)
    lab = lab.resize((max(1, int(tw * scale)), max(1, int(60 * scale))), Image.LANCZOS).rotate(-90, expand=True)
    img.paste(lab, (cw + (sw - lab.width) // 2, (H - lab.height) // 2), lab)
    for yb in (40, 64, H - 64, H - 40):
        d.line([cw, yb, cw + sw, yb], fill=gold, width=3)
    return img


def matchbox_tex():
    W, H = 512, 512
    img = Image.new("RGB", (W, H), (196, 58, 44))
    d = ImageDraw.Draw(img)
    d.rectangle([20, 20, W - 20, H - 20], outline=(236, 214, 160), width=6)
    f = font("IMFellEnglish-Regular.ttf", 54)
    d.text((W / 2, H / 2 - 40), "Hearthlight", font=f, fill=(240, 222, 170), anchor="mm")
    d.text((W / 2, H / 2 + 30), "SAFETY MATCHES", font=font("EBGaramond-Variable.ttf", 30), fill=(240, 222, 170), anchor="mm")
    # a little wren
    d.ellipse([W / 2 - 22, H / 2 + 80, W / 2 + 22, H / 2 + 112], fill=(240, 222, 170))
    d.polygon([(W / 2 + 18, H / 2 + 90), (W / 2 + 46, H / 2 + 70), (W / 2 + 26, H / 2 + 100)], fill=(240, 222, 170))
    return img


def striker_tex():
    a = rng.normal(0, 1, (64, 256))
    rgb = np.stack([60 + 14 * a, 40 + 10 * a, 34 + 8 * a], -1)
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8))


def tin_tex():
    W, H = 512, 256
    img = Image.new("RGB", (W, H), (44, 72, 62))
    d = ImageDraw.Draw(img)
    for x in range(0, W, 64):
        d.line([x, 0, x + 32, H], fill=(54, 86, 74), width=10)
    d.rectangle([0, 90, W, 170], fill=(222, 204, 160))
    d.text((W / 4, 130), "Foxglove Hollow", font=font("IMFellEnglish-Italic.ttf", 34), fill=(60, 44, 30), anchor="mm")
    d.text((3 * W / 4, 130), "No. 3 Blend", font=font("IMFellEnglish-Italic.ttf", 34), fill=(60, 44, 30), anchor="mm")
    return img


def tin_lid_tex():
    W = 512
    img = Image.new("RGB", (W, W), (44, 72, 62))
    d = ImageDraw.Draw(img)
    d.ellipse([40, 40, W - 40, W - 40], outline=(206, 172, 98), width=8)
    d.ellipse([90, 150, W - 90, W - 150], fill=(222, 204, 160))
    d.text((W / 2, W / 2 - 22), "Foxglove Hollow", font=font("IMFellEnglish-Italic.ttf", 40), fill=(60, 44, 30), anchor="mm")
    d.text((W / 2, W / 2 + 26), "No. 3 Blend", font=font("IMFellEnglish-Regular.ttf", 32), fill=(60, 44, 30), anchor="mm")
    return img


def cup_tex():
    """Glaze for the teacup, saucer and pot: cream with a cobalt band and a sprig pattern near the top of the profile."""
    W, H = 512, 256
    img = Image.new("RGB", (W, H), (238, 232, 216))
    d = ImageDraw.Draw(img)
    # v runs along the lathe profile; bands sit near v ~ 0.78-0.82 (the outer rim of the cup)
    d.rectangle([0, int(H * 0.17), W, int(H * 0.2)], fill=(52, 76, 140))
    for i in range(16):
        x = i * W / 16 + 8
        y = H * 0.3
        d.ellipse([x - 5, y - 3, x + 5, y + 3], fill=(84, 112, 168))
        d.line([x, y, x + 6, y + 9], fill=(84, 112, 168), width=2)
    return img.transpose(Image.FLIP_TOP_BOTTOM)


def feather_tex():
    W, H = 128, 512
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for y in range(20, H - 8, 2):
        t = y / H
        half = (W / 2 - 6) * math.sin(math.pi * min(1, t * 1.15)) ** 0.7
        if y > H * 0.85:
            half *= max(0, (1 - t) / 0.15)
        c = int(230 - 40 * t + rng.uniform(-10, 10))
        d.line([W / 2 - half, y + 6, W / 2, y], fill=(c, c - 6, c - 18, 255), width=4)
        d.line([W / 2, y, W / 2 + half, y + 6], fill=(c, c - 6, c - 18, 255), width=4)
    d.line([W / 2, 0, W / 2, H], fill=(248, 240, 220, 255), width=3)
    # a few gaps in the vane, as real quills have
    for _ in range(4):
        y = int(rng.uniform(80, H - 80)); side = rng.choice([-1, 1])
        d.polygon([(W / 2 + side * 3, y), (W / 2 + side * W / 2, y + 4), (W / 2 + side * W / 2, y + 10)], fill=(0, 0, 0, 0))
    return img


# ======================================================================
# Materials
# ======================================================================

WAX = mat("beeswax", (0.92, 0.84, 0.66), rough=0.45)
WAX_WHITE = mat("tallow_white", (0.93, 0.9, 0.84), rough=0.5)
WAX_GREEN = mat("bayberry_wax", (0.62, 0.7, 0.52), rough=0.5)
WICK = mat("wick", (0.08, 0.07, 0.06), rough=0.9)
BRASS = mat("brass", (0.78, 0.6, 0.32), rough=0.32, metal=1.0)
SILVER = mat("silver", (0.86, 0.86, 0.88), rough=0.22, metal=1.0)
MOONSTONE = mat("moonstone", (0.84, 0.88, 0.95), rough=0.15, emissive=(0.04, 0.05, 0.08))
TEA = mat("tea", (0.42, 0.2, 0.08), rough=0.05)
BRIAR = mat("briar_wood", (0.12, 0.045, 0.022), rough=0.3)
VULCANITE = mat("vulcanite", (0.04, 0.04, 0.04), rough=0.3)
TIN_METAL = mat("tin_rim", (0.7, 0.7, 0.68), rough=0.35, metal=1.0)
GLASS_INK = mat("ink_glass", (0.03, 0.05, 0.07), rough=0.05)
MATCH_WOOD = mat("match_wood", (0.85, 0.72, 0.5), rough=0.8)
MATCH_HEAD = mat("match_head", (0.55, 0.08, 0.06), rough=0.7)
BOX_INNER = mat("box_inner", (0.82, 0.74, 0.58), rough=0.9)


# ======================================================================
# Props
# ======================================================================

def melted_rim(height, wobble, seed):
    """Radius perturbation for melted candles: lumpy sides, a slumped top edge."""
    k = np.random.default_rng(seed).uniform(0, 6.28, 6)

    def f(th, y, r):
        lump = 1 + wobble * (math.sin(3 * th + k[0]) * 0.5 + math.sin(5 * th + k[1]) * 0.3 + math.sin(2 * th + k[2]) * 0.4)
        return r * lump
    return f


def candle_stub(seed, r=0.028, h=0.05, wax=WAX):
    """A melted stub: a crater top, a slumped rim, runs down the side and a puddle at the foot."""
    lr = np.random.default_rng(seed)
    top = h * lr.uniform(0.85, 1.0)
    prof = [(0.0, 0.0), (r * 1.6, 0.0), (r * 1.5, 0.004), (r * 1.05, 0.007), (r, 0.012),
            (r * 0.98, top * 0.7), (r * 0.99, top * 0.95), (r * 0.92, top), (r * 0.7, top - 0.004),
            (r * 0.3, top - 0.008), (0.0, top - 0.009)]
    body = lathe(prof, 48, rfun=melted_rim(h, 0.06, seed))
    # slump: tilt the top on one side
    a = lr.uniform(0, 6.28)
    p = body["p"]
    lift = np.clip(p[:, 1] / top, 0, 1) ** 4 * (np.cos(np.arctan2(p[:, 2], p[:, 0]) - a)) * 0.008
    p[:, 1] += lift.astype(np.float32)
    body["n"] = smooth_normals(body["p"], body["i"])
    parts = [body]
    for _ in range(lr.integers(3, 6)):
        th = lr.uniform(0, 6.28); L = lr.uniform(0.3, 0.85) * top
        path = [((r + 0.0015) * math.cos(th), top - t * L, (r + 0.0015) * math.sin(th)) for t in np.linspace(0, 1, 10)]
        rad = [0.004 * (1 - 0.5 * t) + 0.002 * math.sin(t * 9) ** 2 for t in np.linspace(0, 1, 10)]
        parts.append(tube(path, rad, 10))
        parts.append(xform(sphere(rad[-1] * 1.3, 12), move=path[-1]))
    wick = tube([(0, top - 0.009, 0), (0.001, top + 0.004, 0), (0.003, top + 0.008, 0.001)], 0.0011, 6)
    return [(merge(*parts), wax), (wick, WICK)]


def candle_taper(h=0.22, r=0.011, wax=WAX_WHITE, burned=0.0):
    hh = h * (1 - burned)
    prof = [(0, 0), (r, 0), (r, 0.02), (r * 0.93, hh * 0.5), (r * 0.85, hh - 0.006), (r * 0.55, hh - 0.002), (0, hh)]
    body = lathe(prof, 32)
    parts = [(body, wax)]
    if burned > 0:
        drips = []
        for th in (0.4, 2.3, 4.4):
            L = 0.03 + 0.04 * rng.random()
            path = [((r * 0.88) * math.cos(th), hh - t * L, (r * 0.88) * math.sin(th)) for t in np.linspace(0, 1, 8)]
            drips.append(tube(path, [0.003 * (1 - 0.4 * t) for t in np.linspace(0, 1, 8)], 8))
        parts.append((merge(*drips), wax))
    parts.append((tube([(0, hh - 0.003, 0), (0, hh + 0.008, 0), (0.002, hh + 0.012, 0)], 0.0009, 6), WICK))
    return parts


def chamberstick():
    """A brass chamberstick: dished pan, socket and a finger ring."""
    pan = lathe([(0, 0), (0.06, 0), (0.065, 0.006), (0.066, 0.014), (0.062, 0.016), (0.056, 0.008), (0, 0.006)], 48)
    socket = lathe([(0.016, 0.006), (0.019, 0.012), (0.016, 0.03), (0.018, 0.05), (0.02, 0.054), (0.014, 0.054), (0.012, 0.02)], 32)
    ring_path = [(0.06 + 0.022 * math.cos(a) + 0.012, 0.012 + 0.018 * math.sin(a), 0) for a in np.linspace(-math.pi / 2, math.pi * 1.3, 24)]
    ring = tube(ring_path, 0.0035, 10)
    candle = candle_taper(0.12, 0.0105, WAX_WHITE, burned=0.35)
    lifted = [(xform(m, move=(0, 0.024, 0)), mt) for m, mt in candle]
    return [(merge(pan, socket, ring), BRASS)] + lifted


def teacup():
    glaze = mat("glaze_cream_cobalt", (1, 1, 1), rough=0.18, tex=cup_tex())
    # cup: outer wall up, inner wall back down (gives thickness), foot ring
    prof = [(0, 0.004), (0.022, 0.004), (0.023, 0.0), (0.027, 0.0), (0.028, 0.006), (0.036, 0.02), (0.043, 0.042),
            (0.046, 0.058), (0.0465, 0.062), (0.0435, 0.062), (0.041, 0.046), (0.033, 0.024), (0.022, 0.01), (0, 0.008)]
    cup = lathe(prof, 56)
    handle = tube(bezier((0.04, 0.05, 0), (0.07, 0.056, 0), (0.07, 0.02, 0), (0.036, 0.018, 0), 20), 0.0035, 10)
    saucer = lathe([(0, 0), (0.035, 0), (0.036, -0.004), (0.04, -0.004), (0.045, 0.003), (0.07, 0.008), (0.076, 0.014),
                    (0.0775, 0.016), (0.074, 0.0155), (0.068, 0.011), (0.045, 0.007), (0.035, 0.005), (0, 0.005)], 56)
    saucer = xform(saucer, move=(0, 0.004, 0))
    cup = xform(cup, move=(0, 0.0095, 0)); handle = xform(handle, move=(0, 0.0095, 0))
    tea = disc(0.039, 0.0095 + 0.045, 40)
    return [(merge(cup, saucer), glaze), (handle, glaze), (tea, TEA)]


def teacup_on_floor():
    """The teacup left on the floor by the bed: no saucer, a little tea left."""
    parts = teacup()
    cup_only = lathe([(0, 0.004), (0.022, 0.004), (0.023, 0.0), (0.027, 0.0), (0.028, 0.006), (0.036, 0.02), (0.043, 0.042),
                      (0.046, 0.058), (0.0465, 0.062), (0.0435, 0.062), (0.041, 0.046), (0.033, 0.024), (0.022, 0.01), (0, 0.008)], 56)
    glaze = parts[0][1]
    handle = tube(bezier((0.04, 0.05, 0), (0.07, 0.056, 0), (0.07, 0.02, 0), (0.036, 0.018, 0), 20), 0.0035, 10)
    dregs = disc(0.024, 0.014, 32)
    return [(cup_only, glaze), (handle, glaze), (dregs, TEA)]


def teapot():
    glaze = mat("glaze_cream_cobalt", (1, 1, 1), rough=0.18, tex=cup_tex())
    body_prof = [(0, 0.004), (0.045, 0.004), (0.047, 0.0), (0.055, 0.0), (0.07, 0.02), (0.08, 0.05), (0.077, 0.08),
                 (0.062, 0.105), (0.045, 0.114), (0.043, 0.118), (0, 0.118)]
    body = lathe(body_prof, 56)
    lid = lathe([(0.046, 0.116), (0.048, 0.118), (0.04, 0.128), (0.02, 0.134), (0.008, 0.136), (0.009, 0.142),
                 (0.014, 0.148), (0.01, 0.156), (0, 0.158)], 40)
    sp = bezier((0.07, 0.04, 0), (0.1, 0.05, 0), (0.105, 0.09, 0), (0.13, 0.115, 0), 20)
    spout = tube(sp, list(np.linspace(0.016, 0.006, 20)), 14)
    hp = bezier((-0.072, 0.095, 0), (-0.13, 0.1, 0), (-0.125, 0.03, 0), (-0.074, 0.03, 0), 24)
    handle = tube(hp, 0.0065, 12)
    return [(merge(body, lid), glaze), (spout, glaze), (handle, glaze)]


def letter():
    """The half-finished letter on the windowsill: A4-ish sheet, folded in thirds once and opened."""
    w, d = 0.21, 0.29

    def h(x, z):
        # two soft fold ridges and a gentle curl at the far corner
        f1 = 0.004 * math.exp(-((z + d / 6) / 0.01) ** 2)
        f2 = 0.003 * math.exp(-((z - d / 6) / 0.01) ** 2)
        curl = 0.012 * max(0, (x / w + 0.5 - 0.7)) ** 2 * max(0, (-z / d + 0.5 - 0.6)) * 40
        return 0.0006 + f1 - f2 * 0.5 + curl
    sheet = grid(w, d, 30, 40, h)
    paper = mat("letter_paper", (1, 1, 1), rough=0.85, tex=letter_tex(), double=True)
    return [(sheet, paper)]


def journal():
    """The ink-stained journal: leather boards over a cream page block."""
    W, H, T = 0.15, 0.21, 0.032   # width (x), height (z), thickness (y)
    cover = mat("journal_leather", (1, 1, 1), rough=0.6, tex=journal_tex())
    pages = mat("page_edges", (1, 1, 1), rough=0.9, tex=pages_tex())
    b = 0.003; cw, sw = 460 / 1024, 104 / 1024
    front = xform(box(W, b, H, {"py": (cw + sw, 1, 1, 0)}), move=(0, T - b / 2, 0))
    back = xform(box(W, b, H, {"ny": (cw, 0, 0, 1)}), move=(0, b / 2, 0))
    spine = spine_box(b, T, H, cw, sw, W)
    block = xform(box(W - 0.006, T - 2 * b, H - 0.008), move=(0.002, T / 2, 0))
    ribbon = tube([(0.02, T - b, H / 2 - 0.004), (0.022, T - 0.006, H / 2 + 0.01), (0.026, 0.004, H / 2 + 0.03)], 0.0025, 6)
    return [(merge(front, back, spine), cover), (block, pages), (ribbon, mat("ribbon", (0.5, 0.12, 0.12), rough=0.6))]


def spine_box(b, T, H, cw, sw, W):
    """The spine board, its outer face mapped to the spine strip of the cover texture
    (u across the thickness, v along the book's height)."""
    sp = box(b, T, H)
    face = sp["n"][:, 0] < -0.5
    uvs = sp["uv"].copy()
    yy = (sp["p"][:, 1] + T / 2) / T; zz = (sp["p"][:, 2] + H / 2) / H
    uvs[face] = np.stack([cw + yy[face] * sw, zz[face]], 1)
    sp["uv"] = uvs.astype(np.float32)
    return xform(sp, move=(-W / 2 - b / 2 + 0.0005, T / 2, 0))


def book(k):
    title, colr = BOOKS[k]
    W = [0.135, 0.15, 0.125, 0.16, 0.17][k]
    H = [0.2, 0.22, 0.19, 0.235, 0.25][k]
    T = [0.028, 0.035, 0.022, 0.04, 0.048][k]
    cover = mat(f"book_{k + 1}_cover", (1, 1, 1), rough=0.55, tex=book_tex(title, colr))
    pages = mat("page_edges", (1, 1, 1), rough=0.9, tex=pages_tex())
    b = 0.0028; cw, sw = 440 / 1024, 144 / 1024
    front = xform(box(W, b, H, {"py": (cw + sw, 1, 1, 0)}), move=(0, T - b / 2, 0))
    back = xform(box(W, b, H, {"ny": (cw, 0, 0, 1)}), move=(0, b / 2, 0))
    spine = spine_box(b, T, H, cw, sw, W)
    block = xform(box(W - 0.006, T - 2 * b, H - 0.008), move=(0.002, T / 2, 0))
    return [(merge(front, back, spine), cover), (block, pages)]


def hairpin():
    """Elenwe's hair pin: a long silver pin topped with a five-petal moonstone flower."""
    pin = tube([(x, 0.0012, 0) for x in np.linspace(-0.065, 0.055, 16)], list(np.linspace(0.0007, 0.0013, 16)), 8)
    petals = []
    for j in range(5):
        a = j * 2 * math.pi / 5
        p = sphere(0.0045, 16, (1.0, 0.35, 0.55))
        p = xform(p, rot=(0, -a, 0), move=(0.062 + 0.0045 * math.cos(a), 0.0025, 0.0045 * math.sin(a)))
        petals.append(p)
    centre = xform(sphere(0.0022, 12), move=(0.062, 0.0035, 0))
    leaf = xform(sphere(0.006, 12, (1.0, 0.15, 0.4)), rot=(0, 0.6, 0), move=(0.052, 0.0016, 0.006))
    return [(merge(pin, centre, leaf), SILVER), (merge(*petals), MOONSTONE)]


def matchbox():
    W, H, D = 0.055, 0.016, 0.036
    lab = mat("matchbox_label", (1, 1, 1), rough=0.8, tex=matchbox_tex())
    strike = mat("matchbox_striker", (1, 1, 1), rough=0.95, tex=striker_tex())
    sleeve_top = xform(box(W, 0.0008, D, {"py": (0, 1, 1, 0)}), move=(0, H, 0))
    sleeve_bot = xform(box(W, 0.0008, D), move=(0, 0.0004, 0))
    side1 = xform(box(W, H, 0.0008), move=(0, H / 2, D / 2))
    side2 = xform(box(W, H, 0.0008), move=(0, H / 2, -D / 2))
    # the tray, pushed half out, with a few matches
    tray = xform(merge(box(W - 0.002, 0.0006, D - 0.002),
                       xform(box(W - 0.002, H - 0.003, 0.0006), move=(0, (H - 0.003) / 2, (D - 0.002) / 2)),
                       xform(box(W - 0.002, H - 0.003, 0.0006), move=(0, (H - 0.003) / 2, -(D - 0.002) / 2)),
                       xform(box(0.0006, H - 0.003, D - 0.002), move=((W - 0.002) / 2, (H - 0.003) / 2, 0))),
                 move=(0.022, 0.0015, 0))
    sticks, heads = [], []
    for k in range(7):
        z = -0.012 + k * 0.004; y = 0.0035 + (k % 2) * 0.0022
        sticks.append(xform(box(0.048, 0.002, 0.002), move=(0.022, y, z)))
        heads.append(xform(sphere(0.0018, 10, (1.4, 1, 1)), move=(0.022 + 0.025, y, z)))
    return [(merge(sleeve_top, sleeve_bot), lab), (merge(side1, side2), strike), (tray, BOX_INNER),
            (merge(*sticks), MATCH_WOOD), (merge(*heads), MATCH_HEAD)]


def pipe():
    """A briar pipe: a bent stem, a round bowl, a black mouthpiece."""
    bowl = lathe([(0, 0.0), (0.012, 0.001), (0.018, 0.008), (0.019, 0.022), (0.018, 0.038), (0.017, 0.042),
                  (0.0115, 0.042), (0.0105, 0.012), (0, 0.011)], 40)
    bowl = xform(bowl, move=(0, 0.002, 0))
    shank = tube(bezier((-0.012, 0.012, 0), (-0.03, 0.01, 0), (-0.045, 0.012, 0), (-0.06, 0.016, 0), 12), list(np.linspace(0.0075, 0.0065, 12)), 14)
    stem = tube(bezier((-0.06, 0.016, 0), (-0.085, 0.02, 0), (-0.11, 0.03, 0), (-0.14, 0.036, 0), 16),
                list(np.linspace(0.0058, 0.0045, 16)), 14)
    lip = xform(sphere(0.006, 14, (0.5, 0.45, 1.2)), move=(-0.141, 0.036, 0))
    return [(merge(bowl, shank), BRIAR), (merge(stem, lip), VULCANITE)]


def tobacco_tin():
    tex = mat("tin_label", (1, 1, 1), rough=0.4, metal=0.6, tex=tin_tex())
    body = lathe([(0, 0), (0.042, 0), (0.044, 0.002), (0.044, 0.022), (0.042, 0.024), (0, 0.024)], 48)
    lid_side = lathe([(0.045, 0.016), (0.046, 0.018), (0.046, 0.028), (0.044, 0.03)], 48)
    lid_top = disc(0.044, 0.03, 48)
    top = mat("tin_lid", (1, 1, 1), rough=0.4, metal=0.5, tex=tin_lid_tex())
    return [(body, tex), (lid_side, TIN_METAL), (lid_top, top)]


def inkwell_and_quill():
    well = lathe([(0, 0), (0.028, 0), (0.03, 0.004), (0.03, 0.024), (0.026, 0.03), (0.012, 0.034),
                  (0.012, 0.04), (0.014, 0.042), (0.009, 0.042), (0.008, 0.02), (0, 0.02)], 40)
    ink = disc(0.0085, 0.03, 24)
    quill_shaft = tube(bezier((0.004, 0.024, 0), (0.02, 0.09, 0.01), (0.05, 0.17, 0.02), (0.07, 0.24, 0.03), 20),
                       list(np.linspace(0.0012, 0.0022, 20)), 8)
    # the vane: a curved strip that follows the upper part of the shaft
    vp = bezier((0.014, 0.065, 0.006), (0.03, 0.12, 0.012), (0.05, 0.17, 0.02), (0.07, 0.24, 0.03), 24)
    W = 0.028
    ps, uvs, idx = [], [], []
    tang = np.gradient(vp, axis=0)
    for k, c in enumerate(vp):
        side = np.cross(tang[k], [0.3, 0, 1.0]); side /= np.linalg.norm(side)
        for s, sgn in enumerate((-1, 1)):
            ps.append(c + side * sgn * W / 2 * 0.9)
            uvs.append((s, k / (len(vp) - 1)))
    for k in range(len(vp) - 1):
        a = 2 * k
        idx += [a, a + 2, a + 1, a + 1, a + 2, a + 3]
    vane = mesh(ps, idx, uvs)
    feather = mat("quill_feather", (1, 1, 1), rough=0.7, tex=feather_tex(), double=True, alpha=True)
    return [(well, GLASS_INK), (ink, mat("ink", (0.02, 0.02, 0.05), rough=0.02)),
            (quill_shaft, mat("quill_shaft", (0.95, 0.92, 0.84), rough=0.5)), (vane, feather)]



# ======================================================================
# Round two
# ======================================================================

COPPER = mat("copper", (0.86, 0.5, 0.33), rough=0.28, metal=1.0)
GLASS = mat("glass_clear", (0.85, 0.92, 0.95, 0.22), rough=0.05, double=True)
WATER = mat("water", (0.75, 0.85, 0.9, 0.35), rough=0.02)
STONEWARE = mat("stoneware_glaze", (0.36, 0.46, 0.5), rough=0.3)
STONEWARE_IN = mat("stoneware_inside", (0.9, 0.86, 0.78), rough=0.3)
COCOA = mat("cocoa", (0.3, 0.16, 0.09), rough=0.15)
MARSH = mat("marshmallow", (0.97, 0.95, 0.9), rough=0.8)
VIOLET = mat("violet_petal", (0.42, 0.24, 0.7), rough=0.6, double=True)
STEM = mat("stem_green", (0.28, 0.45, 0.22), rough=0.7, double=True)
YELLOW = mat("flower_eye", (0.95, 0.8, 0.3), rough=0.6)


def tex_from(path, size=512):
    full = os.path.join(ROOT, "assets", "textures", path)
    return Image.open(full).convert("RGB").resize((size, size), Image.LANCZOS)


WALNUT = mat("walnut", (1, 1, 1), rough=0.45, tex=None)


def kettle_copper():
    body = lathe([(0, 0.0), (0.07, 0.0), (0.085, 0.01), (0.095, 0.04), (0.09, 0.09), (0.07, 0.12), (0.045, 0.135),
                  (0.044, 0.14), (0, 0.14)], 56)
    lid = lathe([(0.046, 0.138), (0.044, 0.148), (0.03, 0.155), (0.01, 0.158), (0.008, 0.165), (0.016, 0.172), (0, 0.178)], 40)
    spout = tube(bezier((0.08, 0.04, 0), (0.12, 0.05, 0), (0.13, 0.11, 0), (0.16, 0.15, 0), 20), list(np.linspace(0.018, 0.007, 20)), 14)
    bail = tube(bezier((-0.06, 0.12, 0), (-0.06, 0.25, 0), (0.06, 0.25, 0), (0.06, 0.12, 0), 28), 0.005, 10)
    grip = tube([(-0.025, 0.215, 0), (0.025, 0.215, 0)], 0.011, 14)
    return [(merge(body, lid, spout, bail), COPPER), (grip, mat("wood_grip", (0.25, 0.14, 0.08), rough=0.5))]


def cocoa_mug():
    outer = lathe([(0, 0), (0.038, 0), (0.042, 0.004), (0.044, 0.05), (0.045, 0.095), (0.041, 0.097)], 48)
    inner = lathe([(0.041, 0.097), (0.04, 0.05), (0.037, 0.01), (0, 0.008)], 48)
    handle = tube(bezier((0.043, 0.08, 0), (0.08, 0.085, 0), (0.08, 0.025, 0), (0.044, 0.025, 0), 20), 0.007, 12)
    cocoa = disc(0.0405, 0.085, 40)
    marsh = []
    for k in range(4):
        a = k * 1.7 + 0.3; r = 0.018 if k else 0.0
        marsh.append(xform(box(0.014, 0.012, 0.014), rot=(0.2 * k, a, 0.1), move=(r * math.cos(a), 0.09, r * math.sin(a))))
    return [(merge(outer, handle), STONEWARE), (inner, STONEWARE_IN), (cocoa, COCOA), (merge(*marsh), MARSH)]


def carafe_and_glass():
    carafe = lathe([(0, 0), (0.06, 0), (0.065, 0.02), (0.062, 0.08), (0.045, 0.13), (0.022, 0.17), (0.02, 0.22),
                    (0.026, 0.23), (0.018, 0.232), (0.017, 0.2), (0.019, 0.17), (0.04, 0.13), (0.057, 0.08),
                    (0.059, 0.02), (0, 0.006)], 48)
    water = lathe([(0, 0.006), (0.057, 0.02), (0.056, 0.08), (0.045, 0.11), (0, 0.11)], 40)
    glass = lathe([(0, 0), (0.03, 0), (0.033, 0.005), (0.036, 0.09), (0.033, 0.09), (0.03, 0.01), (0, 0.008)], 40)
    glass = xform(glass, move=(0.11, 0, 0.03))
    gw = xform(lathe([(0, 0.008), (0.03, 0.01), (0.032, 0.05), (0, 0.05)], 32), move=(0.11, 0, 0.03))
    return [(merge(carafe, glass), GLASS), (merge(water, gw), WATER)]


def pillow():
    """A plump down pillow, 66 x 46 cm, pinched at the corners and seam."""
    W, D, T = 0.66, 0.46, 0.15
    nx, nz = 40, 30

    def h(x, z):
        u, v = 2 * x / W, 2 * z / D
        return T / 2 * (1 - u * u) ** 0.5 * (1 - v * v) ** 0.5 * (1 - 0.15 * abs(u * v))
    top = grid(W, D, nx, nz, h)
    bot = grid(W, D, nx, nz, lambda x, z: -h(x, z))
    bot["i"] = bot["i"].reshape(-1, 3)[:, ::-1].ravel()
    bot["n"] = smooth_normals(bot["p"], bot["i"])
    # pull corners in a little, as a stuffed pillow does
    for m in (top, bot):
        p = m["p"]
        u, v = 2 * p[:, 0] / W, 2 * p[:, 2] / D
        squeeze = 1 - 0.06 * (u * v) ** 2
        p[:, 0] *= squeeze; p[:, 2] *= squeeze
        p[:, 1] += T / 2
    linen_m = mat("pillow_linen", (1, 1, 1), rough=0.9, tex=tex_from("linen/albedo.jpg"))
    return [(merge(top, bot), linen_m)]


def pipe_rack():
    wal = mat("walnut", (1, 1, 1), rough=0.45, tex=tex_from("walnut/albedo.jpg"))
    base = xform(box(0.3, 0.02, 0.1), move=(0, 0.01, 0))
    back = xform(box(0.3, 0.12, 0.016), move=(0, 0.07, -0.042))
    shelf = xform(box(0.3, 0.014, 0.05), move=(0, 0.1, -0.015))
    parts = [(merge(base, back, shelf), wal)]
    for k, x in enumerate((-0.09, 0.0, 0.09)):
        if k == 1:
            continue   # one pipe is out being smoked
        for m, mt in pipe():
            upright = xform(m, rot=(0, 0, -math.pi / 2))             # stem up, bowl down
            parts.append((xform(upright, rot=(0, -math.pi / 2, 0), move=(x, 0.04, 0.0)), mt))
    return parts


def book_stack():
    parts = []
    y = 0.0
    order = [3, 1, 4, 0, 2]
    for k, b in enumerate(order):
        T = [0.028, 0.035, 0.022, 0.04, 0.048][b]
        rot = rng.uniform(-0.25, 0.25)
        for m, mt in book(b):
            parts.append((xform(m, rot=(0, rot, 0), move=(rng.uniform(-0.01, 0.01), y, rng.uniform(-0.01, 0.01))), mt))
        y += T
    return parts


def coffee_grinder():
    wal = mat("walnut", (1, 1, 1), rough=0.45, tex=tex_from("walnut/albedo.jpg"))
    base = xform(box(0.12, 0.11, 0.12), move=(0, 0.055, 0))
    drawer = xform(box(0.07, 0.035, 0.004), move=(0, 0.035, 0.061))
    knob = xform(sphere(0.006, 12), move=(0, 0.035, 0.066))
    hopper = lathe([(0.0, 0.11), (0.05, 0.11), (0.05, 0.12), (0.04, 0.15), (0.035, 0.155), (0.0, 0.155)], 40)
    shaft = tube([(0, 0.155, 0), (0, 0.18, 0)], 0.005, 10)
    crank = tube([(0, 0.18, 0), (0.06, 0.183, 0), (0.08, 0.185, 0)], 0.003, 8)
    grip = xform(lathe([(0.0, 0.0), (0.007, 0.002), (0.008, 0.02), (0.006, 0.025), (0, 0.026)], 16), move=(0.08, 0.185, 0))
    return [(merge(base, drawer), wal), (merge(hopper, shaft, crank, knob), BRASS), (grip, mat("grip_wood", (0.2, 0.1, 0.05), rough=0.4))]


def jar_of_violets():
    """The spring jar of wild violets from the bedroom's seasonal decor."""
    jar = lathe([(0, 0), (0.035, 0), (0.038, 0.006), (0.038, 0.08), (0.033, 0.09), (0.032, 0.1), (0.035, 0.102),
                 (0.032, 0.104), (0.029, 0.1), (0.035, 0.08), (0.035, 0.006), (0, 0.004)], 40)
    water = lathe([(0, 0.004), (0.034, 0.006), (0.034, 0.06), (0, 0.06)], 32)
    stems, petals, eyes, leaves = [], [], [], []
    for k in range(9):
        a = rng.uniform(0, 6.28); lean = rng.uniform(0.1, 0.45); L = rng.uniform(0.1, 0.14)
        top = np.array([math.cos(a) * lean * L, 0.01 + L, math.sin(a) * lean * L])
        path = bezier((0, 0.01, 0), (0, 0.06, 0), top * [0.6, 0.85, 0.6], top, 10)
        stems.append(tube(path, 0.0012, 5))
        for j in range(5):
            b = j * 2 * math.pi / 5 + rng.uniform(-0.2, 0.2)
            pet = sphere(0.007, 10, (1.0, 0.25, 0.6))
            petals.append(xform(pet, rot=(0, -b, 0.3), move=top + [0.006 * math.cos(b), 0.002, 0.006 * math.sin(b)]))
        eyes.append(xform(sphere(0.002, 8), move=top + [0, 0.003, 0]))
    for k in range(5):
        a = rng.uniform(0, 6.28)
        leaves.append(xform(sphere(0.016, 12, (1.0, 0.12, 0.8)), rot=(0.5, a, 0), move=(0.03 * math.cos(a), 0.1, 0.03 * math.sin(a))))
    return [(jar, GLASS), (water, WATER), (merge(*stems, *leaves), STEM), (merge(*petals), VIOLET), (merge(*eyes), YELLOW)]


def round_two():
    global rng
    rng = np.random.default_rng(1729 + 2)
    save("kettle_copper", kettle_copper(), "A copper kettle with a bail handle, for the hearth or the tea tray.")
    save("cocoa_mug", cocoa_mug(), "A blue stoneware mug of cocoa with marshmallows.")
    save("carafe_and_glass", carafe_and_glass(), "The bedside water carafe and a glass.")
    save("pillow", pillow(), "A plump linen pillow, 66 x 46 cm.")
    save("pipe_rack", pipe_rack(), "A walnut pipe rack holding two pipes; the middle slot is empty.")
    save("book_stack", book_stack(), "The five MVP books in a loose stack.")
    save("coffee_grinder", coffee_grinder(), "A walnut box coffee grinder with a brass hopper and crank.")
    save("jar_of_violets", jar_of_violets(), "A jar of wild violets, the bedroom's spring decoration.")


def main():
    print("props")
    for s in range(3):
        save(f"candle_stub_melted_{s + 1}", candle_stub(100 + s, r=[0.026, 0.032, 0.022][s], h=[0.045, 0.06, 0.03][s],
                                                       wax=[WAX, WAX, WAX_GREEN][s]),
             "A melted candle stub with runs and a wax puddle, for the bay window ledge.")
    save("candle_taper", candle_taper(burned=0.0), "A new white taper candle, 22 cm.")
    save("candle_pillar", [(lathe([(0, 0), (0.035, 0), (0.035, 0.11), (0.031, 0.113), (0.012, 0.11), (0, 0.109)], 40, rfun=melted_rim(0.11, 0.015, 9)), WAX)] +
         [(tube([(0, 0.108, 0), (0, 0.12, 0), (0.002, 0.124, 0)], 0.001, 6), WICK)], "A beeswax pillar candle, part burned.")
    save("chamberstick_brass", chamberstick(), "A brass chamberstick holding a burned-down taper (the bedside candle).")
    save("teacup_saucer", teacup(), "A cream teacup and saucer with a cobalt band, full of tea.")
    save("teacup_on_floor", teacup_on_floor(), "The teacup left on the floor by the bed, with only the dregs left.")
    save("teapot", teapot(), "The matching teapot.")
    save("letter_half_finished", letter(), "The half-finished letter on the windowsill, in handwriting, stopped mid-sentence.")
    save("journal_ink_stained", journal(), "The ink-stained journal on the bedside table, with the wren sigil stamped on the cover.")
    for k in range(len(BOOKS)):
        slug = ["rain_poems", "tide_and_teacup", "lamp_for_every_window", "recipes_wet_week", "history_of_wrenhaven"][k]
        save(f"book_{k + 1}_{slug}", book(k), f"Closed book: \"{BOOKS[k][0]}\", one of the 5 readable MVP books.")
    save("hairpin_elenwe", hairpin(), "Elenwe's hair pin, left on your pillow: silver with a moonstone flower.")
    save("matchbox", matchbox(), "A matchbox, tray half open.")
    save("pipe_briar", pipe(), "A bent briar pipe.")
    save("tobacco_tin", tobacco_tin(), "A tin of pipe blend.")
    save("inkwell_quill", inkwell_and_quill(), "An inkwell with a quill resting in it.")
    round_two()
    with open(os.path.join(OUT, "MANIFEST.md"), "w") as f:
        f.write("# Props manifest\n\nAll props are original, generated by `scripts/make_props.py`. No third-party material: yours to use however you like (see assets/CREDITS.md). "
                "Binary glTF 2.0 (`.glb`), metres, y up, resting on y = 0 and centred on the origin. "
                "Textures are embedded. Load with three.js `GLTFLoader`.\n\n"
                "| File | Size (x, y, z) | Triangles | What it is |\n| --- | --- | --- | --- |\n")
        for name, desc, size, tris, _ in INFO:
            f.write(f"| `{name}.glb` | {size} | {tris} | {desc} |\n")


if __name__ == "__main__":
    main()
