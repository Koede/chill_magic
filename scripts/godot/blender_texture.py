"""Paint one picture per figure and put it on its mesh (used by blender_pip.py and blender_bartleby.py).

The object is UV-unwrapped by smart projection, then each triangle is rasterised into a square image: every texel
gets the object-space position under it, and paint_fn(nx, ny, nz) returns its colour. Positions are normalised:
nz = 0 at the feet and 1 at the top, nx = 0 on the centre line (left and right are -/+), ny = 0 at the face side and
1 at the back of the figure. The image is packed into the .blend data and the material's base colour is wired to it,
so the glTF export embeds the picture.
"""
import bpy
import numpy as np


def unwrap(obj):
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=66.0, island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")


def normalised(obj):
    """Return (origin, scale): nx,ny,nz = (p - origin) / scale on each axis, from the object's bounds."""
    verts = np.array([v.co for v in obj.data.vertices])
    lo = verts.min(axis=0)
    hi = verts.max(axis=0)
    h = hi[2] - lo[2]
    origin = np.array([(lo[0] + hi[0]) / 2, lo[1], lo[2]])
    return origin, h


def bake(obj, paint_fn, size=512, name="figure_texture", fill=(0.5, 0.5, 0.53)):
    origin, h = normalised(obj)
    mesh = obj.data
    mesh.calc_loop_triangles()
    uv = mesh.uv_layers.active.data
    img = bpy.data.images.new(name, width=size, height=size, alpha=False)
    pix = np.ones((size, size, 4), dtype=np.float32)
    pix[:, :, :3] = fill          # unpainted texels (island gaps) take the base colour, not white
    pix[:, :, 3] = 1.0
    ys, xs = np.mgrid[0:size, 0:size]
    cu = (xs + 0.5) / size
    cv = (ys + 0.5) / size
    for tri in mesh.loop_triangles:
        l0, l1, l2 = tri.loops
        uvs = np.array([uv[l0].uv, uv[l1].uv, uv[l2].uv])
        ps = np.array([
            mesh.vertices[mesh.loops[l0].vertex_index].co,
            mesh.vertices[mesh.loops[l1].vertex_index].co,
            mesh.vertices[mesh.loops[l2].vertex_index].co,
        ])
        x0, y0 = uvs.min(axis=0)
        x1, y1 = uvs.max(axis=0)
        px0 = max(0, int(np.floor(x0 * size)) - 1)
        px1 = min(size - 1, int(np.ceil(x1 * size)) + 1)
        py0 = max(0, int(np.floor(y0 * size)) - 1)
        py1 = min(size - 1, int(np.ceil(y1 * size)) + 1)
        if px1 < px0 or py1 < py0:
            continue
        sub_u = cu[py0:py1 + 1, px0:px1 + 1]
        sub_v = cv[py0:py1 + 1, px0:px1 + 1]
        a, b, c = uvs
        den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(den) < 1e-12:
            continue
        w0 = ((b[1] - c[1]) * (sub_u - c[0]) + (c[0] - b[0]) * (sub_v - c[1])) / den
        w1 = ((c[1] - a[1]) * (sub_u - c[0]) + (a[0] - c[0]) * (sub_v - c[1])) / den
        w2 = 1.0 - w0 - w1
        inside = (w0 >= -0.06) & (w1 >= -0.06) & (w2 >= -0.06)
        if not inside.any():
            continue
        pos = w0[..., None] * ps[0] + w1[..., None] * ps[1] + w2[..., None] * ps[2]
        for j, i in zip(*np.nonzero(inside)):
            p = pos[j, i]
            n = ((p - origin) / h)
            r, g, bb = paint_fn(n[0] / 1.0, n[1], n[2])
            pix[py0 + j, px0 + i, :3] = (r, g, bb)
    # Blender images are bottom-up; the UVs are too, so the array is written as is.
    img.pixels.foreach_set(pix.ravel())
    img.pack()
    mat = bpy.data.materials.new(name + "_mat")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.85
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    obj.data.materials.clear()
    obj.data.materials.append(mat)
    return img


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)
