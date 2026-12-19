"""Grand halls (19 Dec 2026, Forest: "this should be a grandiose castle, everything feels so cramped"): a few of the generated
halls are made much bigger than they were drawn, with taller ceilings and wider floors, while the little alcoves and the
undercroft stay low and snug for contrast.

apply(ROOMS) stretches a room's plan: every position (props, lamps, things, windows, door offsets) moves out by (sx, sz) so
the doors still sit on the same walls and nothing is crowded into one corner. Things keep their own size, except long
runners and beams (5 m or more), which grow with the room. H is the new ceiling height.
"""
GRAND = {   # room: (sx, sz, H)
    "portrait-hall": (1.3, 2.2, 7.0),
    "east-hall": (1.3, 2.2, 7.0),
    "pillar-hall": (1.5, 1.5, 6.4),
}


def _door(d, sx, sz):
    d = list(d)
    d[2] = round(d[2] * (sx if d[1] in "ns" else sz), 3)
    return tuple(d)


def _prop(p, sx, sz, h0, h):
    k = p[0]
    p = list(p)
    if k == "furn":
        p[2], p[3] = p[2] * sx, p[3] * sz
        if p[4] >= 5: p[4] *= sx
        if p[5] >= 5: p[5] *= sz
    elif k in ("lamp", "candles", "brazier", "seat", "bell"):
        p[1], p[2] = p[1] * sx, p[2] * sz
    elif k == "pillar":
        p[1], p[2], p[4] = p[1] * sx, p[2] * sz, h
    elif k in ("portrait", "seaview"):
        pass
    else:
        return tuple(p)
    if k == "portrait":
        p[1] = p[1] * sx
    if k == "seaview":
        p[2] = p[2] * sx
    return tuple(p)


def apply(rooms):
    for rid, (sx, sz, H) in GRAND.items():
        r = rooms.get(rid)
        if r is None:
            continue
        h0 = r["H"]
        r["W"], r["D"], r["H"] = round(r["W"] * sx, 3), round(r["D"] * sz, 3), H
        r["doors"] = [_door(d, sx, sz) for d in r["doors"]]
        r["props"] = [_prop(p, sx, sz, h0, H) for p in r["props"]]
        r["windows"] = [(w[0], w[1] * (sx if w[0] in "ns" else sz)) + tuple(w[2:]) for w in r.get("windows", [])]
        r["things"] = [(t[0] * sx, t[1], t[2] * sz) + tuple(t[3:]) for t in r["things"]]
        if "deco" in r:
            out = []
            for d in r["deco"]:
                if d[0] == "ribs":
                    d = (d[0], d[1], H - 1.1) + tuple(d[3:])
                elif d[0] == "banners":
                    d = (d[0], [(b[0], b[1] * (sx if b[0] in "ns" else sz)) + tuple(b[2:]) for b in d[1]], d[2] * H / h0, d[3] * H / h0) + tuple(d[4:])
                out.append(d)
            r["deco"] = out
