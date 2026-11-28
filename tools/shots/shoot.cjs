#!/usr/bin/env node
// Screenshot gallery runner.
//
// Opens every HTML page under the given roots (default: web/) in headless
// Chromium, moves to camera spots, waits for textures, saves stills at
// 1920x1080 (desktop) and 390x844 @2x (phone) for each mood the page
// supports, then writes docs/gallery/index.html grouped by room.
//
// Usage (see README.md):
//   node tools/shots/shoot.cjs
//   node tools/shots/shoot.cjs --root /path/to/pages --root /another/dir
//   node tools/shots/shoot.cjs --build-only        # rebuild gallery from manifest
//
// Uses the Playwright that is installed globally in this environment
// (require('playwright') resolves through NODE_PATH).
'use strict';

const fs = require('fs');
const path = require('path');
const { pathToFileURL } = require('url');
const { chromium } = require('playwright');

const REPO = path.resolve(__dirname, '..', '..');

const SIZES = {
  desktop: { viewport: { width: 1920, height: 1080 }, deviceScaleFactor: 1, isMobile: false },
  phone: { viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, isMobile: true, hasTouch: true },
};

const USAGE = `Usage: node tools/shots/shoot.cjs [options]
  --root <dir>      folder to scan for *.html (repeatable; default: web/)
  --out <dir>       output folder (default: docs/gallery)
  --moods <list>    comma list of moods to try (default: night,rain,golden)
  --sizes <list>    comma list of sizes: desktop,phone (default: both)
  --timeout <ms>    page load timeout (default: 30000)
  --build-only      skip capture, rebuild index.html from manifest.json`;

function parseArgs(argv) {
  const opts = {
    roots: [],
    out: path.join(REPO, 'docs', 'gallery'),
    moods: ['night', 'rain', 'golden'],
    sizes: ['desktop', 'phone'],
    timeout: 30000,
    buildOnly: false,
  };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    const next = () => {
      if (i + 1 >= argv.length) throw new Error(`${a} needs a value`);
      return argv[++i];
    };
    if (a === '--root') opts.roots.push(path.resolve(next()));
    else if (a === '--out') opts.out = path.resolve(next());
    else if (a === '--moods') opts.moods = next().split(',').map((s) => s.trim()).filter(Boolean);
    else if (a === '--sizes') opts.sizes = next().split(',').map((s) => s.trim()).filter(Boolean);
    else if (a === '--timeout') opts.timeout = Number(next());
    else if (a === '--build-only') opts.buildOnly = true;
    else if (a === '-h' || a === '--help') {
      console.log(USAGE);
      process.exit(0);
    } else {
      console.error(`Unknown argument: ${a}\n${USAGE}`);
      process.exit(2);
    }
  }
  if (opts.roots.length === 0) opts.roots.push(path.join(REPO, 'web'));
  for (const s of opts.sizes) {
    if (!SIZES[s]) throw new Error(`Unknown size "${s}" (use desktop or phone)`);
  }
  return opts;
}

const safe = (s) => String(s).replace(/[^a-zA-Z0-9_-]+/g, '-').replace(/^-+|-+$/g, '') || 'x';

function findPages(root) {
  const found = [];
  if (!fs.existsSync(root)) return found;
  const walk = (dir) => {
    for (const ent of fs.readdirSync(dir, { withFileTypes: true })) {
      if (ent.name.startsWith('.') || ent.name.startsWith('_')) continue;
      const full = path.join(dir, ent.name);
      if (ent.isDirectory()) walk(full);
      else if (ent.isFile() && /\.html?$/i.test(ent.name)) found.push(full);
    }
  };
  walk(root);
  return found.sort();
}

// Room = first folder under the root; pages directly in the root use the root's name.
function roomFor(root, file) {
  const rel = path.relative(root, file).split(path.sep);
  return safe(rel.length > 1 ? rel[0] : path.basename(root));
}

// Spot file lookup: tools/shots/spots/<slug>.json, else <page>.shots.json beside the page.
// Shape: { "spots": [{ "name": "doorway", "js": "..." }],
//          "moods": { "night": "js that sets night" } }
// A spot's js is run as the body of an async function in the page; no js = spawn view.
function loadSpots(file, slug) {
  const candidates = [
    path.join(__dirname, 'spots', `${slug}.json`),
    file.replace(/\.html?$/i, '.shots.json'),
  ];
  for (const c of candidates) {
    if (fs.existsSync(c)) {
      const data = JSON.parse(fs.readFileSync(c, 'utf8'));
      const spots = Array.isArray(data.spots) && data.spots.length ? data.spots : [{ name: 'spawn' }];
      return { source: path.relative(REPO, c), spots, moods: data.moods || {} };
    }
  }
  return { source: null, spots: [{ name: 'spawn' }], moods: {} };
}

async function openPage(browser, sizeName, url, timeout) {
  const ctx = await browser.newContext(SIZES[sizeName]);
  const pg = await ctx.newPage();
  const errors = [];
  pg.on('pageerror', (e) => errors.push(String(e.message).slice(0, 200)));
  try {
    await pg.goto(url, { waitUntil: 'load', timeout });
  } catch (e) {
    await ctx.close();
    throw e;
  }
  return { ctx, pg, errors };
}

