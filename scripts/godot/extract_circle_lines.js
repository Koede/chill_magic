// Pulls Elenwë's and Juniper's circle-room lines out of web/bedroom/playable.html into godot/CircleRoom/data/lines.json.
// Run: node scripts/godot/extract_circle_lines.js
const fs = require('fs');
const src = fs.readFileSync('web/bedroom/playable.html', 'utf8').split('\n');
const start = src.findIndex(l => l.startsWith('const SAY = {'));
const out = {};
const text = src.slice(start + 1, start + 60).join('\n');
const parts = text.split(/\n  (?=elenwe: \{|juniper: \{)/);
for (const part of parts) {
  const w = part.match(/^\s*(elenwe|juniper): \{/);
  if (!w) continue;
  const who = w[1]; out[who] = {};
  const body = part.split(/\n  \},?\n/)[0];
  for (const m of body.matchAll(/(?:^|[\s,{])(first|back|after|hello|stare|idle|candle|stove|tea|lamps|sky|shut):\s*(\[(?:'(?:[^'\\]|\\.)*'|,|\s)*\])/g)) {
    const arr = eval(m[2]).filter(s => !/\{(other|said)\}/.test(s));
    if (arr.length) out[who][m[1]] = (out[who][m[1]] || []).concat(arr);
  }
}
fs.writeFileSync('godot/CircleRoom/data/lines.json', JSON.stringify(out, null, 1));
for (const k in out) console.log(k, Object.entries(out[k]).map(([a, b]) => a + ':' + b.length).join(' '));
