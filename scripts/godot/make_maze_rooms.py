#!/usr/bin/env python3
"""The castle's labyrinth rooms (design bible 4, 'The labyrinth'; row 82): open-sky courts, the cloister walk, the west
corridor, the lantern alcoves and the Moonwell Pavilion on the roof. Each is written in the same format as
scripts/godot/export_rooms.py and make_simple_rooms.py: model/wings/<id>.glb + .json and scenes/wings/<id>.tscn, and the
room and its doors are merged into data/castle.json (rooms[id], keys 'maze': true). wing.gd, wing_walk.gd and castle.gd
load them exactly as they load the Entrance Hall. Edit ROOMS below and re-run:

    python3 scripts/godot/make_maze_rooms.py

Metres. A room's own coordinates: x east, z south, origin at its north-west corner. 'at' is where it sits on the castle plan
(the blueprint: x east, z south, origin the castle's north-west corner)."""
import json, math, pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import make_simple_rooms as M
import vistas      # milestone 2 (FWI-331): the arches, open windows and landmarks

GAME = pathlib.Path(__file__).resolve().parents[2] / "godot/CircleRoom"
OUT = GAME / "model/wings"
CELL = 0.08
hexc = M.hexc


class G(M.Glb):
    def mat(self, rgb, name="", emit=None, rough=0.85):
        key = (tuple(rgb), name, tuple(emit) if emit else None, rough)
        if key not in self.matidx:
            self.matidx[key] = len(self.mats)
            m = {"pbrMetallicRoughness": {"baseColorFactor": list(rgb) + [1.0], "metallicFactor": 0.0, "roughnessFactor": rough}}
            if name:
                m["name"] = name
            if emit:
                m["emissiveFactor"] = list(emit)
            self.mats.append(m)
        return self.matidx[key]

    def _mesh(self, name, pos, nor, idx, rgb, t, mname="", emit=None, rough=0.85):
        def add(data, target, ctype, count, typ, mn=None, mx=None):
            while len(self.bufs) % 4:
                self.bufs.append(0)
            self.views.append({"buffer": 0, "byteOffset": len(self.bufs), "byteLength": len(data), "target": target})
            self.bufs += data
            a = {"bufferView": len(self.views) - 1, "componentType": ctype, "count": count, "type": typ}
            if mn:
                a["min"], a["max"] = mn, mx
            self.accs.append(a)
            return len(self.accs) - 1
        import struct
        pa = add(b"".join(struct.pack("<3f", *p) for p in pos), 34962, 5126, len(pos), "VEC3",
                 [min(p[i] for p in pos) for i in range(3)], [max(p[i] for p in pos) for i in range(3)])
        na = add(b"".join(struct.pack("<3f", *p) for p in nor), 34962, 5126, len(nor), "VEC3")
        ia = add(b"".join(struct.pack("<I", i) for i in idx), 34963, 5125, len(idx), "SCALAR")
        self.meshes.append({"primitives": [{"attributes": {"POSITION": pa, "NORMAL": na}, "indices": ia,
                                            "material": self.mat(rgb, mname, emit, rough)}]})
        self.nodes.append({"name": name, "mesh": len(self.meshes) - 1, "translation": list(t)})

    def box(self, name, cx, cy, cz, w, h, d, rgb, mname="", emit=None, rough=0.85):
        hx, hy, hz = w / 2, h / 2, d / 2
        faces = [((1, 0, 0), [(hx, -hy, hz), (hx, -hy, -hz), (hx, hy, -hz), (hx, hy, hz)]),
                 ((-1, 0, 0), [(-hx, -hy, -hz), (-hx, -hy, hz), (-hx, hy, hz), (-hx, hy, -hz)]),
                 ((0, 1, 0), [(-hx, hy, hz), (hx, hy, hz), (hx, hy, -hz), (-hx, hy, -hz)]),
                 ((0, -1, 0), [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz)]),
                 ((0, 0, 1), [(-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)]),
                 ((0, 0, -1), [(hx, -hy, -hz), (-hx, -hy, -hz), (-hx, hy, -hz), (hx, hy, -hz)])]
        pos, nor, idx = [], [], []
        for n, vs in faces:
            b = len(pos)
            pos += vs
            nor += [n] * 4
            idx += [b, b + 1, b + 2, b, b + 2, b + 3]
        self._mesh(name, pos, nor, idx, rgb, (cx, cy, cz), mname, emit, rough)

    def cyl(self, name, cx, y0, cz, r, h, rgb, mname="", emit=None, sides=20, r_top=None, rough=0.85):
        rt = r if r_top is None else r_top
        pos, nor, idx = [], [], []
        for k in range(sides + 1):
            a = 2 * math.pi * k / sides
            c, s = math.cos(a), math.sin(a)
            pos += [(r * c, 0, r * s), (rt * c, h, rt * s)]
            nor += [(c, 0, s)] * 2
        for k in range(sides):
            b = 2 * k
            idx += [b, b + 2, b + 1, b + 1, b + 2, b + 3]
        t0 = len(pos)
        pos.append((0, h, 0))
        nor.append((0, 1, 0))
        for k in range(sides + 1):
            a = 2 * math.pi * k / sides
            pos.append((rt * math.cos(a), h, rt * math.sin(a)))
            nor.append((0, 1, 0))
        for k in range(sides):
            idx += [t0, t0 + 2 + k, t0 + 1 + k]
        self._mesh(name, pos, nor, idx, rgb, (cx, y0, cz), mname, emit, rough)

    def ball(self, name, cx, cy, cz, r, rgb, mname="", emit=None, ry=None, seg=14, rough=0.85):
        ry = ry or r
        pos, nor, idx = [], [], []
        for i in range(seg + 1):
            v = math.pi * i / seg
            for k in range(seg + 1):
                a = 2 * math.pi * k / seg
                n = (math.sin(v) * math.cos(a), math.cos(v), math.sin(v) * math.sin(a))
                pos.append((n[0] * r, n[1] * ry, n[2] * r))
                nor.append(n)
        for i in range(seg):
            for k in range(seg):
                a = i * (seg + 1) + k
                idx += [a, a + 1, a + seg + 1, a + 1, a + seg + 2, a + seg + 1]
        self._mesh(name, pos, nor, idx, rgb, (cx, cy, cz), mname, emit, rough)

    def tube(self, name, pts, r, rgb, mname="", emit=None, sides=6, closed=False, rough=0.85):
        """A round bar of radius r along the points (room metres); closed joins the last point back to the first."""
        n = len(pts)
        def sub(a, b): return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
        def cross(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
        def unit(a):
            l = math.sqrt(sum(c * c for c in a)) or 1.0
            return (a[0] / l, a[1] / l, a[2] / l)
        pos, nor, idx = [], [], []
        for i in range(n):
            a = pts[(i - 1) % n] if (closed or i > 0) else pts[i]
            b = pts[(i + 1) % n] if (closed or i < n - 1) else pts[i]
            t = unit(sub(b, a))
            up = (0, 1, 0) if abs(t[1]) < 0.9 else (1, 0, 0)
            u = unit(cross(t, up))
            v = cross(u, t)
            for k in range(sides):
                ang = 2 * math.pi * k / sides
                d = (u[0] * math.cos(ang) + v[0] * math.sin(ang), u[1] * math.cos(ang) + v[1] * math.sin(ang), u[2] * math.cos(ang) + v[2] * math.sin(ang))
                pos.append((pts[i][0] + d[0] * r, pts[i][1] + d[1] * r, pts[i][2] + d[2] * r))
                nor.append(d)
        segs = n if closed else n - 1
        for i in range(segs):
            j = (i + 1) % n
            for k in range(sides):
                a, b = i * sides + k, i * sides + (k + 1) % sides
                c, d = j * sides + k, j * sides + (k + 1) % sides
                idx += [a, c, b, b, c, d]
        self._mesh(name, pos, nor, idx, rgb, (0, 0, 0), mname, emit, rough)

    def annulus(self, name, cx, y0, cz, r_in, r_out, h, rgb, mname="", emit=None, sides=36, rough=0.85):
        """A ring of stone: outer face, inner face and top (a pool's kerb, a beam on columns)."""
        pos, nor, idx = [], [], []
        for k in range(sides + 1):
            a = 2 * math.pi * k / sides
            c, s = math.cos(a), math.sin(a)
            pos += [(r_out * c, 0, r_out * s), (r_out * c, h, r_out * s)]
            nor += [(c, 0, s)] * 2
            pos += [(r_in * c, 0, r_in * s), (r_in * c, h, r_in * s)]
            nor += [(-c, 0, -s)] * 2
            pos += [(r_out * c, h, r_out * s), (r_in * c, h, r_in * s)]
            nor += [(0, 1, 0)] * 2
        for k in range(sides):
            b, e = 6 * k, 6 * (k + 1)
            idx += [b, e, b + 1, b + 1, e, e + 1]
            idx += [b + 2, b + 3, e + 2, b + 3, e + 3, e + 2]
            idx += [b + 4, e + 4, b + 5, b + 5, e + 4, e + 5]
        self._mesh(name, pos, nor, idx, rgb, (cx, y0, cz), mname, emit, rough)

    def holed_wall(self, name, wall, W, D, H, T, holes, rgb, mname="", rough=0.85, sill_rgb=None, sill_mname=""):
        """A wall like the solid box (outside the room, -T to 0; n/s ones W+2T long) with openings cut through it:
        holes [{x (middle, room x on n/s, z on w/e), w, sill, top, arch}]. Both faces, the soffits and jambs between them (the
        opening reads as deep stone), the ends and the top. A port of castle.gd Castle.wall(); an arch's head is a half round.
        An opening down to the floor (sill 0) gets a worn stone threshold, threshold_<wall> (sill_rgb, else the wall's colour):
        a slab flush with the floor (top at y 0, as n_floor), jamb to jamb and the wall's whole depth T, so the floor runs on
        through the opening; two rooms back to back each lay their own T and the gap between them is floored all through."""
        P = {"n": lambda u, y, v: (u, y, -v), "s": lambda u, y, v: (u, y, D + v),
             "w": lambda u, y, v: (-v, y, u), "e": lambda u, y, v: (W + v, y, u)}[wall]
        into = {"n": (0, 0, 1), "s": (0, 0, -1), "w": (1, 0, 0), "e": (-1, 0, 0)}[wall]
        along = (1, 0, 0) if wall in "ns" else (0, 0, 1)
        u0, u1 = (-T, W + T) if wall in "ns" else (0.0, D)
        def head(o, u):
            if not o.get("arch", True):
                return o["top"]
            r = min(o["w"] / 2, o["top"] - o["sill"])
            t = max(-1.0, min(1.0, (u - o["x"]) / (o["w"] / 2)))
            return o["top"] - r + math.sqrt(max(0.0, 1 - t * t)) * r
        cuts = {u0, u1}
        for o in holes:
            for k in range(ARCH_SEG + 1):
                cuts.add(min(u1, max(u0, o["x"] - o["w"] / 2 + o["w"] * (0.5 - 0.5 * math.cos(math.pi * k / ARCH_SEG)))))
        cuts = sorted(cuts)
        pos, nor, idx = [], [], []
        def quad(a, b, c, d, n, ns=None):      # ns: a normal for each corner (a smooth soffit), else n flat
            e1, e2 = [b[i] - a[i] for i in range(3)], [c[i] - a[i] for i in range(3)]
            cr = (e1[1] * e2[2] - e1[2] * e2[1], e1[2] * e2[0] - e1[0] * e2[2], e1[0] * e2[1] - e1[1] * e2[0])
            k = len(pos)
            pos.extend([a, b, c, d])
            nor.extend(ns or [n] * 4)
            if sum(cr[i] * n[i] for i in range(3)) >= 0:      # glTF faces are counter-clockwise from the front
                idx.extend([k, k + 1, k + 2, k, k + 2, k + 3])
            else:
                idx.extend([k, k + 2, k + 1, k, k + 3, k + 2])
        out = tuple(-c for c in into)
        def soffit_n(o, u, y):          # a head's normal points down at the opening's middle, smooth round the curve
            r = min(o["w"] / 2, o["top"] - o["sill"])
            if not o.get("arch", True) or y < o["top"] - r - 1e-6:
                return (0, -1, 0)
            du, dy = o["x"] - u, (o["top"] - r) - y
            ln = math.hypot(du, dy) or 1.0
            return tuple(along[i] * du / ln + (dy / ln if i == 1 else 0) for i in range(3))
        for a, b in zip(cuts, cuts[1:]):
            if b - a < 1e-4:
                continue
            m = (a + b) / 2
            hole = next((o for o in holes if o["x"] - o["w"] / 2 < m < o["x"] + o["w"] / 2), None)
            for v, n in ((0.0, into), (T, out)):
                if hole is None:
                    quad(P(a, 0, v), P(b, 0, v), P(b, H, v), P(a, H, v), n)
                    continue
                if hole["sill"] > 0.001:
                    quad(P(a, 0, v), P(b, 0, v), P(b, hole["sill"], v), P(a, hole["sill"], v), n)
                quad(P(a, head(hole, a), v), P(b, head(hole, b), v), P(b, H, v), P(a, H, v), n)
            if hole is not None:
                ya, yb = head(hole, a), head(hole, b)
                na, nb = soffit_n(hole, a, ya), soffit_n(hole, b, yb)
                quad(P(a, ya, 0), P(b, yb, 0), P(b, yb, T), P(a, ya, T), tuple(na[i] + nb[i] for i in range(3)), [na, nb, nb, na])
                if hole["sill"] > 0.001:
                    quad(P(a, hole["sill"], 0), P(b, hole["sill"], 0), P(b, hole["sill"], T), P(a, hole["sill"], T), (0, 1, 0))
        for o in holes:          # the jambs, facing into the opening
            for s in (-1, 1):
                u = o["x"] + s * o["w"] / 2
                y = head(o, u)
                quad(P(u, o["sill"], 0), P(u, y, 0), P(u, y, T), P(u, o["sill"], T), tuple(-s * c for c in along))
        for u, s in ((u0, -1), (u1, 1)):      # the ends and the top
            quad(P(u, 0, 0), P(u, H, 0), P(u, H, T), P(u, 0, T), tuple(s * c for c in along))
        quad(P(u0, H, 0), P(u1, H, 0), P(u1, H, T), P(u0, H, T), (0, 1, 0))
        self._mesh(name, pos, nor, idx, rgb, (0, 0, 0), mname, rough=rough)
        k = 0
        for o in holes:
            if o["sill"] > 0.001:
                continue
            k += 1
            c = P(o["x"], -0.05, T / 2)
            w, d = (o["w"], T) if wall in "ns" else (T, o["w"])
            self.box("threshold_" + wall + ("" if k == 1 else "_%d" % k), c[0], c[1], c[2], w, 0.1, d, sill_rgb or rgb, sill_mname, rough=0.9)


ARCH_SEG = 24        # sides to an arch's head, as castle.gd SEG: the art identity's rounded things


def wall_pt(wall, a, W, D):
    """(u across the wall as the viewer sees it, y, off out from the wall) -> room x, y, z. Viewer stands in the room facing the wall."""
    def f(u, y, off):
        if wall == "n": return (a + u, y, off)
        if wall == "s": return (a - u, y, D - off)
        if wall == "w": return (off, y, a - u)
        return (W - off, y, a + u)
    return f


def wbox(g, name, wall, pt, u, y, w, h, off, th, rgb, mname="", emit=None, rough=0.85):
    x, yy, z = pt(u, y, off)
    if wall in "ns":
        g.box(name, x, yy, z, w, h, th, rgb, mname, emit, rough)
    else:
        g.box(name, x, yy, z, th, h, w, rgb, mname, emit, rough)


def dial(g, wall, pt, u, y, r, off, hour_deg, min_deg, face="#e8dcc0", ink="#2a2018", brass="#b08a38", ticks=True):
    """A round clock face on a wall: cream dial, brass rim, twelve ticks, hour and minute hands, a boss."""
    hexc_ = hexc
    wbox(g, "dial", wall, pt, u, y, 2 * r, 2 * r, off, 0.05, hexc_(face), rough=0.6)
    ring = [pt(u + r * math.sin(math.radians(a)), y + r * math.cos(math.radians(a)), off + 0.04) for a in range(0, 360, 15)]
    g.tube("dialrim", ring, max(0.018, r * 0.035), hexc_(brass), closed=True, sides=5, rough=0.4)
    if ticks:
        for k in range(12):
            a = math.radians(k * 30)
            r0, r1 = r * (0.78 if k % 3 == 0 else 0.84), r * 0.92
            g.tube("tick", [pt(u + r0 * math.sin(a), y + r0 * math.cos(a), off + 0.04), pt(u + r1 * math.sin(a), y + r1 * math.cos(a), off + 0.04)],
                   max(0.012, r * 0.022), hexc_(ink), sides=4)
    for ang, ln, th in ((hour_deg, r * 0.5, r * 0.05), (min_deg, r * 0.78, r * 0.035)):
        a = math.radians(ang)
        g.tube("hand", [pt(u, y, off + 0.06), pt(u + ln * math.sin(a), y + ln * math.cos(a), off + 0.06)], max(0.014, th), hexc_(ink), sides=4)
    bx, by, bz = pt(u, y, off + 0.07)
    g.ball("dialboss", bx, by, bz, max(0.03, r * 0.07), hexc_(brass), seg=8, rough=0.4)


WARM = [1.0, 0.62, 0.28]
STONE = "#a89c88"
PALE = "#d8d0bc"
MOSS = "#5f7a45"
TIMBER = "#6d4e30"
# wall -> (x or z of the door's wall plane, facing degrees, yaw to stand in the room looking in)
def door_place(r, wall, along):
    W, D = r["W"], r["D"]
    if wall == "n":
        return dict(build=[round(along, 2), 0.0, 0.03, 0], arrive=[round(along, 2), 1.3, 3.1416, 0], pos=[along, 1.2, 0.2])
    if wall == "s":
        return dict(build=[round(along, 2), 0.0, round(D - 0.03, 2), 180], arrive=[round(along, 2), round(D - 1.3, 2), 0.0, 0], pos=[along, 1.2, D - 0.2])
    if wall == "w":
        return dict(build=[0.03, 0.0, round(along, 2), 90], arrive=[1.3, round(along, 2), -1.5708, 0], pos=[0.2, 1.2, along])
    return dict(build=[round(W - 0.03, 2), 0.0, round(along, 2), -90], arrive=[round(W - 1.3, 2), round(along, 2), 1.5708, 0], pos=[W - 0.2, 1.2, along])


# ---------------------------------------------------------------- the rooms
# door: (key, wall, along, thing words, to 'room/door' or None, label, sign, closed line)
# prop: (kind, ...) see build()
ROOMS = {
 "fountain-court": dict(title="The Fountain Court", kind="court", W=12, D=11, H=7.5, at=[86, 0, 46],
  where="Inside the castle's L, between the Library and the Cloister Walk",
  intro="An open court of grey stone under the sky, with an old fountain murmuring in the middle and lit windows all round.",
  floor="#8d8678", wall="#a89c88",
  doors=[("library", "w", 4.7, "go in to the Library", "library/court", "go in to the Library", "The Library"),
         ("tree", "e", 5.2, "go through to the Tree Court", "tree-court/fountain", "go through to the Tree Court", "The Tree Court"),
         ("alcoves", "n", 7.0, "go up into the Lantern Alcoves", "lantern-alcoves/fountain", "go up into the Lantern Alcoves", "The Lantern Alcoves"),
         ("cloister", "s", 7.2, "go down to the Cloister Walk", "cloister-walk/fountain", "go down to the Cloister Walk", "The Cloister Walk")],
  props=[("fountain", 6, 5.5, 1.7), ("bench", 6, 2.1, 2.2, 0), ("bench", 6, 8.9, 2.2, 0), ("bench", 2.3, 5.5, 2.2, 90), ("bench", 9.7, 5.5, 2.2, 90),
         ("planter", 1.0, 1.0), ("planter", 11.0, 1.0), ("planter", 1.0, 10.0), ("planter", 11.0, 10.0), ("lamp", 4.2, 2.3), ("lamp", 10.2, 8.7), ("lamp", 7.8, 2.3), ("lamp", 4.2, 8.7)],
  # (the south-east lamp stood at x 7.8, right in front of the cloister arch at 7.2: moved to 10.2, matching the one at 4.2)
  windows=[("w", 2.0, 3.4), ("e", 2.0, 3.4), ("n", 2.5, 3.0), ("s", 2.5, 3.0), ("n", 10.0, 3.0), ("s", 10.5, 3.0)],
  things=[(6, 1.0, 5.5, "trail a hand in the fountain", "Cold, clean water. Under it lie coins as old as the castle, and one that is very new.", "A coin of your own, wished into the Fountain Court"),
          (6, 0.8, 2.1, "sit a moment on the bench", "You sit. The fountain talks to itself, the lit windows look down kindly, and nobody needs you for anything.", None)]),
 "tree-court": dict(title="The Tree Court", kind="court", W=11, D=11, H=7.0, at=[104, 0, 46],
  where="East of the Fountain Court, above the Cloister Walk",
  intro="A small court that is mostly tree: an ancient yew, older than the walls round it, with a bench all the way round its trunk.",
  floor="#8d8678", wall="#a89c88",
  doors=[("fountain", "w", 5.2, "go through to the Fountain Court", "fountain-court/tree", "go through to the Fountain Court", "The Fountain Court"),
         ("cloister", "s", 5.2, "go down to the Cloister Walk", "cloister-walk/tree", "go down to the Cloister Walk", "The Cloister Walk"),
         ("garden", "e", 5.2, "go out to the Overgrown Garden", "garden/court", "go out to the Overgrown Garden", "The Overgrown Garden"),
         ("north", "n", 2.2, "go up the north steps", "apiary-court/south", "go up the north steps", "The Apiary Court")],
  props=[("tree", 5.5, 5.5, 0.7), ("ringbench", 5.5, 5.5, 1.5), ("planter", 1.0, 1.0), ("planter", 10.0, 10.0), ("planter", 10.0, 1.0), ("lamp", 8.4, 3.0), ("lamp", 2.6, 8.0), ("lamp", 8.4, 8.0), ("lamp", 2.6, 3.0)],
  windows=[("w", 8.0, 3.0), ("e", 8.5, 3.0), ("s", 2.0, 3.0), ("n", 8.5, 3.0)],
  things=[(5.5, 1.3, 4.7, "put a hand on the old yew", "The bark is warm, which bark should not be. Carved low down, worn almost smooth: three sets of initials. I.M., A.W., C.S.", "The founders' initials, carved low on the Tree Court yew"),
          (5.5, 0.7, 7.3, "sit on the ring bench", "You sit with your back to the yew. Leaves tick down now and then, and the court is so quiet you can hear the sea.", None)]),
 "apiary-court": dict(title="The Apiary Court", kind="court", W=12, D=10, H=6.5, at=[96, 0, 14],
  where="North of the Tree Court, behind the Founders' Chapel",
  intro="A sheltered court of lavender and white hives, humming quietly in the sun. The bees mind their own business and so should you.",
  floor="#8d8678", wall="#a89c88",
  doors=[("founders", "w", 5.2, "go through to the Founders' Court", "founders-court/east", "go through to the Founders' Court", "The Founders' Court"),
         ("south", "s", 10.0, "go down the steps", "tree-court/north", "go down the steps", "The Tree Court"),
         ("gate", "e", 5.0, "try the north garden gate", None, "", "The North Garden Gate", "The north garden gate is chained. Tobiah has the key, and Tobiah is somewhere in the garden, humming.")],
  props=[("hive", 3.0, 2.0), ("hive", 5.0, 2.0), ("hive", 7.0, 2.0), ("hive", 9.5, 2.0), ("lavender", 3.5, 6.8, 5), ("lavender", 8.5, 6.2, 4), ("bench", 6.0, 4.7, 2.0, 0), ("planter", 1.0, 1.0), ("planter", 11.0, 9.0), ("lamp", 2.0, 8.5), ("lamp", 10.0, 2.0)],
  windows=[("n", 6.0, 3.0), ("e", 2.0, 2.4)],
  things=[(6.0, 1.0, 2.0, "listen to the hives", "A deep warm hum, all one note. Somebody has chalked on a hive: 'Do not tell them the news. They get excited.'", "A sleepy hive that hums when you talk to it"),
          (6.0, 0.7, 4.7, "sit on the bench", "Lavender, bees, warm stone. You could stay here until it is dark and nobody would mind.", None)]),
 "cloister-walk": dict(title="The Cloister Walk", kind="halls", W=30, D=3.2, H=3.8, at=[82, 0, 62],
  where="Ground floor, the east wing, up from the Lamp Alcove, under the courts",
  intro="A long vaulted walk of pale stone, lit by lanterns, with deep window seats and doors off it on both sides.",
  floor="#9a9285", wall="#c9bfa8",
  doors=[("hall", "w", 1.6, "go down to the Lamp Alcove", "lamp-alcove/cloister", "go down to the Lamp Alcove", "The Lamp Alcove"),
         ("fountain", "n", 6.2, "go up to the Fountain Court", "fountain-court/cloister", "go up to the Fountain Court", "The Fountain Court"),
         ("tree", "n", 27.2, "go up to the Tree Court", "tree-court/cloister", "go up to the Tree Court", "The Tree Court"),
         ("star", "e", 1.6, "climb the Star Tower", "observatory/stair", "climb the Star Tower", "The Star Tower"),
         ("common", "s", 15.0, "knock at the Common Room", None, "", "The Common Room", "Warm light under the door, and laughter, and nobody answers. The Common Room keeps its own hours."),
],
  props=[("seat", 7.0, 3.2, 2.2, 180), ("seat", 22.0, 3.2, 2.2, 180), ("lamp", 3.4, 1.6), ("lamp", 12, 1.6), ("lamp", 18, 1.6), ("lamp", 24, 1.6)],
  windows=[("n", 2.8, 1.4), ("n", 19.5, 1.4), ("s", 8.0, 1.4), ("s", 24.0, 1.4)],      # (the fountain arch at 6.2 lines up with the court's;
  # its lantern hung at x 6, right in the arch's face, a lit ball cut off by the arch head (Forest, 11 Dec): moved to 3.4)
  things=[(7.0, 1.0, 2.7, "sit in the window seat", "A deep seat in the thickness of the wall. Through the little window, the courts, and the stars over them.", None),
          (22.0, 1.0, 2.7, "read what is scratched in the seat", "Scratched into the stone, very small: 'If you are lost, keep the courts on your left.' Underneath, in another hand: 'Or don't. It is nicer lost.'", "A note scratched in a cloister window seat")]),
 "west-corridor": dict(title="The West Corridor", kind="halls", W=40, D=2.4, H=3.4, at=[14, 0, 50],
  where="Ground floor, the west wing, from the Library to the Glass Tower",
  intro="A crooked corridor that jinks round the old wing walls, with alcoves where you can sit and look at the sea.",
  floor="#7a5a3c", wall="#b8a98a",
  doors=[("glass", "w", 1.2, "go through to the Glass Tower", "potion-lab/corridor", "go through to the Glass Tower", "The Glass Tower"),
         ("orchard", "n", 7.5, "go out to the Orchard Court", "orchard-court/south", "go out to the Orchard Court", "The Orchard Court"),
         ("alcove", "s", 24.0, "go down the back steps to the Candle Alcove", "candle-alcove/corridor", "go down to the Candle Alcove", "The Candle Alcove"),
         ("herbology", "n", 17.0, "try the Herbology door", None, "", "Herbology", "Herbology is locked. It smells of earth and drying leaves."),
         ("library", "e", 1.2, "go through to the Library", "library/west", "go through to the Library", "The Library")],
  props=[("seat", 12.0, 2.4, 2.0, 180), ("seat", 31.0, 0.0, 2.0, 0), ("lamp", 5, 1.2), ("lamp", 11, 1.2), ("lamp", 20, 1.2), ("lamp", 29, 1.2), ("lamp", 35, 1.2)],
  windows=[("s", 6.0, 1.2), ("s", 18.5, 1.2), ("s", 29.0, 1.2), ("s", 35.0, 1.2)],
  things=[(12.0, 1.0, 1.9, "sit in the sea alcove", "The window is a slit of grey sea and white gulls. The seat is just long enough to curl up on, which is clearly what it is for.", None),
          (31.0, 1.2, 0.5, "look at the map in the alcove", "An old map of the castle, inked by a student. Most of it is arrows, crossed out, and a note: 'the corridors MOVE. I am sure of it.'", "A student's map: 'the corridors MOVE'")]),
 "lantern-alcoves": dict(title="The Lantern Alcoves", kind="halls", W=44, D=2.4, H=3.0, at=[49.5, 0, 39],
  where="Behind the Library's north wall, from the Herb Garth to the Fountain Court",
  intro="A narrow passage that turns and turns again, with a little arched alcove at every corner: a lantern, a cushioned seat, a window.",
  floor="#6d4e30", wall="#b0a080",
  doors=[("west", "w", 1.2, "go down the back stair", "herb-garth/west", "go down the back stair", "The Herb Garth"),
         ("fountain", "e", 1.2, "go down to the Fountain Court", "fountain-court/alcoves", "go down to the Fountain Court", "The Fountain Court"),
         ("founders", "n", 22.0, "climb the Founders' stair", "founders-court/south", "climb the Founders' stair", "The Founders' Court")],
  props=[("seat", 7.0, 2.4, 1.8, 180), ("seat", 14.0, 0.0, 1.8, 0), ("seat", 31.0, 2.4, 1.8, 180), ("seat", 38.0, 0.0, 1.8, 0), ("lamp", 4, 1.2), ("lamp", 10, 1.2), ("lamp", 17, 1.2), ("lamp", 26, 1.2), ("lamp", 34, 1.2), ("lamp", 41, 1.2)],
  windows=[("s", 7.0, 0.9), ("n", 14.0, 0.9), ("s", 31.0, 0.9), ("n", 38.0, 0.9)],
  things=[(7.0, 0.9, 1.9, "sit in the first alcove", "A cushion, a lantern, a window the size of a book. Somebody has carved a tiny wren into the sill.", None),
          (14.0, 0.9, 0.5, "read the note in the alcove", "Tucked behind the cushion: 'Count the alcoves. If you get a different number coming back, do not worry. Everybody does.'", "A note: 'Count the alcoves'"),
          (31.0, 0.9, 1.9, "look out of the little window", "Through the glass, far below and very small, the library fire. You must be higher than you thought. Or it is lower.", None)]),
 "herb-garth": dict(title="The Herb Garth", kind="court", W=12, D=10, H=6.0, at=[31, 0, 56],
  where="Ground floor, the west wing, behind the Kitchen",
  intro="A small walled garth of herbs in rows, with an old well in the middle and the kitchen's chimney leaning over it.",
  floor="#8a7e68", wall="#a8987c",
  doors=[("north", "n", 9.0, "go in to the Candle Alcove", "candle-alcove/garth", "go in to the Candle Alcove", "The Candle Alcove"),
         ("west", "n", 3.0, "climb the back stair", "lantern-alcoves/west", "climb the back stair", "The Lantern Alcoves"),
         ("kitchen", "e", 5.0, "go in to the Kitchen", "kitchen/garth", "go in to the Kitchen", "The Kitchen")],
  props=[("well", 6, 5.5, 0.9), ("herbbed", 2.5, 3.0), ("herbbed", 9.5, 3.0), ("herbbed", 2.5, 8.0), ("herbbed", 9.5, 8.0), ("planter", 1.0, 9.0), ("lamp", 4.5, 8.5), ("lamp", 6.0, 1.6), ("lamp", 8.0, 8.5), ("lamp", 1.0, 5.2)],
  windows=[("s", 6.0, 2.4), ("w", 6.0, 2.4)],
  things=[(6, 1.0, 4.6, "drop a pebble down the well", "A long wait. Then a very small splash, and from far down, a very faint voice that says 'Thank you.'", "The Herb Garth well says thank you"),
          (9.5, 0.7, 3.0, "smell the herbs", "Mint, thyme, rosemary and something you cannot name that smells like being nine years old.", None)]),
 "orchard-court": dict(title="The Orchard Court", kind="court", W=14, D=12, H=6.5, at=[14, 0, 12],
  where="North-west of the castle, behind the Cartographer's wing",
  intro="A walled orchard of crooked old trees with a long table set under them, as if a supper had just ended and nobody liked to clear it.",
  floor="#7e7d68", wall="#a39a82",
  doors=[("south", "s", 7.5, "go down the long steps", "west-corridor/orchard", "go down the long steps", "The West Corridor"),
         ("founders", "e", 6.0, "go through to the Founders' Court", "founders-court/west", "go through to the Founders' Court", "The Founders' Court")],
  props=[("tree", 3.5, 3.0, 0.4), ("tree", 10.5, 3.2, 0.4), ("tree", 3.0, 9.0, 0.4), ("tree", 11.0, 9.0, 0.4), ("table", 7.0, 6.0, 5.0), ("lamp", 4.5, 6.0), ("lamp", 9.5, 6.0), ("lamp", 7.0, 2.0), ("lamp", 5.0, 10.4)],
  windows=[("n", 6.0, 3.0), ("w", 6.0, 3.0)],
  things=[(7.0, 0.9, 6.0, "look at the long table", "Cups, a half-eaten plum tart and a deck of cards with a pencilled note: 'Back in a moment. -A.'", "The orchard supper nobody cleared"),
          (3.5, 1.5, 3.4, "pick an apple", "It is warm from the sun and tastes like autumn. A voice from the branches says 'Oh, you can have that one.'", None)]),
 "founders-court": dict(title="The Founders' Court", kind="court", W=19, D=14.4, H=7.0, at=[59.6, 0, 11.6],
  where="The castle's north range, inside the North Cloister",
  intro="A cloister garth with a lawn and a sundial, where the three founders are said to have walked and argued. A covered walk goes all round.",
  floor="#8d8678", wall="#a89c88",
  doors=[("south", "s", 9.5, "go down the Founders' stair", "lantern-alcoves/founders", "go down the Founders' stair", "The Lantern Alcoves"),
         ("west", "w", 7.2, "go out to the Orchard Court", "orchard-court/founders", "go out to the Orchard Court", "The Orchard Court"),
         ("east", "e", 7.2, "go through to the Apiary Court", "apiary-court/founders", "go through to the Apiary Court", "The Apiary Court"),
         ("cart", "w", 2.6, "try the Cartographer's door", None, "", "The Cartographer's Room", "Maps unrolling and a muttered argument about north. The Cartographer's door is locked from inside."),
         ("chapel", "e", 11.0, "try the Chapel door", None, "", "The Founders' Chapel", "A candle burns in the little chapel, and the door will not open. It is not a locked door. It is a waiting one."),
         ("gate", "n", 9.5, "try the north gate", "forest/gate", "", "The Forest Gate", "")],
  props=[("lawn", 9.5, 7.2, 5.0, 3.6), ("sundial", 9.5, 7.2), ("bench", 4.0, 2.2, 2.4, 0), ("bench", 15.0, 12.2, 2.4, 0), ("planter", 1.0, 1.0), ("planter", 18.0, 13.4), ("lamp", 3.0, 7.2), ("lamp", 16.0, 7.2), ("lamp", 11.6, 1.8), ("lamp", 7.4, 12.6)],
  windows=[("n", 3.0, 3.0), ("n", 16.0, 3.0), ("s", 3.0, 3.0), ("s", 16.0, 3.0)],
  things=[(9.5, 1.1, 7.2, "read the sundial", "The gnomon's shadow falls on three names in three hands, and a fourth line, newer: 'Whoever you are, you are welcome here.'", "The Founders' sundial, and its fourth line"),
          (4.0, 0.7, 2.2, "sit on the bench", "A bench worn smooth by three founders and their arguments. You sit; nobody argues.", None)]),
 "washing-court": dict(title="The Washing Court", kind="court", W=12, D=9, H=6.0, at=[22, 0, 70],
  where="South-west of the castle, below the Candle Alcove",
  intro="A bright court of washing lines and flagstones, with sheets snapping in the wind off the sea and a smell of soap and rain.",
  floor="#8a8a84", wall="#a8a090",
  doors=[("north", "n", 7.0, "go up the laundry stair", "candle-alcove/washing", "go up to the Candle Alcove", "The Candle Alcove"),
         ("laundry", "e", 4.0, "go in to the Laundry", "laundry/out", "go in to the Laundry", "The Laundry"),
         ("infirmary", "w", 5.0, "go in to the Infirmary", "infirmary/out", "go in to the Infirmary", "The Infirmary")],
  props=[("line", 6.0, 3.0, 8.0), ("line", 6.0, 6.0, 8.0), ("tub", 10.0, 7.5), ("lamp", 2.0, 2.0), ("lamp", 11.3, 1.1), ("lamp", 2.0, 7.8)],
  windows=[("s", 6.0, 3.0)],
  things=[(10.0, 0.8, 7.5, "dip a hand in the washtub", "Warm and soapy. A single sock has clearly been here since last Tuesday.", None),
          (6.0, 1.7, 3.0, "walk among the sheets", "Sheets like sails. Somewhere in there is a laugh, quickly stifled, and a very small cat.", "A cat among the sheets in the Washing Court")]),
 "sea-terrace": dict(title="The Sea Terrace", kind="court", W=22, D=12, H=5.0, at=[60, 0, 67],
  where="South of the Entrance Hall, above the cliff",
  intro="A wide stone terrace at the castle's front, with a balustrade, big pots of rosemary and nothing but sea beyond.",
  floor="#9a9486", wall="#a89c88",
  doors=[("hall", "n", 15.0, "go in to the Entrance Hall", "entrance-hall/terrace", "go in to the Entrance Hall", "The Entrance Hall"),
         ("cliff", "s", 9.2, "go down the cliff steps", "cliff-garden/north", "go down the cliff steps", "The Cliff Garden"),
         ("east", "e", 6.0, "go up the steps to the Lamp Alcove", "lamp-alcove/terrace", "go up to the Lamp Alcove", "The Lamp Alcove")],
  props=[("rail", 11.0, 11.7, 21.0), ("planter", 2.0, 11.0), ("planter", 20.0, 11.0), ("planter", 6.0, 11.0), ("planter", 16.0, 11.0), ("bench", 5.0, 6.0, 2.4, 90), ("bench", 17.0, 6.0, 2.4, 90), ("lamp", 4.0, 3.0), ("lamp", 18.0, 3.0), ("lamp", 11.0, 9.0)],
  windows=[],
  things=[(11.0, 1.1, 11.2, "lean on the balustrade", "Sea to the edge of the world. A ferry, small as a toy, crawls across it with its lights on.", None),
          (5.0, 0.7, 6.0, "sit on the bench", "You sit facing the sea. It is a very good bench for it.", None)]),
 "cliff-garden": dict(title="The Cliff Garden", kind="court", W=16, D=9, H=5.5, at=[60, 0, 88],
  where="Below the Sea Terrace, on a ledge above the cove",
  intro="A narrow ledge garden of salt-bent shrubs and thrift, with a rope handrail and the cove's boats far below.",
  floor="#8a8274", wall="#a39a86",
  doors=[("north", "n", 9.2, "go up the cliff steps", "sea-terrace/cliff", "go up the cliff steps", "The Sea Terrace"),
         ("boathouse", "e", 4.5, "go in to the Boathouse", "boathouse/out", "go in to the Boathouse", "The Boathouse"),
         ("cove", "w", 4.5, "go in to the Cove Hut", "cove-hut/out", "go in to the Cove Hut", "The Cove Hut")],
  props=[("herbbed", 4.0, 4.0), ("herbbed", 12.0, 4.5), ("bench", 8.0, 7.2, 2.2, 0), ("lamp", 3.0, 7.5), ("lamp", 13.0, 7.5), ("roperail", 8.0, 8.7, 16.0),
         ("shrub", 1.3, 1.9), ("shrub", 14.7, 1.9), ("shrub", 1.3, 7.9), ("shrub", 14.7, 7.9), ("shrub", 8.0, 1.2)],
  windows=[],
  things=[(8.0, 1.0, 8.4, "look down at the cove", "The little cove, a boat pulled up on the shingle, a thread of smoke from the hut. Gulls ride the air under your feet.", None)]),
 "moonwell-pavilion": dict(title="The Moonwell Pavilion", kind="court", W=16, D=12, H=9.0, at=[98, 14, 32], night=True,
  where="The highest roof of the castle, hidden above the north range",
  intro="A hidden sky temple: a ring of pale columns round a still moon pool, under a star-chart dome of glass ribs that seems to hold the real sky.",
  floor="#8f8da3", wall="#7a7e98", parapet=1.15, door_size=(2.2, 3.6),
  doors=[("bridge", "w", 6.0, "go back over the Moon Bridge", "rooftops/balcony", "go back over the Moon Bridge", "The Moon Bridge"),
         ("sky", "e", 6.0, "try the Skybridge", None, "", "The Skybridge", "The skybridge sways in the wind and its far end is lost in cloud. Not tonight."),
         ("south", "s", 8.0, "look through the south arch", None, "", "The South Arch", "Through the arch, the whole sea, and the little far lights of the ferry. A lovely drop. You decide to admire it from here.")],
  props=[("moonpool", 8, 6, 2.4), ("ring", 8, 6, 5.2, 12), ("cushion", 4.0, 3.6), ("cushion", 4.6, 4.6), ("cushion", 11.6, 8.0), ("cushion", 11.0, 7.0), ("teatable", 12.2, 4.4), ("wishstone", 3.2, 9.2), ("moonflowers", 8, 6, 3.6, 12), ("floatlamp", 5.0, 3.4), ("floatlamp", 11.0, 3.6), ("floatlamp", 8.0, 9.8), ("floatlamp", 3.4, 7.0)],
  windows=[],
  things=[(8, 0.35, 7.9, "look into the moon pool", "The pool shows the sky as the moon sees it: the castle small and silver, and a lit window, which is yours, and someone waiting in it.", "The Moonwell Pavilion's pool, which shows your window"),
          (12.2, 0.8, 4.4, "pour a cup of tea", "Moonflower tea, still warm. The pot refills when you are not looking, which is the best kind of pot.", None),
          (3.2, 0.9, 9.2, "make a wish at the wishing stone", "You rest a hand on the cool stone and wish. Somewhere under the dome, a star blinks, once, as if it had heard.", None)]),
}


FLOAT_SOFT = 0.15      # a floating lantern's light against the garden lamp post's (the Moonwell's lanterns hang at face height)


# ---------------------------------------------------------------- building a room
def rot(x, z, deg):
    a = math.radians(deg)
    return x * math.cos(a) + z * math.sin(a), -x * math.sin(a) + z * math.cos(a)


def clear_arrival(a, wall, cells, nx, nz):
    """Where you stand coming in by a door: on floor, with a metre of open floor ahead (castle_check: you face into the room).
    Tries steps in from the door, facing in, then facing along the wall either way; keeps the first that is clear."""
    def walk(x, z):
        i, j = round(x / CELL), round(z / CELL)
        return 0 <= i < nx and 0 <= j < nz and cells[j * nx + i] == "1"
    x, z, yaw, lv = a
    inward = {"n": (0, 1), "s": (0, -1), "w": (1, 0), "e": (-1, 0)}[wall]
    door = (x - inward[0] * 1.3, z - inward[1] * 1.3)
    yaws = [yaw, yaw + math.pi / 2, yaw - math.pi / 2]
    for step in (1.3, 1.1, 0.9, 1.6, 1.9, 2.3, 2.8, 3.4):
        px, pz = door[0] + inward[0] * step, door[1] + inward[1] * step
        if not walk(px, pz):
            continue
        for y in yaws:
            if all(walk(px - math.sin(y) * k * 0.1, pz - math.cos(y) * k * 0.1) for k in range(1, 12)):
                y = math.atan2(math.sin(y), math.cos(y))
                return [round(px, 2), round(pz, 2), round(y, 4), lv]
    return a


def door_half(rid, d):
    """Half the width a door takes out of a wall's runs (skirting, wainscot): an arch's opening and its moulding, else 0.95."""
    a = vistas.arch(rid, d[0]) if rid else None
    return a["wide"] / 2 + 0.2 if a else 0.95


def spans(length, cuts):
    """(start, end) runs along a wall of the given length, minus the (a, b) cuts."""
    out, a = [], 0.0
    for c0, c1 in sorted(cuts):
        if c0 > a:
            out.append((a, c0))
        a = max(a, c1)
    if a < length:
        out.append((a, length))
    return [(x0, x1) for x0, x1 in out if x1 - x0 > 0.05]


def arch_trim(g, rid, wall, W, D, o):
    """The dressed stone round an arch, on the room's side: a round moulding up each jamb and over the head, a plinth at each
    foot and a keystone. Its look is vistas.style(), the one place the era styles plug in."""
    look = vistas.style(rid, o["other"])
    c = hexc(look["rgb"])
    pt = wall_pt(wall, o["x"], W, D)
    rr = look["ring"]
    half = o["w"] / 2 + rr
    r = min(o["w"] / 2, o["top"] - o["sill"])
    spring = o["top"] - r
    foot = 0.5 if look["plinth"] else 0.0
    if o["arch"]:
        ring = [pt(-half, foot, 0.0), pt(-half, spring, 0.0)]
        ring += [pt(-math.cos(math.pi * k / ARCH_SEG) * (r + rr), spring + math.sin(math.pi * k / ARCH_SEG) * (r + rr), 0.0) for k in range(1, ARCH_SEG)]
        ring += [pt(half, spring, 0.0), pt(half, foot, 0.0)]
    else:       # an open doorway: square-headed
        ring = [pt(-half, foot, 0.0), pt(-half, o["top"] + rr, 0.0), pt(half, o["top"] + rr, 0.0), pt(half, foot, 0.0)]
    g.tube("archring_" + wall, ring, rr, c, sides=10, rough=0.75)
    if look["plinth"]:
        for s in (-1, 1):
            wbox(g, "archplinth_" + wall, wall, pt, s * half, foot / 2, 0.24, foot, 0.03, 0.2, c, rough=0.75)
    wbox(g, "archkey_" + wall, wall, pt, 0.0, o["top"] + rr, 0.22, 0.32, 0.03, 0.16, c, rough=0.75)


def decorate(g, r, court, rid=None):
    """Architecture a room can ask for with deco=[...]: vault ribs, ceiling beams, wainscot, a checked or brick floor, corner columns, a plank ceiling, a ridge roof."""
    W, D, H = r["W"], r["D"], r["H"]
    stone = hexc(STONE)
    def runs(wall_len, wall):      # the wall's length, minus a gap at every door in it
        gaps = sorted((d[2] - door_half(rid, d), d[2] + door_half(rid, d)) for d in r["doors"] if d[1] == wall)
        out, a = [], 0.0
        for g0, g1 in gaps:
            if g0 > a:
                out.append((a, g0))
            a = max(a, g1)
        if a < wall_len:
            out.append((a, wall_len))
        return [(x0, x1) for x0, x1 in out if x1 - x0 > 0.05]
    for dec in r.get("deco", []):
        kind = dec[0]
        if kind == "ribs":          # stone or iron ribs: across the room in a long one, crossed corner to corner in a square one
            _, col, spring, rad = dec
            c = hexc(col)
            def arc(a, b, nm):
                pts = []
                for k in range(11):
                    t = k / 10
                    pts.append((a[0] + (b[0] - a[0]) * t, spring + (H - 0.12 - spring) * math.sin(math.pi * t), a[1] + (b[1] - a[1]) * t))
                g.tube(nm, pts, rad, c, sides=6, rough=0.8)
            if W >= 2 * D:
                n = int(W // 2.5)
                for i in range(n):
                    x = W * (i + 0.5) / n
                    arc((x, 0.0), (x, D), "rib%d" % i)
                    g.box("ribcorbel_a", x, spring - 0.1, 0.1, rad * 2.4, 0.2, 0.16, c)
                    g.box("ribcorbel_b", x, spring - 0.1, D - 0.1, rad * 2.4, 0.2, 0.16, c)
                g.box("ribridge", W / 2, H - 0.1, D / 2, W - 0.4, 0.1, 0.14, c)
            else:
                arc((0.0, 0.0), (W, D), "ribx")
                arc((W, 0.0), (0.0, D), "ribz")
                arc((0.0, D / 2), (W, D / 2), "ribw")
                arc((W / 2, 0.0), (W / 2, D), "ribn")
                g.ball("ribboss", W / 2, H - 0.12, D / 2, rad * 2.2, c, seg=8)
        elif kind == "beams":        # heavy timber beams across the ceiling, with a pair of corbels at each end
            _, col, step = dec
            c = hexc(col)
            if W >= D:
                xs = [step * (i + 0.5) for i in range(int(W // step))]
                for i, x in enumerate(xs):
                    g.box("beam%d" % i, x, H - 0.17, D / 2, 0.26, 0.3, D, c, "hall_plaster_c" if False else "")
            else:
                zs = [step * (i + 0.5) for i in range(int(D // step))]
                for i, z in enumerate(zs):
                    g.box("beam%d" % i, W / 2, H - 0.17, z, W, 0.3, 0.26, c)
        elif kind == "planks":       # a plank ceiling in timber: boards laid across
            _, col = dec
            for i in range(int(W // 0.5)):
                g.box("plank%d" % i, 0.25 + 0.5 * i, H - 0.01, D / 2, 0.46, 0.03, D - 0.1, hexc(col) if i % 2 else hexc(col) , "", rough=0.9)
        elif kind == "wainscot":     # panelling along the walls up to a rail, skipping the doors
            _, hh, col = dec
            c = hexc(col)
            for wall, ln in (("n", W), ("s", W), ("w", D), ("e", D)):
                for k, (a, b) in enumerate(runs(ln, wall)):
                    mid, w = (a + b) / 2, b - a
                    if wall == "n":
                        g.box("wain", mid, hh / 2, 0.1, w, hh, 0.06, c, rough=0.8); g.box("wainrail", mid, hh + 0.03, 0.1, w, 0.06, 0.1, c)
                    elif wall == "s":
                        g.box("wain", mid, hh / 2, D - 0.1, w, hh, 0.06, c, rough=0.8); g.box("wainrail", mid, hh + 0.03, D - 0.1, w, 0.06, 0.1, c)
                    elif wall == "w":
                        g.box("wain", 0.1, hh / 2, mid, 0.06, hh, w, c, rough=0.8); g.box("wainrail", 0.1, hh + 0.03, mid, 0.1, 0.06, w, c)
                    else:
                        g.box("wain", W - 0.1, hh / 2, mid, 0.06, hh, w, c, rough=0.8); g.box("wainrail", W - 0.1, hh + 0.03, mid, 0.1, 0.06, w, c)
        elif kind == "tiles":        # a checked floor: the second colour laid as squares of the given size
            _, col, sz = dec
            c = hexc(col)
            for iz in range(int(D / sz)):
                for ix_ in range(int(W / sz)):
                    if (ix_ + iz) % 2:
                        g.box("tile", (ix_ + 0.5) * sz, 0.006, (iz + 0.5) * sz, sz - 0.012, 0.012, sz - 0.012, c, rough=0.6)
        elif kind == "cornercols":   # half-columns in the four corners, so a square room reads as turned
            _, rad, col = dec
            c = hexc(col)
            for (x, z) in ((0.2, 0.2), (W - 0.2, 0.2), (0.2, D - 0.2), (W - 0.2, D - 0.2)):
                g.cyl("ccbase", x, 0.0, z, rad * 1.4, 0.3, stone, sides=12)
                g.cyl("ccshaft", x, 0.3, z, rad, H - 0.7, c, sides=12)
                g.cyl("cccap", x, H - 0.4, z, rad * 1.4, 0.3, stone, sides=12, r_top=rad * 1.5)
        elif kind == "ridge":        # a pitched roof inside: sloping rafters either side of a ridge beam, with tie beams
            _, col, eave = dec
            c = hexc(col)
            n = int(D // 0.9)
            for i in range(n + 1):
                z = 0.2 + (D - 0.4) * i / n
                g.tube("rafterl", [(0.0, eave, z), (W / 2, H - 0.05, z)], 0.06, c, sides=5)
                g.tube("rafterr", [(W, eave, z), (W / 2, H - 0.05, z)], 0.06, c, sides=5)
            g.box("ridgebeam", W / 2, H - 0.08, D / 2, 0.14, 0.14, D, c)
            for z in (0.5, D - 0.5):
                g.box("tiebeam", W / 2, eave, z, W, 0.12, 0.12, c)
        elif kind == "banners":      # hung cloth banners: [(wall n/s, x, colour)], bottom y, height
            _, items, y0, hgt = dec
            for wall, x, col in items:
                z = 0.07 if wall == "n" else D - 0.07
                g.box("banner", x, y0 + hgt / 2, z, 0.5, hgt, 0.03, hexc(col), rough=0.95)
                g.box("bannerpole", x, y0 + hgt + 0.03, z, 0.64, 0.04, 0.05, hexc("#4a3020"))
                g.box("bannerhem", x, y0 + 0.04, z + (0.012 if wall == "n" else -0.012), 0.5, 0.08, 0.02, hexc("#c8a050"))


MOON_FILL = {"time_night": (2.8, 1.9, [0.34, 0.44, 0.74]), "time_moon": (3.4, 2.3, [0.4, 0.5, 0.8])}      # moon key, sky fill, fill colour


def build(rid, r):
    W, D, H = r["W"], r["D"], r["H"]
    court = r["kind"] == "court"
    g = G()
    fl = hexc(r["floor"])
    if court and not r.get("night"):
        fl = tuple(min(1.0, c * 1.45 + 0.06) for c in fl[:3]) + tuple(fl[3:])   # open courts sit in shade: lift the paving
    wl = hexc(r["wall"])
    stone = hexc(STONE)
    lite = hexc("#d8cfb8")
    pil = hexc("#6f675c")      # court pilasters: a mid warm grey, so the sun does not blow them out to cream
    mn = (lambda k: k) if not court else (lambda k: "")
    T = 0.3
    para = r.get("parapet")          # an open roof: a low balustrade instead of walls, gateways where the doors are
    if para:
        H = para
    g.box("n_floor", W / 2, -0.05, D / 2, W, 0.1, D, fl, mn("hall_floor_a"), rough=0.9)
    if not court:
        g.box("n_ceiling", W / 2, H + 0.05, D / 2, W, 0.1, D, hexc(r.get("ceiling", "#7a6a54")), "hall_plaster_c")
    wm = r.get("wallmat", "hall_stone_a")
    # the openings: a door that vistas.ARCHES makes an arch is cut through its wall (no leaf); every other wall stays a box
    holes = {}
    for d in r["doors"]:
        a = vistas.arch(rid, d[0])
        if a:
            holes.setdefault(d[1], []).append(dict(x=d[2], w=a["wide"], sill=0.0, top=a["high"], arch=a["kind"] == "arch", other=a["other"].split("/")[0]))
    for nm, cx, cz, w, d in (("n", W / 2, -T / 2, W + 2 * T, T), ("s", W / 2, D + T / 2, W + 2 * T, T), ("w", -T / 2, D / 2, T, D), ("e", W + T / 2, D / 2, T, D)):
        if nm in holes:
            g.holed_wall("n_wall_" + nm, nm, W, D, H, T, holes[nm], wl, mn(wm), sill_rgb=stone, sill_mname=mn("hall_stone_b"))
        else:
            g.box("n_wall_" + nm, cx, H / 2, cz, w, H, d, wl, mn(wm))
    for nm, os in holes.items():
        for o in os:
            arch_trim(g, rid, nm, W, D, o)
    def cut(nm, y0):        # the runs of a wall's trim at height y0 and up: none across an opening that reaches it
        return spans(W if nm in "ns" else D, [(o["x"] - o["w"] / 2 - 0.2, o["x"] + o["w"] / 2 + 0.2) for o in holes.get(nm, []) if o["top"] + 0.2 > y0])
    # a stone skirting and a cornice all round; pilasters in the open courts
    for nm, at_ in (("n", 0.06), ("s", D - 0.06), ("w", 0.06), ("e", W - 0.06)):
        for part, y, hh, nm2 in ((cut(nm, 0.0), 0.2, 0.4, "skirt_"), ([] if para else cut(nm, H - 0.28), H - 0.14, 0.28, "cornice_")):
            for i, (a0, a1) in enumerate(part):
                name = nm2 + nm + ("" if i == 0 else "_%d" % (i + 1))
                tk = 0.12 if nm2 == "skirt_" else 0.26
                m_ = (a0 + a1) / 2
                if nm in "ns":
                    g.box(name, m_, y, at_, a1 - a0, hh, tk, stone, mn("hall_stone_b"))
                else:
                    g.box(name, at_, y, m_, tk, hh, a1 - a0, stone, mn("hall_stone_b"))
    def clear_of(nm, along):        # a pilaster stands clear of an opening and its moulding
        # (and of a door with a leaf, which cuts no hole: the Sea Terrace's stood half behind one)
        return all(abs(along - o["x"]) > o["w"] / 2 + 0.35 for o in holes.get(nm, [])) and \
            all(abs(along - d[2]) > 1.6 / 2 + 0.35 for d in r["doors"] if d[1] == nm)
    if court and not para:
        k = 0
        for x in [i * 3.0 for i in range(1, int(W // 3))]:
            for z, nm in ((0.12, "n"), (D - 0.12, "s")):
                if clear_of(nm, x):         # (k counts on regardless: polish hides pilasters by their number)
                    g.box("pil%d" % k, x, H * 0.5, z, 0.34, H, 0.24, pil, mn("hall_stone_b"))
                    g.box("pilbase%d" % k, x, 0.3, z, 0.46, 0.6, 0.34, stone)
                    g.box("pilcap%d" % k, x, H - 0.2, z, 0.46, 0.3, 0.34, stone)
                k += 1
        for z in [i * 3.0 for i in range(1, int(D // 3))]:
            for x, nm in ((0.12, "w"), (W - 0.12, "e")):
                if clear_of(nm, z):
                    g.box("pil%d" % k, x, H * 0.5, z, 0.24, H, 0.34, pil, mn("hall_stone_b"))
                    g.box("pilbase%d" % k, x, 0.3, z, 0.34, 0.6, 0.46, stone)
                    g.box("pilcap%d" % k, x, H - 0.2, z, 0.34, 0.3, 0.46, stone)
                k += 1
    solids = []
    lamps = []          # [(x, z)] light posts
    lights = []
    moods_names = ["n121", "n297", "n470", "n497"]
    court_lights = 0
    def lampglow(x, y, z, name, soft=False):
        # an indoor lantern's glass: amber and smaller, so the tone-mapper does not blow it out to a white ball
        g.ball("glow_" + name, x, y, z, 0.1 if not soft else 0.1, hexc("#ffb860" if soft else "#ffcf8a"), "glass_" + name, emit=[0.8, 0.5, 0.22] if soft else [1.0, 0.72, 0.38], seg=8)
    # windows
    for (wall, along, wide) in r.get("windows", []):
        y0, y1 = (3.0, 4.6) if court else (1.2, 2.6)
        if r["D"] <= 2.6 and wall in "ns" and not court:
            y0, y1 = 1.3, 2.5
        hh = y1 - y0
        em = [0.9, 0.62, 0.3] if court else [0.55, 0.62, 0.78]
        pane = hexc("#e8c88a") if court else hexc("#b8c8e0")
        if wall == "n":
            g.box("win", along, y0 + hh / 2, 0.05, wide, hh, 0.06, pane, "", emit=em)
            g.box("winfr", along, y1 + 0.08, 0.1, wide + 0.3, 0.16, 0.14, stone)
            g.box("winsl", along, y0 - 0.06, 0.12, wide + 0.3, 0.12, 0.22, stone)
        elif wall == "s":
            g.box("win", along, y0 + hh / 2, D - 0.05, wide, hh, 0.06, pane, "", emit=em)
            g.box("winfr", along, y1 + 0.08, D - 0.1, wide + 0.3, 0.16, 0.14, stone)
            g.box("winsl", along, y0 - 0.06, D - 0.12, wide + 0.3, 0.12, 0.22, stone)
        elif wall == "w":
            g.box("win", 0.05, y0 + hh / 2, along, 0.06, hh, wide, pane, "", emit=em)
            g.box("winfr", 0.1, y1 + 0.08, along, 0.14, 0.16, wide + 0.3, stone)
            g.box("winsl", 0.12, y0 - 0.06, along, 0.22, 0.12, wide + 0.3, stone)
        else:
            g.box("win", W - 0.05, y0 + hh / 2, along, 0.06, hh, wide, pane, "", emit=em)
            g.box("winfr", W - 0.1, y1 + 0.08, along, 0.14, 0.16, wide + 0.3, stone)
            g.box("winsl", W - 0.12, y0 - 0.06, along, 0.22, 0.12, wide + 0.3, stone)
    # window bars: a pair of upright mullions and a transom, so each pane reads as leaded glass
    if court:
        for (wall, along, wide) in r.get("windows", []):
            y0, y1 = 3.0, 4.6
            nb = max(2, int(wide // 0.9))
            for i in range(1, nb):
                o = along - wide / 2 + wide * i / nb
                if wall in "ns":
                    zz = 0.09 if wall == "n" else D - 0.09
                    g.box("mull", o, (y0 + y1) / 2, zz, 0.06, y1 - y0, 0.05, stone)
                else:
                    xx = 0.09 if wall == "w" else W - 0.09
                    g.box("mull", xx, (y0 + y1) / 2, o, 0.05, y1 - y0, 0.06, stone)
            if wall in "ns":
                zz = 0.09 if wall == "n" else D - 0.09
                g.box("transom", along, (y0 + y1) / 2, zz, wide, 0.06, 0.05, stone)
            else:
                xx = 0.09 if wall == "w" else W - 0.09
                g.box("transom", xx, (y0 + y1) / 2, along, 0.05, 0.06, wide, stone)
    extra_lights = []
    decorate(g, r, court, rid)
    # props
    for p in r["props"]:
        kind = p[0]
        if kind == "fountain":
            _, x, z, rad = p
            g.cyl("fount_basin", x, 0.0, z, rad, 0.5, stone, rough=0.8)
            g.cyl("fount_water", x, 0.46, z, rad - 0.15, 0.06, hexc("#7fb2d0"), "", emit=[0.05, 0.12, 0.18], rough=0.15)
            g.cyl("fount_stem", x, 0.5, z, 0.22, 1.1, stone)
            g.cyl("fount_bowl", x, 1.4, z, 0.7, 0.18, stone, r_top=0.9)
            g.cyl("fount_water2", x, 1.55, z, 0.62, 0.05, hexc("#8fc0dc"), "", emit=[0.06, 0.14, 0.2], rough=0.15)
            g.cyl("fount_top", x, 1.5, z, 0.08, 0.45, stone)
            solids.append((x - rad, z - rad, x + rad, z + rad))
        elif kind == "bench":
            _, x, z, w, fac = p
            bw, bd = (w, 0.5) if fac % 180 == 0 else (0.5, w)
            g.box("bench", x, 0.42, z, bw, 0.08, bd, hexc(TIMBER))
            for s in (-1, 1):
                lx, lz = (x + s * (w / 2 - 0.2), z) if fac % 180 == 0 else (x, z + s * (w / 2 - 0.2))
                g.box("benchleg", lx, 0.2, lz, 0.1 if fac % 180 == 0 else 0.4, 0.4, 0.4 if fac % 180 == 0 else 0.1, stone)
            solids.append((x - bw / 2, z - bd / 2, x + bw / 2, z + bd / 2))
        elif kind == "ringbench":
            _, x, z, rad = p
            g.cyl("ring", x, 0.0, z, rad + 0.35, 0.42, hexc(TIMBER), r_top=rad + 0.3, sides=28)
            g.cyl("ringin", x, 0.4, z, rad + 0.28, 0.04, hexc("#7a5a38"), r_top=rad - 0.05, sides=28)
            solids.append((x - rad - 0.4, z - rad - 0.4, x + rad + 0.4, z + rad + 0.4))
        elif kind == "tree":
            _, x, z, tr = p
            big = tr > 0.5
            h = 4.8 if big else 2.6
            g.cyl("trunk", x, 0.0, z, tr, h, hexc("#5a4630"), r_top=tr * 0.55, sides=14)
            for k, (dx, dz, dy, rr) in enumerate([(0, 0, h + 0.4, 2.1 if big else 1.4), (0.9, 0.4, h - 0.3, 1.4 if big else 0.9), (-0.8, -0.5, h - 0.2, 1.5 if big else 1.0), (0.2, -0.9, h + 0.9, 1.2 if big else 0.8)]):
                g.ball("canopy%d" % k, x + dx, dy, z + dz, rr, hexc("#5e7d3f" if k % 2 == 0 else "#6f9248"), "", rough=0.9, ry=rr * 0.8)
            if not big:
                g.ball("apple", x + 0.7, h - 0.3, z + 0.3, 0.1, hexc("#b8412e"), seg=6)
            solids.append((x - tr - 0.2, z - tr - 0.2, x + tr + 0.2, z + tr + 0.2))
        elif kind == "planter":
            _, x, z = p
            g.box("planter", x, 0.3, z, 0.8, 0.6, 0.8, stone)
            g.ball("shrub", x, 0.8, z, 0.5, hexc(MOSS), ry=0.4, seg=8)
            solids.append((x - 0.4, z - 0.4, x + 0.4, z + 0.4))
        elif kind == "lamp":
            _, x, z = p
            if court:
                iron = hexc("#3a342e")
                g.cyl("lampfoot", x, 0.0, z, 0.2, 0.18, stone, r_top=0.14, sides=10)
                g.cyl("lampplinth", x, 0.18, z, 0.11, 0.3, iron, sides=8)
                g.cyl("lamppost", x, 0.0, z, 0.06, 2.3, iron, sides=8)
                g.cyl("lampcollar", x, 1.4, z, 0.1, 0.07, iron, sides=8)
                g.cyl("lampcollar2", x, 2.15, z, 0.09, 0.07, iron, sides=8)
                g.box("lampbase", x, 2.3, z, 0.3, 0.05, 0.3, iron)
                for sx, sz in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
                    g.box("lampbar", x + sx * 0.13, 2.45, z + sz * 0.13, 0.03, 0.3, 0.03, iron)
                g.cyl("lampcap", x, 2.62, z, 0.24, 0.1, iron, r_top=0.04, sides=4)
                g.ball("lampfinial", x, 2.76, z, 0.04, iron, seg=6)
                lampglow(x, 2.45, z, "p%d" % len(lamps))
                solids.append((x - 0.25, z - 0.25, x + 0.25, z + 0.25))
            else:
                # an indoor lamp is a lantern: a chain from the ceiling (when it hangs clear of the walls), brass cap and foot round a glowing
                # glass. (It was a bare 10 cm black cube, which read as a black block floating in every hall.)
                brass = hexc("#a07a30")
                if min(x, W - x, z, D - z) > 0.6:
                    g.cyl("lampchain", x, 2.4, z, 0.012, H - 2.4, hexc("#3a3430"), sides=5)
                g.cyl("lampcup", x, 2.38, z, 0.07, 0.09, brass, "", r_top=0.04, sides=10, rough=0.5)
                g.cyl("lampfoot2", x, 2.12, z, 0.07, 0.05, brass, "", r_top=0.03, sides=10, rough=0.5)
                lampglow(x, 2.28, z, "p%d" % len(lamps), soft=True)
            lamps.append((x, z))
        elif kind == "seat":
            _, x, z, w, fac = p
            zz = z - 0.28 if fac == 180 else z + 0.28
            g.box("seat", x, 0.4, zz, w, 0.12, 0.5, stone)
            g.box("cushion", x, 0.5, zz, w - 0.3, 0.1, 0.4, hexc("#7a3a3a"), rough=0.95)
        elif kind == "well":
            _, x, z, rad = p
            g.cyl("well", x, 0.0, z, rad, 0.8, stone, sides=18)
            g.cyl("wellhole", x, 0.78, z, rad - 0.2, 0.04, hexc("#0c1418"), sides=18)
            g.box("wellpost1", x - rad, 1.4, z, 0.1, 2.0, 0.1, hexc(TIMBER))
            g.box("wellpost2", x + rad, 1.4, z, 0.1, 2.0, 0.1, hexc(TIMBER))
            g.box("wellbeam", x, 2.4, z, rad * 2 + 0.3, 0.12, 0.14, hexc(TIMBER))
            solids.append((x - rad - 0.2, z - rad - 0.2, x + rad + 0.2, z + rad + 0.2))
        elif kind == "herbbed":
            _, x, z = p
            g.box("bed", x, 0.18, z, 3.0, 0.36, 1.6, hexc("#4a3826"))
            for i in range(5):
                g.ball("herb%d" % i, x - 1.1 + i * 0.55, 0.5, z + (-0.2 if i % 2 else 0.2), 0.28, hexc(["#6b8f4a", "#7ca058", "#8bab62", "#5c7f40", "#a0b46a"][i]), seg=8, ry=0.22)
            solids.append((x - 1.5, z - 0.8, x + 1.5, z + 0.8))
        elif kind == "hive":      # a whitewashed hive: stone stand, three stacked supers with a dark bee-entrance, a pyramid roof, a few bees about it
            _, x, z = p
            white, wood = hexc("#efe8d6"), hexc("#7a5a38")
            for sx in (-1, 1):
                for sz in (-1, 1):
                    g.box("hivestand", x + sx * 0.28, 0.17, z + sz * 0.28, 0.14, 0.34, 0.14, stone)
            g.box("hivefloor", x, 0.36, z, 0.74, 0.05, 0.74, wood)
            g.box("hiveboard", x, 0.4, z + 0.5, 0.4, 0.03, 0.2, wood)
            for i in range(3):
                g.box("hivesuper%d" % i, x, 0.46 + 0.23 * i + 0.115, z, 0.66, 0.22, 0.66, white if i != 1 else hexc("#f6efe0"))
                g.box("hivelip%d" % i, x, 0.46 + 0.23 * i + 0.23, z, 0.7, 0.03, 0.7, hexc("#cbbf9f"))
            g.box("hiveslot", x, 0.5, z + 0.332, 0.3, 0.05, 0.02, hexc("#1c1612"))
            g.cyl("hiveroof", x, 1.17, z, 0.62, 0.34, hexc("#8a5a3c"), r_top=0.07, sides=4)
            g.ball("hiveknob", x, 1.54, z, 0.05, hexc("#5a3c28"), seg=6)
            for i, (bx, by, bz) in enumerate([(0.18, 0.62, 0.7), (-0.25, 0.9, 0.8), (0.4, 0.45, 0.62)]):
                g.ball("bee%d" % i, x + bx, by, z + bz, 0.025, hexc("#e8b830"), seg=5)
            solids.append((x - 0.45, z - 0.45, x + 0.45, z + 0.45))
        elif kind == "shrub":     # a salt-bent shrub, leaning away from the sea, with a cushion of pink thrift at its foot
            _, x, z = p
            for i, (dx, dz, sr, c) in enumerate([(0, 0, 0.5, "#4f6a48"), (0.35, -0.15, 0.38, "#5f7a52"), (-0.3, 0.1, 0.34, "#46603f"), (0.1, 0.3, 0.3, "#6a8458")]):
                g.ball("shrub%d" % i, x + dx, 0.38 + sr * 0.3, z + dz, sr, hexc(c), seg=9, ry=sr * 0.75)
            g.cyl("shrubtrunk", x, 0.0, z, 0.06, 0.4, hexc("#4a3826"), sides=6)
            for i in range(7):
                a = i * 0.9
                g.ball("thrift%d" % i, x + 0.7 * math.cos(a), 0.1, z + 0.7 * math.sin(a), 0.1, hexc(["#d68aa6", "#e6a4bc", "#cc7898"][i % 3]), seg=6, ry=0.08)
            solids.append((x - 0.5, z - 0.5, x + 0.5, z + 0.5))
        elif kind == "roperail":  # a cliff-edge handrail: stout timber posts every two metres and a sagging double rope between them
            _, x, z, w = p
            n = int(w // 2.0)
            xs = [x - w / 2 + i * w / n for i in range(n + 1)]
            for i, px in enumerate(xs):
                g.cyl("ropepost%d" % i, px, 0.0, z, 0.07, 1.1, hexc("#6a4e30"), sides=8)
                g.ball("ropeknob%d" % i, px, 1.13, z, 0.08, hexc("#8a6a44"), seg=6)
            for i in range(n):
                for k, (top, sag) in enumerate([(1.0, 0.1), (0.62, 0.08)]):
                    for j in range(4):
                        t = (j + 0.5) / 4
                        mx = xs[i] + (xs[i + 1] - xs[i]) * t
                        g.box("rope%d_%d_%d" % (i, k, j), mx, top - sag * 4 * t * (1 - t), z, (xs[i + 1] - xs[i]) / 4 + 0.02, 0.035, 0.035, hexc("#c9b48a"))
        elif kind == "lavender":
            _, x, z, n = p
            for i in range(n):
                g.ball("lav%d" % i, x - 1.2 + i * 0.6, 0.35, z + (0.2 if i % 2 else -0.2), 0.32, hexc("#8a6fb0"), seg=7, ry=0.35)
        elif kind == "table":
            _, x, z, w = p
            g.box("table", x, 0.78, z, w, 0.08, 1.2, hexc("#8a6a44"))
            for sx in (-1, 1):
                for sz in (-1, 1):
                    g.box("tleg", x + sx * (w / 2 - 0.15), 0.38, z + sz * 0.5, 0.1, 0.76, 0.1, hexc(TIMBER))
            for i in range(5):
                g.cyl("cup%d" % i, x - 2.0 + i * 1.0, 0.82, z + (0.2 if i % 2 else -0.2), 0.05, 0.08, hexc("#d9d0bc"), sides=8)
            solids.append((x - w / 2, z - 0.6, x + w / 2, z + 0.6))
        elif kind == "lawn":
            _, x, z, w, d = p
            g.box("lawn", x, 0.06, z, w, 0.12, d, hexc("#6d8e4c"), rough=0.95)
            solids.append((x - w / 2, z - d / 2, x + w / 2, z + d / 2))
        elif kind == "sundial":
            _, x, z = p
            g.cyl("dialfoot", x, 0.0, z, 0.35, 0.85, stone)
            g.cyl("dialtop", x, 0.85, z, 0.55, 0.08, hexc("#b8a068"), sides=24)
            g.box("gnomon", x, 1.05, z, 0.04, 0.4, 0.5, hexc("#6b5a2a"))
        elif kind == "line":
            _, x, z, w = p
            g.box("linepost1", x - w / 2, 1.2, z, 0.08, 2.4, 0.08, hexc(TIMBER))
            g.box("linepost2", x + w / 2, 1.2, z, 0.08, 2.4, 0.08, hexc(TIMBER))
            g.box("line", x, 2.35, z, w, 0.02, 0.02, hexc("#d8d0c0"))
            for i in range(6):
                g.box("sheet%d" % i, x - w / 2 + 0.9 + i * 1.3, 1.75, z, 0.9, 1.1, 0.04, hexc(["#f1ebdd", "#e8dcc4", "#d9e3ea", "#f4e6d0", "#ece6f0", "#e4ecd8"][i]), rough=0.95)
        elif kind == "tub":
            _, x, z = p
            g.cyl("tub", x, 0.0, z, 0.6, 0.7, hexc("#8a7048"), r_top=0.55)
            g.cyl("tubwater", x, 0.62, z, 0.5, 0.05, hexc("#cfe0e8"), "", emit=[0.1, 0.12, 0.14], rough=0.2)
            solids.append((x - 0.65, z - 0.65, x + 0.65, z + 0.65))
        elif kind == "rail":
            _, x, z, w = p
            g.box("rail", x, 1.0, z, w, 0.1, 0.12, stone)
            for i in range(int(w // 1.5) + 1):
                g.box("baluster%d" % i, x - w / 2 + i * 1.5, 0.5, z, 0.14, 1.0, 0.14, stone)
        elif kind == "moonpool":      # a stepped kerb of pale stone round dark, sky-lit water, with floating moon lilies
            _, x, z, rad = p
            g.annulus("poolstep", x, 0.0, z, rad + 0.3, rad + 0.75, 0.12, hexc("#9c98b0"), sides=48)
            g.annulus("poolrim", x, 0.0, z, rad, rad + 0.35, 0.42, hexc("#b4b0c8"), sides=48)
            g.cyl("poolwater", x, 0.3, z, rad, 0.02, hexc("#5f78b8"), "", emit=[0.12, 0.18, 0.42], rough=0.05, sides=48)
            for i, (lr, la) in enumerate([(1.1, 0.4), (1.6, 2.3), (0.7, 3.9), (1.8, 5.1)]):
                lx, lz = x + lr * math.cos(la), z + lr * math.sin(la)
                g.cyl("lilypad%d" % i, lx, 0.32, lz, 0.22, 0.012, hexc("#3f6a48"), sides=12, rough=0.6)
                g.cyl("lily%d" % i, lx, 0.33, lz, 0.025, 0.09, hexc("#f4f2ff"), "", emit=[0.5, 0.52, 0.72], sides=8, r_top=0.09)
            solids.append((x - rad - 0.4, z - rad - 0.4, x + rad + 0.4, z + rad + 0.4))
        elif kind == "ring":      # the ring of columns, the beam they carry, and the star-chart dome's glass ribs to the crown
            _, x, z, rad, n = p
            for i in range(n):
                a = 2 * math.pi * (i + 0.5) / n
                cx, cz = x + rad * math.cos(a), z + rad * math.sin(a)
                g.cyl("base%d" % i, cx, 0.0, cz, 0.38, 0.18, hexc("#a8a6bc"), sides=14)
                g.cyl("column%d" % i, cx, 0.18, cz, 0.26, 4.02, hexc("#b2b0c8"), r_top=0.21, sides=14)
                g.cyl("capital%d" % i, cx, 4.2, cz, 0.24, 0.22, hexc("#aeacc6"), r_top=0.4, sides=14)
                solids.append((cx - 0.4, cz - 0.4, cx + 0.4, cz + 0.4))
            g.annulus("beam", x, 4.42, z, rad - 0.42, rad + 0.42, 0.34, hexc("#aeacc6"), sides=48)
            ribs = []
            for i in range(n):
                a = 2 * math.pi * (i + 0.5) / n
                pts = []
                for k in range(17):
                    t0 = k / 16.0
                    rr = rad * math.cos(t0 * math.pi / 2) * 0.96 + 0.02
                    pts.append((x + rr * math.cos(a), 4.76 + 3.2 * math.sin(t0 * math.pi / 2), z + rr * math.sin(a)))
                ribs.append(pts)
                g.tube("rib%d" % i, pts, 0.05, hexc("#cfd6f4"), "", emit=[0.2, 0.24, 0.42], rough=0.3)
            for h, ring_t in [(1, 0.35), (2, 0.65)]:      # two hoops tie the ribs, like the lines of a star chart
                k = int(16 * ring_t)
                g.tube("hoop%d" % h, [rb[k] for rb in ribs], 0.035, hexc("#cfd6f4"), "", emit=[0.2, 0.24, 0.42], closed=True, rough=0.3)
            g.cyl("crownring", x, 7.9, z, 0.36, 0.1, hexc("#e8e4f6"), sides=20)
            g.ball("crown", x, 8.22, z, 0.24, hexc("#f4f0ff"), "", emit=[0.9, 0.9, 1.0], seg=10)
            g.cyl("finial", x, 8.42, z, 0.04, 0.4, hexc("#e8e4f6"), r_top=0.0, sides=8)
            for i, rb in enumerate(ribs):      # the chart's stars: tiny lights threaded on the ribs
                for k in (4 + i % 3, 9 + (i * 5) % 4, 13):
                    sx, sy, sz = rb[k]
                    g.ball("star%d_%d" % (i, k), sx, sy - 0.07, sz, 0.035, hexc("#fff6c8"), "", emit=[1, 0.95, 0.7], seg=5)
        elif kind == "moonflowers":      # clumps of three: leaves, bending stems and white trumpet blooms turned up to the moon
            _, x, z, rad, n = p
            for i in range(n):
                a = 2 * math.pi * i / n + 0.15
                fx, fz = x + rad * math.cos(a), z + rad * math.sin(a)
                for j, (ox, oz, hh) in enumerate([(0.0, 0.0, 0.62), (0.12, 0.08, 0.48), (-0.1, 0.1, 0.4)]):
                    bx, bz = fx + ox, fz + oz
                    lean = 0.06 * (1 if j % 2 else -1)
                    stem = [(bx, 0.0, bz), (bx + lean * 0.3, hh * 0.5, bz), (bx + lean, hh, bz + lean * 0.5)]
                    g.tube("stem%d_%d" % (i, j), stem, 0.012, hexc("#4a6a3a"), sides=5)
                    g.cyl("bloom%d_%d" % (i, j), stem[-1][0], hh - 0.02, stem[-1][2], 0.02, 0.13, hexc("#f2f0ff"), "", emit=[0.45, 0.47, 0.66], sides=10, r_top=0.12)
                g.ball("leaf%d_a" % i, fx + 0.1, 0.08, fz - 0.06, 0.16, hexc("#3f5f34"), seg=6, ry=0.025, rough=0.7)
                g.ball("leaf%d_b" % i, fx - 0.1, 0.12, fz + 0.04, 0.13, hexc("#47693a"), seg=6, ry=0.025, rough=0.7)
        elif kind == "cushion":      # a plump floor cushion with a smaller one tossed on it
            _, x, z = p
            g.ball("cushion", x, 0.13, z, 0.44, hexc("#7a4a7a"), seg=12, ry=0.13, rough=0.95)
            g.ball("cushion_top", x + 0.1, 0.3, z - 0.06, 0.26, hexc("#b08a4a"), seg=10, ry=0.08, rough=0.95)
            g.ball("cushion_button", x, 0.26, z, 0.03, hexc("#d9c08a"), seg=5)
        elif kind == "teatable":
            _, x, z = p
            g.cyl("teatop", x, 0.45, z, 0.5, 0.05, hexc("#a8885a"), sides=16)
            g.cyl("tealeg", x, 0.0, z, 0.08, 0.45, hexc(TIMBER), sides=8)
            g.ball("teapot", x, 0.6, z, 0.12, hexc("#c9b8a8"), seg=10, ry=0.1)
            g.ball("teapot_lid", x, 0.72, z, 0.03, hexc("#b8a490"), seg=6)
            for i, (ox, oz) in enumerate([(0.28, 0.12), (-0.22, -0.2)]):
                g.cyl("teacup%d" % i, x + ox, 0.5, z + oz, 0.035, 0.06, hexc("#ece6f4"), sides=10, r_top=0.045)
            solids.append((x - 0.55, z - 0.55, x + 0.55, z + 0.55))
        elif kind == "wishstone":
            _, x, z = p
            g.ball("wishstone", x, 0.5, z, 0.45, hexc("#b8b6c4"), seg=8, ry=0.6, rough=0.9)
            solids.append((x - 0.5, z - 0.5, x + 0.5, z + 0.5))
        elif kind == "bell":      # a hung bell: chain, yoke, crown, flared brass body, rim, clapper, painted rope down to a hand
            _, x, z, yt, rad, col = p
            br, dk = hexc(col), hexc("#4a3020")
            g.cyl("bellchain", x, yt, z, 0.02, max(0.05, 4.5 - yt), hexc("#2a2623"), sides=6)
            g.box("bellyoke", x, yt - 0.02, z, rad * 2.2, 0.09, 0.12, dk)
            g.cyl("bellcrown", x, yt - 0.14, z, rad * 0.4, 0.12, br, r_top=rad * 0.3, sides=12, rough=0.35)
            g.cyl("bell", x, yt - 0.14 - rad * 1.5, z, rad, rad * 1.5, br, r_top=rad * 0.42, sides=22, rough=0.3)
            g.cyl("bellrim", x, yt - 0.18 - rad * 1.5, z, rad * 1.07, 0.07, hexc("#8a6a28"), sides=22, rough=0.4)
            g.ball("bellclapper", x, yt - 0.2 - rad * 1.5, z, rad * 0.17, dk, seg=8)
            ry = yt - 0.2 - rad * 1.5
            g.cyl("bellrope", x, 1.3, z, 0.022, ry - 1.3, hexc("#a04040"), sides=6, rough=0.95)
            g.ball("belltassel", x, 1.25, z, 0.05, hexc("#e0c070"), seg=6, ry=0.09)
        elif kind == "owl":       # a roosting owl: plump body, round head, ear tufts, big eyes, a little beak
            _, x, y, z, yaw, scale, col = p
            sc, pc = scale, hexc(col)
            fx, fz = math.sin(math.radians(yaw)), math.cos(math.radians(yaw))
            g.ball("owlbody", x, y + 0.2 * sc, z, 0.15 * sc, pc, seg=10, ry=0.21 * sc, rough=0.95)
            g.ball("owlbreast", x + fx * 0.07 * sc, y + 0.17 * sc, z + fz * 0.07 * sc, 0.11 * sc, hexc("#e8dcc0"), seg=8, ry=0.16 * sc, rough=0.95)
            g.ball("owlhead", x + fx * 0.02 * sc, y + 0.43 * sc, z + fz * 0.02 * sc, 0.12 * sc, pc, seg=10, ry=0.1 * sc, rough=0.95)
            for sgn in (-1, 1):
                ex, ez = x + fx * 0.1 * sc + fz * sgn * 0.05 * sc, z + fz * 0.1 * sc - fx * sgn * 0.05 * sc
                g.ball("owleye", ex, y + 0.45 * sc, ez, 0.035 * sc, hexc("#f2c850"), emit=[0.5, 0.38, 0.1], seg=6)
                g.ball("owlpupil", ex + fx * 0.025 * sc, y + 0.45 * sc, ez + fz * 0.025 * sc, 0.016 * sc, hexc("#101010"), seg=5)
                g.box("owltuft", x - fz * sgn * 0.08 * sc, y + 0.55 * sc, z + fx * sgn * 0.08 * sc, 0.03 * sc, 0.09 * sc, 0.03 * sc, pc)
            g.box("owlbeak", x + fx * 0.13 * sc, y + 0.42 * sc, z + fz * 0.13 * sc, 0.03 * sc, 0.04 * sc, 0.03 * sc, hexc("#c89a40"))
        elif kind == "straw":     # loose straw heaped on the floor: flattened tan lumps and a few stray stalks
            _, x, z, rad = p
            for i, (ox, oz, rr, hh) in enumerate([(0, 0, 1.0, 0.22), (0.5, 0.3, 0.7, 0.16), (-0.45, 0.35, 0.65, 0.15), (0.2, -0.5, 0.6, 0.14), (-0.35, -0.3, 0.55, 0.12)]):
                g.ball("strawheap%d" % i, x + ox * rad, hh * 0.6, z + oz * rad, rad * rr * 0.55, hexc(["#c8a860", "#b89850", "#d0b46c"][i % 3]), seg=8, ry=hh, rough=1.0)
            for i in range(9):
                a = i * 2.4
                g.box("stalk%d" % i, x + math.cos(a) * rad * 0.85, 0.02, z + math.sin(a) * rad * 0.85, 0.28, 0.015, 0.012, hexc("#d8bc70"))
        elif kind == "bale":      # a strapped straw bale: block, two twine bands and ragged straw ends
            _, x, z, w, d, h = p
            g.box("bale", x, h / 2, z, w, h, d, hexc("#c8a860"), rough=1.0)
            for o in (-0.28, 0.28):
                g.box("baletwine", x + o * w, h / 2, z, 0.03, h + 0.02, d + 0.02, hexc("#6a4a28"))
            for i in range(4):
                g.box("balewisp", x + (i - 1.5) * w * 0.22, h + 0.01, z + (i % 2 - 0.5) * d * 0.5, 0.2, 0.02, 0.012, hexc("#dcc27a"))
            solids.append((x - w / 2, z - d / 2, x + w / 2, z + d / 2))
        elif kind == "roundwin":  # a round window in a wall: a disc of glass made of strips, a stone ring and a cross of lead
            _, wall, along, yc, rad = p
            nstrip = 9
            for i in range(nstrip):
                t = -1 + 2 * (i + 0.5) / nstrip
                hw = math.sqrt(max(0.0, 1 - t * t)) * rad
                yy = yc + t * rad
                sh = 2 * rad / nstrip + 0.005
                if wall in "ns":
                    zz = 0.05 if wall == "n" else D - 0.05
                    g.box("roundpane", along, yy, zz, hw * 2, sh, 0.06, hexc("#b8c8e0"), "", emit=[0.55, 0.62, 0.78])
                else:
                    xx = 0.05 if wall == "w" else W - 0.05
                    g.box("roundpane", xx, yy, along, 0.06, sh, hw * 2, hexc("#b8c8e0"), "", emit=[0.55, 0.62, 0.78])
            pts = []
            for k in range(16):
                a = 2 * math.pi * k / 16
                u, v = math.cos(a) * (rad + 0.05), math.sin(a) * (rad + 0.05)
                if wall in "ns":
                    pts.append((along + u, yc + v, 0.1 if wall == "n" else D - 0.1))
                else:
                    pts.append((0.1 if wall == "w" else W - 0.1, yc + v, along + u))
            g.tube("roundring", pts, 0.05, stone, closed=True, sides=6)
            if wall in "ns":
                zz = 0.09 if wall == "n" else D - 0.09
                g.box("roundbar", along, yc, zz, 0.04, rad * 2, 0.04, stone)
                g.box("roundbar", along, yc, zz, rad * 2, 0.04, 0.04, stone)
            else:
                xx = 0.09 if wall == "w" else W - 0.09
                g.box("roundbar", xx, yc, along, 0.04, rad * 2, 0.04, stone)
                g.box("roundbar", xx, yc, along, 0.04, 0.04, rad * 2, stone)
        elif kind == "seaview":   # a broad window onto the sea: pale sky over a grey-blue band of water, a gull or two, stone frame and mullions
            _, wall, along, wide, y0, y1 = p
            hh = y1 - y0
            def put(nm, u, y, w, h, thick, col, emit=None, off=0.05):
                if wall in "ns":
                    g.box(nm, u, y, off if wall == "n" else D - off, w, h, thick, hexc(col) if isinstance(col, str) else col, "", emit=emit)
                else:
                    g.box(nm, off if wall == "w" else W - off, y, u, thick, h, w, hexc(col) if isinstance(col, str) else col, "", emit=emit)
            put("seasky", along, y0 + hh * 0.7, wide, hh * 0.6, 0.06, "#c8d6e4", [0.62, 0.7, 0.8])
            put("seawater", along, y0 + hh * 0.2, wide, hh * 0.4, 0.06, "#5a7a92", [0.22, 0.32, 0.42])
            put("seahorizon", along, y0 + hh * 0.4, wide, 0.03, 0.065, "#e8eef4", [0.7, 0.75, 0.8])
            for i, (fu, fy) in enumerate([(-0.27, 0.78), (0.18, 0.64), (0.3, 0.86)]):
                put("gull", along + fu * wide, y0 + hh * fy, 0.16, 0.025, 0.07, "#ffffff", [0.8, 0.8, 0.8], 0.06)
            nb = max(2, int(wide // 0.8))
            for i in range(1, nb):
                put("seamull", along - wide / 2 + wide * i / nb, (y0 + y1) / 2, 0.06, hh, 0.06, STONE, None, 0.1)
            put("seatransom", along, y0 + hh * 0.55, wide, 0.06, 0.06, STONE, None, 0.1)
            put("seafr_top", along, y1 + 0.08, wide + 0.3, 0.16, 0.16, STONE, None, 0.1)
            put("seafr_sill", along, y0 - 0.06, wide + 0.3, 0.12, 0.26, STONE, None, 0.14)
            put("seafr_l", along - wide / 2 - 0.08, (y0 + y1) / 2, 0.16, hh, 0.16, STONE, None, 0.1)
            put("seafr_r", along + wide / 2 + 0.08, (y0 + y1) / 2, 0.16, hh, 0.16, STONE, None, 0.1)
        elif kind == "lampglass":  # a hanging coloured glass lamp, with a light of that colour
            _, x, z, y, col, rgb = p
            iron = hexc("#2a2623")
            g.cyl("lgchain", x, y + 0.12, z, 0.012, max(0.05, H - y - 0.12), iron, sides=6)
            g.cyl("lgcap", x, y + 0.1, z, 0.07, 0.06, iron, r_top=0.03, sides=8)
            g.ball("lgglass", x, y, z, 0.12, hexc(col), "", emit=[v * 0.45 for v in rgb], seg=10, ry=0.15)
            g.cyl("lgfoot", x, y - 0.17, z, 0.04, 0.05, iron, sides=8)
            nm = "n_clamp%d" % len(extra_lights)
            g.empty(nm, (x, y, z))
            extra_lights.append({"n": nm, "type": "point", "color": rgb, "intensity": 2.6, "shadow": False, "range": 4.0, "decay": 2})
        elif kind == "spyglass":  # a brass spyglass on a tripod, pointed out to sea
            _, x, z, yaw = p
            br, dk = hexc("#c09a50"), hexc("#4a3020")
            fx, fz = math.sin(math.radians(yaw)), math.cos(math.radians(yaw))
            for a in (0, 2.1, 4.2):
                g.tube("tripodleg", [(x, 1.05, z), (x + math.cos(a) * 0.32, 0.0, z + math.sin(a) * 0.32)], 0.018, dk, sides=5)
            g.cyl("tripodhead", x, 1.02, z, 0.05, 0.07, br, sides=10)
            g.tube("spytube", [(x - fx * 0.28, 1.2, z - fz * 0.28), (x + fx * 0.45, 1.34, z + fz * 0.45)], 0.04, br, sides=10, rough=0.3)
            g.tube("spytube2", [(x + fx * 0.45, 1.34, z + fz * 0.45), (x + fx * 0.62, 1.38, z + fz * 0.62)], 0.055, hexc("#8a6a28"), sides=10, rough=0.35)
            g.tube("spyeye", [(x - fx * 0.34, 1.19, z - fz * 0.34), (x - fx * 0.28, 1.2, z - fz * 0.28)], 0.025, dk, sides=8)
            solids.append((x - 0.3, z - 0.3, x + 0.3, z + 0.3))
        elif kind == "grandclock":      # (x, z) a house-high longcase clock standing out from the north wall, dial and pendulum facing the room
            _, x, z = p
            wd = "n"
            pt = wall_pt(wd, x, W, D)
            dk, brn = hexc("#3a2418"), hexc("#5a3a24")
            g.box("gc_plinth", x, 0.3, z, 2.4, 0.6, 1.8, dk)
            g.box("gc_body", x, 3.6, z, 1.9, 6.0, 1.4, brn)
            g.box("gc_waist", x, 1.7, z + 0.72, 1.2, 2.2, 0.06, dk)          # pendulum door frame
            wbox(g, "gc_glass", wd, pt, 0, 1.7, 0.9, 1.9, z + 0.74, 0.03, hexc("#1c1612"), "", emit=[0.1, 0.07, 0.04])
            g.tube("gc_rod", [pt(0, 2.5, z + 0.78), pt(0.15, 0.95, z + 0.78)], 0.02, hexc("#b08a38"), sides=5, rough=0.4)
            bx, by, bz = pt(0.15, 0.95, z + 0.8)
            g.ball("gc_bob", bx, by, bz, 0.26, hexc("#c89a3a"), "", emit=[0.18, 0.12, 0.03], seg=12, ry=0.26, rough=0.35)
            g.box("gc_dialbox", x, 5.2, z + 0.72, 2.2, 2.6, 0.1, dk)
            dial(g, wd, pt, 0, 5.2, 1.0, z + 0.78, 305, 60)
            g.box("gc_cornice", x, 6.75, z, 2.3, 0.3, 1.7, dk)
            g.box("gc_hood", x, 7.1, z, 1.9, 0.45, 1.4, brn)
            g.box("gc_crown", x, 7.5, z, 1.3, 0.35, 1.0, dk)
            g.ball("gc_finial", x, 7.95, z, 0.18, hexc("#b08a38"), seg=8, rough=0.4)
            solids.append((x - 1.2, z - 0.9, x + 1.2, z + 0.9))
        elif kind == "clockcase":      # (x, wall, w, h, colour) a tall case clock against the north or south wall, with a dial
            _, x, wd, w, h, col = p
            pt = wall_pt(wd, x, W, D)
            depth = 0.5
            wbox(g, "cc_body", wd, pt, 0, h / 2, w, h, depth / 2, depth, hexc(col))
            wbox(g, "cc_base", wd, pt, 0, 0.15, w + 0.1, 0.3, depth / 2 + 0.03, depth + 0.06, hexc("#2a1c12"))
            wbox(g, "cc_hood", wd, pt, 0, h + 0.1, w + 0.1, 0.2, depth / 2 + 0.03, depth + 0.06, hexc("#2a1c12"))
            wbox(g, "cc_glass", wd, pt, 0, h * 0.28, w * 0.5, h * 0.3, depth + 0.01, 0.03, hexc("#1c1612"), "", emit=[0.1, 0.07, 0.04])
            dial(g, wd, pt, 0, h * 0.72, w * 0.36, depth + 0.02, (x * 37) % 360, (x * 211) % 360)
            wx, wy, wz = pt(0, h * 0.28, depth + 0.04)
            g.ball("cc_bob", wx, wy, wz, 0.07, hexc("#b08a38"), seg=8, rough=0.4)
            a, b = pt(-w / 2, 0, 0), pt(w / 2, 0, depth)
            solids.append((min(a[0], b[0]), min(a[2], b[2]), max(a[0], b[0]), max(a[2], b[2])))
        elif kind == "wallclock":      # (x, wall, y, r, hour_deg, min_deg) a round clock hung on a wall
            _, x, wd, y, rr, hd, md = p
            pt = wall_pt(wd, x, W, D)
            dial(g, wd, pt, 0, y, rr, 0.1, hd, md)
        elif kind == "portrait":      # (x, wall, w, h, y0, seed) a gilt-framed painted portrait; seed picks sitter and colours
            _, x, wd, w, h, y0, seed = p
            pt = wall_pt(wd, x, W, D)
            gilt = hexc("#a88838")
            cy = y0 + h / 2
            fr = 0.09
            wbox(g, "pf_back", wd, pt, 0, cy, w, h, 0.05, 0.06, hexc("#2a1c12"))
            for nm, uu, yy, ww, hh in (("t", 0, y0 + h - fr / 2, w, fr), ("b", 0, y0 + fr / 2, w, fr), ("l", -w / 2 + fr / 2, cy, fr, h), ("r", w / 2 - fr / 2, cy, fr, h)):
                wbox(g, "pf_" + nm, wd, pt, uu, yy, ww, hh, 0.09, 0.1, gilt, rough=0.45)
            bgs = ["#2e3a40", "#3e2a2a", "#2e3a2a", "#40362a", "#2a2e44"]
            coats = ["#7a2a30", "#2a4a6a", "#3a5a3a", "#6a5a2a", "#5a3a5a"]
            skin = ["#e0b898", "#c89870", "#e8c4a8", "#d8a880", "#e8d0b8"]
            hair = ["#d8d4cc", "#2a1c14", "#8a8a8a", "#6a3a1a", "#e8e0d0"]
            k = int(seed) % 5
            wbox(g, "pf_canvas", wd, pt, 0, cy, w - 2 * fr, h - 2 * fr, 0.1, 0.03, hexc(bgs[k]), rough=0.9)
            if seed == 3:      # the old cat, painted asleep
                fx, fy, fz = pt(0, y0 + h * 0.36, 0.17)
                g.ball("cat_body", fx, fy, fz, w * 0.3, hexc("#d89850"), seg=10, ry=h * 0.2, rough=0.9)
                hx, hy, hz = pt(w * 0.14, y0 + h * 0.52, 0.2)
                g.ball("cat_head", hx, hy, hz, w * 0.14, hexc("#d89850"), seg=10, rough=0.9)
                for sgn in (-1, 1):
                    ex, ey, ez = pt(w * (0.14 + sgn * 0.08), y0 + h * 0.64, 0.2)
                    g.ball("cat_ear", ex, ey, ez, w * 0.045, hexc("#c08040"), seg=6, ry=h * 0.07, rough=0.9)
                    ex, ey, ez = pt(w * (0.14 + sgn * 0.05), y0 + h * 0.53, 0.35)
                    g.box("cat_eye", ex, ey, ez, 0.07, 0.015, 0.015, hexc("#2a1c14"))
            else:
                bx, by, bz = pt(0, y0 + h * 0.22, 0.17)
                g.ball("pf_coat", bx, by, bz, w * 0.34, hexc(coats[k]), seg=10, ry=h * 0.24, rough=0.9)
                hx, hy, hz = pt(0, y0 + h * 0.58, 0.19)
                g.ball("pf_head", hx, hy, hz, w * 0.17, hexc(skin[k]), seg=10, ry=h * 0.17, rough=0.8)
                hx, hy, hz = pt(0, y0 + h * 0.66, 0.17)
                g.ball("pf_hair", hx, hy, hz, w * 0.19, hexc(hair[k]), seg=10, ry=h * 0.1, rough=0.9)
                for sgn in (-1, 1):
                    ex, ey, ez = pt(sgn * w * 0.07, y0 + h * 0.6, 0.35)
                    g.box("pf_eye", ex, ey, ez, 0.05, 0.012, 0.012, hexc("#2a1c14"))
                mx, my, mz = pt(0, y0 + h * 0.51, 0.35)
                g.box("pf_mouth", mx, my, mz, 0.08, 0.012, 0.012, hexc("#8a4a40"))
        elif kind == "mapwall":      # (x, wall, w, h, y0, seed) a framed parchment map: coast, islands, a red route and a compass
            _, x, wd, w, h, y0, seed = p
            pt = wall_pt(wd, x, W, D)
            cy = y0 + h / 2
            ink, red = hexc("#3a2a1c"), hexc("#a02a28")
            wbox(g, "mw_frame", wd, pt, 0, cy, w + 0.16, h + 0.16, 0.05, 0.08, hexc("#4a3020"))
            wbox(g, "mw_sheet", wd, pt, 0, cy, w, h, 0.1, 0.03, hexc("#d8c490"), rough=0.95)
            sd = int(seed) + 1
            coast = []
            for i in range(11):
                ang = i * 2 * math.pi / 11
                rad = 0.28 + 0.07 * math.sin(ang * 3 + sd) + 0.04 * math.cos(ang * 5 + sd * 2)
                coast.append(pt(w * 0.5 * (-0.1 + rad * 1.6 * math.cos(ang)), cy + h * rad * 1.5 * math.sin(ang), 0.13))
            g.tube("mw_coast", coast, 0.012, ink, closed=True, sides=4)
            for j in range(3):
                ix_, iy_, iz_ = pt(w * (0.32 - 0.07 * j * sd % 3), cy + h * (0.3 - 0.22 * j), 0.15)
                g.ball("mw_isle", ix_, iy_, iz_, 0.05 + 0.02 * j, hexc("#8a7a50"), seg=6, ry=0.015, rough=0.95)
            g.tube("mw_route", [pt(w * -0.3, cy - h * 0.25, 0.14), pt(-w * 0.05, cy - h * 0.05, 0.14), pt(w * 0.1, cy + h * 0.12, 0.14), pt(w * 0.3, cy + h * 0.28, 0.14)], 0.01, red, sides=4)
            rx, ry_, rz = pt(w * 0.3, cy + h * 0.28, 0.16)
            g.ball("mw_x", rx, ry_, rz, 0.035, red, seg=6, rough=0.8)
            comp = [pt(-w * 0.36 + 0.13 * math.sin(math.radians(a)), y0 + h * 0.18 + 0.13 * math.cos(math.radians(a)), 0.13) for a in range(0, 360, 30)]
            g.tube("mw_compass", comp, 0.008, ink, closed=True, sides=4)
            g.tube("mw_needle", [pt(-w * 0.36, y0 + h * 0.18 - 0.17, 0.14), pt(-w * 0.36, y0 + h * 0.18 + 0.17, 0.14)], 0.01, red, sides=4)
        elif kind == "maptable":      # (x, z, w, d) a big map table: the castle drawn on it in rooms and corridors, a red thread, an inkwell
            _, x, z, w, d = p
            g.box("mt_top", x, 0.88, z, w, 0.1, d, hexc("#6a4a2a"))
            for sx in (-1, 1):
                for sz in (-1, 1):
                    g.box("mt_leg", x + sx * (w / 2 - 0.12), 0.42, z + sz * (d / 2 - 0.12), 0.14, 0.84, 0.14, hexc("#4a3020"))
            g.box("mt_sheet", x, 0.935, z, w - 0.2, 0.02, d - 0.2, hexc("#d8c490"), rough=0.95)
            ink = hexc("#4a3a28")
            for i, (u, v, ww, hh) in enumerate([(-0.3, -0.25, 0.7, 0.45), (0.25, -0.2, 0.5, 0.35), (-0.1, 0.3, 0.9, 0.12), (0.35, 0.3, 0.35, 0.3), (-0.4, 0.05, 0.12, 0.5)]):
                g.box("mt_room%d" % i, x + u * w * 0.5, 0.95, z + v * d * 0.5, ww * w * 0.4, 0.012, hh * d * 0.4, ink, rough=0.95)
            g.tube("mt_thread", [(x - 0.45 * w, 0.99, z + 0.3 * d), (x - 0.1 * w, 0.99, z + 0.05 * d), (x + 0.2 * w, 0.99, z - 0.2 * d), (x + 0.38 * w, 0.99, z - 0.28 * d)], 0.008, hexc("#a02a28"), sides=4)
            g.ball("mt_pin", x + 0.38 * w, 1.0, z - 0.28 * d, 0.03, hexc("#a02a28"), seg=6)
            g.cyl("mt_inkwell", x + w * 0.38, 0.94, z + d * 0.36, 0.05, 0.08, hexc("#1c1c28"), sides=8)
            g.tube("mt_quill", [(x + w * 0.38, 1.02, z + d * 0.36), (x + w * 0.38 + 0.12, 1.2, z + d * 0.36 + 0.03)], 0.006, hexc("#e8e0d0"), sides=4)
            solids.append((x - w / 2, z - d / 2, x + w / 2, z + d / 2))
        elif kind == "candles":      # (x, z) a tall iron candle stand: tripod foot, post, three tiers of lit candles, a hanging crown
            _, x, z = p
            iron = hexc("#2a2623")
            wax = hexc("#e8dcc0")
            g.cyl("cs_foot", x, 0.0, z, 0.38, 0.1, iron, r_top=0.26, sides=10)
            g.cyl("cs_post", x, 0.1, z, 0.045, 1.9, iron, sides=8)
            g.cyl("cs_knop", x, 0.9, z, 0.09, 0.1, iron, sides=8)
            n = 0
            for ti, (yy, rr, cnt) in enumerate(((1.1, 0.5, 8), (1.55, 0.36, 6), (1.95, 0.22, 4))):
                ring = [(x + rr * math.cos(a * math.pi / 8), yy, z + rr * math.sin(a * math.pi / 8)) for a in range(16)]
                g.tube("cs_ring%d" % ti, ring, 0.016, iron, closed=True, sides=5)
                g.tube("cs_arm%d" % ti, [(x, yy - 0.02, z), (x + rr, yy - 0.02, z)], 0.014, iron, sides=4)
                g.tube("cs_arm%db" % ti, [(x, yy - 0.02, z), (x, yy - 0.02, z + rr)], 0.014, iron, sides=4)
                g.tube("cs_arm%dc" % ti, [(x, yy - 0.02, z), (x - rr, yy - 0.02, z)], 0.014, iron, sides=4)
                g.tube("cs_arm%dd" % ti, [(x, yy - 0.02, z), (x, yy - 0.02, z - rr)], 0.014, iron, sides=4)
                for c in range(cnt):
                    a = 2 * math.pi * c / cnt + ti * 0.4
                    cx_, cz_ = x + rr * math.cos(a), z + rr * math.sin(a)
                    hh = 0.14 + 0.06 * ((c + ti) % 3)
                    g.cyl("candle%d" % n, cx_, yy, cz_, 0.028, hh, wax, rough=0.7, sides=8)
                    g.ball("flame%d" % n, cx_, yy + hh + 0.045, cz_, 0.022, hexc("#ffd890"), "", emit=[1.0, 0.72, 0.3], seg=6, ry=0.05)
                    n += 1
            g.ball("cs_finial", x, 2.05, z, 0.05, iron, seg=6)
            solids.append((x - 0.5, z - 0.5, x + 0.5, z + 0.5))
            lamps.append((x, z, 1.9))
        elif kind == "pillar":      # (x, z, r, h) a round stone pillar with a plinth and a capital
            _, x, z, rr, hh = p
            pc = hexc("#8a7e6c")
            g.box("pl_plinth", x, 0.14, z, rr * 3.0, 0.28, rr * 3.0, hexc("#6a6054"))
            g.cyl("pl_base", x, 0.28, z, rr * 1.35, 0.14, pc, sides=12)
            g.cyl("pl_shaft", x, 0.42, z, rr, hh - 0.9, pc, r_top=rr * 0.88, sides=12)
            g.cyl("pl_neck", x, hh - 0.48, z, rr * 0.88, 0.1, hexc("#6a6054"), r_top=rr * 1.2, sides=12)
            g.cyl("pl_cap", x, hh - 0.38, z, rr * 1.2, 0.2, pc, r_top=rr * 1.55, sides=12)
            g.box("pl_abacus", x, hh - 0.1, z, rr * 3.4, 0.2, rr * 3.4, hexc("#6a6054"))
            solids.append((x - rr * 1.3, z - rr * 1.3, x + rr * 1.3, z + rr * 1.3))
        elif kind == "brazier":      # (x, z) a great iron brazier on a stepped dais: the hall's landmark, a steady fire at its heart
            _, x, z = p
            iron = hexc("#2a2623")
            g.cyl("bz_dais", x, 0.0, z, 1.4, 0.12, hexc("#7a7064"), r_top=1.3, sides=20)
            g.cyl("bz_step", x, 0.12, z, 1.0, 0.1, hexc("#8a7e6c"), r_top=0.95, sides=20)
            for k in range(3):
                a = k * 2 * math.pi / 3 + 0.5
                g.tube("bz_leg%d" % k, [(x + 0.55 * math.cos(a), 0.22, z + 0.55 * math.sin(a)), (x + 0.15 * math.cos(a), 1.0, z + 0.15 * math.sin(a))], 0.035, iron, sides=5)
            g.cyl("bz_stem", x, 0.9, z, 0.08, 0.5, iron, sides=8)
            g.cyl("bz_bowl", x, 1.3, z, 0.22, 0.32, iron, r_top=0.5, sides=14)
            g.cyl("bz_coals", x, 1.6, z, 0.46, 0.04, hexc("#8a3a14"), "", emit=[0.8, 0.28, 0.06], sides=14)
            for k, (dx, dz, hh, rr) in enumerate(((0, 0, 0.5, 0.2), (0.15, 0.05, 0.34, 0.13), (-0.12, -0.1, 0.38, 0.14))):
                g.ball("bz_fire%d" % k, x + dx, 1.72 + hh * 0.4, z + dz, rr, hexc("#ffb050"), "", emit=[1.0, 0.55, 0.15], seg=8, ry=hh * 0.6)
            solids.append((x - 1.2, z - 1.2, x + 1.2, z + 1.2))
            lamps.append((x, z, 1.9))
        elif kind == "furn":      # a plain box of furniture (phase_rooms.py)
            _, nm, x, z, w, d, h, col, y0 = p
            g.box("prop_" + nm.replace(" ", "_"), x, y0 + h / 2, z, w, h, d, hexc(col), rough=0.85)
            if y0 < 0.9 and h > 0.3:
                solids.append((x - w / 2, z - d / 2, x + w / 2, z + d / 2))
        elif kind == "solid":      # somewhere you cannot walk, with nothing built there (a hidden room's script draws it)
            _, x0, z0, x1, z1 = p
            solids.append((x0, z0, x1, z1))
        elif kind == "floatlamp":
            _, x, z = p
            y = 1.7
            g.cyl("floatlamp_glow%d" % len(lamps), x, y - 0.17, z, 0.12, 0.34, hexc("#f2c890"), "", emit=[0.62, 0.42, 0.2], sides=10, r_top=0.12)      # a paper lantern, drifting (a warm glow, not a white hole)
            g.ball("floatlamp_belly%d" % len(lamps), x, y, z, 0.15, hexc("#f2c890"), "", emit=[0.62, 0.42, 0.2], seg=10, ry=0.14)
            g.cyl("floatlamp_cap%d" % len(lamps), x, y + 0.15, z, 0.08, 0.05, hexc("#7a5a30"), sides=10, rough=0.5)
            g.cyl("floatlamp_foot%d" % len(lamps), x, y - 0.2, z, 0.08, 0.04, hexc("#7a5a30"), sides=10, rough=0.5)
            lamps.append((x, z, y))
    # lights
    soft = set()
    for i, lp in enumerate(lamps):
        x, z = lp[0], lp[1]
        y = lp[2] if len(lp) > 2 else 2.4
        if court:
            if court_lights < 4:
                nm = moods_names[court_lights]
                court_lights += 1
                g.empty(nm, (x, y, z))
                if len(lp) > 2:     # a floating lantern hangs at face height among the columns: soft, or it bleaches faces and column sides white
                    soft.add(nm)
                    lights.append({"n": nm, "type": "point", "color": [1, 0.69, 0.38], "intensity": 11.0 * FLOAT_SOFT, "shadow": False, "range": 5.5, "decay": 2})
                else:
                    lights.append({"n": nm, "type": "point", "color": [1, 0.69, 0.38], "intensity": 11.0, "shadow": False, "range": 9, "decay": 2})
        else:
            nm = "n_lamp%d" % i
            g.empty(nm, (x, y, z))
            lights.append({"n": nm, "type": "point", "color": [1.0, 0.72, 0.4], "intensity": 4.5 * r.get("lamp_scale", 1.0), "shadow": False, "range": 6.0, "decay": 2})
    lights += extra_lights
    if court:
        for nm, pos in (("n1", (W / 2, 14, D / 2)), ("n3", (W / 2, 14, D / 2)), ("n5", (W / 2, 6, D / 2))):
            g.empty(nm, pos)
        garden = json.load(open(OUT / "garden.json"))
        keep = {l["n"]: l for l in garden["lights"] if l["n"] in ("n1", "n3", "n5")}
        lights = [keep["n1"], keep["n3"], keep["n5"]] + lights
    else:
        g.empty("n_hemi", (W / 2, H, D / 2))
        lights.append({"n": "n_hemi", "type": "hemisphere", "color": [1.0, 0.82, 0.6], "ground": [0.25, 0.18, 0.12], "intensity": r.get("hemi", 0.32)})   # lamplit halls: the lamps make the light, pools between them
    g.write(OUT / f"{rid}.glb")

    # walking grid
    nx, nz = int(W / CELL) + 1, int(D / CELL) + 1
    m = 0.4 if court else 0.3
    cells = []
    for iz in range(nz):
        for ix_ in range(nx):
            x, z = ix_ * CELL, iz * CELL
            ok = m <= x <= W - m and m <= z <= D - m
            if ok:
                for (x0, z0, x1, z1) in solids:
                    if x0 - 0.25 < x < x1 + 0.25 and z0 - 0.25 < z < z1 + 0.25:
                        ok = False
                        break
            cells.append("1" if ok else "0")
    # through an arch the floor runs on to the threshold (the wall plane), 0.35 m clear of either jamb
    for wall, os in holes.items():
        for o in os:
            lo, hi = o["x"] - o["w"] / 2 + 0.35, o["x"] + o["w"] / 2 - 0.35
            for iz in range(nz):
                for ix_ in range(nx):
                    x, z = ix_ * CELL, iz * CELL
                    u, depth = (x, z if wall == "n" else D - z) if wall in "ns" else (z, x if wall == "w" else W - x)
                    if lo <= u <= hi and -1e-6 <= depth < m and not any(x0 - 0.25 < x < x1 + 0.25 and z0 - 0.25 < z < z1 + 0.25 for (x0, z0, x1, z1) in solids):
                        cells[iz * nx + ix_] = "1"
    # things you use: the doors, then what is there to do
    ix = []
    doors_json = {}
    for d in r["doors"]:
        key, wall, along, thing, to, label, sign = d[:7]
        closed = d[7] if len(d) > 7 else ""
        dp = door_place(r, wall, along)
        dp["arrive"] = clear_arrival(dp["arrive"], wall, cells, nx, nz)
        ev = [{"t": 0, "type": "go", "to": to.split("/")[0]}] if to else [{"t": 0, "type": "toast", "text": closed}]
        ix.append({"label": thing, "enabled": True, "kind": "point", "range": 3.0, "loop": 0, "cone": 0.6, "wide": False, "level": 0, "pos": dp["pos"],
                   "steps": [{"dur": 0.6, "tracks": [], "lights": [], "events": ev, "labels": {}, "enabled": {}, "mode": "walk", "level": 0, "label": thing}]})
        dj = {"thing": thing, "build": dp["build"], "wide": 1.6 if (r["D"] > 2.5 or wall in "ns") and not (r["D"] < 2.5 and wall in "we" and False) else 1.6,
              "high": 2.9 if court else 2.7, "sign": sign, "arrive": dp["arrive"]}
        if "door_size" in r:      # a tall room's gateways, in proportion to it
            dj["wide"], dj["high"] = r["door_size"]
        a = vistas.arch(rid, key)
        dj["kind"] = a["kind"] if a else "door"
        if a:
            dj.update(wide=a["wide"], high=a["high"], gap=a["gap"])
        if to:
            dj["to"] = to
            if label:
                dj["label"] = label
        else:
            dj["closed"] = closed
        doors_json[key] = dj
    for thing in r["things"]:
        (x, y, z, label, say, secret), sit = thing[:6], (thing[6] if len(thing) > 6 else None)
        ev = [{"t": 0, "type": "secret", "text": say, "journal": secret}] if secret else [{"t": 0, "type": "toast", "text": say}]
        step = {"dur": 0.8, "tracks": [], "lights": [], "events": ev, "labels": {}, "enabled": {}, "mode": "walk", "level": 0, "label": label}
        if sit:      # an optional 7th entry (eye x, eye y, eye z, yaw, pitch): E sits you down there, any walk key stands you up
            vx, vy, vz, vyaw, vpitch = sit
            step.update({"mode": "sit", "dur": 1.2,
                         "cam": [[0, vx, vy, vz, vyaw, vpitch], [1.2, vx, vy, vz, vyaw, vpitch]],
                         "view": {"x": vx, "y": vy, "z": vz, "yaw": vyaw, "pitch": vpitch, "fov": 70}})
        ix.append({"label": label, "enabled": True, "kind": "point", "range": 2.6, "loop": 0, "cone": 0.6, "wide": False, "level": 0, "pos": [x, y, z],
                    "steps": [step]})
    for seat in r.get("seats", []):      # seats you really sit on (make_simple_rooms.sit_ix)
        ix.append(M.sit_ix(*seat))
    first = doors_json[r["doors"][0][0]]["arrive"] if r["doors"] else r["spawn"]      # a hidden room has no door: you come in by its hidden way
    kit = "court" if court else "halls"
    moods = []
    start = {"exposure": 1.0, "bg": [0.03, 0.025, 0.02]}
    if court:
        garden = json.load(open(OUT / "garden.json"))
        names = {l["n"] for l in lights}
        for mo in garden["moods"]:
            mo = json.loads(json.dumps(mo))
            mo["lights"] = {k: v for k, v in mo["lights"].items() if k in names}
            for k in soft & set(mo["lights"]):      # the garden's lamp posts, dimmed to a floating lantern's glow
                mo["lights"][k]["intensity"] = round(mo["lights"][k]["intensity"] * FLOAT_SOFT, 4)
                mo["lights"][k]["range"] = 5.5
            if mo["id"] in MOON_FILL and not r.get("night"):      # a court at night reads: a cool moon key and a blue sky fill (visual_findings: courts were near black)
                key, hemi, hc = MOON_FILL[mo["id"]]
                for k, v in (("n3", key), ("n5", hemi)):
                    if k in mo["lights"]:
                        mo["lights"][k]["intensity"] = v
                if "n3" in mo["lights"]:
                    mo["lights"]["n3"]["color"] = [0.66, 0.76, 1.0]
                if "n5" in mo["lights"]:
                    mo["lights"]["n5"]["color"] = hc
            moods.append(mo)
        start = garden["start"]
    data = {"id": rid, "kit": kit, "title": r["title"], "where": r["where"], "intro": r["intro"], "physical": court,
            "spawn": {"x": first[0], "z": first[1], "yaw": first[2], "pitch": 0.0}, "eye": 1.62, "walk": 1.7, "run": 3.1, "fov": 70,
            "env": None, "grid": {"cell": CELL, "x0": 0, "z0": 0, "nx": nx, "nz": nz, "levels": [{"y": 0, "cells": "".join(cells)}], "heights": []},
            "named": {}, "start": start, "lights": lights, "glows": [], "sprites": [], "points": [], "lines": [], "instances": [], "shaders": [],
            "spins": [], "sways": [], "hidden": [], "labels": [i["label"] for i in ix], "enabled": [True] * len(ix), "ix": ix, "moods": moods}
    if r.get("night"):
        data["night"] = True
    (OUT / f"{rid}.json").write_text(json.dumps(data, separators=(",", ":")), encoding="utf-8")
    scene = f'[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://scripts/wing.gd" id="1"]\n\n[node name="{rid}" type="Node3D"]\nscript = ExtResource("1")\nid = "{rid}"\n'
    (GAME / "scenes/wings" / f"{rid}.tscn").write_text(scene)
    print(rid, f"{W}x{D}", len(r["props"]), "props", len(doors_json), "doors", len(r["things"]), "things")
    out = {"title": r["title"], "live": True, "maze": True, "scene": f"res://scenes/wings/{rid}.tscn", "at": r["at"], "size": [W, H, D], "doors": doors_json}
    if r.get("hidden"):      # a hidden room (hidden_rooms.py): no doors, reached only by its way in data/passages.json
        out.update(maze=False, hidden=True)
    return out


# ---------------------------------------------------------------- the rest of the castle
PATCH = {
 # existing rooms get their way into the new ones
 ("library", "court"): dict(live=True, to="fountain-court/library", label="go out to the Fountain Court", arrive=[7.6, 5.5, 1.5708, 0]),
 ("library", "west"): dict(live=True),
 ("garden", "court"): dict(to="tree-court/garden", live=True, arrive=[25.0, 9.1, 1.5708, 0], label="go back through the moonlit door"),
 ("observatory", "stair"): dict(live=True, to="cloister-walk/star", arrive=[-3.0, 0.3, -1.5708, 0], label="go down the spiral stair"),
 ("potion-lab", "corridor"): dict(live=True, arrive=[-2.3, 0.6, -1.2217, 0]),
 ("dining-hall", "kitchen"): dict(to="kitchen/dining", live=True, label="go through to the Kitchen", arrive=[1.3, 3.0, -1.5708, 0]),
}
ADDED_DOORS = {   # a thing the room did not have: Castle.add_doors puts it in
 ("entrance-hall", "terrace"): dict(add=True, live=True, thing="go out to the garden door", to="sea-terrace/hall", label="go out to the Sea Terrace",
                                    build=[11.6, 0.0, 10.97, 180], wide=1.6, high=2.9, sign="The Sea Terrace", arrive=[11.6, 9.6, 0.0, 0]),
}
ADDED_DOORS.update({
 ("entrance-hall", "headmaster"): dict(add=True, live=True, thing="climb the east stair to the Headmaster's Office", to="headmaster/hall", label="climb to the Headmaster's Office",
                                       # z 9.95, 1.4 wide (9.25-10.65): 0.55 m of wall clear of the East Hall arch (6.3-8.7), maze_check
                                       build=[13.97, 0.0, 9.95, -90], wide=1.4, high=2.7, sign="The Headmaster's Office", arrive=[13.0, 9.95, 1.5708, 0]),
 ("west-corridor", "lecture"): dict(add=True, live=True, thing="go in to the Lecture Hall", to="lecture-hall/corridor", label="go in to the Lecture Hall",
                                    build=[27.0, 0.0, 0.03, 0], wide=1.6, high=2.7, sign="The Lecture Hall", arrive=[27.0, 0.9, 3.1416, 0]),
})
import phase_rooms
ROOMS.update(phase_rooms.ROOMS)
PATCH.update(phase_rooms.PATCH)
EXPORTED = {"elenwes-room"}      # exported from the web room (export_rooms.py), not built here: merge() only sets its doors
ADDED_DOORS.update(phase_rooms.ADDED)
import hub_rooms      # the hub plan: the Entrance Hall in the middle of the front, halls and alcoves out from it every way
ROOMS.update(hub_rooms.ROOMS)
import labyrinth_rooms      # the labyrinth overhaul: squeezes, grand halls, new wings, loops and dead ends worth finding
ROOMS.update(labyrinth_rooms.ROOMS)
labyrinth_rooms.wire(ROOMS)
import grand_rooms      # a few halls made grandiose: wider, taller (Forest, 19 Dec)
grand_rooms.apply(ROOMS)
hub_rooms.AT.update(labyrinth_rooms.AT)
import great_stair_rooms      # the Great Stair (FWI-319): the old Wren Tower landings become landings of one stair, built in the Entrance Hall's scene
great_stair_rooms.wire(ROOMS)
for _gone in great_stair_rooms.GONE:
    hub_rooms.AT.pop(_gone, None)
ADDED_DOORS.pop(("entrance-hall", "tower"), None)
import hidden_rooms      # milestone 4: the castle's discoveries as small hidden rooms, each with one working thing (FWI-326)
ROOMS.update(hidden_rooms.ROOMS)
hub_rooms.AT.update(hidden_rooms.AT)
hidden_rooms.apply_clues(ROOMS)
PATCH.update({
 ("entrance-hall", "dining"): dict(to="portrait-hall/hall", label="go west to the Portrait Hall", sign="The Portrait Hall"),
 ("entrance-hall", "cloister"): dict(to="east-hall/hall", label="go east to the East Hall", sign="The East Hall", live=True),
 ("dining-hall", "hall"): dict(to="portrait-hall/dining", label="go out to the Portrait Hall", sign="The Portrait Hall"),
})
SIMPLE_OUT = {   # the little rooms, each now with its door out into the castle
 "laundry": ("washing-court/laundry", None, []),
 "infirmary": ("washing-court/infirmary", None, []),
 "boathouse": ("cliff-garden/boathouse", None, []),
 "cove-hut": ("cliff-garden/cove", None, []),
 "post-room": ("east-hall/post", [4.1, 1.25, 1.5708, 0], []),   # along the strip of floor by the north wall, the sorting table to your left
}


def open_spot(g, x, z, yaw):
    """Where you come in to a little room: floor with room round you and a long look ahead (wing_walk._roomy_start moves you
    anywhere cramped: 0.9 m round your eye, 3 m of view), as near (x, z) as that allows, facing yaw or the nearest clear turn."""
    def walk(px, pz):
        i, j = round((px - g["x0"]) / g["cell"]), round((pz - g["z0"]) / g["cell"])
        return 0 <= i < g["nx"] and 0 <= j < g["nz"] and g["levels"][0]["cells"][j * g["nx"] + i] == "1"
    def room_round(px, pz, r):
        return all(walk(px + r * math.cos(a * math.pi / 8), pz + r * math.sin(a * math.pi / 8)) for a in range(16))
    def ahead(px, pz, y):
        k = 1
        while k <= 40 and walk(px - math.sin(y) * k * 0.1, pz - math.cos(y) * k * 0.1):
            k += 1
        return (k - 1) * 0.1
    spots = sorted(((g["x0"] + i * g["cell"], g["z0"] + j * g["cell"]) for j in range(g["nz"]) for i in range(g["nx"])),
                   key=lambda p: (p[0] - x) ** 2 + (p[1] - z) ** 2)
    turns = [t * math.pi / 8 for t in (0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6, 7, -7, 8)]
    for need_round, need_ahead in ((0.85, 3.6), (0.65, 3.0), (0.5, 2.4), (0.4, 1.6), (0.0, 1.1)):
        for px, pz in spots[:8000]:
            if not walk(px, pz) or not room_round(px, pz, need_round):
                continue
            for t in turns:
                if ahead(px, pz, yaw + t) >= need_ahead:
                    y = yaw + t
                    return [round(px, 2), round(pz, 2), round(math.atan2(math.sin(y), math.cos(y)), 4), 0]
    return [x, z, yaw, 0]


def merge(rooms):
    path = GAME / "data/castle.json"
    c = json.load(open(path))
    for rid, rj in rooms.items():
        c["rooms"][rid] = rj
    for (rid, dk), patch in PATCH.items():
        c["rooms"][rid]["doors"][dk].update(patch)
        c["rooms"][rid]["doors"][dk].pop("closed", None)
    for rid, (to, arrive, alias) in SIMPLE_OUT.items():
        d = json.load(open(OUT / f"{rid}.json"))
        sp = d["spawn"]
        a = arrive or open_spot(d["grid"], sp["x"], sp["z"], sp["yaw"])
        size = [d["grid"]["nx"] * CELL, 3.0, d["grid"]["nz"] * CELL]
        doors = {"out": {"thing": "go back out", "to": to, "label": "go back out", "arrive": a}}
        for al in alias:
            doors[al] = {"arrive": a}
        c["rooms"][rid] = {"title": d["title"], "live": True, "scene": f"res://scenes/wings/{rid}.tscn", "at": c["rooms"].get(rid, {}).get("at", [0, 0, 0]), "size": size, "doors": doors}
    # the Glass Tower's own spawn is off its walking floor: come in from the corridor onto the nearest open floor
    pl = json.load(open(OUT / "potion-lab.json"))
    c["rooms"]["potion-lab"]["doors"]["corridor"]["arrive"] = open_spot(pl["grid"], -2.3, 0.6, -1.2217)
    # the kitchen (exported from web/kitchen, 9 x 7 m): its own garden door goes out to the Herb Garth, its arch to the Dining Hall
    kd = json.load(open(OUT / "kitchen.json"))
    garth = open_spot(kd["grid"], 1.2, 1.4, -1.5708)
    c["rooms"]["kitchen"] = {"title": kd["title"], "live": True, "scene": "res://scenes/wings/kitchen.tscn", "at": c["rooms"].get("kitchen", {}).get("at", [0, 0, 0]),
                             "size": [9.0, 3.1, 7.0], "doors": {
        "garth": {"thing": "open the garden door", "to": "herb-garth/kitchen", "label": "go out to the Herb Garth", "live": True, "arrive": garth},
        "out": {"arrive": garth},
        "dining": {"thing": "walk through to the dining hall", "to": "dining-hall/kitchen", "label": "go through to the Dining Hall", "live": True,
                   "arrive": open_spot(kd["grid"], 7.9, 3.0, 1.5708)}}}
    # the web kitchen's own cellar steps (its pantry, south-west: the hole at 1.55, 5.3, entered from the gap at x 2.1-3.0) go down to the Wine Cellar
    c["rooms"]["kitchen"]["doors"]["cellar"] = {"thing": "go down the cellar steps", "to": "wine-cellar/kitchen", "label": "go down to the Wine Cellar", "live": True,
                                                "arrive": open_spot(kd["grid"], 2.55, 4.0, 3.1416)}
    # the study (exported from web/study, 6.4 x 7 m, second floor south of the library gallery): its north door goes out to the gallery,
    # its blue-green rain door (west wall, opens only in the rain) to the Rain Room
    sd = json.load(open(OUT / "study.json"))
    c["rooms"]["study"] = {"title": sd["title"], "live": True, "scene": "res://scenes/wings/study.tscn", "at": c["rooms"].get("study", {}).get("at", [-3.15, 7.6, -6.8]),
                           "size": [6.4, 3.6, 7.0], "doors": {
        "library": {"thing": "open the door to the gallery", "to": "library/study", "label": "go out to the Library gallery", "live": True,
                    "arrive": [1.0, 0.95, -2.2, 0]},   # by the gallery door, facing in: the room's own start
        "rain": {"thing": "open the blue-green door", "to": "rain-room/study", "label": "go through to the Rain Room", "live": True,
                 "arrive": [1.0, 4.72, -1.5708, 0]}}}   # in front of the Rain Room door, looking east along the open floor
    # the library's own Study door (its plaque stays where the library put it) now opens
    c["rooms"]["library"]["doors"]["study"].update({"live": True, "to": "study/library", "label": "go in to the Study", "arrive": [-2.2, -0.7, 3.1416, 1]})
    c["rooms"]["library"]["doors"]["study"].pop("closed", None)
    # Elenwe's room (exported from web/elenwes-room, 4.2 x 4.4 m, north range over the Fountain Court): its own gallery door goes out to the
    # Library, its wardrobe's back panel is the servants' stair down to the Kitchen (the Kitchen's dresser stair comes back up to it)
    ed = json.load(open(OUT / "elenwes-room.json"))
    c["rooms"]["elenwes-room"] = {"title": ed["title"], "live": True, "maze": True, "scene": "res://scenes/wings/elenwes-room.tscn",
                                  "at": c["rooms"]["elenwes-room"]["at"], "size": [4.2, 2.7, 4.4], "doors": {
        "library": {"thing": "open the door to the gallery", "to": "library/elenwe", "label": "go out to the Library gallery", "live": True,
                    "arrive": open_spot(ed["grid"], 0.8, 3.6, 0.0)},
        "kitchen": {"thing": "push the back panel", "to": "kitchen/stair", "label": "go down the servants' stair to the Kitchen", "live": True,
                    "arrive": open_spot(ed["grid"], 0.9, 3.12, -1.67)}}}
    c["rooms"]["kitchen"]["doors"]["stair"] = {"thing": "pull the dresser out from the wall", "to": "elenwes-room/kitchen", "label": "go up the servants' stair to Elenwe's room",
                                               "live": True, "arrive": open_spot(kd["grid"], 5.95, 6.0, 0.0)}
    # (after the little rooms are rebuilt above, so the Kitchen keeps its cellar door)
    for (rid, dk), dj in ADDED_DOORS.items():
        c["rooms"][rid]["doors"][dk] = dj
    # the roof: the tall door on the Top Balcony leads to the pavilion, no longer to the library's top floor
    rt = c["rooms"]["rooftops"]["doors"]["balcony"]
    rt["to"] = "moonwell-pavilion/bridge"
    rt["sign"] = "The Moon Bridge"
    # every room's place on the one castle plan, the Entrance Hall in the middle of the front (hub_rooms.py)
    for rid, at in hub_rooms.AT.items():
        if rid in c["rooms"]:
            c["rooms"][rid]["at"] = at
    missing = sorted(k for k in c["rooms"] if k not in hub_rooms.AT)
    if missing:
        print("not on the hub plan yet (keep their old place):", missing)
    great_stair_rooms.merge(c, open_spot, OUT)
    # milestone 2 (vistas.py): the library's great doors get a place in the library's own metres, so the runtime can line the
    # library up with the hall's arch; every door says what it is ('door' unless set); the arches carry their opening on both sides
    c["rooms"]["library"]["doors"]["great"]["build"] = list(vistas.LIBRARY_GREAT_BUILD)
    for rj in c["rooms"].values():
        for dj in rj.get("doors", {}).values():
            dj.setdefault("kind", "door")
    for a in vistas.ARCHES:
        for ref in (a["a"], a["b"]):
            rid, dk = ref.split("/")
            side = vistas.arch(rid, dk)          # this side's glimpse hide list and what the opening shows and hides (rule 5)
            c["rooms"][rid]["doors"][dk].update(kind=a["kind"], wide=a["wide"], high=a["high"], gap=a["gap"],
                                                glimpse_hide=side["hide"], shows=side["shows"], hides=side["hides"])
            c["rooms"][rid]["doors"][dk].pop("closed", None)
    c["door_keys"] = vistas.door_keys(c["door_keys"])
    c["landmarks_about"] = vistas.LANDMARKS_ABOUT
    c["landmarks"] = vistas.landmarks(c["rooms"])
    c["door_rooms_about"] = "Rooms with 'maze': true are made by scripts/godot/make_maze_rooms.py (design bible 4, row 82)."
    json.dump(c, open(path, "w"), indent=1, ensure_ascii=False)
    print("castle.json:", len(c["rooms"]), "rooms")


if __name__ == "__main__":
    out = {}
    for rid, r in ROOMS.items():
        if rid not in EXPORTED:
            out[rid] = build(rid, r)
    merge(out)
    hidden_rooms.write_ways()
