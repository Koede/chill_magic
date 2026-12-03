#!/usr/bin/env python3
"""Work out which files the browser game can load, so only those are published as an artifact.

Starts from web/game/index.html and the room pages in AREAS (web/game/game.js), statically scans every reached
HTML/JS/CSS/JSON file for string literals that resolve to real files, and recurses. Output: publish/manifest.json
(repo-relative paths, total bytes, upload batches). Fails loudly if a publish limit is exceeded.

Resolution rules (see resolve()): a literal is tried relative to the referencing file, then, with its leading
./ and ../ stripped, relative to every ancestor of that file (so '../../assets/x' and '../web/assets/x' both work
from any depth), plus the repo root, web/, assets/ and web/assets/. Template strings with ${..} become wildcards.
A literal that names a directory is paired with the bare names used in the same file (fit('name', {dir}),
texture-set folders, audio bases): dir/name.* and dir/name/ are included.

  python3 scripts/publish_manifest.py            # write publish/manifest.json
  python3 scripts/publish_manifest.py --stdout   # print summary only
"""
import fnmatch, json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_props_pack as bpp

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENTRY = 'web/game/index.html'
OUT = os.path.join(ROOT, 'publish', 'manifest.json')
MAX_FILES_TOTAL, MAX_BYTES_TOTAL = 500, 250 * 1024 * 1024
BATCH_BYTES, BATCH_FILES = 58_000_000, 250   # 60 MB per call, with margin for either MB definition
MAX_TEXT, MAX_BIN = 16 * 1024 * 1024, 15 * 1024 * 1024
TEXT_EXT = {'.js', '.html', '.json', '.css', '.mjs', '.svg', '.txt'}
SCAN_EXT = {'.html', '.js', '.css', '.json', '.mjs'}
SCAN_MAX = 3 * 1024 * 1024            # skip scanning giant generated bundles (base64 packs)
SKIP_EXT = {'.md', '.blend', '.blend1', '.psd', '.kra', '.xcf', '.py', '.sh', '.zip', '.tar', '.gz', '.ds_store'}
KEEP_MD = re.compile(r'(credit|licen[sc]e|attribution|notice)', re.I)
SKIP_DIRS = ('/tools/', '/tests/')
NO_SCAN = {'assets/index.json'}       # a catalogue of every prop: scanning it would pull in all of assets/props
PACK_PAGES = set(bpp.DEFAULT_SOURCES)  # pages whose .glb models ship in the props pack instead of as files
PACKED = {'assets/props/' + n for n in bpp.wanted(bpp.DEFAULT_SOURCES)[0]}
DEMO = re.compile(r'(-demo\d*\.html|/demo[^/]*\.html|classic\.html)$')

LIT = re.compile(r"""'((?:[^'\\\n]|\\.){2,1500})'|"((?:[^"\\\n]|\\.){2,1500})"|`((?:[^`\\]|\\.){2,1500})`""")
EMBEDDED = re.compile(r'[\w./\-]+\.(?:ttf|otf|woff2?|ogg|mp3|wav|png|jpe?g|webp|glb|gltf|hdr|json|js|css|svg)\b')
URLF = re.compile(r'url\(\s*([^)\s]+)\s*\)')
NAME = re.compile(r'^[\w][\w.\-]{1,60}$')


def rel(p): return os.path.relpath(p, ROOT).replace(os.sep, '/')
def ex(p): return os.path.exists(os.path.join(ROOT, p))
def isfile(p): return os.path.isfile(os.path.join(ROOT, p))
def isdir(p): return os.path.isdir(os.path.join(ROOT, p))


def excluded(p):
    e = os.path.splitext(p)[1].lower()
    if e == '.md': return not KEEP_MD.search(os.path.basename(p))
    if e in SKIP_EXT: return True
    if any(d in '/' + p + ('/' if isdir(p) else '') for d in SKIP_DIRS): return True
    return False


def bases_for(frm):
    d = os.path.dirname(frm)
    out = [d]
    while d:
        d = os.path.dirname(d); out.append(d)
    return out + ['web', 'assets', 'web/assets', 'data', 'data/text', '']


def candidates(lit, frm):
    lit = lit.split('#')[0].split('?')[0]
    if not lit or lit.startswith(('http:', 'https:', 'data:', 'blob:', 'about:', 'mailto:', 'javascript:')) or lit.startswith('//'):
        return []
    lit = lit.lstrip('/') if lit.startswith('/') else lit
    stripped = re.sub(r'^(\./|\.\./)+', '', lit)
    seen, out = set(), []
    first = os.path.normpath(os.path.join(os.path.dirname(frm), lit)).replace(os.sep, '/')
    for c in [first] + [os.path.normpath(os.path.join(b, stripped)).replace(os.sep, '/') for b in bases_for(frm)]:
        if c not in seen and not c.startswith('..'):
            seen.add(c); out.append(c)
    return out


