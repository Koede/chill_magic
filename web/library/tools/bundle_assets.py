"""Pack the shared assets the library page uses into one script file.

The page has to work when opened straight from disk (file://), where browsers refuse to
fetch textures, models or sounds from neighbouring files. So we inline the few we need
as base64 into web/library/library-assets.js. The source files in assets/ are never changed.

Run from the repo root:  python3 web/library/tools/bundle_assets.py
"""
import base64, io, json, os, subprocess, sys, tempfile
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
A = os.path.join(ROOT, 'assets')
OUT = os.path.join(ROOT, 'web', 'library', 'library-assets.js')
OUT_MODELS = os.path.join(ROOT, 'web', 'library', 'library-models.js')
OUT_SOUNDS = os.path.join(ROOT, 'web', 'library', 'library-sounds.js')
OUT_RESTRICTED = os.path.join(ROOT, 'web', 'library', 'library-restricted-assets.js')
# What the Restricted Section (web/library-restricted/) actually uses, so that small room doesn't pull the whole library pack.
R_TEX = ['oak', 'walnut', 'leather', 'basalt', 'brass', 'flag', 'iron', 'velvet']
R_SND = ['roof', 'page1', 'page2', 'close', 'step1', 'step2', 'step3', 'match', 'wick', 'creak', 'thunder', 'door', 'clock']

TEX = {  # name: (folder, size, maps). Photo textures from Poly Haven (CC0) for the hero-room surfaces.
    'floor': ('old_wood_floor', 1024, ['albedo', 'normal', 'rough']),
    'oak': ('white_oak_veneer', 1024, ['albedo', 'normal']),
    'cherry': ('lacquered_cherry_wood', 1024, ['albedo', 'normal', 'rough']),
    'walnut': ('walnut_veneer', 512, ['albedo', 'normal']),
    'leather': ('leather_red_02', 512, ['albedo', 'normal', 'rough']),
    'basalt': ('castle_wall_varriation', 1024, ['albedo', 'normal']),
    'damask': ('rose_damask', 512, ['albedo', 'normal']),
    'velvet': ('moss_velvet', 512, ['albedo', 'normal']),
    'plaster': ('limewash_plaster', 512, ['albedo', 'normal']),
    'flag': ('flagstone_floor', 512, ['albedo', 'normal']),
    'brass': ('brass_aged', 256, ['albedo']),
    'iron': ('cast_iron', 256, ['albedo', 'normal']),
}
GLB = {  # script-made props
    'stub1': 'props/candle_stub_melted_1.glb', 'stub2': 'props/candle_stub_melted_2.glb', 'stub3': 'props/candle_stub_melted_3.glb',
    'inkwell': 'props/inkwell_quill.glb', 'letter': 'props/letter_half_finished.glb', 'bookstack': 'props/book_stack.glb',
    'teacup': 'props/teacup_saucer.glb', 'teapot': 'props/teapot.glb', 'journal': 'props/journal_ink_stained.glb',
    'chamberstick': 'props/chamberstick_brass.glb', 'violets': 'props/jar_of_violets.glb',
    'lampbook': 'props/book_3_lamp_for_every_window.glb', 'cocoa': 'props/cocoa_mug.glb',
}
MODELS = {  # realistic models, packed separately (library-models.js) with their textures cut to 512 px
    'sofa': 'props/found/velvet_sofa.glb',
    'daybed': 'props/polyhaven/vintage_day_bed.glb', 'armchair': 'props/polyhaven/armchair_01.glb', 'ottoman': 'props/polyhaven/ottoman_01.glb',
    'chandelier': 'props/polyhaven/chandelier_03.glb', 'oillamp': 'props/polyhaven/vintage_oil_lamp.glb', 'shell': 'props/polyhaven/lambis_shell.glb',
    'spectacles': 'props/polyhaven/round_spectacles.glb', 'compass': 'props/polyhaven/seadogs_compass.glb',
    'fern': 'props/polyhaven/fern_02.glb', 'pot': 'props/polyhaven/planter_pot_clay.glb', 'commode': 'props/polyhaven/gothiccommode_01.glb',
}
SND = {
    'fire': 'audio/fire/fire_hearth.ogg', 'rainWin': 'audio/rain/rain_window_steady.ogg', 'roof': 'audio/rain/rain_roof_slate_steady.ogg',
    'page1': 'audio/paper/page_turn_1.ogg', 'page2': 'audio/paper/page_turn_2.ogg', 'close': 'audio/paper/book_close.ogg',
    'step1': 'audio/foley/footstep_fir_1.ogg', 'step2': 'audio/foley/footstep_fir_2.ogg', 'step3': 'audio/foley/footstep_fir_3.ogg', 'step4': 'audio/foley/footstep_fir_4.ogg',
    'rug1': 'audio/foley/footstep_rug_1.ogg', 'rug2': 'audio/foley/footstep_rug_2.ogg',
    'match': 'audio/candle/match_strike.ogg', 'wick': 'audio/candle/wick_catch.ogg', 'settle': 'audio/fire/log_settle.ogg',
    'clock': 'audio/castle/clock_tick.ogg', 'creak': 'audio/castle/beam_creak_1.ogg', 'door': 'audio/foley/door_creak_open.ogg',
    'cloth': 'audio/foley/cloth_blanket_1.ogg', 'thunder': 'audio/weather/thunder_far.ogg', 'owl': 'audio/creatures/owl_hoot_distant.ogg',
}
FONTS = {'fell': 'fonts/IMFellEnglish-Regular.ttf', 'fellItalic': 'fonts/IMFellEnglish-Italic.ttf', 'hand': 'fonts/Caveat-Variable.ttf'}
IMG = {'rune': 'runes/rune_founders_rune.png', 'sigil': 'runes/wren_sigil.png'}
BOOKS = ['01_rain_poems_of_the_north_coast.md', '02_the_tide_and_the_teacup.md', '03_a_lamp_for_every_window.md',
         '04_recipes_for_a_wet_week.md', '05_a_history_of_wrenhaven_abridged_somewhat.md']

