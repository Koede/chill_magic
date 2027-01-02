"""First half of making a photoreal person: fits a MakeHuman body, its clothes, hair, eyes and teeth to one recipe and writes
the bare numbers (points, faces, UVs, weights, joints, face shapes) to an .npz for make_person.py. Everything used is CC0.

Needs bpy, MPFB (github.com/makehumancommunity/mpfb2, `src/mpfb` copied to Blender's extensions as user_default/mpfb) and the
asset packs of files.makehumancommunity.org unpacked into one folder.
Run by make_person.py: python3 person_fit.py recipe.json ASSETS OUT.npz"""
import glob, json, os, sys
import bpy
import numpy as np

recipe, ASSETS, OUT = json.load(open(sys.argv[1])), sys.argv[2], sys.argv[3]
bpy.ops.preferences.addon_enable(module='bl_ext.user_default.mpfb')
from bl_ext.user_default.mpfb.services.humanservice import HumanService      # noqa: E402
from bl_ext.user_default.mpfb.services.targetservice import TargetService    # noqa: E402
from bl_ext.user_default.mpfb.services.locationservice import LocationService  # noqa: E402

T = LocationService.get_mpfb_data('targets')
home = LocationService.get_user_data()
for d in os.listdir(ASSETS):      # (MPFB finds a piece again by name, in its own folder)
    at = os.path.join(home, d)
    if not os.path.islink(at):
        if os.path.isdir(at) and not os.listdir(at):
            os.rmdir(at)
        if not os.path.exists(at):
            os.symlink(os.path.join(os.path.abspath(ASSETS), d), at)
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)
macro = TargetService.get_default_macro_info_dict()
macro.update(recipe['body'])
body = HumanService.create_human(mask_helpers=False, macro_detail_dict=macro)


def targets(name):      # "head/head-oval", or "eyes/*-eye-bag-incr" for both sides
    got = glob.glob(os.path.join(T, name + '.target.gz'))
    assert got, name
    return got


for name, w in recipe.get('shape', {}).items():
    for f in targets(name):
        TargetService.load_target(body, f, weight=w)
rig = HumanService.add_builtin_rig(body, 'default')
parts = {'body': body}
for key, kind, path in recipe['parts']:
    parts[key] = HumanService.add_mhclo_asset(glob.glob(os.path.join(ASSETS, path, '*.mhclo'))[0], body, asset_type=kind, subdiv_levels=0)
HumanService.refit(body)


def points(o):
    k = o.data.shape_keys
    n = len(o.data.vertices)
    if not k:
        a = np.empty(n * 3, 'f4')
        o.data.vertices.foreach_get('co', a)
        return a.reshape(-1, 3)
    base = np.empty(n * 3, 'f4')
    k.key_blocks[0].data.foreach_get('co', base)
    s = base.copy()
    for b in k.key_blocks[1:]:
        a = np.empty(n * 3, 'f4')
        b.data.foreach_get('co', a)
        s += (a - base) * b.value
    return s.reshape(-1, 3)


out, bones = {}, list(rig.data.bones)
for key, o in parts.items():
    m = o.data
    m.calc_loop_triangles()
    tri = np.empty(len(m.loop_triangles) * 3, 'i4')
    m.loop_triangles.foreach_get('loops', tri)
    lv = np.empty(len(m.loops), 'i4')
    m.loops.foreach_get('vertex_index', lv)
    uv = np.empty(len(m.loops) * 2, 'f4')
    m.uv_layers[0].data.foreach_get('uv', uv)
    names = [g.name for g in o.vertex_groups]
    at = {b.name: i for i, b in enumerate(bones)}
    w = np.zeros((len(m.vertices), len(bones)), 'f4')
    gone = np.zeros(len(m.vertices), bool)
    keep = np.zeros(len(m.vertices), bool)
    skirt = np.zeros(len(m.vertices), bool)
    for v in m.vertices:
        for g in v.groups:
            n = names[g.group]
            if n in at:
                w[v.index, at[n]] = g.weight
            elif n.lower().startswith('delete'):
                gone[v.index] = True
            elif n == 'body':
                keep[v.index] = True
            elif n == 'helper-skirt':
                skirt[v.index] = True
    if key == 'body':
        gone |= ~keep
        out['body.skirt'] = skirt
    out.update({key + '.p': points(o), key + '.tri': tri, key + '.lv': lv, key + '.uv': uv.reshape(-1, 2), key + '.w': w, key + '.gone': gone})
    if key == 'body':
        print('groups', [n for n in names if n not in at][:60])
out['bones'] = np.array([b.name for b in bones])
out['heads'] = np.array([b.head_local for b in bones], 'f4')
out['tails'] = np.array([b.tail_local for b in bones], 'f4')
out['parent'] = np.array([bones.index(b.parent) if b.parent else -1 for b in bones])

# the face's shapes: each unit is put on the body, everything worn is fitted again, and the difference is kept
U = 'expression/units/' + recipe.get('face_units', 'caucasian') + '/'
done = {}
for shape, units in recipe['faces'].items():
    for u, amount in units.items():
        for f in targets(U + u):
            n = os.path.basename(f)
            if n not in done:
                done[n] = TargetService.load_target(body, f, weight=0.0)
worn = [k for k in parts if k in ('body', 'brows', 'lashes', 'teeth', 'eyes', 'beard')]
for shape, units in recipe['faces'].items():
    for u, amount in units.items():
        for f in targets(U + u):
            done[os.path.basename(f)].value = amount
    HumanService.refit(body)
    for k in worn:
        out[f'{k}.s.{shape}'] = points(parts[k]) - out[k + '.p']
    for s in done.values():
        s.value = 0.0
np.savez(OUT, **out)
print('fitted', {k: len(out[k + '.p']) for k in parts}, 'height', np.ptp(out['body.p'][~out['body.gone']][:, 2]))
