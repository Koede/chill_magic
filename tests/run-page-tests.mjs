#!/usr/bin/env node
// Automated page harness for web/.
//
// For every HTML page under <root>/web (found by walking the folder, so new
// rooms are picked up without edits here), it opens the page at a desktop and
// a phone size, clicks the visible controls, walks the player around while
// pressing E, follows any door (navigation) it triggers, and fails on:
//   - console errors            (console.error and uncaught exceptions logged to the console)
//   - page errors               (uncaught exceptions / unhandled rejections)
//   - missing assets            (local request 4xx/5xx or failed, broken <img>)
//   - frozen frame loop         (page with a visible canvas whose requestAnimationFrame counter stops for 5s)
//   - unresponsive main thread  (page.evaluate cannot run for 8s)
//   - load failure              (navigation error)
// Warnings (do not fail the run): external URLs that could not be fetched
// (CDNs blocked in some sandboxes) and horizontal scrolling on the phone size.
//
// Usage: see tests/README.md. Writes a Markdown report (default tests/report.md)
// and exits 1 if any run has a failure.

import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath, pathToFileURL } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const REPO = path.resolve(HERE, '..');

const VIEWPORTS = {
  desktop: { width: 1280, height: 800, isMobile: false, hasTouch: false },
  phone: { width: 390, height: 844, isMobile: true, hasTouch: true },
};

const FAIL_KINDS = new Set(['console-error', 'page-error', 'missing-asset', 'frozen-loop', 'unresponsive', 'load-failed']);
const FROZEN_MS = 5000; // rAF counter must advance at least this often on canvas pages
const PROBE_MS = 8000; // a page that cannot run a tiny evaluate within this is unresponsive
const SKIP_DIRS = new Set(['node_modules', 'tools', 'tests', '.git']);
const KEYS = ['KeyW', 'KeyD', 'KeyS', 'KeyA'];

// ---------- args ----------
function parseArgs(argv) {
  const opts = { roots: [], labels: [], commits: [], viewports: ['desktop', 'phone'], pageFilter: null, steps: 8, clicks: 15,
    out: path.join(HERE, 'report.md'), screenshots: true, strictExternal: false, timeoutMs: 30000 };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    const next = () => argv[++i];
    if (a === '--root') opts.roots.push(path.resolve(next()));
    else if (a === '--label') opts.labels.push(next());
    else if (a === '--commit') opts.commits.push(next());
    else if (a === '--viewport') opts.viewports = next().split(',').map((s) => s.trim());
    else if (a === '--page') opts.pageFilter = next();
    else if (a === '--steps') opts.steps = Number(next());
    else if (a === '--clicks') opts.clicks = Number(next());
    else if (a === '--out') opts.out = path.resolve(next());
    else if (a === '--timeout-ms') opts.timeoutMs = Number(next());
    else if (a === '--no-screenshots') opts.screenshots = false;
    else if (a === '--strict-external') opts.strictExternal = true;
    else if (a === '-h' || a === '--help') { printHelp(); process.exit(0); }
    else throw new Error(`Unknown option ${a}. Try --help.`);
  }
  if (opts.roots.length === 0) opts.roots.push(REPO);
  opts.roots.forEach((dir, i) => { if (!opts.labels[i]) opts.labels[i] = path.basename(dir); });
  for (const v of opts.viewports) if (!VIEWPORTS[v]) throw new Error(`Unknown viewport ${v}`);
  return opts;
}

function printHelp() {
  console.log(`node tests/run-page-tests.mjs [options]
  --root <dir>        repo root whose web/ folder to test (repeatable; default: this repo)
  --label <text>      name for the matching --root in the report (repeatable)
  --commit <sha>      commit shown for the matching --root (default: git HEAD of that root)
  --viewport a,b      desktop, phone (default both)
  --page <substring>  only pages whose path contains this text
  --steps <n>         player walk steps (default 8)
  --clicks <n>        max visible controls clicked per page (default 15)
  --out <file>        report path (default tests/report.md)
  --timeout-ms <n>   page load timeout (default 30000)
  --no-screenshots    do not save screenshots of failing runs (saved under tests/out/)
  --strict-external   fail on external URLs that could not be fetched
Env: PLAYWRIGHT_MODULE  path to the playwright module if it is not installed in tests/`);
}

