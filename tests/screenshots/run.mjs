#!/usr/bin/env node
// Per-room screenshot regression suite.
//
// Loads each room (web/<room>/index.html) headless at a small fixed size with a
// fixed time of day, no captions, seeded randomness and frozen audio, takes one
// screenshot and compares it with the stored baseline in tests/screenshots/baselines/.
// three.js is served from tests/node_modules, so the run needs no network.
//
//   node tests/screenshots/run.mjs            compare against baselines (exit 1 on any mismatch)
//   node tests/screenshots/run.mjs --update   (re)write baselines
//   options: --room <text>  --jobs <n> (parallel pages, default 3)  --threshold <0-1 pixel colour distance>  --max-diff <% pixels>  --keep-actual
import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath, pathToFileURL } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const TESTS = path.resolve(HERE, '..');
const REPO = path.resolve(TESTS, '..');
const WEB = path.join(REPO, 'web');
const BASE = path.join(HERE, 'baselines');
const OUT = path.join(HERE, 'out');
const require = createRequire(import.meta.url);
const { PNG } = require(path.join(TESTS, 'node_modules/pngjs'));

const SIZE = { width: 256, height: 160 };       // small on purpose: keeps baselines to tens of KB
const SETTLE_MS = 1500;                          // after load + network idle, let textures and models land
// A pixel differs when its colour distance (0..1, RGB) exceeds PIXEL_TOL; a room fails when more than MAX_DIFF % of pixels differ.
const DEFAULTS = { pixelTol: 0.12, maxDiff: 2.0 };
// Rooms that need looser limits (animated water, fire, particles...). Add `'bedroom': { maxDiff: 4 }` style entries.
const ROOM_LIMITS = { 'tree-court': { maxDiff: 8 } };   // falling petals and leaves

const args = process.argv.slice(2);
const flag = (n) => args.includes(n);
const val = (n, d) => (args.includes(n) ? args[args.indexOf(n) + 1] : d);
const update = flag('--update');
const only = val('--room', null);
const pixelTolArg = val('--threshold', null);
const maxDiffArg = val('--max-diff', null);

const MIME = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.mjs': 'text/javascript; charset=utf-8',
  '.css': 'text/css', '.json': 'application/json', '.png': 'image/png', '.jpg': 'image/jpeg', '.webp': 'image/webp', '.svg': 'image/svg+xml',
  '.glb': 'model/gltf-binary', '.gltf': 'model/gltf+json', '.wav': 'audio/wav', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg',
  '.woff': 'font/woff', '.woff2': 'font/woff2', '.ttf': 'font/ttf', '.bin': 'application/octet-stream', '.txt': 'text/plain', '.csv': 'text/csv' };

function serve() {
  return new Promise((resolve, reject) => {
    const s = http.createServer((req, res) => {
      let p; try { p = decodeURIComponent(new URL(req.url, 'http://x').pathname); } catch { return res.writeHead(400).end(); }
      let f = path.join(REPO, path.normalize(p));
      if (f !== REPO && !f.startsWith(REPO + path.sep)) return res.writeHead(403).end();
      try { if (fs.statSync(f).isDirectory()) f = path.join(f, 'index.html'); } catch {}
      fs.readFile(f, (e, d) => e ? res.writeHead(404).end('not found')
        : res.writeHead(200, { 'content-type': MIME[path.extname(f).toLowerCase()] || 'application/octet-stream', 'cache-control': 'no-store' }).end(d));
    });
    s.on('error', reject); s.listen(0, '127.0.0.1', () => resolve(s));
  });
}

// CDN scripts are answered from tests/node_modules so runs are offline and pinned.
function cdnFile(url) {
  const nm = path.join(TESTS, 'node_modules');
  if (/three\.js\/r128\/three\.min\.js/.test(url) || /three@0\.128\.0\/build\/three\.min\.js/.test(url)) return path.join(nm, 'three/build/three.min.js');
  const l = url.match(/three@0\.128\.0\/examples\/js\/(.+?)(\?|$)/); if (l) return path.join(nm, 'three/examples/js', l[1]);
  const m = url.match(/three@0\.170\.0\/(.+?)(\?|$)/); if (m) return path.join(nm, 'three170', m[1]);
  return null;
}

