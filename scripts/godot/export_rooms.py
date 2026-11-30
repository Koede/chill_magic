"""Serve the repository so the web rooms can export themselves for Godot.

    python scripts/godot/export_rooms.py [port]        (default 8793)
    open http://127.0.0.1:8793/web/observatory/index.html?export&w=1&nostart
    ... and the same for potion-lab, greenhouse, garden, library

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
ROOMS = ["observatory", "potion-lab", "greenhouse", "garden", "library"]
ALLOWED = {f"{r}.{e}" for r in ROOMS for e in ("glb", "json")}
INJECT = b'<script>addEventListener("load",()=>{const s=document.createElement("script");s.src="/scripts/godot/export_rooms_page.js";document.body.appendChild(s)})</script>'

# the web code keeps its clock and a few things to itself: these let the exporter step the room by hand and reach them.
# Each change must find its text exactly once, so a change to the web room that breaks the export is noticed.
PATCHES = {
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
            tidy()
        else:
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


def tidy():
    """Drop shared pictures that no room refers to any more."""
    used = set()
    for glb in OUT.glob("*.glb"):
        d = glb.read_bytes()
        j = json.loads(d[20:20 + struct.unpack("<I", d[12:16])[0]])
        used.update(i["uri"].split("/")[-1] for i in j.get("images", []) if "uri" in i)
    for f in (OUT / "tex").glob("*"):
        if f.name.removesuffix(".import") not in used:
            f.unlink()


def audio():
    """Copy the sounds the exported rooms ask for into the Godot project."""
    # footsteps, and the loops under each room (AMBIENT in scripts/wing.gd)
    want = {f"foley/footstep_fir_{i}" for i in range(1, 5)}
    want.update(re.findall(r'\["((?:rain|fire|castle|weather)/\w+)"', (GAME / "scripts" / "wing.gd").read_text(encoding="utf-8")))
    for f in OUT.glob("*.json"):
        room = json.loads(f.read_text(encoding="utf-8"))
        for thing in room["ix"]:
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
    elif sys.argv[1:] == ["share"]:
        for f in sorted(OUT.glob("*.glb")):
            share(f)
        tidy()
    else:
        Handler.extensions_map.update({".js": "text/javascript", ".glb": "model/gltf-binary"})
        port = int(sys.argv[1]) if len(sys.argv) > 1 else 8793
        http.server.ThreadingHTTPServer(("127.0.0.1", port), functools.partial(Handler, directory=str(ROOT))).serve_forever()
