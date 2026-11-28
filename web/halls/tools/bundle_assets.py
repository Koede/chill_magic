"""Pack the shared assets the Entrance Hall and Dining Hall use into two script files, so the pages
also work when opened straight from disk (file://) and as published previews.

Run from the repo root:  python3 web/halls/tools/bundle_assets.py
Writes web/halls/halls-assets.js (textures, sounds, fonts, images) and web/halls/halls-models.js (models).
Source files in assets/ are never changed.
"""
import base64, io, json, os, subprocess, tempfile
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
A = os.path.join(ROOT, 'assets')
OUT = os.path.join(ROOT, 'web', 'halls', 'halls-assets.js')
OUT_MODELS = os.path.join(ROOT, 'web', 'halls', 'halls-models.js')

TEX = {  # name: (folder, size, maps)
    'slate': ('slate_floor', 1024, ['albedo', 'normal', 'rough']),
    'flag': ('volcanic_rock_tiles', 1024, ['albedo', 'normal', 'rough']),
    'plaster': ('limewash_plaster', 1024, ['albedo', 'normal']),
    'stone': ('castle_wall_varriation', 1024, ['albedo', 'normal', 'rough']),
    'cedar': ('cedar_rafter', 1024, ['albedo', 'normal', 'rough']),
    'oak': ('white_oak_veneer', 1024, ['albedo', 'normal', 'rough']),
    'darkwood': ('dark_wood', 1024, ['albedo', 'normal', 'rough']),
    'panel': ('wooden_panels', 1024, ['albedo', 'normal', 'rough']),
    'door': ('rough_pine_door', 1024, ['albedo', 'normal', 'rough']),
    'floor': ('old_wood_floor', 1024, ['albedo', 'normal', 'rough']),
    'brass': ('brass_aged', 512, ['albedo', 'normal', 'rough']),
    'iron': ('cast_iron', 512, ['albedo', 'normal', 'rough']),
    'leather': ('leather_tan', 512, ['albedo', 'normal', 'rough']),
    'velvet': ('velour_velvet', 512, ['albedo', 'normal']),
    'linen': ('linen', 512, ['albedo', 'normal']),
    'stars': ('starry_ceiling', 1024, ['albedo']),
    'walnut': ('walnut_veneer', 512, ['albedo', 'normal', 'rough']),
    'paper': ('paper005', 512, ['albedo']),
}
MODELS = {
    'lantern': 'props/found/lantern_hanging.glb', 'frame': 'props/polyhaven/fancy_picture_frame_01.glb',
    'jug': 'props/polyhaven/jug_01.glb',
    'teaset': 'props/polyhaven/tea_set_01.glb', 'hurricane': 'props/found/hurricane_candle_holder.glb',
    'vase': 'props/found/glass_vase_flowers.glb', 'suitcase': 'props/polyhaven/vintage_suitcase.glb',
    'compass': 'props/polyhaven/seadogs_compass.glb', 'carafe': 'props/carafe_and_glass.glb',
    'fern': 'props/polyhaven/fern_02.glb',
    'pot': 'props/polyhaven/planter_pot_clay.glb', 
}
SND = {
    'rainWin': 'audio/rain/rain_window_steady.ogg', 'roof': 'audio/rain/rain_roof_slate_steady.ogg',
    'step1': 'audio/foley/footstep_fir_1.ogg', 'step2': 'audio/foley/footstep_fir_2.ogg', 'step3': 'audio/foley/footstep_fir_3.ogg',
    'match': 'audio/candle/match_strike.ogg', 'wick': 'audio/candle/wick_catch.ogg', 'blow': 'audio/candle/candle_blow_out.ogg',
    'clock': 'audio/castle/clock_tick.ogg', 'creak': 'audio/castle/beam_creak_1.ogg', 'door': 'audio/foley/door_creak_open.ogg',
    'cloth': 'audio/foley/cloth_blanket_1.ogg', 'thunder': 'audio/weather/thunder_far.ogg', 
    'surf': 'audio/castle/sea_surf_distant.ogg', 'fire': 'audio/fire/fire_hearth.ogg', 'page': 'audio/paper/page_turn_1.ogg',
    'clink': 'audio/tea/cup_clink_1.ogg', 'lute': 'audio/music/music_box_lullaby.ogg', 'drawer': 'audio/foley/drawer_open.ogg',
    'rattle': 'audio/weather/window_rattle_gust.ogg', 
}
FONTS = {'fell': 'fonts/IMFellEnglish-Regular.ttf', 'fellItalic': 'fonts/IMFellEnglish-Italic.ttf', 'hand': 'fonts/Caveat-Variable.ttf'}
IMG = {'rune': 'runes/rune_founders_rune.png', 'sigil': 'runes/wren_sigil.png'}

def b64(path):
    with open(path, 'rb') as f: return base64.b64encode(f.read()).decode()

def small_glb(path):
    with tempfile.TemporaryDirectory() as d:
        a, b = os.path.join(d, 'a.glb'), os.path.join(d, 'b.glb')
        try:
            subprocess.run(['npx', '--yes', '@gltf-transform/cli@4', 'resize', path, a, '--width', '512', '--height', '512'], check=True, capture_output=True)
            subprocess.run(['npx', '--yes', '@gltf-transform/cli@4', 'jpeg', a, b, '--quality', '80'], check=True, capture_output=True)
            return b64(b)
        except Exception as e:
            print('  (could not shrink', os.path.basename(path), '- packing as is)')
            return b64(path)

def main():
    out = {'tex': {}, 'snd': {}, 'font': {}, 'img': {}}
    for n, p in FONTS.items(): out['font'][n] = 'data:font/ttf;base64,' + b64(os.path.join(A, p))
    for n, p in IMG.items(): out['img'][n] = 'data:image/png;base64,' + b64(os.path.join(A, p))
    for n, (folder, size, maps) in TEX.items():
        out['tex'][n] = {}
        for m in maps:
            im = Image.open(os.path.join(A, 'textures', folder, m + '.jpg')).convert('RGB').resize((size, size), Image.LANCZOS)
            buf = io.BytesIO(); im.save(buf, 'JPEG', quality=80)
            out['tex'][n][m] = 'data:image/jpeg;base64,' + base64.b64encode(buf.getvalue()).decode()
    for n, p in SND.items(): out['snd'][n] = b64(os.path.join(A, p))
    models = {n: small_glb(os.path.join(A, p)) for n, p in MODELS.items()}
    with open(OUT_MODELS, 'w') as f:
        f.write('// Generated by web/halls/tools/bundle_assets.py (see assets/CREDITS.md). Do not edit by hand.\n')
        f.write('window.HALLS_MODELS = ' + json.dumps(models, separators=(',', ':')) + ';\n')
    with open(OUT, 'w') as f:
        f.write('// Generated by web/halls/tools/bundle_assets.py from files in assets/ (see assets/CREDITS.md). Do not edit by hand.\n')
        f.write('window.HALLS_ASSETS = ' + json.dumps(out, separators=(',', ':')) + ';\n')
    for p in (OUT, OUT_MODELS): print(p, round(os.path.getsize(p) / 1e6, 2), 'MB')

if __name__ == '__main__': main()
