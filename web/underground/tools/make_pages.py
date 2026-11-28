#!/usr/bin/env python3
"""Writes the five tiny index.html shells. Each one loads three.js, the bundled assets, the shared engine and its own room.js."""
import pathlib
ROOT = pathlib.Path(__file__).resolve().parents[2]
ROOMS = {
 'wine-cellar': ('The Wine Cellar', 'The Wine Cellar, lit by a few candles'),
 'dungeon-archive': ('The Dungeon Archive', 'The Dungeon Archive, long and dim'),
 'lantern-nook': ('The Lantern Nook', 'The Lantern Nook'),
 'catacomb': ('The Catacomb Reading Chamber', 'The Catacomb Reading Chamber'),
 'rain-room': ('The Rain Room', 'The Rain Room'),
}
for d, (title, aria) in ROOMS.items():
    rain = '<script src="../underground/ug-audio-rain.js"></script>\n' if d == 'rain-room' else ''
    html = f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>{title}</title>
</head>
<body>
<script src="https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js"></script>
<script src="../underground/ug-kit.js"></script>
<script src="../underground/ug-soundscape.js"></script>
<script src="../underground/ug-assets.js"></script>
<script src="../underground/ug-audio.js"></script>
{rain}<script src="../underground/ambience-classic.js"></script>
<script src="../underground/core.js"></script>
<script src="room.js"></script>
</body>
</html>
'''
    (ROOT / d).mkdir(exist_ok=True)
    (ROOT / d / 'index.html').write_text(html)
print('ok')
