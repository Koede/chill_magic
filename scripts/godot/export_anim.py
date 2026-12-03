"""Save the web game's own poses, spots, walking paths, steam positions and the recorded wash for Godot.

    python scripts/godot/export_anim.py
    open http://127.0.0.1:8769/web/bathhouse/index.html?export     (writes godot/CircleRoom/data/bath_anim.json)
    open http://127.0.0.1:8769/web/bedroom/playable.html?solo&shot&export   (writes godot/CircleRoom/data/circle_steam.json)

and for the recorded wash (data/bath_take.json, model/LBTake.glb; a few minutes):
    open http://127.0.0.1:8769/web/bathhouse/index.html?take

and for the companions' menu and the bed (data/together.json, model/BedLinen.glb):
    open http://127.0.0.1:8769/web/bedroom/playable.html?solo&shot&together

and for the pipe ritual (data/pipe.json, model/PipeSet.glb):
    open http://127.0.0.1:8769/web/shared/pipe-ritual-demo.html?export

Wait for each tab's title to say "export: done".
"""
import functools
import http.server
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "godot" / "CircleRoom" / "data"

BATH = """
(async () => {
  for (;;) { const L = window.LB; if (L && L.__ST && L.__ST.elenwe && L.__ST.second_ready !== false && Object.keys(L.__ST).length > 1) break; await new Promise(r => setTimeout(r, 500)); }
  await new Promise(r => setTimeout(r, 1500));
  const L = window.LB, r5 = v => Math.round(v * 1e5) / 1e5, figures = {};
  for (const id in L.__ST) { const st = L.__ST[id], poses = {};
    for (const n in st.cache) poses[n] = st.cache[n].map(q => q.toArray().map(r5));
    figures[id] = { bones: st.bones.map(b => b.name), poses, scale: r5(st.s), hip: r5(st.hipY) }; }
  await fetch('/save/bath_anim.json', { method: 'POST', body: JSON.stringify({ figures, spots: L.spots, paths: L.paths }) });
  document.title = 'export: done ' + Object.keys(figures).join(',');
})();
"""

# every steam wisp is a sprite with the same pale tint; its parent frame gives the world position of the spout or cup
ROOM = """
(async () => {
  await window.__folkReady; await new Promise(r => setTimeout(r, 6000));
  const W = window.__room, T = window.THREE;
  for (const k in W.PART) { const on = k === 'tea' || k === 'lamps' || k === 'desk'; W.PART[k].on = on; W.PART[k].t = on ? 1 : 0; }
  W.snap(); await W.ff(.2); W.PERF.scene.updateMatrixWorld(true);
  const groups = new Map();
  W.PERF.scene.traverse(o => { if (o.isSprite && o.material.blending !== T.AdditiveBlending && o.material.map && o.material.map.image.width === 64) {
    if (!groups.has(o.parent)) groups.set(o.parent, 0); groups.set(o.parent, groups.get(o.parent) + 1); } });
  const at = (p, v) => new T.Vector3(...v).applyMatrix4(p.matrixWorld).toArray();
  const wisps = [];
  for (const [p, n] of groups) {
    if (n >= 7 && n < 8) wisps.push({ k: 'kettle', pos: at(p, [-.1, .86, 2.5 - .03]), local: [-.1, .86], n: 7, rise: .5, wide: .05, size: .2, rate: .2 });
    else if (n === 8) { wisps.push({ k: 'tea', pos: at(p, [-.09, .13, -.03]), n: 2, rise: .2, wide: .02, size: .09, rate: .26 });
      for (const [x, z] of [[-.1, .09], [.12, .1], [-.02, -.15]]) wisps.push({ k: 'tea', pos: at(p, [x, .06, z]), n: 2, rise: .14, wide: .012, size: .06, rate: .3 }); }
  }
  // the kettle's wisps sit on the stove, whose depth in the alcove the page keeps to itself: take it from a wisp's own z
  W.PERF.scene.traverse(o => { if (o.isSprite && groups.get(o.parent) === 7) { const w = wisps.find(x => x.k === 'kettle'); if (w && !w.done) { w.pos = at(o.parent, [-.1, .86, o.position.z]); w.done = true; } } });
  await fetch('/save/circle_steam.json', { method: 'POST', body: JSON.stringify({ wisps, groups: [...groups.values()] }) });
  document.title = 'export: done ' + wisps.length;
})();
"""

