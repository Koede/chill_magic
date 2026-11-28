# Bulk HDRI skies: licences and sources

All 8 skies are CC0 1.0 Universal.

- Poly Haven pure skies (polyhaven.com): dawn, golden hour, dusk, overcast, storm-clouds (`.hdr`, Radiance RGBE, 1K).
- ambientCG (ambientcg.com): day, night, starry (`.exr`, OpenEXR half float, 1K).

Pulled from the zuujis-cc0 mirror with SHA-256 checks against each repo's `MANIFEST.tsv`.

Notes:
- No storm sky was found on the mirror. `storm-clouds` is a cloudy stand-in, and `overcast` is a grey sky.
- `starry` is NightSkyHDRI003; check it on the preview page to confirm it reads as starry.
- Each sky has a `-fallback.jpg` equirect (1024x512) for browsers without HDR loading. Only `day` is tone-mapped. The others are a plain conversion and may look clipped.
