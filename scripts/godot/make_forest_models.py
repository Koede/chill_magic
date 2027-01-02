"""The forest's scanned parts, made from Poly Haven scans (all CC0) into godot/CircleRoom/model/forest:

  fir_limb.png + _nor.jpg     two whole limbs laid out of real fir boughs and photographed from above (the conifers' cards)
  leaf_spray.png + _nor.jpg   two leafy sprays laid out of scanned leaves (salal for the bushes, broad leaf for the maple)
  fern.png, fern_nor.jpg      the fern scan's own picture, cut out
  bark.jpg, bark_nor.jpg      furrowed mossy bark (bark_brown_02)
  rock.jpg, rock_nor.jpg      the mossy boulders' picture
  litter, path, lichen .jpg   the floor's moss and twigs, the trodden path, the lichened stone of graves and markers
  undergrowth.glb             fern_a, fern_d and six boulders, brought down to a few hundred triangles (npx gltfpack)

Run: python3 scripts/godot/make_forest_models.py [cache folder]     (needs bpy, scipy, pillow, numpy and npx)
"""
import json, math, os, subprocess, sys, urllib.request
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), '../../godot/CircleRoom/model/forest/')
SRC = (sys.argv[1] if len(sys.argv) > 1 else '/tmp/forest_src').rstrip('/') + '/'
TMP = SRC + 'tmp/'


def fetch(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'asset-fetch'}), timeout=120).read()


def download():
    for a in ('fir_sapling_medium', 'fern_02', 'shrub_03', 'shrub_04', 'rock_moss_set_02', 'bark_brown_02', 'forest_leaves_02', 'forest_ground_04', 'mossy_rock'):
        if os.path.exists(SRC + a + '/done'):
            continue
        f = json.loads(fetch('https://api.polyhaven.com/files/' + a))
        g = f['gltf']['1k']['gltf']
        for u, p in [(g['url'], a + '.gltf')] + [(v['url'], k) for k, v in g['include'].items()]:
            os.makedirs(os.path.dirname(SRC + a + '/' + p), exist_ok=True)
            open(SRC + a + '/' + p, 'wb').write(fetch(u))
        for k in ('Alpha', 'twigs_alpha'):
            if k in f:
                open(SRC + a + '_alpha.png', 'wb').write(fetch(f[k]['1k']['png']['url']))
        open(SRC + a + '/done', 'w').close()