PAGES = {
    "/web/bathhouse/index.html": "/__export_bath.js",
    "/web/bedroom/playable.html": "/__export_room.js",
}
SCRIPTS = {"/__export_bath.js": BATH, "/__export_room.js": ROOM}
ALLOWED = {"bath_anim.json", "circle_steam.json", "bath_take.json", "circle_poses.json", "LBTake.glb", "together.json", "BedLinen.glb", "pipe.json", "PipeSet.glb"}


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
        if path == "/web/wing-kit/kit.js":
            # let the recorder step the page by hand
            source = (ROOT / path.lstrip("/")).read_text(encoding="utf-8")
            for old, new in (("requestAnimationFrame(frame);\n    const dt = Math.min(clock.getDelta(), 0.05);",
                              "if (!window.__manual) requestAnimationFrame(frame);\n    const dt = window.__manual || Math.min(clock.getDelta(), 0.05);"),
                             ("  function frame() {", "  E.__frame = () => frame();\n  function frame() {")):
                assert old in source, old
                source = source.replace(old, new, 1)
            return self.send_text(source.encode(), "text/javascript")
        if path == "/web/bathhouse/index.html" and "take" in query:
            page = (ROOT / path.lstrip("/")).read_bytes().replace(b"wing-kit/kit.js", b"wing-kit/kit.js?take=1")
            late = '<script>addEventListener("load",()=>{const a=document.createElement("script");a.src="https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/exporters/GLTFExporter.js";a.onload=()=>{const b=document.createElement("script");b.src="/scripts/godot/export_take_page.js";document.body.appendChild(b)};document.body.appendChild(a)})</script>'
            return self.send_text(page + late.encode(), "text/html")
        if path == "/web/bedroom/playable.html" and "together" in query:
            late = b'<script>addEventListener("load",()=>{const s=document.createElement("script");s.src="/scripts/godot/export_together_page.js";document.body.appendChild(s)})</script>'
            return self.send_text((ROOT / path.lstrip("/")).read_bytes() + late, "text/html")
        if path == "/web/shared/pipe-ritual.js" and "export" in query:
            source = (ROOT / path.lstrip("/")).read_text(encoding="utf-8")
            for old, new in (("  return api;\n", "  grinder.name = 'grinder'; lid.name = 'lid'; pipe.name = 'pipe'; matchbox.name = 'matchbox'; ground.name = 'ground'; fill.name = 'fill'; ember.name = 'ember'; thumb.name = 'thumb';\n  api._parts = { pots, grinder, pipe, matchbox };\n  return api;\n"),
                             ("root.PipeRitual = { create,", "root.PipeRitual = { shapePts, create,")):
                assert old in source, old
                source = source.replace(old, new, 1)
            return self.send_text(source.encode(), "text/javascript")
        if path == "/web/shared/pipe-ritual-demo.html" and "export" in query:
            page = (ROOT / path.lstrip("/")).read_bytes().replace(b'"pipe-ritual.js"', b'"pipe-ritual.js?export=1"')
            late = b'<script>addEventListener("load",()=>{const s=document.createElement("script");s.src="/scripts/godot/export_pipe_page.js";document.body.appendChild(s)})</script>'
            return self.send_text(page + late, "text/html")
        if path in SCRIPTS:
            return self.send_text(SCRIPTS[path].encode(), "text/javascript")
        if path == "/web/bathhouse/lb-figures.js":
            source = (ROOT / path.lstrip("/")).read_text(encoding="utf-8")
            marker = "per-figure state by id (internal)\n"
            assert marker in source
            return self.send_text(source.replace(marker, marker + "  LB.__ST = ST;\n", 1).encode(), "text/javascript")
        if path in PAGES and "export" in query:
            tag = f'<script>addEventListener("load",()=>{{const s=document.createElement("script");s.src="{PAGES[path]}";document.body.appendChild(s)}})</script>'
            return self.send_text((ROOT / path.lstrip("/")).read_bytes() + tag.encode(), "text/html")
        super().do_GET()

    def do_POST(self):
        name = self.path.rsplit("/", 1)[-1]
        if not self.path.startswith("/save/") or name not in ALLOWED:
            self.send_error(404)
            return
        data = self.rfile.read(int(self.headers["Content-Length"]))
        folder = OUT.parent / "model" if name.endswith(".glb") else OUT
        folder.mkdir(parents=True, exist_ok=True)
        (folder / name).write_bytes(data)
        print(f"saved {folder / name} ({len(data):,} bytes)", flush=True)
        self.send_response(204)
        self.end_headers()

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    Handler.extensions_map.update({".js": "text/javascript", ".glb": "model/gltf-binary"})
    http.server.ThreadingHTTPServer(("127.0.0.1", 8769), functools.partial(Handler, directory=str(ROOT))).serve_forever()
