// Adds the bedtime stories, the reading lines and the closeness lines from web/bedroom/playable.html to
// godot/CircleRoom/data/together.json (which export_together_page.js writes first). Run from the repository root:
//   node scripts/godot/extract_together_lines.mjs
import { readFileSync, writeFileSync } from 'fs';

const html = readFileSync('web/bedroom/playable.html', 'utf8').replace(/\r/g, '');

// the literal that follows "const NAME = ", found by matching its brackets (strings and // comments skipped)
function literal(name) {
  const start = html.indexOf('\nconst ' + name + ' = ');      // top level only
  if (start < 0) throw new Error('no ' + name);
  const from = start + name.length + 10;
  let depth = 0, quote = null;
  for (let j = from; j < html.length; j++) {
    const c = html[j];
    if (quote) { if (c === '\\') j++; else if (c === quote) quote = null; continue; }
    if (c === '/' && html[j + 1] === '/') { j = html.indexOf('\n', j); continue; }
    if (c === '"' || c === "'" || c === '`') quote = c;
    else if (c === '[' || c === '{') depth++;
    else if ((c === ']' || c === '}') && --depth === 0) return (0, eval)('(' + html.slice(from, j + 1) + ')');
  }
  throw new Error('unclosed ' + name);
}

const path = 'godot/CircleRoom/data/together.json';
const data = JSON.parse(readFileSync(path, 'utf8'));
data.tales = literal('TALES');
data.read = literal('READ');
data.upline = literal('UPLINE');
for (const [key, name] of [['leaf', 'LEAF'], ['stars', 'STARS'], ['gift', 'GIFT'], ['bottle', 'BL'], ['compliments', 'COMPL'], ['mimic', 'MIMIC'],
    ['when', 'WHEN'], ['gaps', 'GAPS'], ['after', 'AFTER'], ['keep', 'KEEP'], ['recall', 'RECALL']]) data[key] = literal(name);
// what they can remember from what you type: the companions pack's everyday topics
const pack = readFileSync('web/bedroom/companions.js', 'utf8');
const PACK = JSON.parse(pack.slice(pack.indexOf('{'), pack.lastIndexOf('}') + 1));
data.memory = PACK.memory;

// The rest of the pack, merged into the pools exactly as "the companions pack" part of playable.html merges it. A line kept
// for certain hearts is noted in data.gates (text -> who, min, max). Safe to run again: nothing is added twice.
const arr = v => Array.isArray(v) ? v : [];
data.gates = {};
const put = (list, src, n) => { if (!Array.isArray(list)) return list; for (const x of arr(src)) { const t = typeof x === 'string' ? x : x && x.t; if (!t) continue;
  if (x !== t && (x.min !== undefined || x.max !== undefined)) data.gates[t] = { n, min: x.min || 0, max: x.max === undefined ? 5 : x.max };
  if (!list.includes(t)) list.push(t); } return list; };
