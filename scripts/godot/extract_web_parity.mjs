// Reads the web circle room (web/bedroom/playable.html) as data for the Godot parity checks, so nothing is retyped:
// every prompt it can show, where its things are (when the page's own sums can be done here), its furniture alcoves,
// its line pools and what it saves. Also lists the web's room folders. Writes godot/CircleRoom/data/web_parity.json.
// Run: node scripts/godot/extract_web_parity.mjs        (--check: fail if the file is out of date)
import fs from 'node:fs';

const PAGE = 'web/bedroom/playable.html';
const OUT = 'godot/CircleRoom/data/web_parity.json';
const src = fs.readFileSync(PAGE, 'utf8').replace(/\r/g, '');
const lines = src.split('\n');
const need = (re, what) => { const m = src.match(re); if (!m) throw new Error('not found in the page: ' + what); return m; };
const num = v => Math.round(v * 1000) / 1000;

const [, CX, CZ, RAD, , GY] = need(/^const CX = ([\d.]+), CZ = ([\d.]+), RAD = ([\d.]+), WALLH = ([\d.]+).*?GY = ([\d.]+)/m, 'the plan constants').map(Number);
const DEG = Math.PI / 180;
const OPEN = Function('GY', 'return [' + need(/^const OPEN = \[\n([\s\S]*?) \];/m, 'OPEN')[1] + ']')(GY);
const TEAX = Number(need(/^const TEA = \{ x: (-?[\d.]+)/m, 'TEA')[1]);
// a point of the plan, in the world; a point in an alcove's own frame, in the world (the page turns the alcove PI/2 - th inside a tower turned PI/2)
const W3 = (px, y, pz) => [CX + pz, y, CZ - px];
const recW = (id, x, y, z) => { const a = Math.PI - OPEN.find(o => o.id === id).th * DEG; return [CX + x * Math.cos(a) + z * Math.sin(a), y, CZ - x * Math.sin(a) + z * Math.cos(a)]; };
const T = { Vector3: function (x, y, z) { return [x, y, z]; } };
const place = expr => { try { const p = Function('recW', 'W3', 'T', 'TEA', 'RAD', 'return ' + expr)(recW, W3, T, { x: TEAX, z: 0 }, RAD); return Array.isArray(p) && p.every(Number.isFinite) ? p.map(num) : null; } catch { return null; } };

// ---- the prompts: every string a thing's label can give, with where the thing is when that can be worked out
const prompts = new Map();
const add = (text, line, pos) => { const had = prompts.get(text); if (!had) prompts.set(text, { text, line, pos }); else if (!had.pos && pos) had.pos = pos; };
const strings = s => [...s.matchAll(/'((?:[^'\\\n]|\\.)*)'/g)].map(m => m[1].replace(/\\(.)/g, '$1')).filter(t => /^[a-z].* /.test(t));
// the expression after "pos: ", up to the comma that ends it
const posOf = s => { const i = s.indexOf('pos: '); if (i < 0) return null; let d = 0, j = i + 5; for (; j < s.length; j++) { const c = s[j]; if ('([{'.includes(c)) d++; else if (')]}'.includes(c)) { if (!d) break; d--; } else if (c === ',' && !d) break; } return place(s.slice(i + 5, j)); };
lines.forEach((l, i) => {
  const at = i + 1;
  if (/^\s*part\('/.test(l)) {      // part(key, where, reach, words when away, words when out, ...)
    const m = l.match(/^\s*part\('(\w+)', (.+?), [\d.]+, '/);
    strings(l).forEach(t => add(t, at, m ? place(m[2]) : null));
    return;
  }
  const seat = l.match(/\bseat\('(\w+)'.*?, '((?:sit|lie)[^']*)', \(\) => (recW\([^)]*\)|W3\([^)]*\))?/);
  if (seat) add(seat[2], at, seat[3] ? place(seat[3]) : null);
  const k = l.indexOf('label:');
  if (k < 0 || !/\b(things\.push|Thing\b|label: \(\) =>)/.test(l)) return;
  if (/\bcall:/.test(l) || /BOT\b.*DARES/.test(l)) return;      // the dares of spin the bottle are menu rows, not prompts
  const end = l.indexOf('act:', k);
  // the position is written on this line, or on the one just above
  const pos = posOf(l) || (/^\s*label:/.test(l) ? posOf(lines[i - 1]) : null);
  strings(l.slice(k, end < 0 ? undefined : end)).forEach(t => add(t, at, pos));
});
for (const [name, re] of [['ladder', /ladderThing\.label = .*$/m], ['seat', /^\s*label: \(\) => FS\.on .*$/m]]) strings(need(re, name)[0]).forEach(t => add(t, 0, null));
Function('return ' + need(/const NEXT = (\[[^\]]*\]);/, 'the tea steps')[1])().filter(Boolean).forEach(t => add(t, 0, place('W3(TEA.x, .42, TEA.z)')));
add('talk to ', 0, null);

// ---- the furniture alcoves: the middle of each recess at the wall, in the world
const furniture = OPEN.map(o => ({ id: o.id, th: o.th, back: o.back, pos: W3(RAD * Math.cos(o.th * DEG), (o.y0 + o.ys) / 2, RAD * Math.sin(o.th * DEG)).map(num) }));
const parts = Function('return ' + need(/for \(const k of (\['trap'[^\]]*\])\) PART\[k\]/, 'the moving parts')[1])();

// ---- the candles: [alcove, x, y, z] in that alcove's frame
const candles = Function('return ' + need(/^(\[\['win', -\.2.*\])$/m, 'the candles')[1])().map(([rec, x, y, z, h, lit]) => ({ rec, lit, pos: recW(rec, x, y + h + .035, z).map(num) }));      // where the flame is

// ---- the line pools: SAY.<who>.<group>, each a list of strings or a list of lists
const sayText = src.slice(src.indexOf('\nconst SAY = {') + 1);
let depth = 0, end = 0, quote = '';
for (let i = sayText.indexOf('{'); i < sayText.length; i++) {
  const c = sayText[i];
  if (quote) { if (c === '\\') i++; else if (c === quote) quote = ''; continue; }
  if (c === '/' && sayText[i + 1] === '/') { i = sayText.indexOf('\n', i); continue; }
  if (c === "'" || c === '"' || c === '`') quote = c; else if (c === '{') depth++; else if (c === '}' && !--depth) { end = i + 1; break; }
}
const SAY = Function('return ' + sayText.slice(sayText.indexOf('{'), end))();
const flat = v => typeof v === 'string' ? [v] : Array.isArray(v) ? v.flatMap(flat) : v && typeof v === 'object' ? Object.values(v).flatMap(flat) : [];
const say = {};
// the trapdoor's remarks are said as its lid opens. Layout 11 has no trapdoor and nothing on the page can open it, so they can never be said; they come back here by themselves if a part, a flip or a scene opens it again
const opens = k => [`part('${k}'`, `flip('${k}'`, `PART.${k}.on = true`, `PART.${k}.on = !`].some(way => src.includes(way)) || need(/^const MODES = .*$/m, 'the scenes')[0].includes(`'${k}'`);
const unsaid = ['trap'].filter(k => !opens(k));
for (const who of ['elenwe', 'juniper']) say[who] = Object.fromEntries(Object.entries(SAY[who]).filter(([g]) => !unsaid.includes(g)).map(([g, v]) => [g, flat(v)]));

// ---- what the page keeps between visits
const mem = new Set([...src.matchAll(/\bMEM\.([a-zA-Z]+)/g)].map(m => m[1]));
const zero = need(/const z = \{ name: ''.*?flags: \{\} \}/, 'the empty memory')[0];
[...zero.slice(zero.indexOf('{') + 1).matchAll(/(?:^|, )\s*(\w+):/g)].forEach(m => mem.add(m[1]));
const flags = new Set([...src.matchAll(/\b(?:MEM\.flags|f)\.(pin|bottle|did|didAt|day|kept|leaf|memTold|slept)\b/g)].map(m => m[1]));
const keys = new Set([...src.matchAll(/localStorage\.setItem\('([\w.]+)'/g)].map(m => m[1]));

// ---- the web's rooms: every folder under web/ with a page of its own
const rooms = fs.readdirSync('web', { withFileTypes: true }).filter(d => d.isDirectory() && fs.existsSync(`web/${d.name}/index.html`)).map(d => d.name).sort();

const out = JSON.stringify({ source: PAGE, made_by: 'node scripts/godot/extract_web_parity.mjs', centre: [CX, 0, CZ], gallery: GY,
  prompts: [...prompts.values()], furniture, candles, parts, say, saves: { memory: [...mem].sort(), flags: [...flags].sort(), storage: [...keys].sort() }, rooms }, null, 1) + '\n';
if (process.argv.includes('--check')) {
  const have = fs.existsSync(OUT) ? fs.readFileSync(OUT, 'utf8').replace(/\r/g, '') : '';
  if (have !== out) { console.log(`FAIL ${OUT} is out of date with the web game: run node scripts/godot/extract_web_parity.mjs`); process.exit(1); }
  console.log(`PASS ${OUT} matches the web game`);
} else {
  fs.writeFileSync(OUT, out);
  console.log(`${OUT}: ${prompts.size} prompts, ${furniture.length} alcoves, ${Object.keys(say.elenwe).length}+${Object.keys(say.juniper).length} line pools, ${rooms.length} web rooms`);
}