def limb():
    """one limb, number sys.argv[2], rendered by Blender in a process of its own"""
    import bpy
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components as cc
    scan=SRC+'fir_sapling_medium/';j=json.load(open(scan+'fir_sapling_medium.gltf'));b=open(scan+j['buffers'][0]['uri'],'rb').read()
    T={5126:np.float32,5125:np.uint32,5123:np.uint16,5121:np.uint8}
    def acc(i):
        a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        assert 'byteStride' not in v or v['byteStride']==n*np.dtype(T[a['componentType']]).itemsize
        return np.frombuffer(b,T[a['componentType']],a['count']*n,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,n)
    def prim(m,p):
        q=j['meshes'][m]['primitives'][p];a=q['attributes']
        return acc(a['POSITION']),acc(a['NORMAL']),acc(a['TEXCOORD_0']),acc(q['indices']).reshape(-1,3).astype(int)
    def comps(P,F):
        u,inv=np.unique(np.round(P,5),axis=0,return_inverse=True);inv=inv.ravel();G=inv[F]
        n,l=cc(coo_matrix((np.ones(len(G)*2),(np.r_[G[:,0],G[:,1]],np.r_[G[:,1],G[:,2]])),(len(u),len(u))),directed=False)
        return n,l[inv]
    rng=np.random.default_rng(4)
    M=2
    Pb,Nb,Ub,Fb=prim(M,0);nb,lb=comps(Pb,Fb)
    Pt,Nt,Ut,Ft=prim(M,1);nt,lt=comps(Pt,Ft)
    trunk=np.argmax(np.bincount(lb))
    from scipy.spatial import cKDTree
    own=np.where(lb!=trunk)[0];kd=cKDTree(Pb[own])
    cnt=np.bincount(lt);cen=np.stack([np.bincount(lt,Pt[:,i])/cnt for i in range(3)],1)
    d,i=kd.query(cen);ow=lb[own[i]];ow[d>.25]=-1
    ntri=np.bincount(ow[lt[Ft[:,0]]][ow[lt[Ft[:,0]]]>=0],minlength=nb)
    B=[]
    for k in np.argsort(-ntri)[:24]:
        p=Pb[lb==k];r=np.hypot(p[:,0],p[:,2]);root=p[r<r.min()+.02].mean(0);tip=p[r.argmax()]
        L=np.linalg.norm(tip-root)
        if L<.8 or len(B)>=8:continue
        x=(tip-root)/L;up=np.array([0,1.,0]);z=np.cross(x,up);z/=np.linalg.norm(z);y=np.cross(z,x);R=np.stack([x,z,y])  # along, across, up
        out=[]
        for P,N,U,F,m in((Pb,Nb,Ub,Fb[lb[Fb[:,0]]==k],0),(Pt,Nt,Ut,Ft[ow[lt[Ft[:,0]]]==k],1)):
            u,inv=np.unique(F,return_inverse=True);out.append(((P[u]-root)@R.T/L,U[u],inv.reshape(-1,3),m))
        B.append(out);pass
    bpy.ops.wm.read_factory_settings(use_empty=True);S=bpy.context.scene
    T=scan+'textures/fir_sapling_medium_'
    def mat(name,f,kind,mask):
        m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree;n.nodes.clear();l=n.links.new
        o=n.nodes.new('ShaderNodeOutputMaterial');e=n.nodes.new('ShaderNodeEmission');t=n.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(T+f+'_diff_1k.jpg')
        if f=='branches':
            mp=n.nodes.new('ShaderNodeMapping');c=n.nodes.new('ShaderNodeTexCoord');l(c.outputs['UV'],mp.inputs[0]);mp.inputs['Scale'].default_value=(1.2,.1,1);l(mp.outputs[0],t.inputs[0])
        if kind=='col':
            ao=n.nodes.new('ShaderNodeAmbientOcclusion');ao.inputs['Distance'].default_value=.05;ao.samples=8
            mx=n.nodes.new('ShaderNodeMix');mx.data_type='RGBA';mx.blend_type='MULTIPLY';mx.inputs[0].default_value=.55
            l(t.outputs[0],mx.inputs[6]);l(ao.outputs[1],mx.inputs[7]);l(mx.outputs[2],e.inputs[0])
        else:
            nt=n.nodes.new('ShaderNodeTexImage');nt.image=bpy.data.images.load(T+f+'_nor_gl_1k.jpg');nt.image.colorspace_settings.name='Non-Color'
            nm=n.nodes.new('ShaderNodeNormalMap');l(nt.outputs[0],nm.inputs[1]);
            fl=n.nodes.new('ShaderNodeVectorMath');fl.operation='MULTIPLY_ADD';fl.inputs[1].default_value=(.5,.5,.5);fl.inputs[2].default_value=(.5,.5,.5)
            # always facing up
            sg=n.nodes.new('ShaderNodeSeparateXYZ');ab=n.nodes.new('ShaderNodeMath');ab.operation='ABSOLUTE';cb=n.nodes.new('ShaderNodeCombineXYZ')
            l(nm.outputs[0],sg.inputs[0]);l(sg.outputs[2],ab.inputs[0]);l(sg.outputs[0],cb.inputs[0]);l(sg.outputs[1],cb.inputs[1]);l(ab.outputs[0],cb.inputs[2]);l(cb.outputs[0],fl.inputs[0]);l(fl.outputs[0],e.inputs[0])
        if mask:
            al=n.nodes.new('ShaderNodeTexImage');al.image=bpy.data.images.load(SRC+'fir_sapling_medium_alpha.png');al.image.colorspace_settings.name='Non-Color';g=n.nodes.new('ShaderNodeMath');g.operation='GREATER_THAN';g.inputs[1].default_value=.5
            tr=n.nodes.new('ShaderNodeBsdfTransparent');mi=n.nodes.new('ShaderNodeMixShader')
            l(al.outputs[0],g.inputs[0]);l(g.outputs[0],mi.inputs[0]);l(tr.outputs[0],mi.inputs[1]);l(e.outputs[0],mi.inputs[2]);l(mi.outputs[0],o.inputs[0])
        else:l(e.outputs[0],o.inputs[0])
        return m
    MT={k:[mat('b'+k,'branches',k,False),mat('t'+k,'twigs',k,True)] for k in('col','nor')}
    me=[]
    for b in B:
        V=np.concatenate([o[0] for o in b]);U=np.concatenate([o[1] for o in b]);F=np.concatenate([b[0][2],b[1][2]+len(b[0][0])]);mi=np.r_[np.zeros(len(b[0][2])),np.ones(len(b[1][2]))].astype(int)
        m=bpy.data.meshes.new('m');m.from_pydata(V.tolist(),[],F.tolist());uv=m.uv_layers.new();u=U[F.ravel()].copy();u[:,1]=1-u[:,1];uv.data.foreach_set('uv',u.ravel().astype(np.float32))
        m.materials.append(MT['col'][0]);m.materials.append(MT['col'][1]);m.polygons.foreach_set('material_index',mi);m.polygons.foreach_set('use_smooth',np.ones(len(F),bool));me.append(m)
    def put(k,at,ang,s,z,flip,wide=1.):
        o=bpy.data.objects.new('o',me[k%len(me)]);S.collection.objects.link(o);o.location=(at[0],at[1],z);o.rotation_euler=(0,0,ang);o.scale=(s,s*wide*(-1 if flip else 1),s*.6)
    # limb: along +y, one unit long, in a cell half a unit wide, root at the bottom
    def limb(cx,seed,nside):
        r=np.random.default_rng(seed)
        axis=lambda s:np.array([cx+.012*math.sin(s*4+seed),.01+s*.98])
        put(seed,axis(.52),math.pi/2,.40,.0,False,.6)
        put(seed+3,axis(.3),math.pi/2+.03,.40,-.02,True,.6)
        for j in range(nside):
            s=.07+.68*j/(nside-1)+r.uniform(-.015,.015);side=1 if j%2 else -1
            ln=(.36 if .15<s<.5 else .30)*(1-.35*max(0,s-.35))*r.uniform(.9,1.05);a=math.pi/2-side*r.uniform(.72,.95)*(1-.25*s)
            a+=side*(.12 if s>.5 else 0);ln=min(ln*.95,(.215*min(1,(1-s)*1.9))/max(.3,abs(math.cos(a))))
            put(seed+j,axis(s),a,ln,-.01-.004*j,r.random()<.5)
        cu=bpy.data.curves.new('c','CURVE');cu.dimensions='3D';cu.bevel_depth=.0055;sp=cu.splines.new('POLY');sp.points.add(11)
        for q in range(12):
            a=axis(q/11*.8);sp.points[q].co=(a[0],a[1],-.006,1);sp.points[q].radius=1.1-q*.075
        o=bpy.data.objects.new('s',cu);S.collection.objects.link(o);cu.materials.append(MT['col'][0]);stems.append(cu)
    stems=[]
    W=int(sys.argv[2]);limb(.25+.5*W,[1,5][W],[15,13][W])
    cam=bpy.data.cameras.new('c');cam.type='ORTHO';cam.ortho_scale=1;co=bpy.data.objects.new('c',cam);co.location=(.25+.5*W,.5,3);S.collection.objects.link(co);S.camera=co
    S.render.engine='CYCLES';S.cycles.device='CPU';S.cycles.samples=20;S.cycles.transparent_max_bounces=32;S.render.film_transparent=True
    S.render.resolution_x=512;S.render.resolution_y=1024;S.view_settings.view_transform='Standard';S.render.image_settings.color_mode='RGBA';S.cycles.use_denoising=False
    w=bpy.data.worlds.new('w');S.world=w
    for k in('col','nor'):
        for m in me:m.materials[0]=MT[k][0];m.materials[1]=MT[k][1]
        for c in stems:c.materials[0]=MT[k][0]
        if k=='nor':S.view_settings.view_transform='Raw'
        S.render.filepath=TMP+'%s%d.png'%(k,W);bpy.ops.render.render(write_still=True)


