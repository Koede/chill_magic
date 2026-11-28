#!/usr/bin/env python3
"""Draw the bedroom (round Alcove Gallery, 3.8 m across) as top-down blueprints.

Writes docs/blueprints/bedroom_blueprints.html with the base layout plus 13 variants.
Sizes and props come from docs/rooms/bedroom-alcove-gallery.md. Angles: 0 = east, 90 = south
(screen down), clockwise. Item positions are wall-hugging angles; every variant is a dict of
overrides on the base. Run: python3 scripts/build_blueprints.py
"""
import math, os

R = 1.9  # room radius, metres
S = 100  # px per metre
OUT = os.path.join(os.path.dirname(__file__), "..", "docs", "blueprints", "bedroom_blueprints.html")

# name: (width along wall, depth into room)
SIZES = {"bed": (1.9, 1.0), "fireplace": (0.9, 0.45), "wardrobe": (0.9, 0.5),
         "windowseat": (1.3, 0.45), "table_l": (0.4, 0.4), "table_r": (0.4, 0.4)}
LABEL = {"bed": "BED", "fireplace": "HEARTH", "wardrobe": "WARDROBE", "windowseat": "WINDOW SEAT",
         "table_l": "BST", "table_r": "BST"}

BASE = dict(bed=270, fireplace=0, wardrobe=180, windowseat=90, door=22, trap=(0.0, 0.55),
            chair=(-1.1, 1.0), tea=(1.05, 0.35), rug=(0.0, 0.0), gap=0, alcoves=45)

def v(title, note, **o):
    d = dict(BASE); d.update(o); d["title"] = title; d["note"] = note; return d

VARIANTS = [
    dict(BASE, title="Base layout", note="As written in docs/rooms/bedroom-alcove-gallery.md: bed north, hearth east, window seat south, wardrobe west."),
    v("Hearth bed", "Bed swaps to the east wall, so the fire is at its foot.", bed=0, fireplace=270),
    v("Window bed", "Bed under the window seat's wall; seat moves north.", bed=90, windowseat=270),
    v("Wardrobe wall", "Bed west, wardrobe north: the attic ladder faces the door.", bed=180, wardrobe=270),
    v("Corner nook", "Everything shifted 45 degrees, so the bed sits in an alcove niche.", bed=315, fireplace=45, wardrobe=225, windowseat=135, door=22),
    v("Fire and tea", "Tea table pulled to the hearth; rocking chair beside it.", tea=(1.0, -0.2), chair=(0.75, 0.75)),
    v("Center bed", "Bed floated in the middle, head to the north wall; trapdoor moves east.", bed=270, trap=(1.0, 0.2), tea=(-1.0, 0.5), chair=(-0.9, -0.9), gap=0.55),
    v("Reading end", "Window seat and rocking chair form a reading pair in the south.", windowseat=45, chair=(0.3, 1.0), tea=(-1.0, 0.7)),
    v("Open floor", "Rug and tea table in the middle; furniture hugs the walls.", tea=(0.0, 0.0), chair=(-1.0, 0.9), trap=(0.9, -0.9)),
    v("Alcove sleeper", "Bed rotated to sleep in the north-east alcove niche.", bed=315, fireplace=225, wardrobe=180, windowseat=90, door=22),
    v("Twin chairs", "Chair by the hearth and a second seat at the tea table.", chair=(1.0, -0.8), tea=(-0.95, 0.2), trap=(0.0, 0.9)),
    v("Gallery of books", "Wardrobe moves to the east, hearth to the west; bed stays north.", fireplace=180, wardrobe=0),
    v("Winter nest", "Bed beside the fire, chair and tea tucked close for the cold months.", bed=330, fireplace=0, chair=(0.9, -0.1), tea=(0.35, 0.95), windowseat=90, wardrobe=190),
    v("Rain watch", "Bed faces the window; hearth west; chair at the glass.", bed=60, windowseat=110, fireplace=180, wardrobe=0, door=200, chair=(-0.2, 1.1)),
]