// ---------- playwright ----------
async function loadChromium() {
  const candidates = [process.env.PLAYWRIGHT_MODULE, 'playwright'].filter(Boolean);
  let lastErr = null;
  for (const c of candidates) {
    try {
      const spec = c.startsWith('/') ? pathToFileURL(c).href : c;
      const mod = await import(spec);
      const chromium = mod.chromium ?? mod.default?.chromium;
      if (!chromium) throw new Error(`${c} does not export chromium`);
      return chromium;
    } catch (e) { lastErr = e; }
  }
  throw new Error(`Playwright not found (${lastErr?.message?.split('\n')[0] ?? 'unknown'}). Run "npm install" in tests/ or set PLAYWRIGHT_MODULE.`);
}

function launchOptions() {
  const o = { headless: true, args: ['--no-sandbox', '--autoplay-policy=no-user-gesture-required', '--ignore-gpu-blocklist', '--enable-unsafe-swiftshader'] };
  if (process.env.CHROMIUM_PATH) o.executablePath = process.env.CHROMIUM_PATH;
  return o;
}

// ---------- static server ----------
const MIME = {
  '.html': 'text/html; charset=utf-8', '.htm': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8', '.css': 'text/css; charset=utf-8', '.json': 'application/json',
  '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.webp': 'image/webp', '.svg': 'image/svg+xml',
  '.gif': 'image/gif', '.glb': 'model/gltf-binary', '.gltf': 'model/gltf+json', '.wav': 'audio/wav', '.mp3': 'audio/mpeg',
  '.ogg': 'audio/ogg', '.woff': 'font/woff', '.woff2': 'font/woff2', '.ttf': 'font/ttf', '.txt': 'text/plain; charset=utf-8',
  '.md': 'text/markdown; charset=utf-8', '.csv': 'text/csv; charset=utf-8', '.bin': 'application/octet-stream',
};

function serve(webDir) {
  return new Promise((resolve, reject) => {
    const server = http.createServer((req, res) => {
      let urlPath;
      try { urlPath = decodeURIComponent(new URL(req.url, 'http://localhost').pathname); } catch { res.writeHead(400).end(); return; }
      let file = path.join(webDir, path.normalize(urlPath));
      if (file !== webDir && !file.startsWith(webDir + path.sep)) { res.writeHead(403).end(); return; }
      try { if (fs.statSync(file).isDirectory()) file = path.join(file, 'index.html'); } catch { /* let readFile report it */ }
      fs.readFile(file, (err, data) => {
        if (err) { res.writeHead(404, { 'content-type': 'text/plain' }).end('not found'); return; }
        res.writeHead(200, { 'content-type': MIME[path.extname(file).toLowerCase()] || 'application/octet-stream', 'cache-control': 'no-store' }).end(data);
      });
    });
    server.on('error', reject);
    server.listen(0, '127.0.0.1', () => resolve(server));
  });
}

// ---------- discovery ----------
function discoverPages(webDir) {
  const found = [];
  (function walk(dir) {
    for (const ent of fs.readdirSync(dir, { withFileTypes: true })) {
      if (ent.name.startsWith('.') || ent.name.startsWith('_')) continue;
      const full = path.join(dir, ent.name);
      if (ent.isDirectory()) { if (!SKIP_DIRS.has(ent.name)) walk(full); }
      else if (ent.isFile() && /\.html?$/i.test(ent.name)) found.push(path.relative(webDir, full).split(path.sep).join('/'));
    }
  })(webDir);
  return found.sort();
}

// ---------- helpers ----------
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function withTimeout(promise, ms) {
  let timer;
  const guard = new Promise((_, reject) => {
    timer = setTimeout(() => reject(Object.assign(new Error('timeout'), { code: 'TIMEOUT' })), ms);
  });
  return Promise.race([promise, guard]).finally(() => clearTimeout(timer));
}