// Wait for fonts, images, the page's own texture flag, network quiet, then two frames.
async function settle(pg, timeout) {
  await pg.evaluate(async () => {
    if (document.fonts) await document.fonts.ready;
    await Promise.all(
      [...document.images].map((img) =>
        img.complete ? null : new Promise((r) => { img.onload = img.onerror = r; })
      )
    );
  });
  // Pages that build textures async set window.__shotsReady = false until done.
  await pg.waitForFunction(() => window.__shotsReady !== false, null, { timeout }).catch(() => {});
  await pg.waitForLoadState('networkidle', { timeout: 8000 }).catch(() => {});
  await pg.evaluate(() => new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r))));
  await pg.waitForTimeout(1200);
}

async function runJs(pg, js) {
  if (!js) return;
  await pg.evaluate(`(async () => { ${js}\n })()`);
}

async function capturePage(browser, root, file, opts) {
  const rel = path.relative(root, file);
  const slug = safe(rel.replace(/\.html?$/i, '').split(path.sep).join('__'));
  const room = roomFor(root, file);
  const url = pathToFileURL(file).href;
  const spots = loadSpots(file, slug);
  const base = { room, slug, page: path.relative(REPO, file).startsWith('..') ? file : path.relative(REPO, file) };
  const entries = [];
  const variants = ['default', ...opts.moods];

  for (const sizeName of opts.sizes) {
    let probe;
    try {
      probe = await openPage(browser, sizeName, url, opts.timeout);
    } catch (e) {
      for (const mood of variants) {
        for (const spot of spots.spots) {
          entries.push({ ...base, title: slug, mood, spot: spot.name, size: sizeName, status: 'error', note: `load failed: ${String(e.message).split('\n')[0]}` });
        }
      }
      continue;
    }
    const title = (await probe.pg.title().catch(() => '')) || slug;
    const hasSetMood = await probe.pg.evaluate(() => typeof window.setMood === 'function').catch(() => false);
    await probe.ctx.close();

    for (const mood of variants) {
      const moodJs = mood === 'default' ? null : spots.moods[mood];
      const supported = mood === 'default' || Boolean(moodJs) || hasSetMood;
      if (!supported) {
        entries.push({ ...base, title, mood, spot: null, size: sizeName, status: 'unsupported', note: `no window.setMood and no moods.${mood} in spots file` });
        continue;
      }
      let state;
      try {
        state = await openPage(browser, sizeName, url, opts.timeout);
      } catch (e) {
        entries.push({ ...base, title, mood, spot: null, size: sizeName, status: 'error', note: `reload failed: ${String(e.message).split('\n')[0]}` });
        continue;
      }
      try {
        if (mood !== 'default') {
          if (moodJs) await runJs(state.pg, moodJs);
          else await state.pg.evaluate((m) => window.setMood(m), mood);
        }
        for (const spot of spots.spots) {
          try {
            await runJs(state.pg, spot.js);
            await settle(state.pg, opts.timeout);
            const dir = path.join(opts.out, 'shots', room);
            fs.mkdirSync(dir, { recursive: true });
            const name = `${slug}__${safe(mood)}__${safe(spot.name)}__${sizeName}.jpg`;
            await state.pg.screenshot({ path: path.join(dir, name), type: 'jpeg', quality: 85 });
            entries.push({
              ...base, title, mood, spot: spot.name, size: sizeName, status: 'ok',
              file: `shots/${room}/${name}`,
              note: state.errors.length ? `${state.errors.length} page error(s), first: ${state.errors[0]}` : '',
            });
          } catch (e) {
            entries.push({ ...base, title, mood, spot: spot.name, size: sizeName, status: 'error', note: String(e.message).split('\n')[0] });
          }
        }
      } catch (e) {
        entries.push({ ...base, title, mood, spot: null, size: sizeName, status: 'error', note: String(e.message).split('\n')[0] });
      } finally {
        await state.ctx.close();
      }
    }
  }
  return entries;
}

const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

