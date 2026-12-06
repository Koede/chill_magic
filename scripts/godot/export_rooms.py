"""Serve the repository so the web rooms can export themselves for Godot.

    python scripts/godot/export_rooms.py [port]        (default 8793)
    open http://127.0.0.1:8793/web/observatory/index.html?export&w=1&nostart
    ... and the same for potion-lab, greenhouse, garden, library, entrance-hall (add &lq for the hall)

Wait for the tab's title to say "export: done". The page writes godot/CircleRoom/model/wings/<room>.glb and .json,
then this server shrinks the textures (slim_glb.py), moves them to model/wings/tex where rooms share them, and
copies the sounds asked for (also: python scripts/godot/export_rooms.py audio).
"""
import functools
import hashlib
import http.server
import json
import re
import shutil
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GAME = ROOT / "godot" / "CircleRoom"
OUT = GAME / "model" / "wings"
ROOMS = ["observatory", "potion-lab", "greenhouse", "garden", "library", "entrance-hall", "dining-hall", "kitchen", "study", "elenwes-room"]
ALLOWED = {f"{r}.{e}" for r in ROOMS for e in ("glb", "json")}
INJECT = b'<script>addEventListener("load",()=>{const s=document.createElement("script");s.src="/scripts/godot/export_rooms_page.js";document.body.appendChild(s)})</script>'

