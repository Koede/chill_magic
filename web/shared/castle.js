/* Castle layer: the shared journal and save, residents you can talk to, and Elenwë and Juniper coming along.
 * Loaded by shared/polish.js in every room. Everything here is optional and falls back to nothing if data cannot load.
 *
 *  - Journal (pill "Journal", or K): where you have been, secrets found across every room, notes you have read
 *    on walls and in passing, the tower's memory of you. "Save and rest" copies a save code; "Load a save code"
 *    restores one. Rooms already save to the browser by themselves; the code is for moving to another device.
 *  - Residents: some of the people in data/npcs are about at any hour (the same people at the same times for
 *    a few hours at a time). When one is in the room you are in, a "Talk to ..." pill appears.
 *  - Companions: once you have slept in the tower, Elenwë and Juniper walk with you. They remark on rooms,
 *    weather and each other. Affectionate and flirty, never more. A pill lets them wait at home.
 */
(function () {
  'use strict';
  var P = window.Wrenhaven && window.Wrenhaven.polish; if (!P || window.__castle) return; window.__castle = true;
  var id = P.room, R = P.R, Q = P.Q;
  function get(k, d) { try { var v = JSON.parse(localStorage.getItem(k)); return v == null ? d : v; } catch (e) { return d; } }
  function put(k, v) { try { localStorage.setItem(k, JSON.stringify(v)); } catch (e) {} }
  function h32(str) { var h = 2166136261; for (var i = 0; i < str.length; i++) { h ^= str.charCodeAt(i); h = Math.imul(h, 16777619); } return h >>> 0; }
  function el(tag, attrs, kids) { var e = document.createElement(tag); for (var k in (attrs || {})) { if (k === 'text') e.textContent = attrs[k]; else if (k === 'class') e.className = attrs[k]; else e.setAttribute(k, attrs[k]); } (kids || []).forEach(function (c) { e.appendChild(c); }); return e; }
  function getJSON(path) { return fetch(P.dataBase + path).then(function (r) { return r.ok ? r.json() : null; }).catch(function () { return null; }); }

  /* ---------------- styles ---------------- */
  var css = [
    '#wh-tools{position:fixed;right:max(10px,env(safe-area-inset-right,0px));top:50%;transform:translateY(-50%);z-index:58;display:flex;flex-direction:column;gap:8px;align-items:flex-end}',
    '#wh-tools button{font:15px/1.1 "EB Garamond",Georgia,serif;letter-spacing:.03em;color:#f3e7cf;background:rgba(20,14,10,.55);border:1px solid rgba(240,214,160,.3);border-radius:999px;padding:8px 14px;opacity:.6;cursor:pointer;transition:opacity .2s,background .2s;-webkit-tap-highlight-color:transparent;text-align:right}',
    '#wh-tools button:hover,#wh-tools button:focus-visible{opacity:1;background:rgba(40,28,18,.85)}#wh-tools button:focus-visible{outline:2px solid #f2c874;outline-offset:2px}',
    '#wh-tools button[hidden]{display:none}#wh-tools .dot{display:inline-block;width:7px;height:7px;border-radius:50%;background:#f2c874;margin-left:7px;vertical-align:middle}',
    '@media (pointer:coarse){#wh-tools button{min-height:40px;opacity:.75;font-size:15px}#wh-tools{top:42%}}',
    // the pills stand aside while something is being read (#page in most rooms, #panel in the towers)
    'body:has(#page:not([hidden])) #wh-tools,body:has(#panel.on) #wh-tools{visibility:hidden}',
    '.wh-card{position:fixed;inset:0;z-index:80;display:flex;align-items:center;justify-content:center;padding:16px;background:rgba(8,6,10,.72);backdrop-filter:blur(3px)}',
    '.wh-card[hidden]{display:none}',
    '.wh-card>div{width:min(560px,100%);max-height:min(84vh,720px);overflow:auto;background:#1b1510;color:#f3e7cf;border:1px solid rgba(240,214,160,.3);border-radius:14px;padding:20px 22px;font:calc(17px*var(--text-scale,1))/1.5 "EB Garamond",Georgia,serif;box-shadow:0 12px 48px rgba(0,0,0,.6)}',
    '.wh-card h2{margin:0 0 4px;font-weight:500;font-size:1.5em;letter-spacing:.02em}.wh-card h3{margin:18px 0 6px;font-size:.78em;letter-spacing:.14em;text-transform:uppercase;color:#e6bd7a;font-weight:500}',
    '.wh-card p{margin:6px 0}.wh-card ul{margin:0;padding-left:1.1em}.wh-card li{margin:3px 0}.wh-card small{color:#b9ab93}',
    '.wh-card .row{display:flex;flex-wrap:wrap;gap:8px;margin-top:12px}',
    '.wh-card button.b{font:inherit;font-size:.92em;color:#f3e7cf;background:rgba(240,214,160,.08);border:1px solid rgba(240,214,160,.35);border-radius:999px;padding:8px 14px;cursor:pointer;min-height:40px}',
    '.wh-card button.b:hover,.wh-card button.b:focus-visible{background:rgba(240,214,160,.2);outline:none}.wh-card button.b.p{background:#e3b56b;color:#1b1510;border-color:#e3b56b}',
    '.wh-card textarea{width:100%;box-sizing:border-box;min-height:70px;margin-top:8px;font:12px/1.3 monospace;background:#120e0a;color:#d8cbb4;border:1px solid rgba(240,214,160,.25);border-radius:8px;padding:8px}',
    '.wh-say{font-style:italic;margin:10px 0;padding:10px 12px;border-left:3px solid #e3b56b;background:rgba(240,214,160,.06)}',
    '@media (prefers-reduced-motion:reduce){.wh-card{backdrop-filter:none}}'
  ].join('');
  var st = el('style', { id: 'wh-castle-css', text: css }); document.head.appendChild(st);

  var tools, bJournal, bTalk, bComp;
  function build() {
    tools = el('div', { id: 'wh-tools' });
    bJournal = el('button', { type: 'button', text: 'Journal', title: 'Journal (K)' });
    bTalk = el('button', { type: 'button', hidden: '' });
    bComp = el('button', { type: 'button', hidden: '' });
    tools.appendChild(bTalk); tools.appendChild(bComp); tools.appendChild(bJournal); document.body.appendChild(tools);
    bJournal.addEventListener('click', openJournal);
    addEventListener('keydown', function (e) { if (e.code === 'KeyK' && !e.ctrlKey && !e.metaKey && !/INPUT|TEXTAREA/.test((e.target || {}).tagName || '')) { (journalCard && !journalCard.hidden) ? (journalCard.hidden = true) : openJournal(); } });
    // keep the room's own key handlers from seeing keys typed into our boxes
    document.addEventListener('keydown', function (e) { if (/INPUT|TEXTAREA/.test((e.target || {}).tagName || '') && e.target.closest && e.target.closest('.wh-card')) e.stopPropagation(); }, true);
  }

  /* ---------------- cards ---------------- */
  function card(idn) {
    var c = el('div', { class: 'wh-card', id: idn, hidden: '' }); c.appendChild(el('div')); document.body.appendChild(c);
    c.addEventListener('pointerdown', function (e) { if (e.target === c) c.hidden = true; });
    addEventListener('keydown', function (e) { if (e.key === 'Escape' && !c.hidden) { c.hidden = true; } });
    return c;
  }
  var journalCard, talkCard;
  function release() { try { if (document.pointerLockElement) document.exitPointerLock(); } catch (e) {} }

  /* ---------------- journal and save ---------------- */
  var ROOM_NAMES = null;
  function secretsByRoom() {
    var out = {}, k, v;
    try {
      for (var i = 0; i < localStorage.length; i++) {
        k = localStorage.key(i);
        var m = /^wren-secrets-([\w-]+)$/.exec(k) || /^wing\.([\w-]+)\.found$/.exec(k) || /^wrenhaven\.found\.([\w-]+)$/.exec(k) || /^wrenhaven\.([\w-]+)\.journal$/.exec(k) || (k === 'wrenhaven.journal.halls' ? [0, 'the halls'] : null);
        if (!m) continue; v = get(k, null); var n = Array.isArray(v) ? v.length : (v && typeof v === 'object' ? Object.keys(v).length : 0);
        if (n) out[m[1]] = n;
      }
    } catch (e) {}
    return out;
  }
  var SAVE_RE = /^(wrenhaven\.|wren-|wing\.|tower-)/;
  function exportSave() {
    var d = {}; try { for (var i = 0; i < localStorage.length; i++) { var k = localStorage.key(i); if (SAVE_RE.test(k)) d[k] = localStorage.getItem(k); } } catch (e) {}
    return btoa(unescape(encodeURIComponent(JSON.stringify({ v: 1, t: Date.now(), d: d }))));
  }
  function importSave(code) {
    var o = JSON.parse(decodeURIComponent(escape(atob(code.trim())))); if (!o || o.v !== 1 || !o.d) throw new Error('bad');
    Object.keys(o.d).forEach(function (k) { if (SAVE_RE.test(k)) localStorage.setItem(k, o.d[k]); });
  }
  function ago(t) { var m = Math.round((Date.now() - t) / 60000); return m < 2 ? 'just now' : m < 90 ? m + ' minutes ago' : m < 2880 ? Math.round(m / 60) + ' hours ago' : Math.round(m / 1440) + ' days ago'; }

  function openJournal() {
    if (!journalCard) journalCard = card('wh-journal'); release();
    var box = journalCard.firstChild; box.innerHTML = '';
    box.appendChild(el('h2', { text: 'Your journal' }));
    box.appendChild(el('small', { text: 'It fills itself. Nothing here can be lost by closing it.' }));
    var vis = get('wrenhaven.visited', {}), ids = Object.keys(vis).sort(function (a, b) { return vis[b].t - vis[a].t; });
    box.appendChild(el('h3', { text: 'Where you have been (' + ids.length + ')' }));
    var ul = el('ul'); ids.forEach(function (k) { ul.appendChild(el('li', { text: (vis[k].name || k) + ' · ' + (vis[k].n > 1 ? vis[k].n + ' visits, last ' : 'visited ') + ago(vis[k].t) })); });
    box.appendChild(ids.length ? ul : el('p', { text: 'Nowhere yet. Open a door.' }));
    var sec = secretsByRoom(), sk = Object.keys(sec), total = sk.reduce(function (a, k) { return a + sec[k]; }, 0);
    box.appendChild(el('h3', { text: 'Secrets found (' + total + ')' }));
    if (sk.length) { var u2 = el('ul'); sk.forEach(function (k) { u2.appendChild(el('li', { text: (vis[k] && vis[k].name || k.replace(/-/g, ' ')) + ': ' + sec[k] })); }); box.appendChild(u2); }
    else box.appendChild(el('p', { text: 'None yet. The castle keeps them well.' }));
    var notes = get('wrenhaven.notes', []);
    box.appendChild(el('h3', { text: 'Things you have read and heard (' + notes.length + ')' }));
    var u3 = el('ul'); notes.slice(0, 12).forEach(function (n) { u3.appendChild(el('li', { text: (n.who ? n.who + ': ' : '') + n.text })); });
    box.appendChild(notes.length ? u3 : el('p', { text: 'Signs, scribbles and passing voices will collect here.' }));
    var mem = get('wrenhaven.tower', null);
    if (mem && (mem.nights || mem.visits)) {
      box.appendChild(el('h3', { text: 'The tower remembers' }));
      box.appendChild(el('p', { text: (mem.name ? 'You told them to call you ' + mem.name + '. ' : '') + 'Nights slept in the tower: ' + (mem.nights || 0) + '. Elenwë and Juniper are waiting by the stove whenever you want company.' }));
    }
    box.appendChild(el('h3', { text: 'Save and rest' }));
    box.appendChild(el('p', { text: 'The candles remember on this device already. To carry your castle to another browser, copy the save code, or paste one here.' }));
    var ta = el('textarea', { id: 'wh-code', 'aria-label': 'Save code', spellcheck: 'false' }); ta.hidden = true;
    var msg = el('p', { 'aria-live': 'polite' });
    var row = el('div', { class: 'row' });
    var bCopy = el('button', { class: 'b p', type: 'button', text: 'Save and copy code' });
    var bLoad = el('button', { class: 'b', type: 'button', text: 'Load a save code' });
    var bClose = el('button', { class: 'b', type: 'button', text: 'Back to the room' });
    bCopy.onclick = function () { var c = exportSave(); ta.hidden = false; ta.value = c; ta.select(); try { navigator.clipboard.writeText(c).then(function () { msg.textContent = 'Saved. The candles will remember. Code copied.'; }, function () { msg.textContent = 'Saved. Copy the code from the box.'; }); } catch (e) { msg.textContent = 'Saved. Copy the code from the box.'; } };
    bLoad.onclick = function () { if (ta.hidden || !ta.value || ta.dataset.mode !== 'load') { ta.hidden = false; ta.value = ''; ta.dataset.mode = 'load'; ta.focus(); msg.textContent = 'Paste a save code, then press this button again.'; return; } try { importSave(ta.value); msg.textContent = 'Loaded. Reopening the journal.'; setTimeout(openJournal, 500); } catch (e) { msg.textContent = 'That code did not unlock anything. Check you copied all of it.'; } };
    bClose.onclick = function () { journalCard.hidden = true; };
    row.appendChild(bCopy); row.appendChild(bLoad); row.appendChild(bClose); box.appendChild(row); box.appendChild(ta); box.appendChild(msg);
    journalCard.hidden = false; bClose.focus();
  }

  /* ---------------- residents ---------------- */
  var NPCS = {}, here = null;
  function hourBlock() { return Math.floor(new Date().getHours() / 3); }
  function present(n) {
    if (n.kind === 'portrait') return true;
    var hr = new Date().getHours();
    if (n.kind === 'ghost' && !(hr >= 19 || hr < 6)) return false;
    var day = new Date().toDateString();
    return h32(id + n.id + day + hourBlock()) % 100 < 58;
  }
  function pickNpc() {
    var ids = Object.keys(NPCS); for (var i = 0; i < ids.length; i++) { if (present(NPCS[ids[i]])) return NPCS[ids[i]]; } return null;
  }
  function tod() { var h = new Date().getHours(); return h >= 5 && h < 12 ? 'morning' : h < 17 ? 'afternoon' : h < 21 ? 'evening' : 'night'; }
  function wx() { var s = document.querySelector('.ctl [aria-pressed="true"],#moods .on'); var t = s ? s.textContent.toLowerCase() : ''; return /storm/.test(t) ? 'storm' : /rain|drizzle/.test(t) || !t ? 'rain' : 'clear'; }
  var heard = get('wrenhaven.heard', {});
  function lineFor(n, sits) {
    var pool = n.lines.filter(function (l) { return sits.indexOf(l.situation) >= 0; });
    var fresh = pool.filter(function (l) { return !heard[l.id]; }); if (!fresh.length) fresh = pool;
    var l = fresh[Math.floor(Math.random() * fresh.length)]; if (!l) return null; heard[l.id] = 1; put('wrenhaven.heard', heard); return l;
  }
  var TALK = [
    ['Say hello', function () { return ['greeting_' + tod()]; }],
    ['How is the weather?', function () { return wx() === 'clear' ? ['weather'] : (tod() === 'night' ? ['rainy_night', 'weather'] : ['weather']); }],
    ['Any news?', function () { return ['gossip']; }],
    ['Know any secrets?', function () { return ['hint_secret']; }],
    ['Goodbye', function () { return ['farewell']; }]
  ];
  var KINDLINE = { staff: 'works here', visitor: 'is visiting', student: 'is a student here', alumna: 'is visiting from the old days', ghost: 'is a ghost, and a gentle one', portrait: 'is a portrait, mostly asleep' };
  function openTalk(n) {
    if (!talkCard) talkCard = card('wh-talk'); release();
    var box = talkCard.firstChild; box.innerHTML = '';
    box.appendChild(el('h2', { text: n.name })); box.appendChild(el('small', { text: (n.role ? n.role + ', ' : '') + (KINDLINE[n.kind] || '') }));
    var said = el('div', { class: 'wh-say', 'aria-live': 'polite', text: '“' + (lineFor(n, ['greeting_' + tod()]) || { text: '…' }).text + '”' });
    box.appendChild(said);
    var row = el('div', { class: 'row' });
    TALK.forEach(function (t) {
      var b = el('button', { class: 'b', type: 'button', text: t[0] });
      b.onclick = function () {
        var l = lineFor(n, t[1]()); if (!l) return; said.textContent = '“' + l.text + '”';
        var notes = get('wrenhaven.notes', []); if (!notes.some(function (x) { return x.text === '“' + l.text + '”'; })) { notes.unshift({ text: '“' + l.text + '”', who: n.name, room: id, t: Date.now() }); put('wrenhaven.notes', notes.slice(0, 80)); }
        if (t[0] === 'Goodbye') setTimeout(function () { talkCard.hidden = true; }, 1400);
      };
      row.appendChild(b);
    });
    var bc = el('button', { class: 'b', type: 'button', text: 'Back to the room' }); bc.onclick = function () { talkCard.hidden = true; }; row.appendChild(bc);
    box.appendChild(row); talkCard.hidden = false; row.firstChild.focus();
  }
  function setupResidents() {
    var list = (R.npc || []);
    return Promise.all(list.map(function (k) { return getJSON('npcs/' + k + '.json'); })).then(function (r) {
      list.forEach(function (k, i) { if (r[i] && r[i].lines) NPCS[k] = r[i]; });
      here = pickNpc();
      if (here) { var parts = here.name.split(' '); bTalk.textContent = 'Talk to ' + (/^(Headmaster|Mother)$/.test(parts[0]) ? parts[0] + ' ' + parts[parts.length - 1] : parts[0]); bTalk.hidden = false; bTalk.appendChild(el('span', { class: 'dot' })); bTalk.onclick = function () { openTalk(here); }; }
    });
  }

  /* ---------------- companions ---------------- */
  var PET = { elenwe: ['dear', 'dear', 'dear heart', 'dear heart', 'meleth', 'meleth'], juniper: ['you', 'you', 'sweetpea', 'sweetpea', 'trouble', 'trouble'] };
  var TOGETHER = {
    'entrance-hall': ['Mind the boots, {pet}. The hall forgives mud, but I notice it.', 'The founders are glaring again. Wave. They like to be waved at.'],
    'dining-hall': ['I laid this table for forty once and we were three. It was a lovely supper.', 'Candle three is mine. Don’t tell Mother Hesketh I have been counting.'],
    'kitchen': ['Hesketh will feed you whether you are hungry or not. Say yes, {pet}. It is faster.', 'I made the pantry tea steam in a spiral once. She has not forgiven the spoon.'],
    'study': ['Your chair is warm from the fire. I may have sat in it first. Forgive me.', 'The puffin is judging us again. Admiral, we come in peace and with biscuits.'],
    'elenwes-room': ['My room, my window seat, my one tidy shelf. You may sit by me, {pet}.', 'Elenwë hums when you are near. Hums! I have written it down.'],
    'herbology': ['Lavender, rusted nail, sea-glass. I would not ask what it does. I would ask who dares.', 'That furnace has been lit four hundred years. I am baking nothing near it. Again.'],
    'charms': ['The crystal ball fogs when someone nearby is fond of someone else. Look. It is fogging.', 'That is the steam off my tea. Mostly.'],
    'baths': ['Warm water, a book, and nobody counting the minutes. That is all I want from a Tuesday.', 'Don’t tell the baths, but I come here to sing. They are a very forgiving audience.'],
    'headmaster': ['Aldous has lost his spectacles again. He will blame the tide.', 'I found them on the third shelf last week and put them back. For tradition.'],
    'potion-lab': ['Stir clockwise and speak kindly. Potions can tell.', 'That one is bubbling at you. I think it likes you. It definitely likes me.'],
    'greenhouse': ['Gerald has been sulking. A kind word and he will behave. Perhaps.', 'Give Gerald a compliment. He loves to be fussed over, like some people I won’t name.'],
    'observatory': ['I counted a hundred and twelve stars, then lost count watching you look at them.', 'Pass the cushions. Stars are best seen sideways, and with company.'],
    'fountain-court': ['The heron fountain has run since before I came. It sounds like something promised.', 'The statues shift when you look away. Wave goodnight to the nearest one.'],
    'tree-court': ['The swing is sturdy. I have checked. Many times. For research.', 'Autumn leaves down your collar are a rite of passage, apparently.'],
    'wine-cellar': ['Mind the barrels. Hesketh counts them like sheep.', 'That smiley barrel is my doing. It was a charm. It seems to have stuck.'],
    'dungeon-archive': ['Wynn is somewhere about. Say good evening, {pet}. He likes to be noticed.', 'Quiet voices in here. The books are listening and they have opinions.'],
    'catacomb': ['It is very quiet here. Stay close, {pet}. For the quiet.', 'Not one drop of rain gets in. I find that unsettling and also lovely.'],
    'lantern-nook': ['My favourite cushion is the green one. You may have the red. I am generous.', 'Squish all the cushions. It is the law.'],
    'rain-room': ['Rain on a roof of glass. I could stay until the kettle goes cold.', 'There is room on the daybed for three if one of us is very nice about elbows.'],
    'library': ['Whisper if you must. Sing only to the books that ask.', 'Park’s napkin poems are in the window seat. They are very sad and very good.'],
    'library-balcony': ['From up here the whole room looks like a held breath.', 'Do not drop anything. I did, once. The book forgave me. The librarian less so.'],
    'library-restricted': ['Some of these shelves are not for us tonight. We look; we don’t touch.', 'It is only restricted because it is shy.'],
    'tower': ['Home is the round room at the top, and you are in it. Come back soon.', 'Five landings, a hundred steps, and you still beat me up them.'],
    'attic': ['I haven’t been up here in years. Thank you for finding it, {pet}. I had forgotten the smell of old cedar.', 'A rocking horse! Elenwë, it winked.']
  };
  var WEATHERLINES = {
    rain: [['elenwe', 'Rain again. Shall we pretend the world has been cancelled, {pet}?'], ['juniper', 'Rain is the castle’s way of telling us to sit closer to the people we like.']],
    storm: [['elenwe', 'Hold my hand through the thunder, {pet}. I do not mind it. I only like holding your hand.'], ['juniper', 'Storms are good for one thing: excuses to sit very close.']],
    clear: [['elenwe', 'A clear sky. Shall we walk somewhere with no purpose at all?'], ['juniper', 'Look at that sun! Quick, nobody tell the rain I enjoyed it.']]
  };
  function mem() { var m = get('wrenhaven.tower', {}); m.elenwe = m.elenwe || { love: 0 }; m.juniper = m.juniper || { love: 0 }; return m; }
  function fill(who, s) { var m = mem(), lv = Math.min(5, Math.floor((m[who].love || 0) / 20)); var pet = m.name && who === 'juniper' && lv < 2 ? m.name : PET[who][lv]; s = s.replace(/\{pet\}/g, pet); return s.charAt(0).toUpperCase() + s.slice(1); }
  function companionsUnlocked() { var v = get('wrenhaven.visited', {}); return !!(v.bedroom || get('wrenhaven.tower', null)); }
  function compOn() { return get('wrenhaven.companions', true) !== false; }
  var speakTimer = 0;
  function banter(kind) {
    var seq = [];
    if (kind === 'room' && TOGETHER[id]) { seq = [['elenwe', TOGETHER[id][0]], ['juniper', TOGETHER[id][1]]]; }
    else { var w = WEATHERLINES[wx()]; seq = w ? w.slice() : []; }
    if (Math.random() < .5) seq.reverse();
    seq.forEach(function (x, i) { setTimeout(function () { P.say(fill(x[0], x[1]), x[0] === 'elenwe' ? 'Elenwë' : 'Juniper', 6000, true); }, i * 6800); });
  }
  function setupCompanions() {
    if (id === 'bedroom' || !companionsUnlocked()) return;
    function label() { bComp.textContent = compOn() ? 'Elenwë and Juniper: with you' : 'Elenwë and Juniper: waiting at home'; }
    bComp.hidden = false; label();
    bComp.onclick = function () { put('wrenhaven.companions', !compOn()); label(); if (compOn()) P.say('The two of them catch up, a little out of breath.', 'Elenwë and Juniper', 4500, true); else P.say('“We will keep the stove lit,” says Elenwë. “Come home when you are ready, dear.”', '', 5000, true); };
    // they remark on arrival (once per visit) and now and then after
    var first = true;
    function tick() {
      if (!compOn() || document.hidden) return;
      var kind = first ? 'room' : (Math.random() < .35 ? 'weather' : 'room'); first = false;
      if (kind === 'room' || WEATHERLINES[wx()]) banter(kind);
    }
    var started = false; function go() { if (started) return; started = true; ['keydown', 'pointerdown', 'touchstart'].forEach(function (e) { removeEventListener(e, go, true); }); setTimeout(tick, 15000); (function loop() { setTimeout(function () { tick(); loop(); }, 150000 + Math.random() * 90000); })(); }
    ['keydown', 'pointerdown', 'touchstart'].forEach(function (e) { addEventListener(e, go, true); });
  }

  /* ---------------- autosave notice on arrival through a door ---------------- */
  function arrivalNote() {
    if (!Q.get('from')) return;
    getJSON('ui-text.json').then(function (u) { var l = u && u.save && u.save.autosaved; if (l && !sessionStorage.getItem('wh.autosaved')) { try { sessionStorage.setItem('wh.autosaved', '1'); } catch (e) {} setTimeout(function () { P.say(l, '', 3500, true); }, 2500); } });
  }

  function init() { build(); setupResidents(); setupCompanions(); arrivalNote(); }
  if (document.body) init(); else document.addEventListener('DOMContentLoaded', init);
  window.Wrenhaven.castle = { openJournal: openJournal, exportSave: exportSave, importSave: importSave };
})();
