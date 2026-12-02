#!/usr/bin/env python3
"""Top-down blueprints of the tower bedroom as it is built in web/bedroom/playable.html
(blueprints rev B: radius 2.25 m, deep bed alcove, study bay, walk-in closet, Sea Bay oriel,
stove inglenook, tavern nook, flat wall stretch, tea table on the rug), plus the bubble den with its skylight
and the blue door. There is no trapdoor and no attic.
Writes docs/blueprints/bedroom_blueprints.html: the base plan plus 13 variants (14 in all).
Plan angles: 0 = right, 90 = near wall (down), -90 = far wall (up), like OPEN{} in the game.
Run: python3 scripts/build_blueprints.py"""
import math, os

R = 2.25          # room radius, m (RAD in playable.html)
WALL = 0.3        # drawn wall thickness
S = 50            # px per metre
OUT = os.path.join(os.path.dirname(__file__), "..", "docs", "blueprints", "bedroom_blueprints.html")

# alcoves from OPEN{} in playable.html: id -> (angle, half-width, depth = back radius - R)
ALC = {"bed": (-90, 1.1, 2.15), "desk": (0, .75, .75), "fire": (180, .65, .95),
       "cup": (90, .8, 1.6), "nook": (219, .72, 1.4)}
ORIEL = (135, .8, .5)       # Sea Bay: window bay, with its seat
DOOR = (45, .42)            # blue door to the library balcony (now set in the bubble den's outer wall)
DEN = (2.04, 2.27, 1.26, 48)  # bubble den: centre x, y, radius, and the angle of the overlap; floor 0.4 m lower

def rect(x0, x1, y0, y1, cls, label=None, size=6):
    s = f'<rect x="{x0*S:.1f}" y="{y0*S:.1f}" width="{(x1-x0)*S:.1f}" height="{(y1-y0)*S:.1f}" class="{cls}"/>'
    if label:
        s += f'<text class="lbl" style="font-size:{size}px" x="{(x0+x1)/2*S:.1f}" y="{(y0+y1)/2*S+2:.1f}" text-anchor="middle">{label}</text>'
    return s

def circ(cx, cy, r, cls, label=None):
    s = f'<circle cx="{cx*S:.1f}" cy="{cy*S:.1f}" r="{r*S:.1f}" class="{cls}"/>'
    if label: s += f'<text class="lbl" x="{cx*S:.1f}" y="{cy*S+2:.1f}" text-anchor="middle">{label}</text>'
    return s

def local(th, body):  # draw in an alcove frame: x' outward from the room centre, y' across
    return f'<g transform="rotate({th})">{body}</g>'

# furnishings that live in an alcove, in its local frame (x' radial, y' across); a = alcove id
def content(kind, a):
    _, hw, d = ALC[a]
    if kind == "bed":      # fixed bed, head to the back wall
        L = min(2.0, d + .1)
        return (rect(R+d-L, R+d, -.75, .75, "bedc", "BED") + rect(R+d-.4, R+d-.1, -.62, -.1, "furn") + rect(R+d-.4, R+d-.1, .1, .62, "furn"))
    if kind == "study":    # cabinet that folds into a desk, stool
        return rect(R+.05, R+.75, -.55, .55, "furn", "DESK", 5) + circ(R-.15, 0, .17, "furn")
    if kind == "stove":    # stove alone in its inglenook (no seating), log basket beside it
        return rect(R+.35, R+.85, -.27, .27, "iron", "STOVE", 5) + rect(R+.4, R+.75, .38, .58, "furn", "LOGS", 3.5) + f'<line x1="{(R+.85)*S:.1f}" y1="0" x2="{(R+.95)*S:.1f}" y2="0" class="ink"/>'
    if kind == "closet":   # walk-in closet: fern wardrobe (no attic above)
        return rect(R+.55, R+1.5, -.7, .7, "furn", "WARDROBE", 5)
    if kind == "tavern":   # tavern nook: small table and benches
        return circ(R+.7, 0, .3, "furn", "TABLE") + rect(R+.4, R+1.0, -.68, -.5, "furn") + rect(R+.4, R+1.0, .5, .68, "furn")
    if kind == "nest":     # reading nest: cushions
        return circ(R+.45, -.25, .28, "furn") + circ(R+.45, .3, .28, "furn") + rect(R+.8, R+d-.05, -.5, .5, "furn", "BOOKS", 5)
    if kind == "music":    # lute stand and a stool
        return circ(R+.5, 0, .14, "iron", "LUTE") + circ(R+.35, .45, .17, "furn")
    return ""

BASE = dict(bed="bed", desk="study", fire="stove", cup="closet", nook="tavern",
            tea=True, rug=(-.9, 0), trap=None, trap_open=False, bed_out=False,
            chairs=[(-1.3, -.9), (-1.3, .9)], seat="SEA BAY SEAT", cushions=True, desk_out=False, ladder=False,
            title="", note="")

