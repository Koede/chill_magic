#!/usr/bin/env python3
"""Re-encode oversized texture JPEGs in assets/textures (they were saved at quality ~100).
Normal maps keep full-resolution colour (4:4:4) so tangent-space detail is not smeared.
Only rewrites a file when it gets at least 20% smaller. Run: python3 scripts/recompress_textures.py [--dry]"""
import io, os, sys
from PIL import Image
dry = '--dry' in sys.argv
root = os.path.join(os.path.dirname(__file__), '..', 'assets', 'textures')
t0 = t1 = n = 0
for d, _, fs in os.walk(root):
    for f in sorted(fs):
        p = os.path.join(d, f)
        if not f.endswith('.jpg') or os.path.getsize(p) < 400_000: continue
        s = os.path.getsize(p); im = Image.open(p); b = io.BytesIO()
        if f.startswith('normal'): im.save(b, 'JPEG', quality=92, subsampling=0, optimize=True, progressive=True)
        else: im.save(b, 'JPEG', quality=90, optimize=True, progressive=True)
        if b.tell() > s * 0.8: continue
        t0 += s; t1 += b.tell(); n += 1
        if not dry: open(p, 'wb').write(b.getvalue())
print(f'{n} files, {t0/1e6:.1f} MB -> {t1/1e6:.1f} MB' + (' (dry run)' if dry else ''))
