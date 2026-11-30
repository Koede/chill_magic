#!/usr/bin/env node
// Door arrival check: wherever a room can put you, you must be able to walk away from it.
//
// It opens every room page plainly and once for every "?from=<room>" door found in the web/ sources, comes in,
// presses a key (some rooms move you to the matching door on the first key press), then holds W, S, A and D in
// turn and fails the arrival if the player never gets MOVE metres from where they stood.
//
//   node tests/check-arrivals.mjs
//   options: --page <substring>  only arrivals whose address contains this text
//            --jobs <n>          pages at once (default 3)      --port <n>  server port (default: any free one)
//   env: PLAYWRIGHT_MODULE, CHROMIUM_PATH (as for run-page-tests.mjs)
// Exit code 1 if any arrival fails, 2 if the check itself cannot run.

import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const REPO = path.resolve(HERE, '..');
const WEB = path.join(REPO, 'web');
const OUT = path.join(HERE, 'out', 'arrivals');
const MOVE = 0.5;               // metres: less than this in every direction means boxed in
const HOLD_MS = 6000;           // longest a walk key is held (slow machines walk slowly)

// Pages with nobody walking in them: menus, the shell round the bedroom, demos, and the orbiting tower view.
const NOT_ROOMS = [/^props\//, /^shared\//, /^game\//, /^bedroom\/index\.html/, /^index\.html/, /^rooms\.html/,
  /^tower\/index\.html/, /^towers\/index\.html/, /^wing-kit\//, /^tower\/exterior\.html/];
// Doors whose address is put together at run time, so a search of the sources cannot see them whole.
const BUILT_DOORS = ['library/index.html?from=stair', 'library/index.html?from=balcony', 'library-balcony/index.html?from=stair',
  'library-balcony/index.html?from=restricted', 'library-restricted/index.html?from=balcony', 'tower/coats.html?from=bedroom',
  // the two halls add "&from=..." to the weather they carry
  'kitchen/index.html?from=dining', 'dining-hall/index.html?from=hall', 'entrance-hall/index.html?from=dining',
  'entrance-hall/index.html?from=library', 'library/index.html?from=hall', 'fountain-court/index.html?from=hall'];

const args = process.argv.slice(2);
const val = (n, d) => (args.includes(n) ? args[args.indexOf(n) + 1] : d);

function walkFiles(dir, out = []) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    if (e.name.startsWith('.') || e.name.startsWith('_') || ['node_modules', 'tools', 'assets'].includes(e.name)) continue;
    const f = path.join(dir, e.name);
    if (e.isDirectory()) walkFiles(f, out); else out.push(path.relative(WEB, f).split(path.sep).join('/'));
  }
  return out;
}

// "../greenhouse/?from=potion" -> "greenhouse/index.html?from=potion". The bedroom's entry page only forwards to
// the game shell, so its doors are tried on the bedroom itself.
function normalise(rel) {
  let [p, q] = rel.split('?');
  if (p.endsWith('/') || p === '') p += 'index.html';
  if (p === 'bedroom/index.html') p = 'bedroom/playable.html';
  return q ? `${p}?${q}` : p;
}