def spread(rgba, flat=None):
    """carry the edge colour out under the cut-out, so small mips don't pick up black"""
    from scipy.ndimage import distance_transform_edt
    d, i = distance_transform_edt(rgba[..., 3] < 200, return_indices=True)
    rgb = rgba[..., :3][i[0], i[1]]
    if flat is not None:
        rgb[d > 6] = flat
    return rgb


def save_cut(name, col, nor):
    a = col[..., 3]
    Image.fromarray(np.dstack([spread(col), a]).clip(0, 255).astype('uint8')).save(OUT + name + '.png', optimize=True)
    Image.fromarray(spread(nor, (128, 128, 255)).clip(0, 255).astype('uint8')).save(OUT + name + '_nor.jpg', quality=86)


def limbs():
    ps = [subprocess.Popen([sys.executable, __file__, SRC, str(w)], stdout=subprocess.DEVNULL) for w in (0, 1)]
    assert all(p.wait() == 0 for p in ps)
    col, nor = [np.concatenate([np.asarray(Image.open(TMP + f'{k}{w}.png')).astype(float) for w in (0, 1)], 1) for k in ('col', 'nor')]
    for z in (col, nor):
        z[:, [0, 1, 510, 511, 512, 513, 1022, 1023], 3] = 0
    save_cut('fir_limb', col, nor)


