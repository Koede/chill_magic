#!/usr/bin/env python3
"""Hand-built familiars for the Godot castle: Pip (grey tabby cat) and Bartleby (barn owl).

No VRoid source: each is a few smooth primitives joined into one mesh with flat colours, so the
creatures share the castle's one texture identity (no picture files). Sized to bible row 54's
small-object budget (15-50 cm longest side: 300-2,500 triangles, about 800 vertices).

Usage: python scripts/godot/make_creatures.py [pip bartleby]
Writes godot/CircleRoom/model/folk/<name>.glb and prints triangle and vertex counts.
Units are metres, +Y up, +Z forward (the way the figure faces), feet on y = 0.
"""
import pathlib
import sys

import numpy as np
import trimesh

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "godot/CircleRoom/model/folk"


SUB = {"value": 2}   # icosphere subdivisions for ellipsoids; a small object drops to 1


def ellipsoid(center, radii, color, sub=None, rot=None):
    m = trimesh.creation.icosphere(subdivisions=SUB["value"] if sub is None else sub, radius=1.0)
    v = m.vertices * np.asarray(radii)
    if rot is not None:
        v = v @ rot.T
    v = v + np.asarray(center)
    out = trimesh.Trimesh(vertices=v, faces=m.faces, process=False)
    out.visual.face_colors = np.tile(np.append(np.asarray(color) * 255, 255).astype(np.uint8), (len(out.faces), 1))
    return out


def tube(p0, p1, radius, color, sections=10):
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    m = trimesh.creation.cylinder(radius=radius, segment=(p0, p1), sections=sections)
    m.visual.face_colors = np.tile(np.append(np.asarray(color) * 255, 255).astype(np.uint8), (len(m.faces), 1))
    return m


def cone(base, tip, radius, color, sections=8):
    base, tip = np.asarray(base, float), np.asarray(tip, float)
    axis = tip - base
    m = trimesh.creation.cone(radius=radius, height=np.linalg.norm(axis), sections=sections)
    # cone is along +Z from its base at z=0 to z=height, so align +Z with axis
    z = axis / np.linalg.norm(axis)
    x = np.cross([0, 1, 0], z)
    if np.linalg.norm(x) < 1e-6:
        x = np.array([1.0, 0, 0])
    x /= np.linalg.norm(x)
    y = np.cross(z, x)
    R = np.stack([x, y, z], axis=1)
    m.apply_transform(np.block([[R, base.reshape(3, 1)], [0, 0, 0, 1]]))
    m.visual.face_colors = np.tile(np.append(np.asarray(color) * 255, 255).astype(np.uint8), (len(m.faces), 1))
    return m


def join(parts):
    return trimesh.util.concatenate(parts)


def build_pip():
    grey = (0.52, 0.52, 0.55)
    dark = (0.30, 0.30, 0.33)
    white = (0.95, 0.94, 0.92)
    pink = (0.85, 0.55, 0.55)
    parts = [
        ellipsoid((0, 0.17, 0), (0.12, 0.10, 0.22), grey),          # body, long axis along Z
        ellipsoid((0, 0.20, 0.13), (0.085, 0.08, 0.095), grey),     # chest and bib zone
        ellipsoid((0, 0.23, 0.18), (0.05, 0.035, 0.05), white),     # white bib
        ellipsoid((0, 0.30, 0.22), (0.085, 0.075, 0.085), grey),    # head
        ellipsoid((0, 0.28, 0.285), (0.03, 0.02, 0.02), white),     # muzzle
        ellipsoid((0, 0.285, 0.305), (0.012, 0.010, 0.010), pink),  # nose
        ellipsoid((-0.035, 0.32, 0.29), (0.012, 0.014, 0.008), (0.25, 0.85, 0.35)),  # eyes
        ellipsoid((0.035, 0.32, 0.29), (0.012, 0.014, 0.008), (0.25, 0.85, 0.35)),
        cone((-0.05, 0.37, 0.20), (-0.06, 0.45, 0.20), 0.028, grey),  # ears
        cone((0.05, 0.37, 0.20), (0.06, 0.45, 0.20), 0.028, grey),
    ]
    for x in (-0.055, 0.055):   # legs
        parts.append(tube((x, 0.07, 0.10), (x, 0.0, 0.10), 0.024, grey))
        parts.append(tube((x, 0.07, -0.10), (x, 0.0, -0.10), 0.026, grey))
        parts.append(ellipsoid((x, 0.012, 0.115), (0.03, 0.012, 0.035), white, sub=1))  # front paws
    # tail: a question mark held up behind
    tail_pts = [(0, 0.20, -0.22), (0, 0.22, -0.30), (0, 0.32, -0.34), (0, 0.42, -0.30)]
    for a, b in zip(tail_pts[:-1], tail_pts[1:]):
        parts.append(tube(a, b, 0.024, dark, sections=8))
    parts.append(ellipsoid(tail_pts[-1], (0.028, 0.028, 0.028), dark, sub=1))
    return join(parts)


def build_bartleby():
    SUB["value"] = 1   # the owl is a small object (longest side 46 cm): 300-2,500 triangles
    pale = (0.93, 0.90, 0.84)
    face = (0.98, 0.94, 0.86)
    silver = (0.80, 0.78, 0.74)
    dark = (0.10, 0.09, 0.08)
    beak = (0.85, 0.72, 0.45)
    parts = [
        ellipsoid((0, 0.22, 0), (0.12, 0.17, 0.11), pale),           # body
        ellipsoid((0, 0.37, 0.02), (0.10, 0.09, 0.09), pale),        # head
        ellipsoid((0, 0.36, 0.085), (0.095, 0.085, 0.030), face),    # heart-shaped face disc
        ellipsoid((-0.040, 0.385, 0.108), (0.030, 0.030, 0.010), dark),  # eyes
        ellipsoid((0.040, 0.385, 0.108), (0.030, 0.030, 0.010), dark),
        ellipsoid((0, 0.355, 0.120), (0.010, 0.016, 0.010), beak),   # beak
    ]
    for s in (-1, 1):   # folded wings with silver tips
        parts.append(ellipsoid((s * 0.13, 0.22, -0.01), (0.04, 0.13, 0.08), pale))
        parts.append(ellipsoid((s * 0.13, 0.11, -0.03), (0.03, 0.06, 0.05), silver))
        parts.append(tube((s * 0.05, 0.05, 0.03), (s * 0.05, 0.0, 0.03), 0.022, beak))  # legs
    for s in (-1, 1):   # ear tufts are absent in a barn owl: a faint heart-shaped rim only
        parts.append(ellipsoid((s * 0.09, 0.42, 0.0), (0.012, 0.012, 0.012), silver, sub=1))
    return join(parts)


BUILDERS = {"pip": build_pip, "bartleby": build_bartleby}


def main(argv):
    names = argv or list(BUILDERS)
    OUT.mkdir(parents=True, exist_ok=True)
    for name in names:
        m = BUILDERS[name]()
        path = OUT / f"{name}.glb"
        m.export(path)
        tris = len(m.faces)
        verts = len(m.vertices)
        extent = m.bounding_box.extents
        print(f"{name}: {tris} triangles, {verts} vertices, extent {extent.round(3).tolist()} -> {path}")


if __name__ == "__main__":
    main(sys.argv[1:])
