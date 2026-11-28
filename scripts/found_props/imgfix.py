"""stdin image bytes -> stdout image bytes. args: maxsize fmt [x0 y0 x1 y1]..."""
import sys, io, json
import numpy as np
from PIL import Image
maxs = int(sys.argv[1]); fmt = sys.argv[2]; rects = json.loads(sys.argv[3]) if len(sys.argv) > 3 else []
im = Image.open(io.BytesIO(sys.stdin.buffer.read()))
mode = im.mode
if rects:
    a = np.array(im.convert("RGBA" if "A" in mode else "RGB")).astype(float)
    h, w = a.shape[:2]
    for x0, y0, x1, y1 in rects:
        X0, X1, Y0, Y1 = int(x0 * w), int(x1 * w), int(y0 * h), int(y1 * h)
        med = np.median(a[Y0:Y1, X0:X1], axis=1, keepdims=True)
        a[Y0:Y1, X0:X1] = med
    im = Image.fromarray(a.clip(0, 255).astype(np.uint8))
if max(im.size) > maxs:
    s = maxs / max(im.size); im = im.resize((max(1, int(im.width * s)), max(1, int(im.height * s))), Image.LANCZOS)
out = io.BytesIO()
if fmt == "auto":
    fmt = "png" if (im.mode in ("RGBA", "LA") and np.array(im.getchannel("A")).min() < 250) else "jpg"
sys.stderr.write(fmt)
if fmt == "png":
    im.save(out, "PNG", optimize=True)
else:
    im.convert("RGB").save(out, "JPEG", quality=88)
sys.stdout.buffer.write(out.getvalue())
