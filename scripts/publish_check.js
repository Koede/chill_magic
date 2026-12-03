// Dynamic check for publish_manifest.py: serve only the manifest files and report same-origin 404s.
//   node scripts/publish_check.js [/tmp/claude-0/pubcheck] [cdn dir with t0.128.0/ and t0.170.0/ (npm pack three@...)]
const fs = require('fs'), path = require('path'), http = require('http');
const { chromium } = require('playwright');
const ROOT = path.resolve(__dirname, '..');
const WORK = process.argv[2] || '/tmp/claude-0/pubcheck', CDN = process.argv[3] || path.join(WORK, 'cdn');
const only = process.argv[4] ? process.argv[4].split(',') : null;
const man = JSON.parse(fs.readFileSync(path.join(ROOT, 'publish/manifest.json')));
const site = path.join(WORK, 'site');
fs.rmSync(site, { recursive: true, force: true });
for (const f of man.files) { const d = path.join(site, f); fs.mkdirSync(path.dirname(d), { recursive: true }); fs.copyFileSync(path.join(ROOT, f), d); }
const MIME = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.css': 'text/css', '.png': 'image/png', '.jpg': 'image/jpeg', '.glb': 'model/gltf-binary', '.ogg': 'audio/ogg', '.mp3': 'audio/mpeg', '.wav': 'audio/wav', '.ttf': 'font/ttf', '.hdr': 'application/octet-stream', '.svg': 'image/svg+xml' };
const srv = http.createServer((q, r) => {
  const p = path.join(site, decodeURIComponent(q.url.split('?')[0]));
  if (!p.startsWith(site) || !fs.existsSync(p) || fs.statSync(p).isDirectory()) { r.writeHead(404); return r.end('nf'); }
  r.writeHead(200, { 'content-type': MIME[path.extname(p)] || 'application/octet-stream' }); fs.createReadStream(p).pipe(r);
});
function cdnFile(u) {
  let m;
  if ((m = u.match(/three\.js\/r128\/(.*)$/))) return path.join(CDN, 't0.128.0/package/build', m[1]);
  if ((m = u.match(/three@(0\.\d+\.\d+)\/(.*)$/))) return path.join(CDN, 't' + m[1] + '/package', m[2]);
  return null;
}
(async () => {
  await new Promise(r => srv.listen(0, r)); const port = srv.address().port, base = 'http://127.0.0.1:' + port + '/';
  const br = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
  const pages = [['game', 'web/game/index.html']].concat(Object.entries(man.areas).map(([k, v]) => [k, v]));
  const results = {};
  for (const [name, rel] of pages) {
    if (only && !only.includes(name)) continue;
    const ctx = await br.newContext({ viewport: { width: 800, height: 500 } }), pg = await ctx.newPage(), bad = new Set(), errs = [];
    await pg.route(u => !u.href.startsWith(base), async route => {
      const f = cdnFile(route.request().url());
      if (f && fs.existsSync(f)) return route.fulfill({ body: fs.readFileSync(f), contentType: 'text/javascript', headers: { 'access-control-allow-origin': '*' } });
      return route.abort();
    });
    pg.on('response', r => { if (r.url().startsWith(base) && r.status() >= 400) bad.add(r.status() + ' ' + r.url().slice(base.length)); });
    pg.on('requestfailed', r => { if (r.url().startsWith(base)) bad.add('FAIL ' + r.url().slice(base.length)); });
    pg.on('pageerror', e => errs.push(String(e).slice(0, 140)));
    try { await pg.goto(base + rel + (/game|bedroom/.test(rel) ? '?pack=1' : ''), { waitUntil: 'load', timeout: 120000 }); await pg.waitForTimeout(name === 'game' ? 12000 : 8000); } catch (e) { errs.push('NAV ' + String(e).slice(0, 100)); }
    // frames (game shell) are covered by pg.on('response') since it fires for subframes too
    results[name] = { bad: [...bad], errs: errs.slice(0, 3) };
    console.log(name, JSON.stringify(results[name]));
    await ctx.close();
  }
  await br.close(); srv.close();
  fs.writeFileSync(path.join(WORK, 'results.json'), JSON.stringify(results, null, 1));
})();