function buildGallery(outDir, manifest) {
  const rooms = new Map();
  for (const e of manifest.entries) {
    if (!rooms.has(e.room)) rooms.set(e.room, new Map());
    const pages = rooms.get(e.room);
    if (!pages.has(e.slug)) pages.set(e.slug, { title: e.title, page: e.page, entries: [] });
    pages.get(e.slug).entries.push(e);
  }
  const shotCount = manifest.entries.filter((e) => e.status === 'ok').length;
  const nav = [...rooms.keys()].map((r) => `<a href="#${esc(r)}">${esc(r)}</a>`).join(' ');

  const sections = [...rooms].map(([room, pages]) => {
    const articles = [...pages.values()].map((p) => {
      const ok = p.entries.filter((e) => e.status === 'ok');
      const grid = ok.map((e) => `
        <figure>
          <a href="${esc(e.file)}"><img loading="lazy" src="${esc(e.file)}" alt="${esc(p.title)} ${esc(e.mood)} ${esc(e.spot)} ${esc(e.size)}"></a>
          <figcaption>${esc(e.mood)} · ${esc(e.spot)} · ${e.size === 'phone' ? 'phone 390×844' : '1920×1080'}${e.note ? ` <span class="warn">(${esc(e.note)})</span>` : ''}</figcaption>
        </figure>`).join('');
      const skipped = p.entries.filter((e) => e.status === 'unsupported');
      const skippedMoods = [...new Set(skipped.map((e) => e.mood))];
      const problems = p.entries.filter((e) => e.status === 'error');
      return `
    <article>
      <h3>${esc(p.title)}</h3>
      <p class="meta">${esc(p.page)}</p>
      ${ok.length ? `<div class="grid">${grid}</div>` : '<p class="meta">No stills captured.</p>'}
      ${skippedMoods.length ? `<p class="meta">Not supported by this page: ${skippedMoods.map(esc).join(', ')}.</p>` : ''}
      ${problems.length ? `<p class="warn">Errors: ${problems.map((e) => esc(e.note)).join('; ')}</p>` : ''}
    </article>`;
    }).join('');
    return `<section id="${esc(room)}"><h2>${esc(room)}</h2>${articles}</section>`;
  }).join('');

  const empty = manifest.entries.length === 0
    ? `<p>No HTML pages found under: ${manifest.roots.map(esc).join(', ')}. Add pages to web/ or pass --root.</p>`
    : '';

  const html = `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Wrenhaven screenshot gallery</title>
<style>
  :root { --bg:#14110e; --fg:#efe6d6; --muted:#a79c8a; --card:#1e1a15; --accent:#d9a86c; --warn:#e8a07a; }
  @media (prefers-color-scheme: light) { :root { --bg:#f6f1e7; --fg:#2b241c; --muted:#6d6254; --card:#fffaf1; --accent:#8a5a2b; --warn:#a4482a; } }
  body { margin:0; background:var(--bg); color:var(--fg); font:16px/1.5 system-ui, sans-serif; }
  main { padding:16px; max-width:1400px; margin:0 auto; }
  h1 { margin:0 0 4px; font-size:1.8rem; } h2 { color:var(--accent); border-bottom:1px solid var(--muted); padding-bottom:4px; margin-top:40px; }
  h3 { margin:24px 0 2px; } .meta { color:var(--muted); font-size:.9rem; margin:2px 0 10px; }
  .warn { color:var(--warn); } nav a { color:var(--accent); margin-right:10px; }
  .grid { display:grid; grid-template-columns:repeat(auto-fill, minmax(min(100%,280px), 1fr)); gap:12px; }
  figure { margin:0; background:var(--card); border-radius:8px; overflow:hidden; }
  img { display:block; width:100%; height:auto; }
  figcaption { padding:6px 8px; font-size:.85rem; color:var(--muted); }
  code { font-size:.85rem; }
</style>
</head>
<body>
<main>
  <h1>Wrenhaven screenshot gallery</h1>
  <p class="meta">Generated ${esc(manifest.generated)} · ${shotCount} stills from ${rooms.size ? [...rooms.values()].reduce((n, m) => n + m.size, 0) : 0} page entries · rebuild with <code>node tools/shots/shoot.cjs</code></p>
  <nav>${nav}</nav>
  ${empty}
  ${sections}
</main>
</body>
</html>
`;
  fs.mkdirSync(outDir, { recursive: true });
  fs.writeFileSync(path.join(outDir, 'index.html'), html);
}

async function main() {
  const opts = parseArgs(process.argv.slice(2));
  const manifestPath = path.join(opts.out, 'manifest.json');

  if (!opts.buildOnly) {
    const pages = opts.roots.flatMap((root) => findPages(root).map((file) => ({ root, file })));
    console.log(`Found ${pages.length} page(s) under ${opts.roots.join(', ')}`);
    const entries = [];
    if (pages.length) {
      const browser = await chromium.launch({
        args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--no-sandbox'],
      });
      try {
        for (const { root, file } of pages) {
          console.log(`-> ${file}`);
          entries.push(...(await capturePage(browser, root, file, opts)));
        }
      } finally {
        await browser.close();
      }
    }
    fs.mkdirSync(opts.out, { recursive: true });
    fs.writeFileSync(manifestPath, JSON.stringify({
      generated: new Date().toISOString(),
      roots: opts.roots,
      entries,
    }, null, 2));
  }

  if (!fs.existsSync(manifestPath)) {
    console.error(`No manifest at ${manifestPath}; run without --build-only first.`);
    process.exit(1);
  }
  const manifest = JSON.parse(fs.readFileSync(manifestPath, 'utf8'));
  buildGallery(opts.out, manifest);
  const ok = manifest.entries.filter((e) => e.status === 'ok').length;
  const bad = manifest.entries.filter((e) => e.status === 'error').length;
  console.log(`Gallery: ${path.join(opts.out, 'index.html')} (${ok} stills, ${bad} errors)`);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