def b64(path):
    with open(path, 'rb') as f: return base64.b64encode(f.read()).decode()

def small_glb(path):
    """The model with its textures cut to 512 px and re-encoded as JPEG, via glTF-Transform (npx). Falls back to the original."""
    with tempfile.TemporaryDirectory() as d:
        a, b = os.path.join(d, 'a.glb'), os.path.join(d, 'b.glb')
        try:
            subprocess.run(['npx', '--yes', '@gltf-transform/cli@4', 'resize', path, a, '--width', '512', '--height', '512'], check=True, capture_output=True)
            subprocess.run(['npx', '--yes', '@gltf-transform/cli@4', 'jpeg', a, b, '--quality', '80'], check=True, capture_output=True)
            with open(b, 'rb') as f: return base64.b64encode(f.read()).decode()
        except Exception as e:
            print('  (could not shrink', os.path.basename(path), '- packing it as is:', e, ')')
            return b64(path)

def main():
    out = {'tex': {}, 'glb': {}, 'snd': {}, 'font': {}, 'img': {}, 'books': []}
    for name, p in FONTS.items(): out['font'][name] = 'data:font/ttf;base64,' + b64(os.path.join(A, p))
    for name, p in IMG.items(): out['img'][name] = 'data:image/png;base64,' + b64(os.path.join(A, p))
    for fn in BOOKS:
        with open(os.path.join(ROOT, 'books', fn), encoding='utf-8') as f: out['books'].append(f.read())
    for name, (folder, size, maps) in TEX.items():
        out['tex'][name] = {}
        for m in maps:
            im = Image.open(os.path.join(A, 'textures', folder, m + '.jpg')).convert('RGB').resize((size, size), Image.LANCZOS)
            buf = io.BytesIO(); im.save(buf, 'JPEG', quality=82); out['tex'][name][m] = 'data:image/jpeg;base64,' + base64.b64encode(buf.getvalue()).decode()
    for name, p in GLB.items(): out['glb'][name] = b64(os.path.join(A, p))
    for name, p in SND.items(): out['snd'][name] = b64(os.path.join(A, p))
    models = {name: small_glb(os.path.join(A, p)) for name, p in MODELS.items()}
    with open(OUT_MODELS, 'w') as f:
        f.write('// Generated by web/library/tools/bundle_assets.py from assets/props (see assets/CREDITS.md). Do not edit by hand.\n')
        f.write('window.LIBRARY_MODELS = ' + json.dumps(models, separators=(',', ':')) + ';\n')
    print(OUT_MODELS, round(os.path.getsize(OUT_MODELS) / 1e6, 2), 'MB')
    def write(path, var, data):
        with open(path, 'w') as f:
            f.write('// Generated by web/library/tools/bundle_assets.py from files in assets/ (see assets/CREDITS.md). Do not edit by hand.\n')
            f.write('window.' + var + ' = ' + json.dumps(data, separators=(',', ':')) + ';\n')
        print(path, round(os.path.getsize(path) / 1e6, 2), 'MB')
    snd = out.pop('snd')
    write(OUT_SOUNDS, 'LIBRARY_SOUNDS', snd)   # fetched by the library after the room has drawn
    write(OUT_RESTRICTED, 'LIBRARY_ASSETS', {'tex': {k: out['tex'][k] for k in R_TEX}, 'snd': {k: snd[k] for k in R_SND}, 'font': out['font'], 'glb': {}, 'img': {}, 'books': []})
    write(OUT, 'LIBRARY_ASSETS', out)

if __name__ == '__main__': main()