# numbered callouts on the main plan, in legend order: (x, y) in metres
LEGEND = [
    ("Bed alcove", "fixed bed 1.9 x 2.1 m, head to the far wall, small window over the headboard, bedside shelves; the bed rolls out for Sleep"),
    ("Study bay", "cabinet that folds down into a desk, stool slides out from under it"),
    ("Stove inglenook", "cast-iron stove with its flue up the wall and a log basket; no seating"),
    ("Walk-in closet", "fern wardrobe, hanging rails and shelves (no attic hatch)"),
    ("Tavern nook", "small table between two benches, for meals"),
    ("Sea Bay", "three-sided oriel window with a cushioned window seat, looking out to sea"),
    ("Flat wall", "straight stretch of wall with a small window"),
    ("Tea table and rug", "round tea table that rises through the rug, cushions round it"),
    ("Juniper", "kneels at the tea table on her cushion"),
    ("Chairs", "two chairs on the hearth side of the tea table"),
    ("Bubble den", "smaller round room overlapping the tower, floor 0.4 m lower, three steps down; den table and cushions"),
    ("Den skylight", "skylight over the bubble den"),
    ("Blue door", "in the den's outer wall; the way in and out, to the library's top balcony"),
    ("Main skylight", "1.0 m skylight at the top of the cone roof, over the middle of the room"),
    ("Gallery above", "ring deck 0.9 m wide, 2.34 m up, books all round (see the second floor plan)"),
]
CALLOUTS = [(0, -3.75), (3.25, -.55), (-3.45, -.75), (-.6, 3.5), (-2.95, -2.55), (-2.35, 2.35), (2.25, -2.15),
            (-.3, .5), (-1.95, -.6), (-.7, 1.3), (3.35, 1.55), (2.6, 2.75), (3.45, 3.25), (.6, .1), (1.35, -1.45)]

def v(title, note="", **o):
    d = dict(BASE); d.update(o); d["title"], d["note"] = title, note or o.get("note", ""); return d

VARIANTS = [
    v("Main plan", callouts=True, note="The chosen layout (was 11): tea set and rug by the stove with Juniper at the table, two chairs on the hearth side, bed in its deep alcove, study bay east, walk-in closet south, tavern nook, Sea Bay seat, and the bubble den with its skylight. No trapdoor: you come and go by the blue door in the den."),
    v("Arrive", "Arriving: you step in through the blue door and up the three steps from the den; the tea table is down.", tea=False),
    v("Sleep", "Game mode Sleep: the bed rolls out of its alcove into the room, skylight open.", bed_out=True, tea=False, chairs=[(-1.3, .9)]),
    v("Read", "Game mode Read: the desk folds down, the rolling ladder hooks on the gallery rail, lamps lowered.", desk_out=True, ladder=True, tea=False),
    v("Tea in the middle", "The old arrangement: tea table and rug in the very middle under the big skylight, one chair by the Sea Bay.", rug=(0, 0), chairs=[(-1.2, 1.2)]),
    v("Study and tavern swap", "Study moves into the south-west alcove, tavern table into the east bay.", desk="tavern", nook="study"),
    v("Closet and nook swap", "Walk-in closet takes the south-west alcove; the south alcove becomes a reading nest.", cup="nest", nook="closet"),
    v("Reading nest", "East bay becomes a reading nest with cushions and books; the study goes to the south alcove.", desk="nest", cup="study"),
    v("Music corner", "The tavern nook becomes a music corner with a lute stand.", nook="music"),
    v("Chairs by the den", "The two chairs turn to face the bubble den steps, for watching the rain through its skylight.", chairs=[(.9, .55), (.35, 1.2)]),
    v("Tea by the Sea Bay", "Tea set and rug slide toward the Sea Bay window seat.", rug=(-.75, .75), chairs=[(-1.4, -.6), (.3, -1.2)]),
    v("Open floor", "Tea table down, no chairs: the whole circle clear for walking.", tea=False, chairs=[]),
    v("Window seat reading", "A rocking chair pulled up to the Sea Bay seat, tea table off to one side.", chairs=[(-.9, 1.5)], rug=(.5, -.7)),
    v("Full house", "Everything out at once: bed, desk, ladder, tea and cushions. A stress test of the floor.", bed_out=True, desk_out=True, ladder=True, rug=(-.9, .6), chairs=[(-1.5, -.6)]),
]

