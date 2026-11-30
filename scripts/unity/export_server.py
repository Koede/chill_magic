"""Serve the repository so the circle room can export itself for Unity.

    python scripts/unity/export_server.py
    open http://127.0.0.1:8765/web/bedroom/playable.html?solo&shot&export

The ?export page loads export_circle_room.js, which posts CircleRoom.glb and
CircleRoom.json back here; they are written into the Unity project.
"""
import functools
import http.server
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "unity" / "CircleRoom" / "Assets" / "CircleRoom" / "Model"
ALLOWED = {"CircleRoom.glb", "CircleRoom.json"}
INJECT = b'<script>addEventListener("load",()=>{const s=document.createElement("script");s.src="/scripts/unity/export_circle_room.js";document.body.appendChild(s)})</script>'


class Handler(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        path, _, query = self.path.partition("?")
        if path == "/web/bedroom/playable.html" and "export" in query:
            body = (ROOT / path.lstrip("/")).read_bytes() + INJECT
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(body)
            return
        super().do_GET()

    def do_POST(self):
        name = self.path.rsplit("/", 1)[-1]
        if not self.path.startswith("/save/") or name not in ALLOWED:
            self.send_error(404)
            return
        data = self.rfile.read(int(self.headers["Content-Length"]))
        OUT.mkdir(parents=True, exist_ok=True)
        (OUT / name).write_bytes(data)
        print(f"saved {OUT / name} ({len(data):,} bytes)", flush=True)
        self.send_response(204)
        self.end_headers()

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    Handler.extensions_map.update({".js": "text/javascript", ".glb": "model/gltf-binary"})
    http.server.ThreadingHTTPServer(("127.0.0.1", 8765), functools.partial(Handler, directory=str(ROOT))).serve_forever()