LEAVES = {'shrub_04': [(134, 103, 229, 328), (565, 701, 651, 901), (385, 716, 490, 949), (241, 656, 336, 938)],
          'shrub_03': [(325, 125, 522, 363), (31, 318, 319, 663), (489, 618, 767, 958), (451, 389, 604, 587)]}


def sprays():
    col, nor = Image.new('RGBA', (1024, 1024)), Image.new('RGBA', (1024, 1024))
    rng = np.random.default_rng(8)
    for cell, (a, n, size, tint) in enumerate((('shrub_04', 23, 235, (.62, .92, .42)), ('shrub_03', 17, 235, (.78, .92, .8)))):
        c = Image.open(SRC + a + f'/textures/{a}_diff_1k.jpg').convert('RGB')
        m = Image.open(SRC + a + f'/textures/{a}_nor_gl_1k.jpg').convert('RGB')
        al = Image.open(SRC + a + '_alpha.png').convert('L').resize(c.size)
        c.putalpha(al)
        m.putalpha(al)
        cx = 256 + 512 * cell
        stem = Image.new('RGBA', (1024, 1024))
        for y in range(90, 1018):
            w = int(2 + 4 * y / 1024)
            x = cx + int(10 * math.sin(y / 170))
            stem.paste((92, 74, 48, 255), (x - w, y, x + w, y + 1))
        col.alpha_composite(stem)
        nor.alpha_composite(Image.composite(Image.new('RGBA', (1024, 1024), (128, 128, 255, 255)), Image.new('RGBA', (1024, 1024)), stem.getchannel('A')))
        for j in range(n):      # from the root up, so the young leaves lie over the old
            t = j / (n - 1)
            at = (cx + 10 * math.sin((880 - 790 * t) / 170), 880 - 700 * t)
            turn = 0. if j == n - 1 else (1 if j % 2 else -1) * (62 - 26 * t + rng.uniform(-9, 9))      # degrees from straight up
            box = LEAVES[a][rng.integers(len(LEAVES[a]))]
            s = size * (1 - .35 * t) * rng.uniform(.88, 1.06) / (box[3] - box[1])
            shade = (.72 + .32 * t) * rng.uniform(.9, 1.08)
            for pic, sheet in ((c, col), (m, nor)):
                leaf = pic.crop(box)
                leaf = leaf.resize((int(leaf.width * s), int(leaf.height * s)), Image.LANCZOS)
                pad = Image.new('RGBA', (leaf.height * 2 + 8,) * 2)      # the stalk's foot at the middle
                pad.paste(leaf, (pad.width // 2 - leaf.width // 2, pad.height // 2 - leaf.height))
                pad = np.asarray(pad.rotate(-turn, Image.BICUBIC)).astype(float).copy()
                if sheet is col:
                    pad[..., :3] *= np.array(tint) * shade
                else:
                    x, y, r = pad[..., 0] - 128, pad[..., 1] - 128, math.radians(-turn)
                    pad[..., 0], pad[..., 1] = 128 + x * math.cos(r) - y * math.sin(r), 128 + x * math.sin(r) + y * math.cos(r)
                sheet.alpha_composite(Image.fromarray(pad.clip(0, 255).astype('uint8')), (max(0, int(at[0] - pad.shape[1] / 2)), max(0, int(at[1] - pad.shape[0] / 2)))) if at[0] >= pad.shape[1] / 2 and at[1] >= pad.shape[0] / 2 else sheet.alpha_composite(Image.fromarray(pad.clip(0, 255).astype('uint8')[max(0, int(pad.shape[0] / 2 - at[1])):, max(0, int(pad.shape[1] / 2 - at[0])):]), (max(0, int(at[0] - pad.shape[1] / 2)), max(0, int(at[1] - pad.shape[0] / 2))))
        for z in (col, nor):      # keep each spray in its own half
            z.paste((0, 0, 0, 0), (0, 0, 4, 1024)) if cell == 0 else z.paste((0, 0, 0, 0), (1020, 0, 1024, 1024))
    save_cut('leaf_spray', np.asarray(col).astype(float), np.asarray(nor).astype(float))


def pictures():
    f = Image.open(SRC + 'fern_02/textures/fern_02_diff_1k.jpg').convert('RGB')
    a = Image.open(SRC + 'fern_02_alpha.png').convert('L').resize(f.size)
    f.putalpha(a)
    f.save(OUT + 'fern.png', optimize=True)
    for src, name in (('fern_02', 'fern'), ('bark_brown_02', 'bark'), ('rock_moss_set_02', 'rock'),
                      ('forest_leaves_02', 'litter'), ('forest_ground_04', 'path'), ('mossy_rock', 'lichen')):
        for k, o in (('diff', ''), ('nor_gl', '_nor')):
            if name == 'fern' and not o:
                continue
            if name == 'lichen' and o:
                continue
            pic = next(f for f in sorted(os.listdir(SRC + src + '/textures')) if f'_{k}' in f)
            Image.open(SRC + f'{src}/textures/{pic}').convert('RGB').save(OUT + name + o + '.jpg', quality=86)


# the scan, its name here, the size it is brought to (half extents, as the rocks made in code were), triangles kept
PARTS = [('fern_02', 'fern_02_a', 'fern_a', None, 1.), ('fern_02', 'fern_02_d', 'fern_d', None, 1.),
         ('rock_moss_set_02', 'rock_moss_set_02_rock12', 'rock0_0', (1., .7, .9), 600), ('rock_moss_set_02', 'rock_moss_set_02_rock08', 'rock0_1', (1., .7, .9), 600),
         ('rock_moss_set_02', 'rock_moss_set_02_rock09', 'rock1_0', (1.4, .38, 1.), 600), ('rock_moss_set_02', 'rock_moss_set_02_rock10', 'rock1_1', (1.4, .38, 1.), 600),
         ('rock_moss_set_02', 'rock_moss_set_02_rock11', 'rock2_0', (.7, 1.1, .65), 600), ('rock_moss_set_02', 'rock_moss_set_02_rock12', 'rock2_1', (.7, 1.1, .65), 600)]


def shapes():
    """each scan's mesh alone in a glb (no pictures), thinned by gltfpack along its own UV seams, then all put in one file"""
    buf, out = bytearray(), {'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': []}], 'nodes': [], 'meshes': [], 'accessors': [], 'bufferViews': []}

    def read(path):
        raw = open(path, 'rb').read()
        if raw[:4] == b'glTF':
            n = int.from_bytes(raw[12:16], 'little')
            j, b = json.loads(raw[20:20 + n]), raw[28 + n:]
        else:
            j = json.loads(raw)
            b = open(os.path.dirname(path) + '/' + j['buffers'][0]['uri'], 'rb').read()

        def acc(i):
            a = j['accessors'][i]
            v = j['bufferViews'][a['bufferView']]
            t = {5126: '<f4', 5125: '<u4', 5123: '<u2', 5121: 'u1'}[a['componentType']]
            k = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
            step = v.get('byteStride') or k * np.dtype(t).itemsize
            o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
            return np.stack([np.frombuffer(b, t, k, o + q * step) for q in range(a['count'])]) if step != k * np.dtype(t).itemsize else np.frombuffer(b, t, a['count'] * k, o).reshape(-1, k)
        return j, acc

    def pack(name, arrays):
        one, b = {'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': [{'mesh': 0}], 'meshes': [], 'accessors': [], 'bufferViews': []}, bytearray()
        add(one, b, name, arrays)
        write(one, b, TMP + name + '.glb')

    def add(o, b, name, arrays):
        at = {}
        for key, arr, typ, tgt in zip(('POSITION', 'NORMAL', 'TEXCOORD_0', 'i'), arrays, ('VEC3', 'VEC3', 'VEC2', 'SCALAR'), (34962,) * 3 + (34963,)):
            arr = np.ascontiguousarray(arr, '<u4' if key == 'i' else '<f4')
            o['bufferViews'].append({'buffer': 0, 'byteOffset': len(b), 'byteLength': arr.nbytes, 'target': tgt})
            ac = {'bufferView': len(o['bufferViews']) - 1, 'componentType': 5125 if key == 'i' else 5126, 'count': len(arr.reshape(-1, {'VEC3': 3, 'VEC2': 2, 'SCALAR': 1}[typ])), 'type': typ}
            if key == 'POSITION':
                ac['min'], ac['max'] = arr.min(0).tolist(), arr.max(0).tolist()
            o['accessors'].append(ac)
            at[key] = len(o['accessors']) - 1
            b += arr.tobytes()
        i = at.pop('i')
        o['meshes'].append({'name': name, 'primitives': [{'attributes': at, 'indices': i}]})

    def write(o, b, path):
        o['buffers'] = [{'byteLength': len(b)}]
        js = json.dumps(o, separators=(',', ':')).encode()
        js += b' ' * (-len(js) % 4)
        open(path, 'wb').write(b'glTF' + (2).to_bytes(4, 'little') + (28 + len(js) + len(b)).to_bytes(4, 'little') + len(js).to_bytes(4, 'little') + b'JSON' + js + len(b).to_bytes(4, 'little') + b'BIN\0' + bytes(b))

    for src, node, name, half, keep in PARTS:
        j, acc = read(SRC + src + '/' + src + '.gltf')
        m = j['meshes'][next(n['mesh'] for n in j['nodes'] if n.get('name') == node)]['primitives'][0]
        at = m['attributes']
        arrays = [acc(at['POSITION']).copy(), acc(at['NORMAL']), acc(at['TEXCOORD_0']), acc(m['indices'])]
        if keep != 1.:
            pack(name, arrays)
            ratio = keep / (len(arrays[3]) / 3)
            subprocess.run(['npx', '-y', 'gltfpack', '-i', TMP + name + '.glb', '-o', TMP + name + '_s.glb', '-si', f'{ratio:.4f}', '-sa', '-noq', '-kv'], check=True, stdout=subprocess.DEVNULL)
            j, acc = read(TMP + name + '_s.glb')
            m = j['meshes'][0]['primitives'][0]
            at = m['attributes']
            arrays = [acc(at['POSITION']).copy(), acc(at['NORMAL']), acc(at['TEXCOORD_0']), acc(m['indices'])]
        p = arrays[0]
        lo, hi = p.min(0), p.max(0)
        if half:      # one size on every side but height, so the stone keeps its own face; sunk a little
            s = np.array([2 * half[0], half[1] * 1.28, 2 * half[2]]) / (hi - lo)
            s[0] = s[2] = (s[0] * s[2]) ** .5
            p -= np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2])
            p *= s
            p[:, 1] -= .05
            nn = arrays[1] / s
            arrays[1] = nn / np.linalg.norm(nn, axis=1, keepdims=True)
        else:
            p *= 1.05 / max(hi[0] - lo[0], hi[2] - lo[2]) * 2.
        add(out, buf, name, arrays)
        out['nodes'].append({'name': name, 'mesh': len(out['meshes']) - 1})
        out['scenes'][0]['nodes'].append(len(out['nodes']) - 1)
        print(name, len(arrays[3]) // 3, 'triangles')
    write(out, buf, OUT + 'undergrowth.glb')


if __name__ == '__main__':
    os.makedirs(TMP, exist_ok=True)
    os.makedirs(OUT, exist_ok=True)
    if len(sys.argv) > 2:
        limb()
    else:
        download()
        pictures()
        sprays()
        shapes()
        limbs()
