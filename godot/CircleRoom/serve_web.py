"""Serve the web export (default ../../_web_out) so a browser can play it.

    python serve_web.py [folder] [port]

Open http://localhost:8000 on this computer, or the "On your network" address on a phone on the same wifi.
The export is a single-threaded build, so no special headers are needed; the right content types for .wasm and .pck are set here.
"""
import http.server
import os
import socket
import sys

folder = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..", "_web_out"))
port = int(sys.argv[2]) if len(sys.argv) > 2 else 8000


class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, ".wasm": "application/wasm", ".pck": "application/octet-stream"}

    def __init__(self, *a, **k):
        super().__init__(*a, directory=folder, **k)

    def end_headers(self):
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()


def lan_address():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect(("10.255.255.255", 1))
        return s.getsockname()[0]
    except OSError:
        return None
    finally:
        s.close()


if not os.path.exists(os.path.join(folder, "index.html")):
    sys.exit("No index.html in %s: export first (play_web.bat)." % folder)
print("Serving", folder)
print("  On this computer: http://localhost:%d" % port)
ip = lan_address()
if ip:
    print("  On your network:  http://%s:%d   (phone on the same wifi)" % (ip, port))
http.server.ThreadingHTTPServer(("0.0.0.0", port), Handler).serve_forever()