# the web code keeps its clock and a few things to itself: these let the exporter step the room by hand and reach them.
# Each change must find its text exactly once, so a change to the web room that breaks the export is noticed.
PATCHES = {
    "/web/halls/common.js": [
        ("  requestAnimationFrame(frame);\n  const dt = Math.min(.05, (now - last) / 1000 || .016);",
         "  if (!window.__manual) requestAnimationFrame(frame);\n  const dt = window.__manual || Math.min(.05, (now - last) / 1000 || .016);"),
        ("H.bakeProbe = function () {", "H.__frame = () => frame(last + (window.__manual || .016) * 1000);\nH.bakeProbe = function () {"),
    ],
    "/web/shared/cozy-core.js": [      # the cozy rooms (kitchen; also the study and Elenwe's room): stepped by hand like the others
        ("    requestAnimationFrame(frame);\n    const dt = Math.min(.05, (now - last) / 1000) * 1;",
         "    if (!window.__manual) requestAnimationFrame(frame);\n    const dt = window.__manual || Math.min(.05, (now - last) / 1000) * 1;"),
        ("  A.start = function () { requestAnimationFrame(frame); };", "  A.start = function () { requestAnimationFrame(frame); };\n  A.__frame = () => frame(performance.now()); A.cfg = cfg;"),
        ("    o.objs = objs; if (o.id) A.uses[o.id] = o; return o;", "    o.objs = objs; if (o.id) A.uses[o.id] = o; (A.__all = A.__all || []).push(o); return o;"),      # the benches have no id
    ],
    "/web/shared/cozy-props.js": [     # a steamer is written down, and its puffs marked, so the export can make it one steady plume
        ("  A.steamer = function (x, y, z, on, rate, color, size) { let acc = 0;",
         "  A.steamer = function (x, y, z, on, rate, color, size) { (A.__steamers = A.__steamers || []).push({ x, y, z, on, rate, color, size }); let acc = 0;"),
        ("color || 0xffffff, size || .1, 2 + rnd(), .22); } }); };", "color || 0xffffff, size || .1, 2 + rnd(), .22, { steam: 1 }); } }); };"),
    ],
    "/web/dining-hall/room.js": [
        ("try { return window.Props ?", "try { return null; return window.Props ?"),      # the plain ladder-back, in the hall's own oak
        ("H.run({\n  spawn: Q_spawn()", "H.named = () => ({ floaters: floaters.map(f => f.g), flames: floaters.map(f => f.f.sp), halls: hallLights, hearth: [hearthLight], embers: [embers], "
         "hearthFlames: hearthFlames.map(f => f.sp), alcove: [aLight], blue: [aCandles[2].light], blueFlame: [aCandles[2].sp], panel: [panelM], kitchen: [kitchenLight], lute: [luteGlow], strings, "
         "chairs: chairs.map(c => c.g), curtains: curt, hatch: [hatchLeaf] });\nH.run({\n  spawn: Q_spawn()"),
    ],
    "/web/towers/kit.js": [
        ("const dt = Math.min(clock.getDelta(), .05); elapsed", "const dt = window.__manual || Math.min(clock.getDelta(), .05); elapsed"),
        ("    requestAnimationFrame(frame);\n  }\n  function resolve", "    if (!window.__manual) requestAnimationFrame(frame);\n  }\n  function resolve"),
        ("  frame();\n\n  // ---- test hook", "  ctx.__frame = () => frame(); ctx.__resolve = (x, z) => resolve(x, z);\n  frame();\n\n  // ---- test hook"),
    ],
    "/web/courtyards/court-kit.js": [
        ("  W.free = free;\n", "  W.free = free; W.__areas = areas; W.__interacts = interacts;\n"),
        ("    renderer.render(scene, camera);\n    requestAnimationFrame(frame);", "    renderer.render(scene, camera);\n    if (!window.__manual) requestAnimationFrame(frame);"),
        ("    W.sim(dt);\n", "    if (window.__manual) return;\n    W.sim(dt);\n"),
    ],
    "/web/library/index.html": [
        ("  requestAnimationFrame(frame);   // first", "  if (!window.__manual) requestAnimationFrame(frame);   // first"),
        ("const dt = Math.min(clock.getDelta(), .05) * (+DEBUG.get('fast') || 1);", "const dt = window.__manual || Math.min(clock.getDelta(), .05) * (+DEBUG.get('fast') || 1);"),
        # a stair or a door that leaves the page is only written down
        ("function leaveTo(url, stuck, onStuck) {\n", "function leaveTo(url, stuck, onStuck) {\n"
         "  if (window.__manual) { window.__leave(url); $('fade').classList.remove('on'); S.busy = false; S.leaving = false; return; }\n"),
        ("window.__things = things; window.__scene = scene;", "window.__libx = { frame: () => frame(), sfx, walkable, setRain, openBook, BOOKS, ribbon, renderer, yaw: () => yaw, pitch: () => pitch, named: () => ({ ladder, ribbon, spinner, globeCap, starChart, rugCorner, rune: runeMat.userData.m, caseDoor, floaters: floaters.map(f => f.b), flames: candles.map(c => c.flame), glows: candles.map(c => c.glow), candleLights: candles.map(c => c.light || {}), nookFlames: nookLanterns.map(l => l.f), nookGlows: nookLanterns.map(l => l.gl) }) }; window.__things = things; window.__scene = scene;"),
    ],
}
EMPTY = {"/web/shared/polish.js", "/web/shared/view-stream.js"}   # page chrome that would add things of its own