# Second main area ideas: an annex room joined to the round room. Each entry:
# (title, note, wall_th or None, (cx, cy) annex centre, (w, h), items). wall_th = a new doorway cut in the
# round wall at that angle with a short passage to the annex; None = the annex opens off the end of an existing
# alcove (the shared edge is drawn as a door). Items are (dx0, dx1, dy0, dy1, label) from the annex centre, metres.
ANNEX = [
    ("Sun parlour", "Glass-roofed parlour through a new door in the flat wall (north-east): two settees, a low table, plants. For daytime and guests.", -40, (3.75, -3.15), (3.0, 2.6),
     [(-1.3, -.8, -.9, .2, "SETTEE"), (-.2, .3, -.3, .3, "TABLE"), (.6, 1.3, -1.1, -.6, "PLANTS"), (.5, 1.2, .3, 1.1, "SETTEE")]),
    ("Dressing and bath", "Wash room beyond the walk-in closet (south): tub, basin, dressing screen. The closet stays a closet.", "cup", (0, 5.2), (3.0, 2.6),
     [(-1.3, -.2, -1.0, -.3, "TUB"), (.5, 1.2, -1.1, -.4, "BASIN"), (-.6, .6, .5, 1.1, "SCREEN")]),
    ("Studio", "Easel and worktable room beyond the study bay (east): spell-writing and sketching.", "desk", (4.6, 0), (3.2, 3.0),
     [(-1.4, -.5, -1.2, -.4, "WORKTABLE"), (.5, 1.0, .1, .9, "EASEL"), (1.3, 1.5, -1.3, 1.3, "SHELVES")]),
    ("Dining nook", "A small dining room for two beyond the tavern nook (north-west): round table, sideboard, serving hatch.", "nook", (-4.7, -3.1), (3.0, 2.6),
     [(-.45, .45, -.45, .45, "TABLE"), (-1.4, 1.4, -1.2, -.95, "SIDEBOARD"), (1.0, 1.4, .3, 1.0, "HATCH")]),
    ("Library den", "Book-lined den beyond the stove inglenook (west): two armchairs, a lamp, a ladder; the gallery books overflow into it.", "fire", (-4.8, 0), (3.2, 3.0),
     [(-1.4, -.5, -1.3, -.6, "ARMCHAIR"), (-1.4, -.5, .6, 1.3, "ARMCHAIR"), (-1.5, -1.3, -1.4, 1.4, "SHELVES"), (1.2, 1.5, -1.4, 1.4, "SHELVES")]),
    ("Guest loft", "A second small sleeping room through the flat wall (north-east): bed, chest, window seat. For Elenwe or a guest.", -40, (3.75, -3.15), (3.0, 2.6),
     [(-.5, 1.3, -.55, .55, "BED"), (-1.3, -.8, -1.0, -.5, "CHEST"), (-1.3, 1.3, 1.0, 1.25, "WINDOW SEAT")]),
    ("Bubble den, step down", "A smaller round den overlapping the tower circle at the bottom right, as sketched: the two circles merge, with no passage. Its floor is 0.4 m lower, so three steps lead down across the overlap. Cushions along the curve, a low round table, a lamp. Note: the blue door (45 degrees) now opens into the den.", 48, (2.04, 2.27), (0, 1.26),
     [(-.35, .35, -.35, .35, "TABLE"), (-.25, .25, .45, .85, "CUSHION"), (.45, .85, -.25, .25, "CUSHION"), (-.2, .2, -.95, -.6, "LAMP")]),
]

# Which annexes are secret, and how you find them (spoilers; the door is drawn dashed on the plan)
SECRET = {
    "Studio": "Turn the brass inkwell on the desk: the back of the study bay swings open.",
    "Library den": "Pull the red book above the stove: the inglenook bookcase slides aside.",
    "Guest loft": "Behind a loose panel in the flat wall; opens when you trace the wren carving.",
}

