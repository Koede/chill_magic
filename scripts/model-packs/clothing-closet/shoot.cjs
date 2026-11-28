// Renders each model with three.js in headless Chromium and writes one labelled contact sheet.
const {chromium} = require('playwright');
const fs = require('fs');
const OUT = process.argv[2];
(async () => {
  const browser = await chromium.launch({args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--no-sandbox']});
  const page = await browser.newPage({viewport: {width: 900, height: 700}, deviceScaleFactor: 1});
  page.on('pageerror', e => console.error('pageerror', e.message));
  page.on('console', m => { if (m.type() === 'error') console.error('console', m.text()); });
  await page.goto('http://127.0.0.1:8765/index.html');
  await page.waitForFunction(() => window.ready === true, null, {timeout: 60000});
  const shots = await page.evaluate(() => window.renderAll());
  fs.writeFileSync(OUT + '/shots.json', JSON.stringify(shots.map(s => ({label: s.label, url: s.url, size: s.size}))));
  const sheet = await browser.newPage({viewport: {width: 1700, height: 1200}});
  const html = `<html><body style="margin:0;background:#17140f;font:15px sans-serif;color:#eee;padding:16px;display:grid;grid-template-columns:repeat(4,1fr);gap:12px">` +
    shots.map(s => `<div><img src="${s.png}" style="width:100%;display:block;border-radius:6px"><div style="padding:6px 2px"><b>${s.label}</b><br><span style="opacity:.7">${s.url.replace(/^.*\//, '')} · ${s.size.join(' × ')} m</span></div></div>`).join('') + '</body></html>';
  await sheet.setContent(html);
  await sheet.waitForTimeout(300);
  await sheet.screenshot({path: OUT + '/contact-sheet.png', fullPage: true});
  await browser.close();
  console.log('done', OUT);
})().catch(e => { console.error('FAIL', e.message); process.exit(1); });