const oneLine = (s, n = 400) => String(s ?? '').replace(/\s+/g, ' ').trim().slice(0, n);

// ---------- one page, one viewport ----------
async function runPage(browser, { base, webDir, rel, vpName, opts, screenshotDir }) {
  const vp = VIEWPORTS[vpName];
  const context = await browser.newContext({
    viewport: { width: vp.width, height: vp.height }, isMobile: vp.isMobile, hasTouch: vp.hasTouch,
    deviceScaleFactor: 1, serviceWorkers: 'block',
  });
  await context.addInitScript(() => {
    const h = (window.__harness = { frames: 0 });
    const raf = window.requestAnimationFrame.bind(window);
    window.requestAnimationFrame = (cb) => raf((t) => { h.frames++; return cb(t); });
  });
  const page = await context.newPage();
  const issues = [];
  const warnings = [];
  const edges = [];
  const notes = [];
  const seen = new Set();
  const add = (list, kind, detail) => {
    const key = kind + '|' + detail;
    if (seen.has(key)) return;
    seen.add(key);
    list.push({ kind, detail: oneLine(detail) });
  };
  const isLocal = (u) => u === base || u.startsWith(base + '/');
  const relOf = (u) => decodeURIComponent(u.slice(base.length + 1).split(/[?#]/)[0]);
  let current = rel;
  let canvas = false;
  let stuck = false;
  const tracker = { lastFrames: undefined, lastChange: Date.now(), frozen: false };

  page.on('console', (msg) => {
    if (msg.type() !== 'error') return;
    const text = msg.text();
    if (/^Failed to load resource/.test(text)) return; // covered by the response / requestfailed listeners
    add(issues, 'console-error', text);
  });
  page.on('pageerror', (err) => add(issues, 'page-error', (err.stack || err.message || String(err)).split('\n').slice(0, 2).join(' | ')));
  page.on('requestfailed', (req) => {
    const u = req.url();
    if (!/^https?:/.test(u)) return;
    const reason = req.failure()?.errorText ?? 'failed';
    if (/ABORTED/.test(reason)) return; // our own navigations and aborts
    if (isLocal(u)) add(issues, 'missing-asset', `${reason}: ${relOf(u)}`);
    else add(warnings, 'external-unreachable', `${reason}: ${u}`);
  });
  page.on('response', (res) => {
    const u = res.url();
    if (!/^https?:/.test(u) || res.status() < 400) return;
    if (new URL(u).pathname === '/favicon.ico') return;
    if (isLocal(u)) add(issues, 'missing-asset', `HTTP ${res.status()}: ${relOf(u)}`);
    else add(warnings, 'external-unreachable', `HTTP ${res.status()}: ${u}`);
  });
  page.on('framenavigated', (frame) => {
    if (frame !== page.mainFrame()) return;
    const u = frame.url();
    if (!isLocal(u) || u === 'about:blank') return;
    const to = relOf(u);
    if (to === current) return;
    edges.push({ from: current, to });
    notes.push(`door: ${current} -> ${to}`);
    current = to;
    tracker.lastChange = Date.now();
    tracker.lastFrames = undefined;
  });

  // Probe the page: returns the rAF counter, or 'stuck' / 'nav'.
  async function probe() {
    try {
      const frames = await withTimeout(page.evaluate(() => (window.__harness ? window.__harness.frames : null)), PROBE_MS);
      return { kind: 'ok', frames };
    } catch (e) {
      if (e.code === 'TIMEOUT') return { kind: 'stuck' };
      return { kind: 'nav' }; // execution context destroyed by a navigation
    }
  }

  // Sleep for ms while probing; returns false if the page stopped responding.
  async function idle(ms) {
    const end = Date.now() + ms;
    while (Date.now() < end) {
      await sleep(Math.min(400, Math.max(0, end - Date.now())));
      const p = await probe();
      if (p.kind === 'stuck') { stuck = true; add(issues, 'unresponsive', `main thread did not answer within ${PROBE_MS} ms at ${current}`); return false; }
      if (p.kind === 'nav') { tracker.lastChange = Date.now(); tracker.lastFrames = undefined; continue; }
      if (p.frames === null) continue;
      if (p.frames !== tracker.lastFrames) { tracker.lastFrames = p.frames; tracker.lastChange = Date.now(); }
      else if (canvas && !tracker.frozen && Date.now() - tracker.lastChange > FROZEN_MS
        // a canvas hidden on this page (the title picture behind the open map) has nothing to freeze
        && await page.evaluate(() => [...document.querySelectorAll('canvas')].some((c) => c.checkVisibility({ visibilityProperty: true }))).catch(() => false)) {
        tracker.frozen = true;
        add(issues, 'frozen-loop', `requestAnimationFrame stopped for ${FROZEN_MS / 1000}+ s at ${current}`);
      }
    }
    return true;
  }

  try {
    try {
      await page.goto(base + '/' + rel.split('/').map(encodeURIComponent).join('/'), { waitUntil: 'load', timeout: opts.timeoutMs });
    } catch (e) {
      add(issues, 'load-failed', e.message.split('\n')[0]);
      return finish();
    }
    canvas = await page.evaluate(() => !!document.querySelector('canvas')).catch(() => false);
    if (!(await idle(1500))) return finish();

    // 1. Click every visible control once (desktop and phone alike).
    const controls = await page.evaluate((max) => {
      const sel = 'button, a[href], [role=button], [data-interact], [onclick], input:not([type=hidden]), select, textarea';
      const out = [];
      for (const el of document.querySelectorAll(sel)) {
        if (out.length >= max) break;
        if (el.disabled || !el.getClientRects().length) continue;
        const s = getComputedStyle(el);
        if (s.visibility === 'hidden' || s.display === 'none' || s.pointerEvents === 'none') continue;
        const href = el.getAttribute('href');
        if (href && /^https?:/.test(href) && !href.startsWith(location.origin)) continue; // do not leave the server
        if (el.getAttribute('target') === '_blank') continue;
        const i = out.length;
        el.setAttribute('data-harness-idx', String(i));
        out.push({ i, tag: el.tagName.toLowerCase(), label: (el.innerText || el.getAttribute('aria-label') || el.id || '').trim().slice(0, 40) });
      }
      return out;
    }, opts.clicks);
    let navigatedAway = false;
    for (const c of controls) {
      const before = page.url();
      try {
        await page.locator(`[data-harness-idx="${c.i}"]`).first().click({ timeout: 1500 });
      } catch (e) {
        notes.push(`not clickable: ${c.tag} "${oneLine(c.label, 40)}"`);
        continue;
      }
      if (!(await idle(200))) return finish();
      if (page.url() !== before) { navigatedAway = true; break; }
    }
    if (navigatedAway) notes.push('a control navigated away; remaining controls skipped');

    // 2. Walk the player and press E at every step. Turn the view every third step.
    if (!stuck) {
      const cx = vp.width / 2, cy = vp.height / 2;
      await page.mouse.click(cx, cy).catch(() => {});
      if (await idle(400)) {
        for (let i = 0; i < opts.steps; i++) {
          const key = KEYS[i % KEYS.length];
          await page.keyboard.down(key).catch(() => {});
          const moved = await idle(600);
          await page.keyboard.up(key).catch(() => {});
          if (!moved) break;
          await page.keyboard.press('KeyE').catch(() => {});
          if (!(await idle(300))) break;
          if (i % 3 === 2) {
            await page.mouse.move(cx, cy).catch(() => {});
            await page.mouse.down().catch(() => {});
            await page.mouse.move(cx + 160, cy, { steps: 8 }).catch(() => {});
            await page.mouse.up().catch(() => {});
            if (!(await idle(200))) break;
            await page.keyboard.press('KeyE').catch(() => {});
            if (!(await idle(300))) break;
          }
        }
      }
    }

    // 3. Broken images and phone-width overflow.
    if (!stuck) {
      const broken = await page.evaluate(() => [...document.images].filter((im) => im.complete && im.naturalWidth === 0 && im.getAttribute('src')).map((im) => im.getAttribute('src')))
        .catch(() => []);
      for (const src of broken) add(issues, 'missing-asset', `broken image: ${oneLine(src, 160)}`);
      if (vpName === 'phone') {
        const overflow = await page.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth).catch(() => 0);
        if (overflow > 1) add(warnings, 'layout-overflow', `page is ${overflow}px wider than the phone screen`);
      }
    }
    return finish();
  } catch (e) {
    add(issues, 'console-error', `harness error: ${e.message}`);
    return finish();
  }

  async function finish() {
    const externalFail = opts.strictExternal && warnings.some((w) => w.kind === 'external-unreachable');
    const failed = issues.some((i) => FAIL_KINDS.has(i.kind)) || externalFail;
    let screenshot = null;
    if (failed && opts.screenshots && !stuck) {
      try {
        const name = rel.replace(/[\\/]/g, '__').replace(/\.html?$/, '') + '.png';
        const file = path.join(screenshotDir, name);
        fs.mkdirSync(screenshotDir, { recursive: true });
        await withTimeout(page.screenshot({ path: file, timeout: 8000 }), 10000);
        screenshot = file; // made relative to the report when it is written
      } catch { /* screenshot is best effort */ }
    }
    await withTimeout(context.close(), 10000).catch(() => {});
    return { issues, warnings, edges, notes, screenshot, failed, stuck };
  }
}

// ---------- report ----------
const cell = (s) => String(s ?? '').replace(/\|/g, '\\|').replace(/\n/g, ' ');

function gitInfo(dir) {
  try { return execFileSync('git', ['-C', dir, 'rev-parse', '--short', 'HEAD'], { encoding: 'utf8' }).trim(); } catch { return 'unknown'; }
}

function writeReport(opts, groups, startedAt, finishedAt) {
  const L = [];
  const totalRuns = groups.reduce((n, g) => n + g.runs.length, 0);
  const failingRuns = groups.reduce((n, g) => n + g.runs.filter((r) => r.failed).length, 0);
  L.push('# Page test report', '');
  L.push(`Generated ${finishedAt.toISOString()} (started ${startedAt.toISOString()}). Viewports: ${opts.viewports.map((v) => `${v} ${VIEWPORTS[v].width}x${VIEWPORTS[v].height}`).join(', ')}. Walk: ${opts.steps} steps with E at each step, ${opts.clicks} controls clicked per page.`, '');
  L.push(`**${failingRuns} of ${totalRuns} runs failed.** Run \`node tests/run-page-tests.mjs\` to reproduce.`, '');
  L.push('## Summary', '', '| Source | Commit | Pages | Runs | Failing runs |', '|---|---|---|---|---|');
  for (const g of groups) {
    const pages = new Set(g.runs.map((r) => r.rel)).size;
    const failing = g.runs.filter((r) => r.failed).length;
    L.push(`| ${cell(g.label)} | ${cell(g.commit)} | ${pages} | ${g.runs.length} | ${failing} |`);
  }
  L.push('');

  L.push('## Failures', '');
  let anyFail = false;
  for (const g of groups) {
    if (g.note) { L.push(`### ${g.label}`, '', g.note, ''); continue; }
    const bad = g.runs.filter((r) => r.failed);
    if (bad.length === 0) continue;
    anyFail = true;
    L.push(`### ${g.label} (${g.commit})`, '');
    for (const r of bad) {
      const shot = r.screenshot ? path.relative(path.dirname(opts.out), r.screenshot).split(path.sep).join('/') : null;
      L.push(`- **${r.rel}** at ${r.viewport}${shot ? ` ([screenshot](${shot}))` : ''}`);
      for (const i of r.issues) L.push(`  - \`${i.kind}\` ${cell(i.detail)}`);
      if (r.failed && !r.issues.some((i) => FAIL_KINDS.has(i.kind))) L.push('  - unreachable external URLs (strict mode)');
    }
    L.push('');
  }
  if (!anyFail) L.push('No failing runs.', '');

  L.push('## All runs', '', '| Source | Page | Viewport | Result | Failures | Warnings | Doors followed |', '|---|---|---|---|---|---|---|');
  for (const g of groups) {
    if (g.note) { L.push(`| ${cell(g.label)} | - | - | no pages | - | - | - |`); continue; }
    for (const r of g.runs) {
      const f = r.issues.filter((i) => FAIL_KINDS.has(i.kind)).length;
      const w = r.warnings.length;
      const doors = r.edges.map((e) => `${e.from} -> ${e.to}`).join('; ') || '';
      L.push(`| ${cell(g.label)} | ${cell(r.rel)} | ${r.viewport} | ${r.failed ? 'FAIL' : 'pass'} | ${f} | ${w} | ${cell(doors)} |`);
    }
  }
  L.push('');

  L.push('## Warnings', '');
  const warnLines = [];
  for (const g of groups) for (const r of g.runs) for (const w of r.warnings) warnLines.push(`- ${g.label} · ${r.rel} · ${r.viewport}: \`${w.kind}\` ${cell(w.detail)}`);
  L.push(warnLines.length ? warnLines.slice(0, 200).join('\n') : 'None.', '');

  L.push('## Limits of this harness', '',
    '- The walk is a fixed path (W, D, S, A with E at every step and a turn every third step). It presses E where the path happens to pass, not at each object. Objects off that path are not exercised.',
    '- "Frozen" means the requestAnimationFrame counter stopped for 5 s on a page showing a canvas. A stuck image on a running loop is not detected.',
    '- Pages that do not expose `window.__harness` (they always get the init script; only the rAF counter is read) are still checked for console and asset errors.',
    '- External URLs are reported as warnings unless `--strict-external` is set, because CDNs can be blocked in sandboxes.',
    '');
  return L.join('\n');
}

// ---------- main ----------
async function main() {
  const opts = parseArgs(process.argv.slice(2));
  const startedAt = new Date();
  const chromium = await loadChromium();
  const browser = await chromium.launch(launchOptions());
  const groups = [];
  try {
    for (let idx = 0; idx < opts.roots.length; idx++) {
      const root = opts.roots[idx];
      const label = opts.labels[idx];
      const webDir = path.join(root, 'web');
      const commit = opts.commits[idx] ?? gitInfo(root);
      if (!fs.existsSync(webDir) || !fs.statSync(webDir).isDirectory()) {
        groups.push({ label, commit, runs: [], note: 'No `web/` folder in this source, so there are no pages to test.' });
        continue;
      }
      let pages = discoverPages(webDir);
      if (opts.pageFilter) pages = pages.filter((p) => p.includes(opts.pageFilter));
      // Serve the repo root, not web/, so pages' ../../assets/ paths resolve as they do from file://.
      const server = await serve(root);
      const base = `http://127.0.0.1:${server.address().port}/web`;
      const screenshotDir = path.join(HERE, 'out', label.replace(/[^\w.-]+/g, '_'));
      const runs = [];
      try {
        for (const vpName of opts.viewports) {
          for (const rel of pages) {
            process.stderr.write(`[${label}] ${vpName} ${rel}\n`);
            const r = await runPage(browser, { base, webDir, rel, vpName, opts, screenshotDir });
            runs.push({ rel, viewport: vpName, ...r });
          }
        }
      } finally {
        server.close();
      }
      groups.push({ label, commit, runs });
    }
  } finally {
    await withTimeout(browser.close(), 15000).catch(() => {});
  }
  const finishedAt = new Date();
  fs.mkdirSync(path.dirname(opts.out), { recursive: true });
  fs.writeFileSync(opts.out, writeReport(opts, groups, startedAt, finishedAt));
  const failing = groups.reduce((n, g) => n + g.runs.filter((r) => r.failed).length, 0);
  console.log(`Report: ${path.relative(REPO, opts.out)} · ${failing} failing run(s)`);
  process.exitCode = failing > 0 ? 1 : 0;
}

main().catch((err) => {
  console.error(err.stack || err.message);
  process.exitCode = 2;
});