def draw_annex(a):
    title, note, via, (cx, cy), (w, h), items = a
    o = [f'<svg viewBox="-235 -235 470 470" xmlns="http://www.w3.org/2000/svg" role="img" aria-label="{title}">',
         '<rect x="-235" y="-235" width="470" height="470" fill="url(#g)"/><g transform="scale(.7)">']
    gaps = [(x[0], math.degrees(math.asin(x[1]/R))) for x in ALC.values()]
    gaps += [(ORIEL[0], math.degrees(math.asin(ORIEL[1]/R))), (DOOR[0], math.degrees(math.asin(DOOR[1]/R)))]
    if not isinstance(via, str): gaps.append((via, 22 if w == 0 else math.degrees(math.asin(.45/R))))
    o.append(circ(0, 0, R+WALL, "wall"))
    for k, (t, hh, dd) in ALC.items(): o.append(local(t, rect(R-.02, R+dd, -hh, hh, "floor")))
    o.append(local(ORIEL[0], rect(R-.02, R+ORIEL[2], -ORIEL[1], ORIEL[1], "floor")))
    if not isinstance(via, str) and w != 0:   # passage from a new wall door to the annex
        L = (0.45 if w == 0 else math.hypot(cx, cy) - R)
        o.append(local(via, rect(R-.02, R+L, -.3, .3, "floor") + f'<path d="M{R*S:.1f} -15 H{(R+L)*S:.1f} M{R*S:.1f} 15 H{(R+L)*S:.1f}" class="wallline"/>' + ("".join(f'<line x1="{(R+.35+k*.3)*S:.1f}" y1="-22" x2="{(R+.35+k*.3)*S:.1f}" y2="22" class="ink" stroke-width="1"/>' for k in range(3)) + f'<text class="lbl" x="{(R+.8)*S:.1f}" y="-27" style="font-size:5px">STEP DOWN -0.4 m</text>' if w == 0 else "")))
    if w == 0:   # round den of radius h overlapping the tower circle, floor stepped down
        o.append(circ(cx, cy, h, 'floor') + circ(cx, cy, h, 'annexwall') + circ(cx, cy, h-.3, 'gal'))
    else:
        o.append(rect(cx-w/2, cx+w/2, cy-h/2, cy+h/2, "floor") + rect(cx-w/2, cx+w/2, cy-h/2, cy+h/2, "annexwall"))
    o.append(circ(0, 0, R, "floor")); o.append(arcs(R, gaps)); o.append(arcs(R+WALL, gaps))
    for k, (t, hh, dd) in ALC.items():
        path = f'M{R*S:.1f} {-hh*S:.1f} H{(R+dd)*S:.1f} V{hh*S:.1f} H{R*S:.1f}'
        if via == k: path = f'M{R*S:.1f} {-hh*S:.1f} H{(R+dd)*S:.1f} M{(R+dd)*S:.1f} {hh*S:.1f} H{R*S:.1f}'   # open end: leads into the annex
        o.append(local(t, f'<path d="{path}" class="wallline"/>'))
    th_, hw_, d_ = ORIEL      # the Sea Bay: three-sided oriel with its window seat
    o.append(local(th_, f'<path d="M{R*S:.1f} {-hw_*S:.1f} L{(R+d_)*S:.1f} {-hw_*.6*S:.1f} V{hw_*.6*S:.1f} L{R*S:.1f} {hw_*S:.1f}" class="wallline"/>'))
    o.append(local(th_, rect(R+.02, R+d_-.02, -hw_*.6, hw_*.6, "furn", "SEA BAY", 5)))
    if isinstance(via, str):   # a door where the alcove meets the annex
        t = ALC[via][0]; end = R + ALC[via][2]
        o.append(local(t, rect(end-.08, end+.08, -.45, .45, "secretdoor" if a[0] in SECRET else "door", "SECRET" if a[0] in SECRET else "DOOR", 4)))
    elif w == 0:   # the den: three steps down across the overlap, and a tapestry across the opening
        st = "".join(f'<line x1="{(R+.02+k*.17)*S:.1f}" y1="-{(.62-k*.08)*S:.1f}" x2="{(R+.02+k*.17)*S:.1f}" y2="{(.62-k*.08)*S:.1f}" class="ink" stroke-width="1"/>' for k in range(3))
        o.append(local(via, st + f'<text class="lbl" x="{(R+.1)*S:.1f}" y="{-.7*S:.1f}" style="font-size:5px">3 STEPS DOWN -0.4 m</text>'))
        o.append(local(via, f'<line x1="{(R-.12)*S:.1f}" y1="-{.7*S:.1f}" x2="{(R-.12)*S:.1f}" y2="{.7*S:.1f}" class="secretdoor"/><text class="lbl" x="{(R-.3)*S:.1f}" y="3" text-anchor="end" style="font-size:5px">TAPESTRY</text>'))
    else:
        o.append(local(via, rect(R-.02, R+WALL, -.45, .45, "secretdoor" if a[0] in SECRET else "door", "SECRET" if a[0] in SECRET else "NEW DOOR", 4)))
    for a_, k in (("bed","bed"),("desk","study"),("fire","stove"),("cup","closet"),("nook","tavern")):
        o.append(local(ALC[a_][0], content(k, a_)))
    o.append(circ(0, 0, .95, "rug")); o.append(circ(0, 0, .33, "furn", "TEA"))
    its = "".join(rect(x0, x1, y0, y1, "newf", lb, 5) for x0, x1, y0, y1, lb in items) if w == 0 else "".join(rect(cx+x0, cx+x1, cy+y0, cy+y1, "newf", lb, 5) for x0, x1, y0, y1, lb in items)
    o.append(f'<g transform="translate({cx*S:.1f} {cy*S:.1f}) rotate(0)">{its}</g>' if w == 0 else its)
    o.append('</g></svg>')
    return "".join(o)

