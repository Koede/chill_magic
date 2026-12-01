"""Pip: the concrete cat statue made into a flat grey cat for the Godot castle.

Source: web/assets/bulk-decor/decor-and-art/concrete_cat_statue.glb, Poly Haven "Concrete Cat Statue", CC0-1.0,
by the Poly Haven artist named on https://polyhaven.com/a/concrete_cat_statue (attribution not required; the record
is in LICENSES-bulk-decor.md). Not a stylised tabby yet: no stripes, one flat grey.

Run from the repo root:
  "C:/Program Files/Blender Foundation/Blender 5.0/blender.exe" -b -P scripts/godot/blender_pip.py -- \
      web/assets/bulk-decor/decor-and-art/concrete_cat_statue.glb godot/CircleRoom/model/folk/pip.glb

Steps: import, keep the mesh, join, decimate to the small-object budget (bible row 54: 300-2,500 triangles),
smooth shading, one flat grey material (the statue's concrete texture is dropped), feet on z = 0 in Blender
(y = 0 in Godot after export), about 1.2x so it reads as a cat in the room, export as GLB.
"""
import sys

import bpy

TARGET_TRIS = 2000
SCALE = 1.2
# vertex paint, read in Blender space: the face is at -Y (the glTF export turns it to Godot's +Z), up is +Z
GREY = (0.50, 0.50, 0.53)
STRIPE = (0.22, 0.22, 0.25)
PALE = (0.90, 0.89, 0.86)
DARK = (0.06, 0.05, 0.05)
PINK = (0.80, 0.50, 0.50)


def paint(co, lo, hi, h, f):
    """co: local vertex; lo/hi: bounds; h: height; f: 0 at the face, 1 at the tail."""
    x, y, z = co
    zn = (z - lo[2]) / h
    fn = (y - lo[1]) / (hi[1] - lo[1]) if hi[1] > lo[1] else 0.5
    ax = abs(x) / max(1e-6, (hi[0] - lo[0]) / 2)
    c = GREY
    # tabby stripes: transverse bands across the back and sides
    if zn > 0.42 and fn > 0.3 and fn < 0.85 and ((y - lo[1]) * 14.0) % 1.0 < 0.35:
        c = STRIPE
    # head: face toward the front, eyes and nose
    if zn > 0.72 and fn < 0.28:
        c = GREY
        if ax > 0.25 and ax < 0.6 and zn > 0.80 and zn < 0.9:
            c = DARK                              # eyes
        if ax < 0.1 and 0.73 < zn < 0.79 and fn < 0.12:
            c = PINK                              # nose
    # pale chest and muzzle
    if fn < 0.3 and 0.25 < zn < 0.7 and ax < 0.7:
        c = PALE
    # legs and tail darker, paws grey
    if zn < 0.22 and fn > 0.55:
        c = STRIPE
    if fn > 0.85 and zn < 0.5:
        c = STRIPE
    return c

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
bpy.context.view_layer.objects.active = cat
bpy.ops.object.select_all(action="DESELECT")
cat.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

tris_before = sum(len(p.vertices) - 2 for p in cat.data.polygons)
mod = cat.modifiers.new("Decimate", "DECIMATE")
mod.decimate_type = "COLLAPSE"
mod.ratio = max(0.01, min(1.0, TARGET_TRIS / max(1, tris_before)))
bpy.context.view_layer.objects.active = cat
bpy.ops.object.modifier_apply(modifier=mod.name)

bpy.ops.object.shade_smooth()
bpy.ops.object.mode_set(mode="OBJECT")

# colour by face: one material per paint colour (vertex colour did not reach Godot through the export)
cat.data.materials.clear()
lo = [min(v.co[i] for v in cat.data.vertices) for i in range(3)]
hi = [max(v.co[i] for v in cat.data.vertices) for i in range(3)]
h = hi[2] - lo[2]
slots = {}
for name, rgb in (("grey", GREY), ("stripe", STRIPE), ("pale", PALE), ("dark", DARK), ("pink", PINK)):
    m = bpy.data.materials.new("Pip_" + name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
    bsdf.inputs["Roughness"].default_value = 0.85
    cat.data.materials.append(m)
    slots[rgb] = len(cat.data.materials) - 1
for f in cat.data.polygons:
    centre = sum((cat.data.vertices[i].co for i in f.vertices), start=cat.data.vertices[0].co * 0) / len(f.vertices)
    f.material_index = slots[paint(tuple(centre), lo, hi, h, 0.0)]

cat.scale = (SCALE, SCALE, SCALE)
bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
min_z = min((cat.matrix_world @ v.co).z for v in cat.data.vertices)
cat.location.z -= min_z        # feet on the ground
bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)

tris_after = sum(len(p.vertices) - 2 for p in cat.data.polygons)
verts_after = len(cat.data.vertices)
print(f"PIP tris {tris_before} -> {tris_after}, verts {verts_after}")

bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", use_selection=False, export_apply=True)