class Handler(http.server.SimpleHTTPRequestHandler):
    def send_text(self, body: bytes, kind: str):
        self.send_response(200)
        self.send_header("Content-Type", kind + "; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        path, _, query = self.path.partition("?")
        if path.endswith("/"):
            path += "index.html"
        if path in EMPTY:
            return self.send_text(b"", "text/javascript")
        html = path.endswith(".html")
        page = path.startswith("/web/") and path.split("/")[2] in ROOMS and html and "export" in query
        if path in PATCHES or page:
            source = (ROOT / path.lstrip("/")).read_text(encoding="utf-8")
            for old, new in PATCHES.get(path, []):
                assert source.count(old) == 1, f"{path}: cannot patch {old!r}"
                source = source.replace(old, new, 1)
            body = source.encode()
            if page:
                body += INJECT
            return self.send_text(body, "text/html" if html else "text/javascript")
        super().do_GET()

    def end_headers(self):
        if not any(h.startswith(b"Cache-Control") for h in getattr(self, "_headers_buffer", [])):
            self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def do_POST(self):
        name = self.path.rsplit("/", 1)[-1]
        if not self.path.startswith("/save/") or name not in ALLOWED:
            self.send_error(404)
            return
        data = self.rfile.read(int(self.headers["Content-Length"]))
        OUT.mkdir(parents=True, exist_ok=True)
        (OUT / name).write_bytes(data)
        print(f"saved {OUT / name} ({len(data):,} bytes)", flush=True)
        if name.endswith(".glb"):
            subprocess.run([sys.executable, str(ROOT / "scripts" / "godot" / "slim_glb.py"), str(OUT / name)], check=False)
            share(OUT / name)
            repaint(OUT / name)
            tidy()
        else:
            if name == "library.json":
                compact(OUT / name)
            audio()
        self.send_response(204)
        self.end_headers()

    def log_message(self, *args):
        pass


def share(glb: Path):
    """Move a room's pictures out of its .glb into model/wings/tex, named by their content, so rooms share one copy."""
    d = glb.read_bytes()
    size = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + size])
    blob = d[28 + size:]
    views = j["bufferViews"]
    taken = set()
    tex = OUT / "tex"
    for image in j.get("images", []):
        if "bufferView" not in image:
            continue
        index = image.pop("bufferView")
        view = views[index]
        start = view.get("byteOffset", 0)
        data = blob[start:start + view["byteLength"]]
        name = hashlib.sha1(data).hexdigest()[:16] + (".png" if image.pop("mimeType") == "image/png" else ".jpg")
        image["uri"] = "tex/" + name
        taken.add(index)
        tex.mkdir(parents=True, exist_ok=True)
        if not (tex / name).exists():
            (tex / name).write_bytes(data)
            # seen in a room, so with mipmaps; Godot fills in the rest of this file when it imports
            lines = ["[remap]", "", 'importer="texture"', 'type="CompressedTexture2D"', "", "[params]", "", "mipmaps/generate=true", ""]
            (tex / (name + ".import")).write_bytes(chr(10).join(lines).encode())
    if not taken:
        return
    chunk, kept, new_index = bytearray(), [], {}
    for i, view in enumerate(views):
        if i in taken:
            continue
        start = view.get("byteOffset", 0)
        data = blob[start:start + view["byteLength"]]
        chunk += b"\0" * (-len(chunk) % 4)
        view["byteOffset"] = len(chunk)
        chunk += data
        new_index[i] = len(kept)
        kept.append(view)
    chunk += b"\0" * (-len(chunk) % 4)
    for accessor in j["accessors"]:
        accessor["bufferView"] = new_index[accessor["bufferView"]]
    j["bufferViews"] = kept
    j["buffers"][0]["byteLength"] = len(chunk)
    text = json.dumps(j, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    out = struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(chunk)) + struct.pack("<II", len(text), 0x4E4F534A) + text
    glb.write_bytes(out + struct.pack("<II", len(chunk), 0x004E4942) + bytes(chunk))
    print(f"{glb.name}: pictures shared, {len(d) / 1e6:.1f} MB -> {glb.stat().st_size / 1e6:.1f} MB", flush=True)


# the halls' photographs -> the painted families of scripts/godot/paint_textures.py (design bible 13); castle.gd colours them
FAMILY = {"plaster": "plaster", "slate": "slate", "stone": "stone", "panel": "panel", "door": "boards", "oak": "timber",
          "leather": "weave", "linen": "weave", "velvet": "weave", "walnut": "timber", "floor": "boards", "fabric": "weave", "rug": "weave", "iron": None, "brass": None}


