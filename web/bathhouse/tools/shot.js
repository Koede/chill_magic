// Headless test harness for the Lantern Bath overhaul. See OVERHAUL-BRIEF.md ("Test harness").
const { chromium } = require('playwright'); const fs = require('fs'); const path = require('path');
const http = require('http'); const PORT = +(process.env.PORT || 8123); const ROOT = process.env.ROOT || path.resolve(__dirname, '../../..');
const mime = { html: 'text/html', js: 'text/javascript', json: 'application/json', jpg: 'image/jpeg', png: 'image/png', ogg: 'audio/ogg', glb: 'model/gltf-binary', css: 'text/css', woff2: 'font/woff2' };
const srv = http.createServer((q, r) => { const p = path.join(ROOT, decodeURIComponent(q.url.split('?')[0])); fs.readFile(p.endsWith('/') ? p + 'index.html' : p, (e, d) => { if (e) { r.writeHead(404); r.end(); } else { r.writeHead(200, { 'content-type': mime[p.split('.').pop()] || 'application/octet-stream' }); if (q.method === 'HEAD') r.end(); else r.end(d); } }); }).listen(PORT);
(async () => {
  const b = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const pg = await b.newPage({ viewport: { width: 1100, height: 700 } });
  const errs = []; pg.on('console', m => { if (m.type() === 'error' || m.type() === 'warning') errs.push(m.text()); }); pg.on('pageerror', e => errs.push('PAGEERR ' + e.message));
  await pg.route('**/three.min.js', r => r.fulfill({ path: path.join(process.env.THREE_DIR || path.join(__dirname, 'node_modules/three'), 'build/three.min.js'), contentType: 'text/javascript' }));
  await pg.route('**/GLTFLoader.js', r => r.fulfill({ path: path.join(process.env.THREE_DIR || path.join(__dirname, 'node_modules/three'), 'examples/js/loaders/GLTFLoader.js'), contentType: 'text/javascript' }));
  const plan = JSON.parse(process.argv[2]);
  for (const s of plan) {
    if (s.url) { await pg.goto('http://localhost:' + PORT + '/web/' + s.url, { waitUntil: 'load', timeout: 150000 }); await pg.waitForTimeout(s.wait || 9000); }
    if (s.eval) { const r = await pg.evaluate(s.eval); if (r !== undefined) console.log('eval:', JSON.stringify(r)); }
    if (s.until) await pg.waitForFunction(s.until, null, { timeout: 900000, polling: 100 });
    if (s.idle) await pg.waitForFunction(() => !__bathhouse.sc.busy, null, { timeout: 900000 });
    if (s.wait && !s.url) await pg.waitForTimeout(s.wait);
    if (s.shot) await pg.screenshot({ path: path.isAbsolute(s.shot) ? s.shot + '.png' : path.join(process.env.OUT || process.cwd(), s.shot + '.png') });
  }
  console.log('errors:', errs.filter(e => !/404|Failed to load resource/.test(e)).slice(0, 12), 'n404', errs.filter(e => /404/.test(e)).length);
  await b.close(); srv.close();
})();
