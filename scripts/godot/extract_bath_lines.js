// Writes godot/CircleRoom/data/bath_lines.json from the web bath's line tables:
// Elenwë's EL_LINES (web/bathhouse/lb-scene.js on the checked-out tree) and the second attendants' tables (wynn-lines.js, maren-lines.js).
// Run: node scripts/godot/extract_bath_lines.js
const fs = require('fs'), path = require('path'), vm = require('vm');
const root = path.resolve(__dirname, '../..');
const dir = path.join(root, 'web/bathhouse');
const scene = fs.readFileSync(path.join(dir, 'lb-scene.js'), 'utf8');
const m = scene.match(/const EL_LINES = (\{[\s\S]*?\n  \});/);
if (!m) throw new Error('EL_LINES not found');
const out = { elenwe: vm.runInNewContext('(' + m[1] + ')') };
const win = { BATH_SECOND_LINES: {} };
for (const f of ['wynn-lines.js', 'maren-lines.js']) vm.runInNewContext(fs.readFileSync(path.join(dir, f), 'utf8'), { window: win });
Object.assign(out, win.BATH_SECOND_LINES);
// Lines the web bath says that the Godot port leaves out, as { who: { place: [words] } } (design bible row 70's creator answer):
// Wynn no longer crosses the tub, so "Straight through" says what she does not do. The web game keeps it.
const LEFT_OUT = { wynn: { sit: ["I'll go the short way. [giggles] Straight through, I'm afraid."] } };
for (const who in LEFT_OUT) for (const place in LEFT_OUT[who]) {
  const was = out[who][place].length;
  out[who][place] = out[who][place].filter(l => !LEFT_OUT[who][place].includes(l));
  if (out[who][place].length !== was - LEFT_OUT[who][place].length) throw new Error('left-out line not found: ' + who + ' ' + place);
}
fs.writeFileSync(path.join(root, 'godot/CircleRoom/data/bath_lines.json'), JSON.stringify(out, null, 1));
for (const k in out) console.log(k, Object.keys(out[k]).join(' '));