GY = 2.34      # gallery deck height in the game
def draw_gallery():
    """Second story: the ring gallery above the bedroom (deck r 1.35 to 2.25 m at 2.34 m up)."""
    o = ['<svg viewBox="-235 -235 470 470" xmlns="http://www.w3.org/2000/svg" role="img" aria-label="Gallery level">',
         '<rect x="-235" y="-235" width="470" height="470" fill="url(#g)"/>',
         circ(0, 0, R+WALL, "wall"), circ(0, 0, R, "floor"),
         circ(0, 0, 1.35, "void"), circ(0, 0, 1.37, "rail"),
         f'<text class="lbl" x="0" y="-4" text-anchor="middle">OPEN TO ROOM BELOW</text><text class="lbl" x="0" y="6" text-anchor="middle">tea table, skylight above</text>',
         circ(0, 0, .6, "gal")]
    for k in range(64):    # balusters
        a = math.radians(k*360/64); o.append(f'<circle cx="{1.37*S*math.cos(a):.1f}" cy="{1.37*S*math.sin(a):.1f}" r="1" class="ink"/>')
    # book shelves round the wall (ring), broken at the round window over the reading nest (135 deg)
    o.append(f'<path d="M{(R-.21)*S*math.cos(math.radians(150)):.1f} {(R-.21)*S*math.sin(math.radians(150)):.1f} A{(R-.21)*S:.1f} {(R-.21)*S:.1f} 0 1 1 {(R-.21)*S*math.cos(math.radians(120)):.1f} {(R-.21)*S*math.sin(math.radians(120)):.1f}" class="books"/>')
    # reading nest under the round window
    o.append(local(135, rect(R-.7, R-.1, -.55, .55, "furn", "READING NEST", 5) + circ(R-.4, -.25, .2, "furn") + circ(R-.4, .25, .2, "furn")))
    o.append(local(135, rect(R-.02, R+WALL, -.3, .3, "door", "ROUND WINDOW", 4)))
    # the rolling ladder, hooked on the rail, bottom right
    a0, a1 = math.radians(40), math.radians(75)
    o.append(f'<path d="M{1.37*S*math.cos(a0):.1f} {1.37*S*math.sin(a0):.1f} L{(R-.2)*S*math.cos(a1):.1f} {(R-.2)*S*math.sin(a1):.1f}" class="ink" stroke-dasharray="3 2"/><text class="lbl" x="{1.9*S*math.cos(math.radians(55)):.1f}" y="{1.9*S*math.sin(math.radians(55)):.1f}">LADDER</text>')
    # string of lights under the rail
    o.append(circ(0, 0, 1.35, "gal"))
    o.append('<text x="0" y="-%.1f" class="lbl" text-anchor="middle">DECK 0.9 m WIDE, 2.34 m UP</text>' % ((R+WALL+.15)*S))
    o.append('<path d="M-222 -212 l6 -16 l6 16 z" class="ink"/><text x="-216" y="-200" class="lbl" text-anchor="middle">UP</text>')
    o.append('</svg>'); return "".join(o)

def arcs(r, gaps):
    """Circle of radius r drawn as arcs, skipping gaps = [(th_deg, half_deg)]."""
    cuts = sorted(((th - h) % 360, (th + h) % 360) for th, h in gaps)
    pts, out = [], []
    starts = [c[1] for c in cuts]; ends = [c[0] for c in cuts]
    for i, s in enumerate(starts):
        e = ends[(i+1) % len(ends)]
        if e < s: e += 360
        a0, a1 = math.radians(s), math.radians(e)
        out.append(f'<path d="M{r*S*math.cos(a0):.1f} {r*S*math.sin(a0):.1f} A{r*S:.1f} {r*S:.1f} 0 {1 if e-s>180 else 0} 1 {r*S*math.cos(a1):.1f} {r*S*math.sin(a1):.1f}" class="wallline"/>')
    return "".join(out)

