"""Pip: the concrete cat statue (Poly Haven, CC0-1.0) made into a painted grey tabby for the Godot castle.

Source: web/assets/bulk-decor/decor-and-art/concrete_cat_statue.glb, Poly Haven "Concrete Cat Statue", CC0-1.0,
by the Poly Haven artist named on https://polyhaven.com/a/concrete_cat_statue (attribution not required; the record
is in LICENSES-bulk-decor.md). The mesh is kept, decimated; the surface is one painted 512 px picture (tabby stripes,
pale chest and muzzle, round eyes with pupils and a catchlight, a small nose and mouth line), made by
scripts/godot/blender_texture.py.

Run from the repo root:
  "C:/Program Files/Blender Foundation/Blender 5.0/blender.exe" -b -P scripts/godot/blender_pip.py -- \
      web/assets/bulk-decor/decor-and-art/concrete_cat_statue.glb godot/CircleRoom/model/folk/pip.glb

Face at -Y (the glTF export turns it to Godot's +Z). Feet on z = 0. About 1.2x so it reads in the room.
"""
import math
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import blender_texture as bt  # noqa: E402

TARGET_TRIS = 2000
SCALE = 1.2

argv = sys.argv[sys.argv.index("--") + 1:]
src, dst = argv[0], argv[1]

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)

for o in list(bpy.context.scene.objects):
    if o.type != "MESH":
        bpy.data.objects.remove(o, do_unlink=True)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
with bpy.context.temp_override(active_object=meshes[0], selected_editable_objects=meshes):
    bpy.ops.object.join()
cat = meshes[0]
for m in list(cat.data.materials):
    pass
cat.data.materials.clear()
for old in list(cat.data.color_attributes):
    cat.data.color_attributes.remove(old)
bpy.context.view_layer.objects.active = cat
bpy.ops.object.select_all(action="DESELECT")
cat.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

tris_before = sum(len(p.vertices) - 2 for p in cat.data.polygons)
mod = cat.modifiers.new("Decimate", "DECIMATE")
mod.decimate_type = "COLLAPSE"
mod.ratio = max(0.01, min(1.0, TARGET_TRIS / max(1, tris_before)))
bpy.ops.object.modifier_apply(modifier=mod.name)
bpy.ops.object.shade_smooth()

cat.scale = (SCALE, SCALE, SCALE)
bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
lo = [min(v.co[i] for v in cat.data.vertices) for i in range(3)]
cat.location.z -= lo[2]
bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)

verts = [v.co for v in cat.data.vertices]
lo = [min(v[i] for v in verts) for i in range(3)]
hi = [max(v[i] for v in verts) for i in range(3)]
H = hi[2] - lo[2]
WIDTH_H = (hi[0] - lo[0]) / H          # figure width in height units
DEPTH_H = (hi[1] - lo[1]) / H          # figure depth in height units

BASE = (0.50, 0.50, 0.53)
STRIPE = (0.26, 0.26, 0.29)
PALE = (0.84, 0.83, 0.80)
IRIS = (0.42, 0.56, 0.30)
PUPIL = (0.04, 0.04, 0.04)
WHITE = (0.96, 0.96, 0.94)
NOSE = (0.80, 0.50, 0.50)


def paint(nx, ny, nz):
    """nx: across, in height units (0 on the centre line); ny: 0 at the face to DEPTH_H at the tail;
    nz: height in height units (0 feet, 1 ears)."""
    fn = ny / DEPTH_H                    # 0 front .. 1 tail
    ax = abs(nx) / (WIDTH_H / 2)         # 0 centre .. 1 side
    c = BASE
    # tabby: soft transverse bands over the back and flanks, not on the head
    band = 0.5 + 0.5 * math.sin(fn * 2 * math.pi * 6.0 + 0.6 * ax)
    back = bt.smoothstep(0.35, 0.55, nz) * bt.smoothstep(0.18, 0.3, fn) * (1 - bt.smoothstep(0.82, 0.92, fn))
    c = bt.mix(c, STRIPE, back * bt.smoothstep(0.72, 0.9, band) * 0.85)
    # legs and tail: darker
    low = bt.smoothstep(0.30, 0.2, nz) * bt.smoothstep(0.45, 0.6, fn)
    tail = bt.smoothstep(0.7, 0.85, fn) * bt.smoothstep(0.55, 0.42, nz)
    c = bt.mix(c, STRIPE, max(low, tail) * 0.8)
    # pale chest and muzzle, soft edges
    chest = bt.smoothstep(0.42, 0.25, fn) * bt.smoothstep(0.25, 0.4, nz) * bt.smoothstep(0.95, 0.7, ax) * (1 - bt.smoothstep(0.6, 0.7, nz))
    c = bt.mix(c, PALE, chest * 0.9)
    # head: round eyes with iris, pupil and catchlight; nose; mouth line
    head = bt.smoothstep(0.62, 0.7, nz) * bt.smoothstep(0.35, 0.2, fn)
    if head > 0.01:
        for s in (-1, 1):
            dx = nx - s * 0.075
            dz = nz - 0.80
            r = math.hypot(dx, dz)
            if r < 0.034:
                c = IRIS
            if r < 0.024:
                c = PUPIL
            if math.hypot(dx - 0.008, dz - 0.009) < 0.007:
                c = WHITE
        nose = math.hypot(nx / 0.018, (nz - 0.725) / 0.012)
        if nose < 1.0:
            c = NOSE
        if abs(nz - 0.695) < 0.006 and abs(nx) < 0.03:
            c = PUPIL
    return c


img = bt.bake(cat, paint, size=512, name="PipTabby", fill=BASE)
cat.name = "Pip"

bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", use_selection=False, export_apply=True,
                          export_image_format="AUTO")
tris_after = sum(len(p.vertices) - 2 for p in cat.data.polygons)
print(f"PIP tris {tris_before} -> {tris_after}, verts {len(cat.data.vertices)}, height {H:.3f}")