def repaint(glb: Path):
    """Point a Halls-kit room's materials (named hall_<family>_<colour> by the exporter) at the painted pictures and drop
    their photographs, normal and roughness maps. Their lay (metres to a repeat) is kept."""
    d = glb.read_bytes()
    size = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + size])
    done = 0
    for m in j.get("materials", []):
        family = m.get("name", "").removeprefix("hall_").split("_")[0]
        if not m.get("name", "").startswith("hall_") or family not in FAMILY:
            continue
        pbr = m.setdefault("pbrMetallicRoughness", {})
        lay = (pbr.pop("baseColorTexture", {}) or {}).get("extensions")
        pbr.pop("metallicRoughnessTexture", None)
        m.pop("normalTexture", None)
        done += 1
        if FAMILY[family] is None:
            continue
        uri = f"tex/paint_{FAMILY[family]}.jpg"
        image = next((i for i, im in enumerate(j["images"]) if im.get("uri") == uri), None)
        if image is None:
            image = len(j["images"])
            j["images"].append({"uri": uri})
            j["textures"].append({"source": image, "sampler": 0})
        texture = next(i for i, t in enumerate(j["textures"]) if t["source"] == image)
        pbr["baseColorTexture"] = {"index": texture}
        if lay:
            pbr["baseColorTexture"]["extensions"] = lay
    if not done:
        return
    # leave out the pictures nothing uses now
    def slots():
        for m in j["materials"]:
            pbr = m.get("pbrMetallicRoughness", {})
            for holder, key in [(pbr, "baseColorTexture"), (pbr, "metallicRoughnessTexture"), (m, "normalTexture"), (m, "emissiveTexture"), (m, "occlusionTexture")]:
                if key in holder:
                    yield holder[key]
    keep = sorted({t["index"] for t in slots()})
    images = sorted({j["textures"][t]["source"] for t in keep})
    for t in slots():
        t["index"] = keep.index(t["index"])
    j["textures"] = [dict(j["textures"][t], source=images.index(j["textures"][t]["source"])) for t in keep]
    j["images"] = [j["images"][i] for i in images]
    text = json.dumps(j, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob = d[20 + size:]
    glb.write_bytes(struct.pack("<4sII", b"glTF", 2, 20 + len(text) + len(blob)) + struct.pack("<II", len(text), 0x4E4F534A) + text + blob)
    print(f"{glb.name}: {done} materials repainted, {len(j['images'])} pictures left", flush=True)


def tidy():
    """Drop shared pictures that no room refers to any more."""
    used = set()
    for glb in OUT.glob("*.glb"):
        d = glb.read_bytes()
        j = json.loads(d[20:20 + struct.unpack("<I", d[12:16])[0]])
        used.update(i["uri"].split("/")[-1] for i in j.get("images", []) if "uri" in i)
    # the game's own scripts load some by name (entrance_dress.gd: the halls' plaster, art and runners)
    code = "\n".join(p.read_text(encoding="utf-8") for p in (GAME / "scripts").glob("*.gd"))
    for f in (OUT / "tex").glob("*"):
        if f.name.removesuffix(".import") not in used and not f.name.startswith("paint_") and f.name.removesuffix(".import") not in code \
                and re.sub(r"_\d+\.", "_%d.", f.name.removesuffix(".import")) not in code:     # "hall_art_%d.jpg"
            f.unlink()


def compact(path: Path):
    """The library's flames keep flickering after they are lit, so every use seems to go on for ever. Leave that
    flicker out (wing_library.gd makes it again), end each use when it is really over, and keep one round of repeats."""
    room = json.loads(path.read_text(encoding="utf-8"))
    flames = {g["n"] for g in room["glows"]}
    for key in ("flames", "glows", "nookFlames", "nookGlows"):
        flames.update(room["named"].get(key, []))
    differ = lambda a, b, at: any(abs(a[i] - b[i]) > 0.004 for i in at)
    before = path.stat().st_size
    for thing in room["ix"]:
        for step in thing["steps"]:
            tracks, last = [], 0.0
            for track in step["tracks"]:
                keys = track["k"]
                flicker = track["n"] in flames
                # time, position 1-3, turn 4-7, size 8-10, shown 11, opacity 12, glow 13
                at = (1, 2, 3, 4, 5, 6, 7, 11, 12) if flicker else range(1, 14)
                if not any(differ(k, keys[0], at) for k in keys):
                    continue
                end = max(i for i in range(len(keys)) if i == 0 or differ(keys[i], keys[i - 1], at))
                track["k"] = keys[:end + 1]
                last = max(last, keys[end][0])
                tracks.append(track)
            step["tracks"] = tracks
            cam = step.get("cam")
            if cam:
                end = max(i for i in range(len(cam)) if i == 0 or differ(cam[i], cam[i - 1], range(1, 6)))
                step["cam"] = cam[:end + 1]
                last = max(last, cam[end][0])
            if step["mode"] != "walk" and cam:
                step["cam"] = [c for c in step["cam"] if c[0] <= 2.0]     # you are settled well before this
                last = min(last, 2.0)
            last = max([last] + [e["t"] for e in step["events"]])
            step["dur"] = round(min(step["dur"], max(0.6, last + 0.1)), 3)

        def sign(s):
            return json.dumps([s["label"], s["mode"], [[e["type"], e.get("text"), e.get("name")] for e in s["events"]],
                               sorted([t["n"], [round(v, 1) for v in t["k"][-1][1:12]]] for t in s["tracks"] if t["n"] not in flames),
                               s["labels"], s["enabled"], [round(v, 1) for v in s["cam"][-1][1:]] if s.get("cam") else 0])
        signs = [sign(s) for s in thing["steps"]]
        n = len(signs)
        found = next(((start, period) for period in range(1, n // 2 + 1) for start in range(0, n - 2 * period + 1)
                      if all(signs[k] == signs[k + period] for k in range(start, n - period))), None)
        if found:
            thing["steps"] = thing["steps"][:found[0] + found[1]]
            thing["loop"] = found[0]
    path.write_text(json.dumps(room, separators=(",", ":"), ensure_ascii=False), encoding="utf-8")
    print(f"{path.name}: {before / 1e6:.1f} MB -> {path.stat().st_size / 1e6:.1f} MB", flush=True)


def audio():
    """Copy the sounds the exported rooms ask for into the Godot project."""
    # footsteps, and the loops under each room (AMBIENT in scripts/wing.gd)
    want = {f"foley/footstep_fir_{i}" for i in range(1, 5)}
    want.update(re.findall(r'\["((?:rain|fire|castle|weather)/\w+)"', (GAME / "scripts" / "wing.gd").read_text(encoding="utf-8")))
    for f in OUT.glob("*.json"):
        room = json.loads(f.read_text(encoding="utf-8"))
        for thing in room.get("ix", []):      # (a room's _keep.json has none)
            for step in thing["steps"]:
                for e in step["events"]:
                    if e["type"] != "sfx":
                        continue
                    if e.get("variants"):
                        want.update(e["name"][:-1] + str(i + 1) for i in range(e["variants"]))
                    else:
                        want.add(e["name"])
    for name in sorted(want):
        src = ROOT / "assets" / "audio" / f"{name}.ogg"
        if not src.exists():
            print("no sound file for", name)
            continue
        dst = GAME / "audio" / "wings" / f"{name}.ogg"
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(src, dst)


if __name__ == "__main__":
    if sys.argv[1:] == ["audio"]:
        audio()
    elif sys.argv[1:] == ["compact"]:
        compact(OUT / "library.json")
    elif sys.argv[1:2] == ["repaint"]:
        repaint(OUT / f"{sys.argv[2]}.glb")
        tidy()
    elif sys.argv[1:] == ["share"]:
        for f in sorted(OUT.glob("*.glb")):
            share(f)
        tidy()
    else:
        Handler.extensions_map.update({".js": "text/javascript", ".glb": "model/gltf-binary"})
        port = int(sys.argv[1]) if len(sys.argv) > 1 else 8793
        http.server.ThreadingHTTPServer(("127.0.0.1", port), functools.partial(Handler, directory=str(ROOT))).serve_forever()