// Rooms = every web/<room>/index.html, found by walking, so new rooms are covered automatically.
function rooms() {
  return fs.readdirSync(WEB, { withFileTypes: true })
    .filter((e) => e.isDirectory() && fs.existsSync(path.join(WEB, e.name, 'index.html')))
    .map((e) => e.name).sort();
}
// Most rooms open as they are. These open another way: the bedroom's entry page redirects into the game shell
// (which is the "game" entry), so the bedroom itself is opened alone with ?solo.
const EXTRA_QUERY = { bedroom: '&solo' };
// Quantise to 5 bits per channel before saving and comparing: strips rain grain and dither, which keeps the PNGs small
// and the comparison steady.
function quantise(png) { for (let i = 0; i < png.data.length; i += 4) for (let c = 0; c < 3; c++) png.data[i + c] = (png.data[i + c] & 0xf8) | 4; return png; }

// Same page, same picture: fixed clock, no captions or polish layer, seeded Math.random, no audio, no localStorage carry-over.
const INIT = () => {
  let s = 0x2f6e2b1;
  Math.random = () => { s = (s + 0x6d2b79f5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
  // Animations advance by a fixed 1/60 s per frame, so a given frame count looks the same on any machine.
  let frame = 0; const t0 = 1e6;
  performance.now = () => t0 + frame * (1000 / 60);
  const raf = window.requestAnimationFrame.bind(window);
  window.requestAnimationFrame = (cb) => raf((ts) => { frame++; cb(t0 + frame * (1000 / 60)); });
  window.__frames = () => frame;
  try { localStorage.clear(); } catch {}
  const quiet = () => { try { return navigator.mediaDevices; } catch { return null; } };
  quiet();
  for (const k of ['AudioContext', 'webkitAudioContext']) if (window[k]) { const A = window[k]; window[k] = class extends A { constructor(...a) { super(...a); this.suspend?.().catch(() => {}); } }; }
};

function diff(a, b, pixelTol) {
  if (a.width !== b.width || a.height !== b.height) return { pct: 100, n: a.width * a.height, total: a.width * a.height, mask: null };
  const total = a.width * a.height, max = 255 * Math.sqrt(3);
  const mask = new PNG({ width: a.width, height: a.height });
  let n = 0;
  for (let i = 0; i < total; i++) {
    const o = i * 4;
    const dr = a.data[o] - b.data[o], dg = a.data[o + 1] - b.data[o + 1], db = a.data[o + 2] - b.data[o + 2];
    const d = Math.sqrt(dr * dr + dg * dg + db * db) / max;
    const bad = d > pixelTol; if (bad) n++;
    mask.data[o] = bad ? 255 : b.data[o] >> 2; mask.data[o + 1] = bad ? 0 : b.data[o + 1] >> 2; mask.data[o + 2] = bad ? 80 : b.data[o + 2] >> 2; mask.data[o + 3] = 255;
  }
  return { pct: (n / total) * 100, n, total, mask };
}

async function loadChromium() {
  for (const c of [process.env.PLAYWRIGHT_MODULE, path.join(TESTS, 'node_modules/playwright/index.mjs'), 'playwright'].filter(Boolean)) {
    try { const m = await import(c.startsWith('/') ? pathToFileURL(c).href : c); const ch = m.chromium ?? m.default?.chromium; if (ch) return ch; } catch {}
  }
  throw new Error('Playwright not found. Run "npm install" in tests/ (and "npx playwright install chromium").');
}

const chromium = await loadChromium();
const list = rooms().filter((r) => !only || r.includes(only));
if (!fs.existsSync(path.join(TESTS, 'node_modules/three/build/three.min.js'))) { console.error('three is missing. Run "npm install" in tests/.'); process.exit(2); }
fs.mkdirSync(BASE, { recursive: true }); fs.rmSync(OUT, { recursive: true, force: true });

const server = await serve();
const port = server.address().port;
const launch = { headless: true, args: ['--no-sandbox', '--ignore-gpu-blocklist', '--enable-unsafe-swiftshader', '--use-gl=angle', '--use-angle=swiftshader', '--mute-audio'] };
if (process.env.CHROMIUM_PATH) launch.executablePath = process.env.CHROMIUM_PATH;
const browser = await chromium.launch(launch);

const results = [];
const JOBS = Number(val('--jobs', 3));
const queue = [...list];
async function worker() {
 while (queue.length) {
  const room = queue.shift();
  const ctx = await browser.newContext({ viewport: SIZE, deviceScaleFactor: 1, reducedMotion: 'reduce', serviceWorkers: 'block' });
  await ctx.addInitScript(INIT);
  await ctx.route((u) => !u.hostname.match(/^(127\.0\.0\.1|localhost)$/), (route) => {
    const f = cdnFile(route.request().url());
    if (f && fs.existsSync(f)) return route.fulfill({ path: f, contentType: 'text/javascript; charset=utf-8' });
    return route.abort();
  });
  const page = await ctx.newPage();
  const res = { room, status: 'ok' };
  try {
    await page.goto(`http://127.0.0.1:${port}/web/${room}/index.html?clock=day&quiet=1&w=1${EXTRA_QUERY[room] || ''}`, { waitUntil: 'domcontentloaded', timeout: 90000 });
    await page.waitForLoadState('networkidle', { timeout: 15000 }).catch(() => {});
    await page.waitForFunction(() => window.__shotsReady !== false, null, { timeout: 15000 }).catch(() => {});
    await page.waitForFunction(() => window.__frames() >= 60, null, { timeout: 20000 }).catch(() => {});
    await page.waitForTimeout(SETTLE_MS);
    // Dismiss the "Come in" style intro, then hide every fixed/absolute DOM overlay (pills, captions, hints, clocks).
    // What is compared is the 3D view, not UI text that changes with copy edits.
    const everyFrame = (fn) => Promise.all(page.frames().map((f) => f.evaluate(fn).catch(() => {})));
    await everyFrame(() => {
      for (const b of document.querySelectorAll('#enter, #start, #begin, #play, button[data-enter]')) { try { b.click(); } catch {} }
    });
    await page.waitForTimeout(1500);
    await everyFrame(() => {
      const canvases = [...document.querySelectorAll('canvas')];
      for (const el of document.body.querySelectorAll('*')) {
        if (el.tagName === 'CANVAS' || el.tagName === 'SCRIPT' || el.tagName === 'STYLE' || el.tagName === 'IFRAME') continue;
        if (canvases.some((c) => el.contains(c))) continue;
        const pos = getComputedStyle(el).position;
        if (pos === 'fixed' || pos === 'absolute') el.style.setProperty('visibility', 'hidden', 'important');
      }
    });
    const buf = await page.screenshot({ type: 'png' });
    const actual = quantise(PNG.sync.read(buf));
    const file = path.join(BASE, `${room}.png`);
    const lim = { ...DEFAULTS, ...(ROOM_LIMITS[room] || {}) };
    if (pixelTolArg) lim.pixelTol = Number(pixelTolArg);
    if (maxDiffArg) lim.maxDiff = Number(maxDiffArg);
    if (update || !fs.existsSync(file)) {
      fs.writeFileSync(file, PNG.sync.write(actual, { colorType: 2, deflateLevel: 9 }));
      res.status = update ? 'updated' : 'new'; res.note = `${(fs.statSync(file).size / 1024).toFixed(0)} KB`;
    } else {
      const d = diff(actual, PNG.sync.read(fs.readFileSync(file)), lim.pixelTol);
      res.pct = d.pct;
      if (d.pct > lim.maxDiff) {
        res.status = 'FAIL'; res.note = `${d.pct.toFixed(2)}% of pixels differ (limit ${lim.maxDiff}%)`;
        fs.mkdirSync(OUT, { recursive: true });
        fs.writeFileSync(path.join(OUT, `${room}.actual.png`), PNG.sync.write(actual));
        if (d.mask) fs.writeFileSync(path.join(OUT, `${room}.diff.png`), PNG.sync.write(d.mask));
      } else res.note = `${d.pct.toFixed(2)}% differ`;
    }
  } catch (e) { res.status = 'FAIL'; res.note = `could not capture: ${String(e.message).split('\n')[0]}`; }
  results.push(res);
  console.log(`${res.status.padEnd(8)} ${room.padEnd(18)} ${res.note || ''}`);
  await ctx.close();
 }
}
await Promise.all(Array.from({ length: JOBS }, worker));
results.sort((a, b) => a.room.localeCompare(b.room));
await browser.close(); server.close();

const fails = results.filter((r) => r.status === 'FAIL');
console.log(`\n${results.length} rooms: ${results.length - fails.length} ok, ${fails.length} failed${update ? ' (baselines updated)' : ''}.`);
if (fails.length) console.log(`Actual and diff images are in ${path.relative(REPO, OUT)}/. If the change is intended, run with --update.`);
process.exit(fails.length ? 1 : 0);