class Scan:
    def __init__(self):
        self.files, self.queue, self.why = set(), [], {}
        self.dirs_hit = {}          # dir -> set of referencing files
        self.wild_hits = {}
        self.seeds = set()
        self.all_names = set()
        self.all_dirs = set()
        self.embeds = set()         # (file, page) pairs where the page is loaded inside the file (iframe, ?embed=1)
        self.partials = set()       # 'rain/rain_window_' + level, 'stone/acg-marble-marble001': relative to a base set elsewhere

    def add(self, p, frm):
        if p in self.files or excluded(p) or not isfile(p): return
        if frm in PACK_PAGES and p in PACKED: return          # comes from room-props.glb.js
        if p.endswith('.html') and p not in self.seeds and not (frm, p) in self.embeds: return  # other pages are links; the shell only opens AREAS
        if DEMO.search(p): return
        self.files.add(p); self.why[p] = frm
        if os.path.splitext(p)[1].lower() in SCAN_EXT and p not in NO_SCAN: self.queue.append(p)

    def add_dir(self, d, frm, deep=True):
        for dp, dn, fn in os.walk(os.path.join(ROOT, d)):
            for f in fn: self.add(rel(os.path.join(dp, f)), frm)
            if not deep: break

    def literal(self, lit, frm, names):
        lit = lit.replace('\\/', '/')
        if re.search(r'[\s()]', lit):      # CSS or prose inside a string: pull out the file-like tokens
            for t in EMBEDDED.findall(lit):
                if t != lit: self.literal(t, frm, names)
            return
        if lit.startswith('${'):                      # `${ASSET}/fonts/x.ttf`: the base is set elsewhere
            lit = re.sub(r'^\$\{[^}]*\}/?', '', lit)
        if '${' in lit:
            pat = re.sub(r'\$\{[^}]*\}', '*', lit)
            if '*' in pat and len(pat.replace('*', '')) > 3:
                for c in candidates(pat, frm):
                    if '*' in c and not c.startswith('*'):
                        d = os.path.dirname(c)
                        if isdir(d):
                            for f in os.listdir(os.path.join(ROOT, d)):
                                full = d + '/' + f
                                if fnmatch.fnmatch(full, c) and isfile(full):
                                    self.add(full, frm); self.wild_hits.setdefault(frm, set()).add(c)
            lit = lit.split('${')[0]
            if not lit: return
        emb = 'embed' in lit or 'iframe' in lit
        found = False
        for c in candidates(lit, frm):
            if isfile(c):
                found = True
                if emb: self.embeds.add((frm, c))
                self.add(c, frm)
            elif isdir(c) and (lit.endswith('/') or '/' in lit):
                found = True
                self.dirs_hit.setdefault(frm, set()).add(c.rstrip('/'))
        if not found and '/' in lit and ' ' not in lit and len(lit) > 4 and not lit.startswith(('/', '.')) and not re.search(r'[<>=(){}:;,]', lit):
            self.partials.add(lit)
        # bare 'name' next to a base dir: handled in pair_dirs

    def pair_partials(self):
        for d in list(self.all_dirs):
            for part in self.partials:
                c = d + '/' + part
                if isdir(c) and any(x.startswith(('albedo', 'diff', 'color')) for x in os.listdir(os.path.join(ROOT, c))): self.add_dir(c, 'partial ' + part); continue
                pd, pb = os.path.split(c)
                if not isdir(pd): continue
                for f in os.listdir(os.path.join(ROOT, pd)):
                    if f.startswith(pb) and isfile(pd + '/' + f): self.add(pd + '/' + f, 'partial ' + part)

    def pair_dirs(self, frm, names, dirs):
        for d in dirs:
            try: listing = os.listdir(os.path.join(ROOT, d))
            except OSError: continue
            byname = {}
            for f in listing:
                byname.setdefault(f, f); byname.setdefault(os.path.splitext(f)[0], f)
            for n in names:
                for key in (n, n.lower()):
                    f = byname.get(key)
                    if not f: continue
                    full = d + '/' + f
                    if isfile(full): self.add(full, frm)
                    elif isdir(full) and any(x.startswith(('albedo', 'diff', 'color')) for x in os.listdir(os.path.join(ROOT, full))): self.add_dir(full, frm)   # a texture set
                # same stem with several extensions / suffixes (name.glb + name.bin, name_diff.jpg)
                for f in listing:
                    if f.startswith(n + '.') or (len(n) > 5 and f.startswith(n + '_')):
                        full = d + '/' + f
                        if isfile(full): self.add(full, frm)

    def run(self, seeds):
        self.seeds = set(seeds)
        for s in seeds: self.add(s, 'seed')
        done = -1
        while self.queue or done != len(self.files):
            if not self.queue:
                # cross-file pass: a base dir named in one file and the names in another (textureBase + 'leather_tan', dataBase + 'npcs/')
                done = len(self.files)
                self.pair_dirs('global', self.all_names, self.all_dirs)
                self.pair_partials()
                if not self.queue: break
                continue
            p = self.queue.pop()
            full = os.path.join(ROOT, p)
            if os.path.getsize(full) > SCAN_MAX: continue
            try: txt = open(full, encoding='utf-8', errors='replace').read()
            except OSError: continue
            lits, names = [], set()
            for m in LIT.finditer(txt):
                s = m.group(1) or m.group(2) or m.group(3)
                lits.append(s)
                if NAME.match(s): names.add(s)
            if p.endswith('.css') or p.endswith('.html'):
                for m in URLF.finditer(txt): lits.append(m.group(1).strip('\'"'))
            if p.endswith('.html'):
                for m in re.finditer(r'(?:src|href|content|data-[\w-]+)\s*=\s*([^\s>]+)', txt):
                    lits.append(m.group(1).strip('\'"'))
            # JSON: also array/object string values are already literals
            self.dirs_hit.pop(p, None)
            for s in lits: self.literal(s, p, names)
            # words inside literals that look like names (e.g. 'a,b,c' or 'name.glb')
            for s in lits:
                if ' ' in s: continue          # prose, not a list of names
                for w in re.split(r'[\s,;|]+', s):
                    if NAME.match(w): names.add(w)
            self.all_names |= names
            self.all_dirs |= self.dirs_hit.get(p, set())
            dd = {os.path.dirname(p)} | self.dirs_hit.get(p, set())
            self.pair_dirs(p, names, dd)
            # texture-set folders: a directory literal whose children are texture sets
            for d in self.dirs_hit.get(p, ()):
                if os.path.basename(d) == 'textures':
                    for n in names:
                        if isdir(d + '/' + n): self.add_dir(d + '/' + n, p)