def rot(x, y, a):
    r = math.radians(a); return x*math.cos(r)-y*math.sin(r), x*math.sin(r)+y*math.cos(r)

def wall_item(key, ang, cfg):
    w, d = SIZES[key]
    if key == "bed" and cfg["gap"]:  # floating bed: pulled away from wall
        cx = (R - d/2 - cfg["gap"]) if False else (R - 1.9/2 - 0.0)
    cx, cy = (R - d/2 - 0.05) * math.cos(math.radians(ang)), (R - d/2 - 0.05) * math.sin(math.radians(ang))
    if key == "bed":  # headboard to wall, long axis radial
        w, d = 1.0, 1.9
        rr = R - d/2 - 0.05 - cfg["gap"]
        cx, cy = rr*math.cos(math.radians(ang)), rr*math.sin(math.radians(ang))
    return cx, cy, w, d, ang + 90

def rect(cx, cy, w, h, ang, cls, label=None):
    s = f'<g transform="translate({cx*S:.1f} {cy*S:.1f}) rotate({ang:.1f})"><rect x="{-w*S/2:.1f}" y="{-h*S/2:.1f}" width="{w*S:.1f}" height="{h*S:.1f}" class="{cls}"/>'
    if label: s += f'<text class="lbl" transform="rotate({-ang:.1f})" text-anchor="middle" dy="3">{label}</text>'
    return s + '</g>'

def draw(cfg):
    o = [f'<svg viewBox="-230 -230 460 460" xmlns="http://www.w3.org/2000/svg" role="img" aria-label="{cfg["title"]}">']
    o.append('<defs><pattern id="g" width="10" height="10" patternUnits="userSpaceOnUse"><path d="M10 0H0V10" class="grid"/></pattern></defs>')
    o.append('<rect x="-230" y="-230" width="460" height="460" fill="url(#g)"/>')
    o.append(f'<circle r="{(R+0.2)*S}" class="wallout"/><circle r="{R*S}" class="floor"/>')
    # alcoves
    for a in range(cfg["alcoves"], 360, 90):
        o.append(rect((R+0.1)*math.cos(math.radians(a)), (R+0.1)*math.sin(math.radians(a)), 0.8, 0.5, a+90, "alcove"))
    # rug
    rx, ry = cfg["rug"]; o.append(f'<ellipse cx="{rx*S}" cy="{ry*S}" rx="{0.9*S}" ry="{0.9*S}" class="rug"/>')
    # blue magic door (gap in wall) + round door note
    dx, dy = (R+0.1)*math.cos(math.radians(cfg["door"])), (R+0.1)*math.sin(math.radians(cfg["door"]))
    o.append(rect(dx, dy, 0.5, 0.25, cfg["door"]+90, "door", "MAGIC DOOR"))
    # trapdoor
    tx, ty = cfg["trap"]; o.append(rect(tx, ty, 0.8, 0.8, 0, "trap", "TRAPDOOR"))
    # wall furniture
    for k in ("bed", "fireplace", "wardrobe", "windowseat"):
        cx, cy, w, d, a = wall_item(k, cfg[k], cfg)
        o.append(rect(cx, cy, w, d, a, "bedc" if k == "bed" else "furn", LABEL[k]))
        if k == "bed":
            for side in (-1, 1):
                px, py = rot(side*0.7, -0.55, a-90+90)  # beside the headboard end
                bx = (R-0.3)*math.cos(math.radians(cfg[k]+side*17)); by = (R-0.3)*math.sin(math.radians(cfg[k]+side*17))
                o.append(rect(bx, by, 0.4, 0.4, cfg[k]+90, "furn", "BST"))
    # chair, tea table + stools
    cx, cy = cfg["chair"]; o.append(f'<circle cx="{cx*S}" cy="{cy*S}" r="{0.3*S}" class="furn"/><text class="lbl" x="{cx*S}" y="{cy*S+3}" text-anchor="middle">CHAIR</text>')
    tx, ty = cfg["tea"]; o.append(f'<circle cx="{tx*S}" cy="{ty*S}" r="{0.3*S}" class="furn"/><text class="lbl" x="{tx*S}" y="{ty*S+3}" text-anchor="middle">TEA</text>')
    for sx, sy in ((0.5, 0), (-0.5, 0)):
        o.append(f'<circle cx="{(tx+sx)*S}" cy="{(ty+sy)*S}" r="{0.12*S}" class="furn"/>')
    # north arrow, scale bar, dimension
    o.append(f'<path d="M-205 -190 l8 -22 l8 22 z" class="ink"/><text x="-197" y="-175" class="lbl" text-anchor="middle">N</text>')
    o.append(f'<line x1="-{R*S}" y1="{(R+0.28)*S}" x2="{R*S}" y2="{(R+0.28)*S}" class="dim"/><text x="0" y="{(R+0.28)*S-3}" class="lbl" text-anchor="middle">3.8 m</text>')
    o.append(f'<line x1="130" y1="205" x2="230" y2="205" class="ink"/><text x="180" y="220" class="lbl" text-anchor="middle">1 m</text>')
    o.append('</svg>')
    return "".join(o)

