/* Wrenhaven save and load. The rooms already keep their own memory in localStorage (journal, secrets, hearts, weather,
 * notes). A save is a snapshot of all of it, under three manual slots plus an autosave the shell writes at every door.
 * Loading puts a snapshot back and reloads the game. Settings are not part of a save. A save can also be written to a
 * file and read back, so it survives clearing the browser.
 * Public: Wrenhaven.save.{ slots(), write(id), read(id), remove(id), exportFile(id), importFile(file) } */
(function () {
  'use strict';
  var W = window.Wrenhaven = window.Wrenhaven || {};
  var PREFIX = 'wrenhaven.save.', GAME = 'wrenhaven.game', KEEP = /^(wrenhaven\.|wren-|wing\.|tower-)/, SKIP = /^(wrenhaven\.save\.|wrenhaven\.settings\.)/;
  var IDS = ['auto', '1', '2', '3'];

  function snapshot() {
    var d = {}; try { for (var i = 0; i < localStorage.length; i++) { var k = localStorage.key(i); if (KEEP.test(k) && !SKIP.test(k)) d[k] = localStorage.getItem(k); } } catch (e) {}
    var area = 'bedroom'; try { area = (W.shell && W.shell.state.area) || area; } catch (e) {}
    return { v: 1, t: Date.now(), area: area, keys: Object.keys(d).length, d: d };
  }
  function read(id) { try { var o = JSON.parse(localStorage.getItem(PREFIX + id) || 'null'); return o && o.v === 1 && o.d ? o : null; } catch (e) { return null; } }
  function write(id) { try { localStorage.setItem(PREFIX + id, JSON.stringify(snapshot())); return true; } catch (e) { return false; } }
  function remove(id) { try { localStorage.removeItem(PREFIX + id); } catch (e) {} }
  function restore(o) {
    if (!o || o.v !== 1 || !o.d) throw new Error('not a Wrenhaven save');
    var drop = []; for (var i = 0; i < localStorage.length; i++) { var k = localStorage.key(i); if (KEEP.test(k) && !SKIP.test(k)) drop.push(k); }
    drop.forEach(function (k) { localStorage.removeItem(k); });
    Object.keys(o.d).forEach(function (k) { if (KEEP.test(k) && !SKIP.test(k)) localStorage.setItem(k, o.d[k]); });
    location.reload();
  }
  function load(id) { restore(read(id)); }
  function slots() { return IDS.map(function (id) { var o = read(id); return { id: id, label: id === 'auto' ? 'Autosave' : 'Slot ' + id, t: o && o.t, area: o && o.area, keys: o && o.keys }; }); }
  function exportFile(id) {
    var o = read(id) || snapshot(), a = document.createElement('a');
    a.href = URL.createObjectURL(new Blob([JSON.stringify(o)], { type: 'application/json' })); a.download = 'wrenhaven-save.json'; document.body.appendChild(a); a.click();
    setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
  }
  function importFile(file, done) {
    var r = new FileReader(); r.onload = function () { try { var o = JSON.parse(r.result); restore(o); } catch (e) { done && done(e); } }; r.readAsText(file);
  }
  W.save = { slots: slots, write: write, read: read, remove: remove, load: load, exportFile: exportFile, importFile: importFile };

  // autosave at every door, and when the page is put away
  var last = 0; function auto() { var n = Date.now(); if (n - last > 3000) { last = n; write('auto'); } }
  document.addEventListener('wrenhaven:door', auto); addEventListener('pagehide', function () { write('auto'); });

  if (!W.menu) return;
  function ago(t) { var m = Math.round((Date.now() - t) / 60000); return m < 2 ? 'just now' : m < 90 ? m + ' min ago' : m < 2880 ? Math.round(m / 60) + ' h ago' : Math.round(m / 1440) + ' days ago'; }
  W.menu.view('saves', function (card, api) {
    var el = api.el; card.appendChild(el('h2', { text: 'Save and load' }));
    var note = el('p', { text: 'A save keeps your journal, secrets, hearts, weather and notes.', style: 'opacity:.7;margin:0 0 8px;font-size:14px' }); card.appendChild(note);
    slots().forEach(function (s) {
      var info = el('span', { text: s.label }); info.appendChild(el('small', { text: s.t ? (s.area || '') + ' · ' + ago(s.t) : 'empty' }));
      var kids = [info];
      if (s.id !== 'auto') { var sv = el('button', { class: 'btn', type: 'button', text: 'Save' }); sv.addEventListener('click', function () { write(s.id); api.open('saves'); }); kids.push(sv); }
      if (s.t) { var ld = el('button', { class: 'btn', type: 'button', text: 'Load' }); ld.addEventListener('click', function () { load(s.id); }); kids.push(ld); }
      card.appendChild(el('div', { class: 'row' }, kids));
    });
    var ex = el('button', { class: 'btn', type: 'button', text: 'Save to file' }), im = el('button', { class: 'btn', type: 'button', text: 'Load from file' }), back = el('button', { class: 'btn primary', type: 'button', text: 'Back' });
    var inp = el('input', { type: 'file', accept: 'application/json,.json', hidden: '' });
    ex.addEventListener('click', function () { write('auto'); exportFile('auto'); });
    im.addEventListener('click', function () { inp.click(); }); inp.addEventListener('change', function () { if (inp.files[0]) importFile(inp.files[0], function () { note.textContent = 'That file is not a Wrenhaven save.'; note.style.color = '#e7b866'; }); });
    back.addEventListener('click', function () { api.open('pause'); });
    card.appendChild(el('div', { class: 'btns' }, [ex, im, inp, back]));
  });
  (W.menu.pauseItems = W.menu.pauseItems || []).push({ label: 'Save and load', run: function () { W.menu.open('saves'); } });
})();
