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
data.memory = JSON.parse(pack.slice(pack.indexOf('{'), pack.lastIndexOf('}') + 1)).memory;
writeFileSync(path, JSON.stringify(data));
console.log(data.tales.length, 'tales;', data.leaf.fortunes.length, 'fortunes;', Object.keys(data.bottle.elenwe).length, 'bottle lines;', data.memory.topics.length, 'topics');