def draw(c):
    o = [f'<svg viewBox="-235 -235 470 470" xmlns="http://www.w3.org/2000/svg" role="img" aria-label="{c["title"]}">']
    o.append('<defs><pattern id="g" width="10" height="10" patternUnits="userSpaceOnUse"><path d="M10 0H0V10" class="grid"/></pattern></defs>')
    o.append('<rect x="-235" y="-235" width="470" height="470" fill="url(#g)"/>')
    gaps = [(a[0], math.degrees(math.asin(a[1]/R))) for a in ALC.values()]
    gaps.append((ORIEL[0], math.degrees(math.asin(ORIEL[1]/R))))
    gaps.append((DEN[3], 22))      # the overlap with the bubble den
    dx, dy, dr, dth = DEN
    o.append(circ(0, 0, R+WALL, "wall") + circ(dx, dy, dr+WALL, "wall"))
    for k, (th, hw, d) in ALC.items():
        o.append(local(th, rect(R-.02, R+d, -hw, hw, "floor")))
    o.append(local(ORIEL[0], rect(R-.02, R+ORIEL[2], -ORIEL[1], ORIEL[1], "floor")))
    o.append(circ(dx, dy, dr, "floor") + circ(dx, dy, dr, "annexwall") + circ(dx, dy, dr-.3, "gal"))
    o.append(circ(0, 0, R, "floor"))
    # walls, with the openings left out
    o.append(arcs(R, gaps)); o.append(arcs(R+WALL, gaps))
    for k, (th, hw, d) in ALC.items():
        o.append(local(th, f'<path d="M{(R)*S:.1f} {-hw*S:.1f} H{(R+d)*S:.1f} V{hw*S:.1f} H{R*S:.1f}" class="wallline"/>'))
    th, hw, d = ORIEL
    o.append(local(th, f'<path d="M{R*S:.1f} {-hw*S:.1f} L{(R+d)*S:.1f} {-hw*.6*S:.1f} V{hw*.6*S:.1f} L{R*S:.1f} {hw*S:.1f}" class="wallline"/>'))
    o.append(local(th, rect(R+.02, R+d-.02, -hw*.6, hw*.6, "furn", c["seat"], 5)))
    # bubble den: steps down across the overlap, tapestry, furniture, and the blue door in its outer wall
    st = "".join(f'<line x1="{(R+.02+k*.17)*S:.1f}" y1="-{(.62-k*.08)*S:.1f}" x2="{(R+.02+k*.17)*S:.1f}" y2="{(.62-k*.08)*S:.1f}" class="ink" stroke-width="1"/>' for k in range(3))
    o.append(local(dth, st))
    o.append(f'<g transform="translate({dx*S:.1f} {dy*S:.1f})">' + rect(-.3, .3, -.3, .3, "furn", "DEN TABLE", 4) + circ(-.15, .75, .2, "furn") + circ(.75, -.15, .2, "furn") + circ(.55, .55, .2, "furn")
             + f'<g transform="rotate({dth})">' + rect(dr-.02, dr+WALL, -DOOR[1], DOOR[1], "door", "BLUE DOOR", 4) + '</g></g>')
    o.append(circ(dx, dy, .55, "sky") + f'<text class="lbl" x="{dx*S:.1f}" y="{(dy+.48)*S:.1f}" text-anchor="middle" style="font-size:4.5px;fill:#9fd0ff">SKYLIGHT OVER</text>')
    o.append(f'<text class="lbl" x="{(dx+.1)*S:.1f}" y="{(dy-.55)*S:.1f}" text-anchor="middle" style="font-size:5px">BUBBLE DEN -0.4 m</text>')
    # flat wall stretch and its little window, th = -40
    o.append(local(-40, rect(R-.02, R+WALL, -.7, .7, "flat") + rect(R-.02, R+WALL, -.25, .25, "door")))
    o.append(f'<text class="lbl" transform="rotate(-40) translate({(R+WALL+.05)*S:.1f} 0) rotate(90)" text-anchor="middle" style="font-size:5px">FLAT WALL + WINDOW</text>')
    # gallery ring above (outline only)
    o.append(circ(0, 0, R-.25, "gal"))
    # alcove contents
    for a in ALC:
        o.append(local(ALC[a][0], content(c[a], a)))
    # rug, tea table, cushions
    rx, ry = c["rug"]
    o.append(circ(rx, ry, .95, "rug"))
    if c["tea"]:
        o.append(circ(rx, ry, .33, "furn", "TEA"))
        jx, jy = rx + .76*math.cos(math.radians(205)), ry + .76*math.sin(math.radians(205))   # Juniper kneels at the tea table
        o.append(circ(jx, jy, .2, "person") + f'<text class="lbl" x="{jx*S:.1f}" y="{jy*S+2:.1f}" text-anchor="middle" style="font-size:4.5px;fill:#0d2a4a;font-weight:bold">JUNIPER</text>')
        if c["cushions"]:
            for a in (85, 325):
                o.append(circ(rx + .74*math.cos(math.radians(a)), ry + .74*math.sin(math.radians(a)), .22, "furn"))
    if c["bed_out"]:
        o.append(f'<g transform="translate(0 {-1.15*S}) rotate(0)">' + rect(-.75, .75, -1.0, 1.0, "bedc", "BED (rolled out)") + '</g>')
    if c["desk_out"]:
        o.append(local(0, rect(R-.05, R+.05-.0, -.55, .55, "furn") + rect(R-1.0, R-.1, -.5, .5, "furn", "DESK OUT", 5)))
    if c["ladder"]:
        o.append(f'<path d="M{(R-.25)*S*math.cos(math.radians(160)):.1f} {(R-.25)*S*math.sin(math.radians(160)):.1f} L{(R-.25)*S*math.cos(math.radians(120)):.1f} {(R-.25)*S*math.sin(math.radians(120)):.1f}" class="ink" stroke-dasharray="3 2"/>')
    # trapdoor
    if c["trap"]:
      tx, ty = c["trap"]; a = .35
      o.append(rect(tx-a, tx+a, ty-a, ty+a, "trap" if not c["trap_open"] else "trapopen", "TRAPDOOR" if not c["trap_open"] else "OPEN", 5))
    for (cx, cy) in c["chairs"]:
        o.append(circ(cx, cy, .3, "furn", "CHAIR"))
    if c.get("callouts"):
        # details only the main plan shows: skylight and gallery overhead, windows, door swing, steps, bedside things
        o.append(circ(0, 0, .5, "sky"))
        o.append(local(-90, rect(R+2.15-.1, R+2.15-.02, -.35, .35, "door") + rect(R-.05, R+.25, -1.25, -1.1, "furn") + rect(R-.05, R+.25, 1.1, 1.25, "furn")))  # bed alcove: window at the head, bedside shelves
        o.append(local(135, rect(R+.5-.02, R+.5+.06, -.48, .48, "door")))   # Sea Bay glazing
        for n, (x, y) in enumerate(CALLOUTS, 1):
            o.append(f'<circle cx="{x*S:.1f}" cy="{y*S:.1f}" r="6.5" class="callout"/><text x="{x*S:.1f}" y="{y*S+2.6:.1f}" class="calln" text-anchor="middle">{n}</text>')
    # north arrow (far wall = bed side is "up"), dimension, scale bar
    o.append('<path d="M-222 -212 l6 -16 l6 16 z" class="ink"/><text x="-216" y="-200" class="lbl" text-anchor="middle">UP</text>')
    o.append(f'<line x1="{-R*S}" y1="{4.1*S}" x2="{R*S}" y2="{4.1*S}" class="dim"/><line x1="{-R*S}" y1="{3.95*S}" x2="{-R*S}" y2="{4.25*S}" class="dim"/><line x1="{R*S}" y1="{3.95*S}" x2="{R*S}" y2="{4.25*S}" class="dim"/><text x="0" y="{4.1*S-3}" class="lbl" text-anchor="middle">4.5 m</text>')
    o.append(f'<line x1="150" y1="215" x2="200" y2="215" class="ink"/><text x="175" y="228" class="lbl" text-anchor="middle">1 m</text>')
    o.append('</svg>'); return "".join(o)