function arrivals() {
  const files = walkFiles(WEB);
  const set = new Set(files.filter((f) => /\.html$/.test(f) && !NOT_ROOMS.some((r) => r.test(f))));
  for (const f of files.filter((n) => /\.(js|html)$/.test(n) && !/\.glb\.js$/.test(n))) {
    const src = fs.readFileSync(path.join(WEB, f), 'utf8');
    for (const m of src.matchAll(/(?:\.\.\/)[\w-]+\/(?:[\w-]+\.html)?\?from=[\w-]+/g)) {
      const u = new URL(m[0], `http://x/web/${f}`);
      set.add(normalise(u.pathname.replace(/^\/web\//, '') + u.search));
    }
  }
  for (const d of BUILT_DOORS) set.add(normalise(d));
  // doors to rooms that are not built answer with a "the door sticks" line, so there is nowhere to arrive
  return [...set].filter((a) => fs.existsSync(path.join(WEB, a.split('?')[0]))).sort();
}

const MIME = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.mjs': 'text/javascript; charset=utf-8',
  '.css': 'text/css', '.json': 'application/json', '.png': 'image/png', '.jpg': 'image/jpeg', '.webp': 'image/webp', '.svg': 'image/svg+xml',
  '.glb': 'model/gltf-binary', '.gltf': 'model/gltf+json', '.ogg': 'audio/ogg', '.woff2': 'font/woff2', '.ttf': 'font/ttf', '.bin': 'application/octet-stream' };

function serve(port) {
  return new Promise((resolve, reject) => {
    const s = http.createServer((req, res) => {
      let p; try { p = decodeURIComponent(new URL(req.url, 'http://x').pathname); } catch { return res.writeHead(400).end(); }
      let f = path.join(REPO, path.normalize(p));
      if (f !== REPO && !f.startsWith(REPO + path.sep)) return res.writeHead(403).end();
      try { if (fs.statSync(f).isDirectory()) f = path.join(f, 'index.html'); } catch { /* readFile reports it */ }
      fs.readFile(f, (e, d) => e ? res.writeHead(404).end('not found')
        : res.writeHead(200, { 'content-type': MIME[path.extname(f).toLowerCase()] || 'application/octet-stream' }).end(d));
    });
    s.on('error', reject); s.listen({ port, host: '127.0.0.1', backlog: 512 }, () => resolve(s));
  });
}

async function loadChromium() {
  const c = process.env.PLAYWRIGHT_MODULE || 'playwright';
  const mod = await import(path.isAbsolute(c) ? pathToFileURL(c.endsWith('.js') || c.endsWith('.mjs') ? c : path.join(c, 'index.js')).href : c);
  return mod.chromium ?? mod.default.chromium;
}

// The Wren Tower's engine keeps its player to itself: take a reference as the page script receives it.
function hookTower() {
  let kit;
  Object.defineProperty(window, 'TowerKit', { configurable: true, get: () => kit, set(k) {
    kit = k; const start = k.start;
    k.start = (cfg) => { const build = cfg.build; cfg.build = function (ctx) { window.__towerPlayer = ctx.player; return build.apply(this, arguments); }; return start(cfg); };
  } });
}

// Where the player stands, whichever engine drew the room; null while the room is still loading.
function position() {
  const w = window, xz = (p) => (p ? [p.x, p.z] : null);
  if (w.__towerPlayer) return xz(w.__towerPlayer.pos);
  if (w.__court) return xz(w.__court.player);
  if (w.__wing) return xz(w.__wing.player);
  if (w.UG && w.UG.P) return xz(w.UG.P);
  if (w.Halls && w.Halls.player) return document.body.dataset.ready === '1' ? xz(w.Halls.player) : null;
  if (w.__room && w.__room.A) return xz(w.__room.A.P);
  if (w.__room && w.__room.ctx) return xz(w.__room.ctx.camera.position);
  if (w.__room && w.__room.pos) return xz(w.__room.pos);
  if (w.__lib) return xz(w.__lib.pos);
  if (w.__loft) return xz(w.__loft.pos);
  return null;
}

async function check(browser, base, arrival) {
  const context = await browser.newContext({ viewport: { width: 800, height: 500 } });
  await context.addInitScript(hookTower);
  const page = await context.newPage();
  try {
    await page.goto(`${base}/web/${arrival}${arrival.includes('?') ? '&' : '?'}quiet=1`, { waitUntil: 'load', timeout: 180000 });
    // come in: the title card's button, once the room has finished building and switched it on
    await page.waitForFunction(() => {
      if (window.Halls && document.body.dataset.ready !== '1') return false;
      const b = [...document.querySelectorAll('button')].filter((x) => x.getClientRects().length)
        .find((x) => ['enter', 'start', 'go'].includes(x.id) || /come in|step|enter|begin|go in|go into|climb up/i.test(x.textContent));
      if (!b || b.disabled) return false;
      b.setAttribute('data-arrival', '1'); return true;
    }, null, { timeout: 180000, polling: 500 });
    await page.click('[data-arrival]', { timeout: 90000 });
    await page.waitForFunction(position, null, { timeout: 90000, polling: 500 });
    await page.waitForTimeout(2500);
    await page.keyboard.press('ShiftLeft');
    await page.waitForTimeout(1500);
    const start = await page.evaluate(position);
    let far = 0;
    for (const key of ['KeyW', 'KeyS', 'KeyA', 'KeyD']) {
      await page.keyboard.down(key);
      const until = Date.now() + HOLD_MS;
      let last = null, still = 0;
      while (Date.now() < until && far < MOVE && still < 5) {
        await page.waitForTimeout(300);
        const p = await page.evaluate(position);
        far = Math.max(far, Math.hypot(p[0] - start[0], p[1] - start[1]));
        still = last && Math.hypot(p[0] - last[0], p[1] - last[1]) < 0.005 ? still + 1 : 0;
        last = p;
      }
      await page.keyboard.up(key);
      if (far >= MOVE) break;
    }
    if (far < MOVE) {
      fs.mkdirSync(OUT, { recursive: true });
      await page.screenshot({ path: path.join(OUT, arrival.replace(/[^\w-]+/g, '_') + '.png'), timeout: 60000 }).catch(() => {});
      return { ok: false, why: `boxed in at ${start.map((v) => v.toFixed(2)).join(', ')}: moved ${far.toFixed(2)} m at most` };
    }
    return { ok: true };
  } catch (e) {
    return { ok: false, why: e.message.split('\n')[0] };
  } finally {
    await context.close().catch(() => {});
  }
}

async function main() {
  const only = val('--page', null);
  const list = arrivals().filter((a) => !only || a.includes(only));
  if (!list.length) throw new Error('no arrivals matched');
  const chromium = await loadChromium();
  const server = await serve(Number(val('--port', 0)));
  const base = `http://127.0.0.1:${server.address().port}`;
  const gpu = process.platform === 'win32' ? ['--use-angle=d3d11', '--enable-gpu'] : ['--enable-unsafe-swiftshader'];
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined,
    args: [...gpu, '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required', '--mute-audio', '--disable-background-timer-throttling', '--disable-renderer-backgrounding'] });
  let next = 0, failed = 0;
  try {
    await Promise.all(Array.from({ length: Number(val('--jobs', 3)) }, async () => {
      while (next < list.length) {
        const a = list[next++];
        let r = await check(browser, base, a);
        // a page that timed out on a busy machine gets one more go; a boxed-in player does not
        if (!r.ok && !r.why.startsWith('boxed in')) r = await check(browser, base, a);
        if (!r.ok) failed++;
        console.log(r.ok ? 'pass' : 'FAIL', a, r.ok ? '' : r.why);
      }
    }));
  } finally {
    await browser.close().catch(() => {});
    server.close();
  }
  console.log(`${list.length - failed} of ${list.length} arrivals can walk`);
  process.exitCode = failed ? 1 : 0;
}

main().catch((e) => { console.error(e.stack || e.message); process.exitCode = 2; });