def main():
    assert len(VARIANTS) == 14
    cards = "".join(f'<figure><figcaption><b>{i:02d}. {c["title"]}</b><br><small>{c["note"]}</small></figcaption>{draw(c)}</figure>' for i, c in enumerate(VARIANTS, 1))
    html = f'''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Bedroom blueprints</title><style>
:root{{--bg:#0d2a4a;--ink:#cfe6ff;--line:#6fa8dc;--fill:#143a63;--hi:#ffd479}}
body{{margin:0;padding:16px;background:var(--bg);color:var(--ink);font:14px system-ui,sans-serif}}
h1{{font-weight:600}} p{{max-width:70ch}}
main{{display:grid;grid-template-columns:repeat(auto-fill,minmax(300px,1fr));gap:16px}}
figure{{margin:0;border:1px solid var(--line);padding:8px;background:#0a2240}}
figcaption{{min-height:3.6em;margin-bottom:6px}} svg{{width:100%;height:auto;display:block}}
.grid{{fill:none;stroke:#1f4a78;stroke-width:.5}} .wallout{{fill:none;stroke:var(--ink);stroke-width:6}}
.floor{{fill:#0d2f55;stroke:var(--ink);stroke-width:1.5}} .alcove{{fill:#0d2f55;stroke:var(--ink);stroke-width:1.5}}
.rug{{fill:none;stroke:var(--line);stroke-dasharray:4 4}} .furn{{fill:var(--fill);stroke:var(--ink);stroke-width:1.5}}
.bedc{{fill:#1d4f86;stroke:var(--hi);stroke-width:2}} .door{{fill:var(--hi);stroke:var(--ink)}}
.trap{{fill:none;stroke:var(--hi);stroke-width:1.5;stroke-dasharray:6 3}}
.lbl{{fill:var(--ink);font:7px monospace}} .ink{{stroke:var(--ink);fill:var(--ink);stroke-width:1.5}} .dim{{stroke:var(--ink);stroke-width:1}}
</style><h1>The bedroom: Alcove Gallery, top-down blueprint</h1>
<p>Round room, 3.8 m across, four wall alcoves, in the Wren Tower. Layout 01 is the base from <code>docs/rooms/bedroom-alcove-gallery.md</code>; 02 to 14 are alternative furniture arrangements. Generated by <code>scripts/build_blueprints.py</code>.</p>
<main>{cards}</main></html>'''
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    open(OUT, "w").write(html); print("wrote", os.path.normpath(OUT))
main()
