/* Wrenhaven settings, shared by every page that wants them.
   Include with <script src="../hub/settings.js"></script>, then:
     Wrenhaven.settings.get()            -> { quality, motion, text, muted, master, music, ambience, sens, invertY }
     Wrenhaven.settings.set({ text: 'large' })
     Wrenhaven.settings.onChange(fn)     -> fn(settings) now and on every change
   It also sets data-quality, data-motion and data-text on <html> and a --text-scale CSS variable. */
(function () {
  var KEY = "wrenhaven.settings.v1";
  var reduce = false;
  try { reduce = matchMedia("(prefers-reduced-motion: reduce)").matches; } catch (e) {}
  var DEFAULTS = { quality: "medium", motion: reduce ? "reduced" : "full", text: "medium", muted: false, master: 0.8, music: 0.7, ambience: 0.5, sens: 1, invertY: false };
  var SCALE = { small: 0.9, medium: 1, large: 1.15, huge: 1.3 };
  var cur = {}, subs = [];
  var saved = {};
  try { saved = JSON.parse(localStorage.getItem(KEY) || "{}") || {}; } catch (e) {}
  for (var k in DEFAULTS) cur[k] = saved[k] !== undefined ? saved[k] : DEFAULTS[k];
  if (!/^(low|medium|high)$/.test(cur.quality)) cur.quality = "medium";
  if (!/^(full|reduced|off)$/.test(cur.motion)) cur.motion = DEFAULTS.motion;
  if (!SCALE[cur.text]) cur.text = "medium";
  cur.sens = Math.min(2.5, Math.max(0.25, +cur.sens || 1)); cur.invertY = !!cur.invertY;

  function apply() {
    var r = document.documentElement;
    r.dataset.quality = cur.quality; r.dataset.motion = cur.motion; r.dataset.text = cur.text;
    r.style.setProperty("--text-scale", SCALE[cur.text]);
  }
  function emit() { apply(); subs.forEach(function (f) { try { f(copy()); } catch (e) { console.error(e); } }); }
  function copy() { var o = {}; for (var k in cur) o[k] = cur[k]; return o; }
  function save() { try { localStorage.setItem(KEY, JSON.stringify(cur)); } catch (e) {} }

  window.Wrenhaven = window.Wrenhaven || {};
  window.Wrenhaven.settings = {
    defaults: DEFAULTS,
    get: copy,
    set: function (patch) { for (var k in patch) if (k in DEFAULTS) cur[k] = patch[k]; save(); emit(); },
    reset: function () { for (var k in DEFAULTS) cur[k] = DEFAULTS[k]; save(); emit(); },
    onChange: function (f) { subs.push(f); f(copy()); }
  };
  apply();
})();