const D = PACK.duo, M = PACK.memory;
data.late = literal('LATE');
data.complimented = {};
data.extra = {};
data.duo = D;
for (const n of ['elenwe', 'juniper']) {
  const P = PACK[n], Y = data.say[n], R = P.return || {}, W = P.weather || {}, RM = P.room || {}, X = P.reactions || {}, G = M.greetings || {};
  data.companions[n] = { petNames: P.petNames };
  for (const k of ['morning', 'afternoon', 'evening', 'late']) put(data.when[n][k], (P.greet || {})[k], n);
  put(Y.first, R.first, n); for (const k of ['soon', 'day', 'days', 'long']) put(data.gaps[n][k], R[k], n); put(data.gaps[n].soon, (G.sameDayAgain || {})[n], n); put(Y.back, (G.withName || {})[n], n);
  put(Y.storm, W.storm, n); put(Y.gold, W.golden, n); put(Y.tea, RM.tea, n); put(Y.candle, RM.candles, n); put(Y.stove, RM.fire, n); put(Y.dawn, RM.dawn, n); put(Y.trap, RM.trapdoor, n);
  put(Y.idle, P.idle, n); put(Y.idle, W.rain, n); put(Y.idle, W.drizzle, n); put(Y.idle, P.encourage, n); put(Y.idle, P.compliments, n); put(data.late[n], P.late, n);
  for (const x of arr(P.banter)) put(/\bstar(e|ing)\b|looking at me/i.test(typeof x === 'string' ? x : x.t) ? Y.stare : Y.idle, [x], n);
  for (let l = 1; l <= 5; l++) put(Y.idle, arr((P.heartUp || {})[l]).map(t => ({ t: t.t || t, min: l, max: l })), n);
  data.complimented[n] = put([], P.complimented, n);
  put(Y.whisper, P.sweetNothings, n); put(Y.bedKiss, P.bedKiss, n); put(Y.morning, P.wakeUp, n);
  put(Y.kissAfter, X.kissed, n); put(Y.hug, X.hugged, n); put(Y.pat, X.headPat, n); put(Y.danceAfter, X.danced, n);
  for (const c of arr(P.checkIns)) if (c.q && arr(c.a).length && !Y.chat.some(t => t.a[0] === c.q)) Y.chat.push({ a: [c.q], ask: c.a.map(o => [o[0], o[1], +o[2] || 2]) });
  for (const k in P.bottle || {}) { const L = data.bottle[n][k]; if (!Array.isArray(L)) continue; if (Array.isArray(P.bottle[k][0])) { for (const a of P.bottle[k]) if (!L.some(o => JSON.stringify(o) === JSON.stringify(a))) L.push(a); } else put(L, P.bottle[k], n); }
  const unlock = P.petNameUnlock || {};
  for (let l = 1; l <= 5; l++) if (typeof unlock[l] === 'string') data.upline[n][l - 1] = unlock[l];

  // Lines the web page loads but has no moment for yet; Godot says them where the moment is plain (scripts/together_chatter.gd).
  const plain = list => put([], list, n), pools = o => Object.fromEntries(Object.entries(o || {}).map(([k, v]) => [k, plain(v)]));
  const S = P.stars || {};
  data.extra[n] = { goodbye: plain(P.goodbye), goodbyeLate: plain(P.goodbyeLate), goodnight: plain(P.goodnight), tuckIn: plain(P.tuckIn),
    lullaby: { intro: plain((P.lullaby || {}).intro), verses: plain((P.lullaby || {}).verses), after: plain((P.lullaby || {}).after) },
    stories: P.stories, storyFrames: pools(P.storyFrames), fortuneAside: plain(P.fortuneAside), fortuneReading: P.fortuneReading || [],
    constellations: arr(S.constellations).map(c => c.line), starsTalk: plain(S.talk), starsSleepy: plain(S.sleepy), room: pools(RM), weather: pools(W), reactions: pools(X),
    hallway: pools(P.hallway),      // the library hallway beyond the blue door (scripts/castle_run.gd says them as you walk it)
    jealous: plain((D.jealousFree || {})[n]), news: { good: plain(P.afterGoodNews), hard: plain(P.afterBadNews) } };
}
{ const J = PACK.juniper, E = PACK.elenwe, FF = J.fortuneFrames || {}, SF = E.storyFrames || {}, LEAF = data.leaf;
  for (const f of arr(J.fortunes)) if (f.n && !LEAF.fortunes.some(o => o.n === f.n)) LEAF.fortunes.push({ n: f.n, g: f.g || '❧', f: f.f, s: f.s, flirt: f.flirt ? 1 : 0, out: f.out ? 1 : 0 });
  put(LEAF.ask, FF.ask, 'juniper'); put(LEAF.swirl, FF.look, 'juniper'); put(LEAF.relent, FF.again, 'juniper');
  for (const t of arr(E.stories)) if (t.title && arr(t.lines).length > 2 && !data.tales.some(o => o[0] === t.title)) data.tales.push([t.title, t.lines]);
  put(data.read.open, SF.open, 'elenwe'); put(data.read.title, arr(SF.title).filter(s => String(s.t || s).includes('{t}')), 'elenwe'); put(data.stars.open, (E.stars || {}).open, 'elenwe'); }
writeFileSync(path, JSON.stringify(data));
console.log(data.tales.length, 'tales;', data.leaf.fortunes.length, 'fortunes;', Object.keys(data.bottle.elenwe).length, 'bottle lines;', data.memory.topics.length, 'topics');
