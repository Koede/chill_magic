// Exports Elenwë and Juniper WITH their skeletons, in the pose the circle room opens with:
// godot/CircleRoom/model/Elenwe.glb and Juniper.glb (+ Folk.json). Their root nodes keep the room's transform.
// Needs: npm i three@0.128.0   Run: node scripts/godot/export_folk.mjs <dir with node_modules/three>
import { createRequire } from 'module';
const { chromium } = createRequire(import.meta.url)('playwright');
import { createServer } from 'http';
import { readFileSync, writeFileSync, existsSync, statSync } from 'fs';
import { join, extname, resolve } from 'path';

const ROOT = resolve(new URL('../..', import.meta.url).pathname);
const THREE = resolve(process.argv[2] || '.', 'node_modules/three');
const OUT = join(ROOT, 'godot/CircleRoom/model');
const types = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.png': 'image/png', '.jpg': 'image/jpeg', '.glb': 'model/gltf-binary', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg' };
const srv = createServer((q, r) => { const f = join(ROOT, decodeURIComponent(q.url.split('?')[0])); if (!f.startsWith(ROOT) || !existsSync(f) || statSync(f).isDirectory()) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'Content-Type': types[extname(f)] || 'application/octet-stream' }); r.end(readFileSync(f)); }).listen(8768);
const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await browser.newPage();
const local = { 'three.min.js': 'build/three.min.js', 'GLTFLoader.js': 'examples/js/loaders/GLTFLoader.js', 'GLTFExporter.js': 'examples/js/exporters/GLTFExporter.js' };
await page.route(url => !/127\.0\.0\.1/.test(url.hostname) && !/cdnjs\.cloudflare\.com|cdn\.jsdelivr\.net/.test(url.hostname), r => r.abort());
await page.route(/cdnjs\.cloudflare\.com|cdn\.jsdelivr\.net/, route => {
  const f = Object.keys(local).find(k => route.request().url().endsWith(k));
  if (f) route.fulfill({ contentType: 'text/javascript', body: readFileSync(join(THREE, local[f])) }); else route.abort();
});
page.on('pageerror', e => console.log('page error:', String(e).slice(0, 300)));
await page.goto('http://127.0.0.1:8768/web/bedroom/playable.html?solo&shot', { waitUntil: 'domcontentloaded', timeout: 120000 });
await page.waitForFunction(() => window.__room && window.__folkReady, null, { timeout: 120000 });
await page.evaluate(() => window.__folkReady);
await page.waitForTimeout(8000);
await page.addScriptTag({ content: readFileSync(join(THREE, 'examples/js/exporters/GLTFExporter.js'), 'utf8') });
await page.addScriptTag({ content: readFileSync(join(ROOT, 'scripts/godot/export_folk_page.js'), 'utf8') });
await page.waitForFunction(() => window.__result || window.__exportError, null, { timeout: 300000 });
const err = await page.evaluate(() => window.__exportError);
if (err) throw new Error(err);
const res = await page.evaluate(() => window.__result);
for (const k of Object.keys(res.glb)) { writeFileSync(join(OUT, k + '.glb'), Buffer.from(res.glb[k], 'base64')); console.log('saved', k, res.glb[k].length * 3 / 4 | 0, 'bytes'); }
writeFileSync(join(OUT, 'Folk.json'), JSON.stringify(res.info, null, 1));
await browser.close(); srv.close();