def areas():
    js = open(os.path.join(ROOT, 'web/game/game.js'), encoding='utf-8').read()
    m = re.search(r'var AREAS = \{(.*?)\n  \};', js, re.S)
    block = m.group(1)
    out = {}
    for k in re.finditer(r"'([\w-]+)'\s*:\s*\{([^}]*)\}", block):
        pg = re.search(r"page:\s*'([^']+)'", k.group(2))
        page = os.path.normpath(os.path.join('web/game', pg.group(1))).replace(os.sep, '/') if pg else 'web/%s/index.html' % k.group(1)
        out[k.group(1)] = page
    return out


def batches(files, sizes):
    order = sorted(files, key=lambda p: -sizes[p])
    bs = []
    for p in order:
        for b in bs:
            if b['bytes'] + sizes[p] <= BATCH_BYTES and len(b['files']) < BATCH_FILES:
                b['files'].append(p); b['bytes'] += sizes[p]; break
        else: bs.append({'files': [p], 'bytes': sizes[p]})
    for b in bs: b['files'].sort()
    return bs


def main():
    ar = areas()
    seeds = [ENTRY] + [p for p in ar.values() if isfile(p)]
    missing_pages = [p for p in ar.values() if not isfile(p)]
    sc = Scan(); sc.run(seeds)
    files = sorted(sc.files)
    if 'web/bedroom/room-props.glb.js' not in sc.files: print('WARNING: props pack missing; run scripts/build_props_pack.py')
    sizes = {f: os.path.getsize(os.path.join(ROOT, f)) for f in files}
    total = sum(sizes.values())
    errs = []
    for f in files:
        lim = MAX_TEXT if os.path.splitext(f)[1].lower() in TEXT_EXT else MAX_BIN
        if sizes[f] > lim: errs.append('%s is %.1f MB, over its %d MB limit' % (f, sizes[f] / 1e6, lim >> 20))
    if len(files) > MAX_FILES_TOTAL: errs.append('%d files, over %d' % (len(files), MAX_FILES_TOTAL))
    if total > MAX_BYTES_TOTAL: errs.append('%.1f MB total, over %d MB' % (total / 1e6, MAX_BYTES_TOTAL >> 20))
    bs = batches(files, sizes)
    big = sorted(files, key=lambda f: -sizes[f])[:15]
    man = {'entry': ENTRY, 'areas': ar, 'file_count': len(files), 'total_bytes': total,
           'batch_count': len(bs), 'batches': [{'bytes': b['bytes'], 'count': len(b['files']), 'files': b['files']} for b in bs],
           'biggest': [{'path': f, 'bytes': sizes[f]} for f in big], 'files': files}
    if '--stdout' not in sys.argv:
        os.makedirs(os.path.dirname(OUT), exist_ok=True)
        json.dump(man, open(OUT, 'w'), indent=1)
    print('%d files, %.1f MB, %d batches' % (len(files), total / 1e6, len(bs)))
    for f in big[:10]: print('  %7.2f MB  %s' % (sizes[f] / 1e6, f))
    if missing_pages: print('AREAS pages not found:', missing_pages)
    if errs:
        print('LIMIT EXCEEDED:\n  ' + '\n  '.join(errs)); print('biggest files:')
        for f in big: print('  %7.2f MB  %s' % (sizes[f] / 1e6, f))
        sys.exit(1)


if __name__ == '__main__':
    main()