def main():
    assert len(VARIANTS) == 14
    main_plan = VARIANTS[0]
    legend = "".join(f"<li><b>{t}</b>: {d}</li>" for t, d in LEGEND)
    hero = f'<section class="hero"><figure><figcaption><b>01. {main_plan["title"]}</b><br><small>{main_plan["note"]}</small></figcaption>{draw(main_plan)}</figure><div class="legend"><h2>Legend</h2><ol>{legend}</ol><p class="key"><span class="sw bedk"></span> bed &nbsp; <span class="sw furk"></span> furniture &nbsp; <span class="sw doork"></span> door or window &nbsp; <span class="sw personk"></span> person &nbsp; dashed blue: skylight or gallery overhead</p></div></section>'
    cards = "".join(f'<figure><figcaption><b>{i:02d}. {c["title"]}</b><br><small>{c["note"]}</small></figcaption>{draw(c)}</figure>' for i, c in enumerate(VARIANTS[1:], 2))
    def annex_card(i, a):
        mark = ' (SECRET)' if a[0] in SECRET else ''
        why = ' <em>Secret: ' + SECRET[a[0]] + '</em>' if a[0] in SECRET else ''
        return f'<figure><figcaption><b>A{i}. {a[0]}{mark}</b><br><small>{a[1]}{why}</small></figcaption>{draw_annex(a)}</figure>'
    annex = "".join(annex_card(i, a) for i, a in enumerate(ANNEX, 1))
    html = f'''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Bedroom blueprints</title><style>
:root{{--bg:#0d2a4a;--ink:#cfe6ff;--line:#6fa8dc;--fill:#143a63;--hi:#ffd479}}
body{{margin:0;padding:16px;background:var(--bg);color:var(--ink);font:14px system-ui,sans-serif}}
h1,h2{{font-weight:600}} p{{max-width:75ch}}
main{{display:grid;grid-template-columns:repeat(auto-fill,minmax(340px,1fr));gap:16px}}
figure{{margin:0;border:1px solid var(--line);padding:8px;background:#0a2240}}
figcaption{{min-height:4.6em;margin-bottom:6px}} svg{{width:100%;height:auto;display:block}}
.grid{{fill:none;stroke:#1f4a78;stroke-width:.5}} .wall{{fill:#17436f;stroke:none}}
.wallline{{fill:none;stroke:var(--ink);stroke-width:2}} .floor{{fill:#0d2f55;stroke:none}}
.rug{{fill:none;stroke:var(--line);stroke-dasharray:4 4}} .gal{{fill:none;stroke:#3f78b0;stroke-dasharray:2 4}}
.furn{{fill:var(--fill);stroke:var(--ink);stroke-width:1.2}} .iron{{fill:#2a2a3a;stroke:var(--ink);stroke-width:1.2}}
.bedc{{fill:#1d4f86;stroke:var(--hi);stroke-width:1.8}} .door{{fill:var(--hi);stroke:var(--ink)}} .flat{{fill:none;stroke:var(--ink);stroke-width:3}}
.trap{{fill:none;stroke:var(--hi);stroke-width:1.2;stroke-dasharray:5 3}} .trapopen{{fill:#06162b;stroke:var(--hi);stroke-width:1.5}}
.annexwall{{fill:none;stroke:var(--ink);stroke-width:2}} .secretdoor{{fill:none;stroke:#ff9fb0;stroke-width:1.5;stroke-dasharray:3 2}} .void{{fill:#081a33;stroke:none}} .rail{{fill:none;stroke:var(--hi);stroke-width:1.2}} .books{{fill:none;stroke:#c79a3e;stroke-width:5;opacity:.7}} .low{{fill:#0a2a4d;stroke:none}} .wallline2{{fill:none;stroke:var(--ink);stroke-width:2}} .person{{fill:#ffb3c7;stroke:var(--ink);stroke-width:1}} .sky{{fill:none;stroke:#9fd0ff;stroke-width:1.2;stroke-dasharray:1 3}} .callout{{fill:var(--hi);stroke:#0d2a4a;stroke-width:1}} .calln{{font:bold 7px monospace;fill:#0d2a4a}} .hero{{display:grid;grid-template-columns:minmax(0,2fr) minmax(260px,1fr);gap:16px;margin-bottom:24px}} @media (max-width:800px){{.hero{{grid-template-columns:1fr}}}} .legend ol{{padding-left:1.4em;line-height:1.5}} .legend li::marker{{color:var(--hi);font-weight:bold}} .sw{{display:inline-block;width:12px;height:12px;vertical-align:middle;border:1px solid var(--ink)}} .bedk{{background:#1d4f86;border-color:var(--hi)}} .furk{{background:var(--fill)}} .doork{{background:var(--hi)}} .personk{{background:#ffb3c7;border-radius:50%}} .newf{{fill:#1d4f86;stroke:var(--hi);stroke-width:1.2}} .lbl{{fill:var(--ink);font:6px monospace}} .ink{{stroke:var(--ink);fill:var(--ink);stroke-width:1.5}} .dim{{stroke:var(--ink);stroke-width:1}}
</style><h1>The bedroom, top-down blueprint</h1>
<p>The round tower room as built in <code>web/bedroom/playable.html</code> (radius 2.25 m, blueprints rev B), with its alcoves: the deep bed alcove (up), study bay, stove inglenook, walk-in closet, tavern nook and the Sea Bay oriel. The bubble den (a smaller round room overlapping the bottom right, open to the room, three steps down) is part of every plan, with a skylight over it and the blue door in its outer wall. Juniper sits at the tea setup. Plan 01 is the main plan, drawn large with a numbered legend; 02 to 14 are variants of it. There is no trapdoor and no attic. Generated by <code>scripts/build_blueprints.py</code>.</p>
{hero}<h2>Variants</h2><main>{cards}</main><h2>Second main area: annex ideas</h2><p>Six ideas for a small second main area joined to the round room through a new doorway. Yellow-outlined pieces are new; the round room is the base plan.</p><main>{annex}</main><h2>Other levels</h2><p>The second floor has its own plan page: <a href="second_floor_plan.html">second floor (gallery)</a>. There is no attic.</p></html>'''
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    open(OUT, "w").write(html); print("wrote", os.path.normpath(OUT))
    style = html.split("<style>")[1].split("</style>")[0]
    defs = '<svg width="0" height="0" style="position:absolute"><defs><pattern id="g" width="10" height="10" patternUnits="userSpaceOnUse"><path d="M10 0H0V10" class="grid"/></pattern></defs></svg>'
    for fname, title, intro, svg in (
        ("second_floor_plan.html", "Second floor plan",
         "The second floor of the bedroom tower: a ring gallery 0.9 m wide, 2.34 m above the bedroom floor, with books all round the wall, a rail and a string of lights. Open in the middle to the room below. Reading nest under the round window; the rolling ladder hooks on the rail. The bubble den is one storey, so it has no second floor. There is no attic: above the gallery is the cone roof and its skylight. Source: <code>web/bedroom/playable.html</code>.", draw_gallery()),):
        page = (f'<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>{title}</title><style>{style} .solo{{max-width:900px}} a{{color:var(--hi)}}</style>'
                f'<h1>{title}</h1><p>{intro}</p><p><a href="bedroom_blueprints.html">Bedroom plans</a> · <a href="second_floor_plan.html">Second floor</a></p>{defs}<figure class="solo">{svg}</figure></html>')
        path = os.path.join(os.path.dirname(OUT), fname)
        open(path, "w").write(page); print("wrote", os.path.normpath(path))

main()
