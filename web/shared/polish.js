/* Wrenhaven polish layer: one small script every room page loads.
 *
 *   <script src="../shared/polish.js" defer></script>
 *
 * It does the things every room should do the same way, whichever engine drew the room:
 *   1. A quiet "Map" pill that goes back to the hub's castle map (and remembers the last room).
 *   2. A soft vignette so the older flat-lit rooms sit beside the render-kit rooms without a jump.
 *   3. Bigger touch targets for the bottom controls on a phone, and no stuck black fade after Back.
 *   4. Voices of the castle: the writing packs (data/text, data/npcs) turned into small captions.
 *      A sign or plaque when you first stand in a room, a thought about the weather, and now and then
 *      a resident heard through a wall. Nothing speaks until the player has pressed something, never
 *      more than once a minute, and the companions' own talk in the bedroom is never talked over.
 *
 * Public bits (all optional): Wrenhaven.polish.say(text, who), Wrenhaven.polish.room, ?quiet=1 turns
 * the captions off, ?nopolish=1 turns the whole layer off. Captions respect the hub's text size setting.
 */
(function () {
  'use strict';
  var Q = new URLSearchParams(location.search);
  if (Q.has('nopolish') || window.__polish) return;
  window.__polish = true;

  var m = location.pathname.match(/\/web\/([^/]+)\/?/);
  var id = m ? m[1] : '';
  var script = document.currentScript;
  var base = script && script.src ? script.src.replace(/shared\/polish\.js.*$/, '') : '../';
  var dataBase = base.replace(/web\/$/, 'data/');

  /* ---------------- which rooms are which ---------------- */
  // signs: the places in the sign pack that are in this room, named in full (a shared word is not enough: "Glass Tower"
  // and "Classroom doorway" each belong to more than one room). keys: words that find this room in the graffiti pack.
  // npc: residents who might be heard.
  // grade: draw the vignette (rooms the render kit already grades skip it). voice: false keeps the captions quiet.
  var ROOMS = {
    'entrance-hall':   { name: 'The Entrance Hall',    hub: 'hall',   signs: ['Entrance Hall, above the great doors', 'Coat rack, entrance', 'Clock above the stair'], keys: ['entrance hall', 'coat rack', 'clock above the stair'], npc: ['tolliver', 'holm', 'halloway', 'abernathy'] },
    'dining-hall':     { name: 'The Grand Dining Hall', hub: 'din',   signs: ['Dining Hall doorway'], keys: ['dining hall'], npc: ['tolliver', 'hesketh', 'lindqvist'] },
    'kitchen':         { name: 'The Kitchen',          hub: 'kit',    signs: ['Kitchen door', 'Pantry shelf', 'Stove, kitchen'], keys: ['kitchen', 'pantry', 'stove'], npc: ['hesketh', 'penhallow'], grade: 1 },
    'study':           { name: 'The Study',            hub: 'study',  signs: ['Study door', 'Chaise lounge, study'], keys: ['study', 'fireplace', 'window seat'], npc: ['fenwright'], grade: 1 },
    'elenwes-room':    { name: 'Elenwë’s Room',       hub: 'elen',   signs: ["Elenwë's Room door"], keys: ['elenwë', 'wardrobe door'], npc: [], grade: 1 },
    'herbology':       { name: 'Herbology and Alchemy', hub: 'herb',  signs: ['Herb Beds gate', 'Classroom doorway, herbology'], keys: ['herb', 'classroom doorway'], npc: ['ashworth', 'vale', 'reed'], grade: 1 },
    'charms':          { name: 'Charms and Divination', hub: 'charm', signs: ['Classroom doorway, charms'], keys: ['classroom doorway', 'blackboard'], npc: ['sandoval'], grade: 1 },
    'baths':           { name: 'The Baths',            hub: 'bath',   signs: ['Bath house door'], keys: ['bath'], npc: ['crane'], grade: 1 },
    'bathhouse':       { name: 'The Lantern Bath',     hub: 'bath',   signs: ['Bath house door'], keys: ['bath'], npc: [], grade: 1 },
    'headmaster':      { name: 'The Headmaster’s Office', hub: 'head', signs: ["Headmaster's Office door"], keys: ['headmaster'], npc: ['fenwright'], grade: 1 },
    'potion-lab':      { name: 'The Potion Lab',       hub: 'potion', signs: ['Potion Lab door'], keys: ['potion lab', 'glass tower'], npc: ['brandt'], grade: 1 },
    'greenhouse':      { name: 'The Greenhouse',       hub: 'green',  signs: ['Glass Tower base', 'Greenhouse fern shelf'], keys: ['greenhouse'], npc: ['reed', 'osei'], grade: 1 },
    'observatory':     { name: 'The Observatory',      hub: 'obs',    signs: ['Observatory dome door', 'Telescope stand'], keys: ['observatory', 'star chart', 'telescope'], npc: ['moreau', 'thorne'], grade: 1 },
    'fountain-court':  { name: 'The Fountain Court',   hub: 'fount',  signs: ['Fountain courtyard, plinth'], keys: ['fountain'], npc: ['wynn', 'fenwright'] },
    'tree-court':      { name: 'The Tree Court',       hub: 'tree',   signs: ['Tree courtyard, bench'], keys: ['tree court', 'garden'], npc: ['vale', 'ashworth'] },
    'garden':          { name: 'The Overgrown Garden', hub: 'tree',   signs: ['Garden wall, north gate', 'Garden tool shed', 'Rain barrel, garden'], keys: ['garden'], npc: ['reed', 'osei'] },
    'wine-cellar':     { name: 'The Wine Cellar',      hub: 'cellar', signs: ['Wine Cellar door'], keys: ['cellar'], npc: ['hesketh'], grade: 1 },
    'dungeon-archive': { name: 'The Dungeon Archive',  hub: 'arch',   signs: ['Archive door, below stairs'], keys: ['archive'], npc: ['wynn'], grade: 1 },
    'catacomb':        { name: 'The Catacomb',         hub: 'cata',   keys: ['catacomb', 'archive'], npc: ['wynn'], grade: 1 },
    'lantern-nook':    { name: 'The Lantern Nook',     hub: 'nook',   signs: ['Lantern Nook entrance'], keys: ['lantern nook'], npc: ['park'], grade: 1 },
    'rain-room':       { name: 'The Rain Room',        hub: 'rain',   signs: ['Rain Room door'], keys: ['rain room'], npc: [], grade: 1 },
    'library':         { name: 'The Library',          hub: 'lib',    signs: ['Library door'], keys: ['library'], npc: ['park', 'quist', 'ross', 'thorne'] },
    'library-balcony': { name: 'The Top Balcony',      hub: 'lib',    signs: ['Gallery corridor, second floor'], keys: ['balcony', 'library'], npc: ['ross'] },
    'attic':           { name: 'The Attic Loft',       hub: 'wren',   keys: ['attic'], npc: [], voice: false },
    'bedroom':         { name: 'Your Bedroom',         hub: 'wren',   keys: [], npc: [], voice: false },
    'library-restricted': { name: 'The Restricted Section', hub: 'lib', keys: ['library', 'archive'], npc: ['quist'] },
    'tower': { name: 'The Wren Tower',       hub: 'wren',   pageSigns: { 'coats.html': ['Stairway, third landing'], 'door.html': ['Front door, from the inside'] }, keys: ['stairway', 'glass tower'], npc: ['ambrose'] }
  };
  var R = ROOMS[id];
  if (!R || id === 'hub' || id === '') return;

  var KIND_WORDS = {
    staff: 'From down the corridor',
    visitor: 'Drifting in from outside',
    student: 'A student, passing the door',
    alumna: 'A visitor, on the stair',
    ghost: 'A thin, cold whisper',
    portrait: 'From a frame on the wall'
  };

  /* ---------------- carry the weather (and the halls' time of day) to the next room ---------------- */
  var touched = false; ['keydown', 'pointerdown', 'touchstart'].forEach(function (ev) { addEventListener(ev, function () { touched = true; }, true); });
  function saveWorld() {
    if (!touched) return;
    try {
      var tod = document.querySelector('[data-tod][aria-pressed="true"]');
      localStorage.setItem('wrenhaven.world', JSON.stringify({ weather: weatherNow(), tod: tod ? tod.getAttribute('data-tod') : null, t: Date.now() }));
    } catch (e) {}
  }
  setInterval(saveWorld, 4000); addEventListener('pagehide', saveWorld); addEventListener('beforeunload', saveWorld);

  /* ---------------- remember where the player was ---------------- */
  try {
    var vis = JSON.parse(localStorage.getItem('wrenhaven.visited') || '{}') || {};
    vis[id] = { n: ((vis[id] && vis[id].n) || 0) + 1, t: Date.now(), name: R.name };
    localStorage.setItem('wrenhaven.visited', JSON.stringify(vis));
  } catch (e) {}
  try { localStorage.setItem('wrenhaven.lastRoom', JSON.stringify({ id: id, hub: R.hub, name: R.name, t: Date.now() })); } catch (e) {}

  /* ---------------- styles ---------------- */
  var css = [
    '#wh-map{position:fixed;top:max(10px,env(safe-area-inset-top,0px));left:50%;transform:translateX(-50%);z-index:60;',
    'font:15px/1 "EB Garamond",Georgia,serif;letter-spacing:.04em;color:#f3e7cf;text-decoration:none;padding:7px 14px;border-radius:999px;',
    'background:rgba(20,14,10,.5);border:1px solid rgba(240,214,160,.28);opacity:.5;transition:opacity .2s,background .2s;-webkit-tap-highlight-color:transparent}',
    '#wh-map:hover,#wh-map:focus-visible{opacity:1;background:rgba(40,28,18,.8)}',
    '#wh-map:focus-visible{outline:2px solid #f2c874;outline-offset:2px}',
    '#wh-grade{position:fixed;inset:0;pointer-events:none;z-index:1;',
    'background:radial-gradient(ellipse 78% 72% at 50% 46%,rgba(0,0,0,0) 52%,rgba(12,8,16,.34) 100%),linear-gradient(180deg,rgba(255,170,100,.035),rgba(30,50,110,.06))}',
    '#wh-say{position:fixed;left:50%;top:calc(max(10px,env(safe-area-inset-top,0px)) + 46px);transform:translate(-50%,-6px);z-index:55;',
    'max-width:min(34em,88vw);text-align:center;pointer-events:none;opacity:0;transition:opacity 1.1s ease,transform 1.1s ease;',
    'font:italic calc(18px*var(--text-scale,1))/1.4 "EB Garamond","Cormorant Garamond",Georgia,serif;color:#f6ecd6;text-shadow:0 1px 8px #000,0 0 3px #000}',
    '#wh-say.on{opacity:1;transform:translate(-50%,0)}',
    '#wh-say small{display:block;font:12px/1.2 "EB Garamond",Georgia,serif;font-style:normal;letter-spacing:.12em;text-transform:uppercase;color:#e6bd7a;margin-bottom:3px}',
    '@media (pointer:coarse){',
    ' .ctl{gap:2px 6px!important;opacity:.95!important;background:rgba(14,10,8,.5);padding:2px 6px;border-radius:12px;max-width:calc(100vw - 24px)}',
    ' .ctl button,#moods button{min-height:40px;min-width:40px;padding:8px 8px!important;font-size:15px!important}',
    ' #wh-map{padding:9px 16px;font-size:16px;opacity:.7}',
    '}',
    '@media (max-width:640px){#wh-say{font-size:calc(16px*var(--text-scale,1))}#wh-map{left:auto;right:max(12px,env(safe-area-inset-right,0px));transform:none}}',
    '@media (prefers-reduced-motion:reduce){#wh-say{transition:opacity .01s}}'
  ].join('');
  var st = document.createElement('style'); st.id = 'wh-polish-css'; st.textContent = css; document.head.appendChild(st);

  /* ---------------- map pill, vignette, caption line ---------------- */
  function ready(fn) { if (document.body) fn(); else document.addEventListener('DOMContentLoaded', fn); }
  var sayEl = null, sayTimer = 0;
  ready(function () {
    var a = document.createElement('a'); a.id = 'wh-map'; a.href = base + 'index.html#map/' + R.hub; a.textContent = 'Map';
    a.setAttribute('aria-label', 'Open the castle map (leaves this room)'); a.title = 'Castle map';
    document.body.appendChild(a);
    if (R.grade && !Q.has('nograde')) { var g = document.createElement('div'); g.id = 'wh-grade'; g.setAttribute('aria-hidden', 'true'); document.body.appendChild(g); }
    sayEl = document.createElement('div'); sayEl.id = 'wh-say'; sayEl.setAttribute('role', 'status'); sayEl.setAttribute('aria-live', 'polite'); document.body.appendChild(sayEl);
  });

  function logNote(text, who) {
    if (!who && !text) return;
    try {
      var l = JSON.parse(localStorage.getItem('wrenhaven.notes') || '[]') || [];
      if (l.some(function (x) { return x.text === text; })) return;
      l.unshift({ text: text, who: who || '', room: id, t: Date.now() }); localStorage.setItem('wrenhaven.notes', JSON.stringify(l.slice(0, 80)));
    } catch (e) {}
  }
  function say(text, who, hold, nolog) {
    if (!nolog && who) logNote(text, who);
    if (!sayEl || Q.has('quiet')) return;
    clearTimeout(sayTimer);
    sayEl.innerHTML = '';
    if (who) { var s = document.createElement('small'); s.textContent = who; sayEl.appendChild(s); }
    sayEl.appendChild(document.createTextNode(text));
    sayEl.classList.add('on');
    var ms = hold || Math.min(11000, 3800 + text.length * 62);
    sayTimer = setTimeout(function () { sayEl.classList.remove('on'); }, ms);
  }

  /* go(url, stuckText): fade out, check the page exists, then go; otherwise say the door is stuck. */
  var goBusy = false;
  function go(url, stuck) {
    if (goBusy) return; goBusy = true;
    var f = document.getElementById('wh-fade');
    if (!f) { f = document.createElement('div'); f.id = 'wh-fade'; f.style.cssText = 'position:fixed;inset:0;background:#0b0a0e;opacity:0;pointer-events:none;z-index:90;transition:opacity .7s ease'; document.body.appendChild(f); }
    f.style.opacity = 1;
    var back = function () { f.style.opacity = 0; goBusy = false; say(stuck || 'The door sticks. Not tonight.', '', 5200); };
    setTimeout(function () {
      if (window.Wrenhaven.embedded) { if (!window.Wrenhaven.go(url)) back(); else goBusy = false; return; }   // inside the game shell the shell swaps areas
      if (location.protocol === 'file:') { location.href = url; return; }
      fetch(url.split('?')[0], { method: 'HEAD' }).then(function (r) { r.ok ? (location.href = url) : back(); }).catch(back);
    }, 650);
  }


  /* ---------------- matching doors (position only; the room's own spawn sets the rest) ---------------- */
  var ARRIVE = {
    'entrance-hall': { library: [5, 1.7, Math.PI], dining: [1.7, 3.9, -Math.PI / 2], hall: [1.7, 3.9, -Math.PI / 2], fountain: [8.3, 5.5, Math.PI / 2] },
    'dining-hall': { kitchen: [1.6, 3.0, -Math.PI / 2], hall: [14.4, 4.0, Math.PI / 2] },
    'kitchen': { dining: [7.6, 3.0, Math.PI / 2], cellar: [1.75, 3.7, 0] }
  };
  function applyArrival() {
    var f = Q.get('from'), t = ARRIVE[id] && ARRIVE[id][f]; if (!t || Q.has('at')) return;
    var Hh = window.Halls, Rm = window.__room;
    if (Hh && Hh.player) { Hh.player.x = t[0]; Hh.player.z = t[1]; if (Hh.setLook) Hh.setLook(t[2], 0); }
    else if (Rm && Rm.A && Rm.A.teleport) Rm.A.teleport(t[0], t[1], t[2], 0);
  }
  addEventListener('keydown', function once() { removeEventListener('keydown', once, true); setTimeout(applyArrival, 700); }, true);
  addEventListener('pointerdown', function once() { removeEventListener('pointerdown', once, true); setTimeout(applyArrival, 700); }, true);

  /* ---------------- browser Back: never come back to a black screen ---------------- */
  addEventListener('pageshow', function (e) { if (e.persisted) location.reload(); });

  /* the journal, residents and companions live in castle.js */
  window.Wrenhaven = window.Wrenhaven || {};
  window.Wrenhaven.polish = { say: say, room: id, go: go, R: R, dataBase: dataBase, base: base, Q: Q };

  function loadCastle() {
    var sc = document.createElement('script'); sc.src = base + 'shared/castle.js'; sc.defer = true; document.head.appendChild(sc);
  }
  loadCastle();

  /* ---------------- voices of the castle ---------------- */
  if (R.voice === false) { return; }

  var seen = {};
  try { seen = JSON.parse(sessionStorage.getItem('wh.seen') || '{}') || {}; } catch (e) {}
  function mark(k) { seen[k] = 1; try { sessionStorage.setItem('wh.seen', JSON.stringify(seen)); } catch (e) {} }
  function pick(arr) { var pool = arr.filter(function (x) { return !seen[x.id]; }); if (!pool.length) pool = arr; return pool.length ? pool[Math.floor(Math.random() * pool.length)] : null; }

  var DATA = { signs: null, graffiti: null, weather: null, npc: {} };
  function getJSON(path) { return fetch(dataBase + path).then(function (r) { return r.ok ? r.json() : null; }).catch(function () { return null; }); }
  function load() {
    return Promise.all([
      getJSON('text/signs_and_plaques.json'), getJSON('text/student_graffiti.json'), getJSON('text/weather_thoughts.json')
    ].concat((R.npc || []).map(function (n) { return getJSON('npcs/' + n + '.json'); }))).then(function (r) {
      DATA.signs = r[0] && r[0].items || []; DATA.graffiti = r[1] && r[1].items || []; DATA.weather = r[2] && r[2].items || [];
      (R.npc || []).forEach(function (n, i) { if (r[3 + i]) DATA.npc[n] = r[3 + i]; });
    });
  }

  function hasKey(loc) { loc = (loc || '').toLowerCase(); return R.keys.some(function (k) { return loc.indexOf(k) >= 0; }); }

  function weatherNow() {
    var btns = document.querySelectorAll('.ctl [aria-pressed="true"],#ctl [aria-pressed="true"],#moods .on,#moods [aria-pressed="true"],.ctl .on,.ctl .sel,.ctl .active,#bar .on');
    var txt = ''; btns.forEach(function (b) { txt += ' ' + (b.textContent || ''); });
    txt = txt.toLowerCase();
    if (/storm|thunder/.test(txt)) return 'storm';
    if (/drizzle/.test(txt)) return 'drizzle';
    if (/rain/.test(txt)) return 'rain';
    if (/\boff\b|clear|sun/.test(txt)) return 'clear';
    return 'rain';
  }
  function hourNow() { var h = new Date().getHours(); return h >= 5 && h < 12 ? 'morning' : h < 17 ? 'afternoon' : h < 21 ? 'evening' : 'night'; }

  function weatherThought() {
    var w = weatherNow();
    var list = DATA.weather.filter(function (x) { return x.weather === w || (w === 'drizzle' && x.weather === 'rain'); });
    if (!list.length || Math.random() < .25) list = DATA.weather.filter(function (x) { return x.weather === 'any'; });
    var t = pick(list); if (!t) return null; mark(t.id); return { text: t.text };
  }
  function signLine() {
    var here = R.signs || (R.pageSigns && R.pageSigns[location.pathname.split('/').pop()]) || [];
    var s = pick((DATA.signs || []).filter(function (x) { return here.indexOf(x.location) >= 0; })); if (!s) return null; mark(s.id);
    return { text: s.text, who: s.location };
  }
  function graffitiLine() {
    var s = pick((DATA.graffiti || []).filter(function (x) { return hasKey(x.location); })); if (!s) return null; mark(s.id);
    return { text: s.text, who: s.style === 'carved' ? 'Carved: ' + s.location : s.location };
  }
  function npcLine(first) {
    var ids = Object.keys(DATA.npc); if (!ids.length) return null;
    var n = DATA.npc[ids[Math.floor(Math.random() * ids.length)]], w = weatherNow(), hr = hourNow();
    var sits = first ? ['greeting_' + hr] : (Math.random() < .12 ? ['hint_secret'] : (w === 'rain' || w === 'storm' || w === 'drizzle') && hr === 'night' ? ['rainy_night', 'weather', 'gossip'] : ['weather', 'gossip']);
    var pool = n.lines.filter(function (l) { return sits.indexOf(l.situation) >= 0; });
    var l = pick(pool); if (!l) return null; mark(l.id);
    return { text: '“' + l.text + '”', who: n.name + ' · ' + (KIND_WORDS[n.kind] || 'Somewhere nearby').toLowerCase() };
  }

  var started = false, last = 0, n = 0;
  function nextGap() { return 70000 + Math.random() * 60000; }
  function something() {
    if (document.hidden || Q.has('quiet')) return;
    var settings = window.Wrenhaven && window.Wrenhaven.settings && window.Wrenhaven.settings.get(); if (settings && settings.captions === false) return;
    // do not talk over the room's own words
    var own = document.querySelector('#note.on,#note.show,#note[data-on],.note.on,#page:not([hidden]),#say:not([hidden])'); if (own && own.offsetParent) return;
    var kinds = ['weather', 'npc', 'weather', 'graffiti', 'npc'], tries = 0, out = null;
    while (!out && tries++ < 6) { var k = kinds[Math.floor(Math.random() * kinds.length)]; out = k === 'weather' ? weatherThought() : k === 'npc' ? npcLine(false) : graffitiLine(); }
    if (out) say(out.text, out.who);
  }
  function loop() { setTimeout(function () { something(); loop(); }, nextGap()); }

  function begin() {
    if (started) return; started = true;
    ['keydown', 'pointerdown', 'touchstart'].forEach(function (ev) { removeEventListener(ev, begin, true); });
    load().then(function () {
      // arrival: first time here this visit, a sign (or the right resident's greeting); then quiet
      setTimeout(function () {
        var key = 'arrived:' + id;
        if (!seen[key]) { mark(key); var out = signLine() || npcLine(true) || weatherThought(); if (out) say(out.text, out.who); }
        else if (Math.random() < .5) something();
        loop();
      }, 4500);
    });
  }
  ['keydown', 'pointerdown', 'touchstart'].forEach(function (ev) { addEventListener(ev, begin, true); });

  window.Wrenhaven.polish.something = something;
})();
