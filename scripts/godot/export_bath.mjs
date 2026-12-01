// Exports the Lantern Bath for Godot: godot/CircleRoom/model/LanternBath.glb and .json.
// Needs: npm i three@0.128.0 playwright   Run: node scripts/godot/export_bath.mjs <dir with node_modules/three>
// scripts/godot/slim_glb.py (needs Python with Pillow and numpy) then takes the web page's still figures out of the
// model and brings its pictures down to a 23 MB file.
import { createRequire } from 'module';
const { chromium } = createRequire(import.meta.url)('playwright');
import { createServer } from 'http';
import { execFileSync } from 'child_process';
import { readFileSync, writeFileSync, existsSync, statSync } from 'fs';
import { join, extname, resolve } from 'path';

const ROOT = resolve(new URL('../..', import.meta.url).pathname);
const THREE = resolve(process.argv[2] || '.', 'node_modules/three');
const OUT = join(ROOT, 'godot/CircleRoom/model');
const types = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.png': 'image/png', '.jpg': 'image/jpeg', '.glb': 'model/gltf-binary', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg' };
const srv = createServer((q, r) => { const f = join(ROOT, decodeURIComponent(q.url.split('?')[0])); if (!f.startsWith(ROOT) || !existsSync(f) || statSync(f).isDirectory()) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'Content-Type': types[extname(f)] || 'application/octet-stream' }); r.end(readFileSync(f)); }).listen(8767);
const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await browser.newPage();
const local = { 'three.min.js': 'build/three.min.js', 'GLTFLoader.js': 'examples/js/loaders/GLTFLoader.js', 'GLTFExporter.js': 'examples/js/exporters/GLTFExporter.js' };
await page.route(/cdnjs\.cloudflare\.com|cdn\.jsdelivr\.net/, route => {
  const f = Object.keys(local).find(k => route.request().url().endsWith(k));
  if (f) route.fulfill({ contentType: 'text/javascript', body: readFileSync(join(THREE, local[f])) }); else route.abort();
});
// the kit keeps its colliders to itself: expose them for the export
await page.route('**/wing-kit/kit.js', async route => {
  const body = readFileSync(join(ROOT, 'web/wing-kit/kit.js'), 'utf8').replace('const boxes = [], circles = [];', 'const boxes = window.__boxes = [], circles = window.__circles = [];');
  route.fulfill({ contentType: 'text/javascript', body });
});
page.on('pageerror', e => console.log('page error:', String(e).slice(0, 300)));
await page.goto('http://127.0.0.1:8767/web/bathhouse/index.html');
await page.waitForFunction(() => window.__bathhouse, null, { timeout: 120000 });
await page.addScriptTag({ content: readFileSync(join(THREE, 'examples/js/exporters/GLTFExporter.js'), 'utf8') });
await page.addScriptTag({ content: readFileSync(join(ROOT, 'scripts/godot/export_bath_page.js'), 'utf8') });
await page.waitForFunction(() => window.__result || window.__exportError, null, { timeout: 300000 });
const err = await page.evaluate(() => window.__exportError);
if (err) throw new Error(err);
const res = await page.evaluate(() => window.__result);
writeFileSync(join(OUT, 'LanternBath.glb'), Buffer.from(res.glb, 'base64'));
writeFileSync(join(OUT, 'LanternBath.json'), res.json);
console.log('saved', res.meshes, 'meshes,', res.lights, 'lights');
execFileSync(process.platform === 'win32' ? 'python' : 'python3', [join(ROOT, 'scripts/godot/slim_glb.py'), join(OUT, 'LanternBath.glb'), '--drop-figures', '--target', '23'], { stdio: 'inherit' });
await browser.close(); srv.close();
