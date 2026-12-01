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
BASE_COLOUR = (0.47, 0.48, 0.50, 1.0)  # a grey tabby's cool mid grey, flat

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

# one flat material for the whole cat: the statue's concrete texture is not used
cat.data.materials.clear()
mat = bpy.data.materials.new("PipGrey")
mat.use_nodes = True
bsdf = mat.node_tree.nodes["Principled BSDF"]
bsdf.inputs["Base Color"].default_value = BASE_COLOUR
bsdf.inputs["Roughness"].default_value = 0.85
cat.data.materials.append(mat)

cat.scale = (SCALE, SCALE, SCALE)
bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
min_z = min((cat.matrix_world @ v.co).z for v in cat.data.vertices)
cat.location.z -= min_z        # feet on the ground
bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)

tris_after = sum(len(p.vertices) - 2 for p in cat.data.polygons)
verts_after = len(cat.data.vertices)
print(f"PIP tris {tris_before} -> {tris_after}, verts {verts_after}")

bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", use_selection=False, export_apply=True)
