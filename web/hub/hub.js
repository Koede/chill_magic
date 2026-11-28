/* Wrenhaven front door: screens, map, room detection, sound, dialogs.
   Rooms come from hub/data.js. Which of them exist is found two ways:
   1. hub/pages.js (written by scripts/make_hub_manifest.py), which works from disk;
   2. a live probe of each room's folder when the page is served over http, so a new room
      appears the moment its page is in the repo, with nothing to regenerate. */
(function () {
  var NS = "http://www.w3.org/2000/svg";
  var D = window.WRENHAVEN_DATA, P = window.WRENHAVEN_PAGES || { pages: [] };
  var ST = window.Wrenhaven.settings;
  var $ = function (id) { return document.getElementById(id); };
  var ASSETS = document.documentElement.dataset.assets || "../assets/";
  var COL = { main: "#e2a98c", ord: "#d8c9a8", secret: "#b9a4d8", pocket: "#8fc7d4", court: "#9fbf8a", circ: "#c8bda8", tower: "#cfa86e", glass: "#a8d8d0" };
  var KIND = { main: "main room", ord: "ordinary room", secret: "secret (dashed)", pocket: "pocket room", court: "courtyard", tower: "tower base", glass: "tower top" };
  var byId = {}; D.rooms.forEach(function (r) { byId[r.id] = r; });

  /* ---------- fonts ---------- */
  (function loadFonts() {
    if (!window.FontFace) return;
    [["EB Garamond", "EBGaramond-Variable.ttf", "400 800", "normal"], ["EB Garamond", "EBGaramond-Italic-Variable.ttf", "400 800", "italic"],
     ["IM FELL English", "IMFellEnglish-Regular.ttf", "400", "normal"], ["Caveat", "Caveat-Variable.ttf", "400 700", "normal"]].forEach(function (f) {
      var ff = new FontFace(f[0], "url(" + ASSETS + "fonts/" + f[1] + ")", { weight: f[2], style: f[3], display: "swap" });
      ff.load().then(function (x) { document.fonts.add(x); if (scene) scene.resize(); }).catch(function () {});
    });
  })();

  /* ---------- availability ---------- */
  var avail = {};            // room id -> { url }
  var subAvail = {};         // "path" -> true
  var seen = {}; try { seen = JSON.parse(localStorage.getItem("wrenhaven.seen") || "{}") || {}; } catch (e) {}
  function saveSeen() { try { localStorage.setItem("wrenhaven.seen", JSON.stringify(seen)); } catch (e) {} }
  var manifest = {}; (P.pages || []).forEach(function (p) { manifest[p] = 1; });
  var links = P.links || {};
  function candidates(r) { var o = []; (r.pages || []).forEach(function (s) { o.push(s + "/index.html"); }); return o; }

  function scanManifest() {
    D.rooms.forEach(function (r) {
      if (links[r.id]) { avail[r.id] = { url: links[r.id] }; return; }
      var c = candidates(r); for (var i = 0; i < c.length; i++) if (manifest[c[i]]) { avail[r.id] = { url: c[i] }; return; }
    });
    Object.keys(manifest).forEach(function (p) { subAvail[p] = true; });
  }
  function probe(path) {
    return fetch(path, { method: "HEAD", cache: "no-cache" }).then(function (res) {
      var ct = res.headers.get("content-type") || ""; return res.ok && /html/i.test(ct);
    }).catch(function () { return false; });
  }
  function probeAll() {
    if (!/^https?:$/.test(location.protocol)) return Promise.resolve();
    var jobs = [];
    D.rooms.forEach(function (r) {
      if (avail[r.id]) return;
      var c = candidates(r);
      jobs.push(c.reduce(function (p, path) { return p.then(function (hit) { return hit ? hit : probe(path).then(function (ok) { return ok ? path : null; }); }); }, Promise.resolve(null)).then(function (hit) { if (hit) avail[r.id] = { url: hit }; }));
      (r.subpages || []).forEach(function (s) { if (!subAvail[s[1]]) jobs.push(probe(s[1]).then(function (ok) { if (ok) subAvail[s[1]] = true; })); });
    });
    return Promise.all(jobs);
  }
  function isOpen(r) { return !!avail[r.id]; }
  function isVisitable(r) { return !r.scenery; }

  /* ---------- sound ---------- */
  var snd = { music: null, rain: null, started: false };
  function mkAudio(src, loop) { var a = new Audio(ASSETS + src); a.loop = loop; a.preload = "auto"; return a; }
  function vol() { var s = ST.get(); return { m: s.muted ? 0 : s.master * s.music * 0.55, a: s.muted ? 0 : s.master * s.ambience * 0.5, t: s.muted ? 0 : s.master * s.ambience }; }
  function applyVol() { if (!snd.started) return; var v = vol(); snd.music.volume = v.m; snd.rain.volume = v.a; }
  function startSound() {
    if (snd.started) return; snd.started = true;
    snd.music = mkAudio("audio/music/music_box_lullaby.ogg", true);
    snd.rain = mkAudio("audio/rain/rain_window_steady.ogg", true);
    applyVol();
    [snd.music, snd.rain].forEach(function (a) { var p = a.play(); if (p && p.catch) p.catch(function () { snd.started = false; }); });
  }
  function thunder() {
    var v = vol().t; if (!snd.started || v <= 0) return;
    var a = new Audio(ASSETS + "audio/weather/thunder_" + (Math.random() < 0.5 ? "far" : "mid") + ".ogg"); a.volume = Math.min(1, v * 0.8); var p = a.play(); if (p && p.catch) p.catch(function () {});
  }
  ["pointerdown", "keydown"].forEach(function (ev) { window.addEventListener(ev, function once() { startSound(); if (snd.started) window.removeEventListener(ev, once); }, { passive: true }); });

  var muteBtn = $("mute");
  function syncMute() { var m = ST.get().muted; muteBtn.setAttribute("aria-pressed", String(m)); muteBtn.setAttribute("aria-label", m ? "Unmute sound" : "Mute sound"); muteBtn.title = m ? "Unmute sound" : "Mute sound"; $("sound-hint").textContent = m ? "Sound is off." : "Sound on. Headphones are nicest."; }
  muteBtn.addEventListener("click", function () { ST.set({ muted: !ST.get().muted }); if (!ST.get().muted) startSound(); });

  /* ---------- screens ---------- */
  var scene = null, screen = "title";
  function show(name, room) {
    screen = name; document.body.dataset.screen = name;
    $("hub").hidden = name !== "hub";
    if (name === "title") { window.scrollTo(0, 0); if (scene) scene.start(); } else if (scene) scene.stop();
    if (name === "hub") { renderAll(); if (room && byId[room]) select(byId[room], true); }
    var h = name === "hub" ? "#map" + (room ? "/" + room : "") : "#title";
    if (location.hash !== h) history.replaceState(null, "", h);
  }
  function fromHash() {
    var m = /^#map(?:\/([\w-]+))?/.exec(location.hash);
    if (m) { var r = m[1] && byId[m[1]]; if (r) lev = r.level; show("hub", m[1]); } else show("title");
    var q = /[#&]dlg=(settings|news|credits)/.exec(location.hash); if (q) open(q[1]);
  }

  /* ---------- map ---------- */
  var lev = 1, sel = null, rain = false, moon = false, tok = [190, 520], tokPrev = null;
  var plan = $("plan");
  function el(t, a, p) { var e = document.createElementNS(NS, t); for (var k in a) e.setAttribute(k, a[k]); if (p) p.appendChild(e); return e; }
  function wrapText(t, n) { var w = t.split(" "), out = [], cur = ""; w.forEach(function (x) { if ((cur + " " + x).trim().length > n && cur) { out.push(cur); cur = x; } else cur = (cur + " " + x).trim(); }); if (cur) out.push(cur); return out; }

  function bgString() {
    var s = '<defs><pattern id="hatch" width="7" height="7" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><rect width="7" height="7" fill="none"/><path d="M0 0v7" stroke="#17121e" stroke-width="2" opacity=".2"/></pattern>' +
      '<radialGradient id="mglow" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#fff4d6" stop-opacity=".9"/><stop offset="1" stop-color="#fff4d6" stop-opacity="0"/></radialGradient>' +
      '<linearGradient id="seag" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#22407a"/><stop offset="1" stop-color="#0f1c40"/></linearGradient></defs>';
    s += '<rect width="900" height="640" fill="#0f0b15"/><rect y="515" width="900" height="125" fill="url(#seag)"/>';
    s += '<g class="sea-wave">'; for (var w = 0; w < 15; w++) s += '<path d="M' + (10 + w * 64) + ' ' + (540 + (w % 3) * 28) + ' q10 -5 20 0 t20 0" stroke="#5a78c0" stroke-width="1.4" fill="none" opacity=".6"/>'; s += "</g>";
    s += '<rect width="900" height="515" fill="#16251c"/>';
    for (var f = 0; f < 70; f++) { var fx = (f * 97) % 880 + 10, fy = (f * 53) % 130 + 8; s += '<circle cx="' + fx + '" cy="' + fy + '" r="' + (8 + (f % 4) * 3) + '" fill="#1f3a28"/>'; }
    s += '<rect x="0" y="150" width="75" height="330" rx="20" fill="#2a4a2e" opacity=".8"/>';
    for (var g = 0; g < 12; g++) s += '<circle cx="' + (14 + (g % 3) * 20) + '" cy="' + (180 + g * 24) + '" r="7" fill="' + ["#c98ab6", "#e0c26a", "#6fb3a8"][g % 3] + '" opacity=".8"/>';
    s += '<text class="t l" x="37" y="142">garden</text><text class="t l" x="450" y="30">old-growth forest</text><text class="t l" x="450" y="620">the sea</text><text class="t l" x="860" y="598">N</text><path d="M868 590 v-30 m-6 8 l6 -8 l6 8" stroke="#f2e7d7" stroke-width="2" fill="none"/>';
    s += '<rect x="20" y="502" width="720" height="12" fill="#6b6272" opacity=".7"/><text class="t l" x="560" y="512">sea terrace</text>';
    [[88, 380, 252, 120], [340, 270, 160, 230], [500, 330, 140, 150], [640, 150, 90, 350], [340, 150, 160, 120], [100, 290, 130, 90]].forEach(function (b) { s += '<rect x="' + b[0] + '" y="' + b[1] + '" width="' + b[2] + '" height="' + b[3] + '" fill="#5a4f66" stroke="#1d1524" stroke-width="3"/>'; });
    s += '<circle cx="50" cy="430" r="40" fill="#585066" stroke="#2b2230" stroke-width="2"/><circle cx="690" cy="520" r="44" fill="#585066" stroke="#2b2230" stroke-width="2"/><circle cx="190" cy="570" r="44" fill="#6d5a62" stroke="#2b2230" stroke-width="2"/>';
    s += '<text class="t l small" x="190" y="632">Wren Tower</text><text class="t l small" x="50" y="482">Glass Tower</text><text class="t l small" x="690" y="580">Star Tower</text>';
    return s;
  }
  function decor() {
    var s = "";
    if (lev === 1) {
      s += '<circle cx="567" cy="445" r="20" fill="#6f8aa0" stroke="#2b2230" stroke-width="2"/><circle cx="567" cy="445" r="10" fill="#9db6c8" stroke="#2b2230"/><circle cx="567" cy="445" r="4" fill="#b0a060"/>';
      [[525, 350], [610, 350], [525, 430], [610, 430]].forEach(function (p) { s += '<circle cx="' + p[0] + '" cy="' + p[1] + '" r="6" fill="#8a8795" stroke="#2b2230"/>'; });
      s += '<circle cx="210" cy="212" r="46" fill="#4f7a3f" stroke="#2b2230" stroke-width="2"/><circle cx="200" cy="205" r="30" fill="#5f8a4a"/><circle cx="215" cy="218" r="12" fill="#3a2a1a"/>';
    }
    return '<g pointer-events="none">' + s + "</g>";
  }
  function rmEl(r) {
    var on = r.level === lev, open = isOpen(r), type = r.type, sh = r.shape;
    var cls = "rm " + (open ? "open" : "soon") + (r.secret ? " secret" : "") + (sel && sel.id === r.id ? " sel" : "");
    var g = el("g", { class: cls, tabindex: on ? "0" : "-1", role: "button", "data-id": r.id, "aria-label": r.name + ". " + statusText(r) });
    var fill = COL[type], dash = (r.secret ? "5 3" : "none"), label = r.secret && !open ? "?" : null;
    var inner = "";
    if (r.c) {
      var nm = label || r.short || r.name;
      inner = '<circle class="r" cx="' + sh[0] + '" cy="' + sh[1] + '" r="' + sh[2] + '" fill="' + fill + '" stroke="#2b2230" stroke-width="2" stroke-dasharray="' + dash + '"/>' + (!open ? '<circle cx="' + sh[0] + '" cy="' + sh[1] + '" r="' + sh[2] + '" fill="url(#hatch)" pointer-events="none"/>' : "");
      inner += '<text class="t' + (sh[2] < 20 ? " small" : "") + '" x="' + sh[0] + '" y="' + (sh[1] + 3) + '">' + (sh[2] < 20 ? "?" : esc(nm)) + "</text>";
    } else {
      var lines = label ? ["?"] : wrapText(r.name, Math.max(8, Math.floor(sh[2] / 6.8))), tx = "";
      lines.forEach(function (ln, i) { tx += '<text class="t" x="' + (sh[0] + sh[2] / 2) + '" y="' + (sh[1] + sh[3] / 2 + (i - (lines.length - 1) / 2) * 13 + 4) + '">' + esc(ln) + "</text>"; });
      inner = '<rect class="r" x="' + sh[0] + '" y="' + sh[1] + '" width="' + sh[2] + '" height="' + sh[3] + '" rx="' + (type === "pocket" ? 36 : 4) + '" fill="' + fill + '" stroke="#2b2230" stroke-width="2" stroke-dasharray="' + dash + '"/>' + (!open && !r.scenery ? '<rect x="' + sh[0] + '" y="' + sh[1] + '" width="' + sh[2] + '" height="' + sh[3] + '" rx="4" fill="url(#hatch)" pointer-events="none"/>' : "") + tx;
    }
    if (open && !r.scenery) {
      var lx = r.c ? sh[0] + sh[2] * 0.62 : sh[0] + sh[2] - 11, ly = r.c ? sh[1] - sh[2] * 0.62 : sh[1] + 11;
      inner += '<g class="lampdot" pointer-events="none"><circle cx="' + lx + '" cy="' + ly + '" r="9" fill="url(#mglow)" /><circle cx="' + lx + '" cy="' + ly + '" r="3.6" fill="#ffd98a" stroke="#7a4a10" stroke-width="1"/></g>';
      if (!seen[r.id]) inner += '<g pointer-events="none"><rect x="' + (lx - 17) + '" y="' + (ly - 18) + '" width="24" height="12" rx="6" fill="#ffd98a"/><text class="newtag" x="' + (lx - 5) + '" y="' + (ly - 9) + '" text-anchor="middle">NEW</text></g>';
    }
    g.innerHTML = inner;
    if (!on) { g.style.display = "none"; }
    g.addEventListener("click", function () { select(r); });
    g.addEventListener("keydown", function (e) { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); select(r); } });
    plan.appendChild(g);
    return g;
  }
  function esc(s) { return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;"); }

  function drawMap() {
    plan.innerHTML = "";
    var bg = el("g", {}, plan); bg.innerHTML = bgString();
    plan.insertAdjacentHTML("beforeend", decor());
    D.rooms.forEach(rmEl);
    // badges
    var bgp = el("g", { "pointer-events": "none" }, plan), o = "";
    D.rooms.forEach(function (r) { if (r.level !== lev || !r.n || r.secret && !isOpen(r)) return; var sh = r.shape, bx = r.c ? sh[0] - sh[2] * 0.62 : sh[0] + 12, by = r.c ? sh[1] - sh[2] * 0.62 : sh[1] + 12; o += '<circle cx="' + bx + '" cy="' + by + '" r="9" fill="#17121e" stroke="#f4b860" stroke-width="1.5"/><text x="' + bx + '" y="' + (by + 3.5) + '" text-anchor="middle" style="font:700 10px EB Garamond,serif;fill:#f4b860">' + r.n + "</text>"; });
    bgp.innerHTML = o;
    // weather
    var wg = el("g", { "pointer-events": "none" }, plan), w = "";
    if (rain) { w += '<rect width="900" height="640" fill="#2b3a55" opacity=".28"/><g class="rainp">'; for (var i = 0; i < 90; i++) w += '<line x1="' + ((i * 71) % 900) + '" y1="' + ((i * 37) % 640) + '" x2="' + (((i * 71) % 900) - 4) + '" y2="' + (((i * 37) % 640) + 14) + '" stroke="#cfe6f0" stroke-width="1.2" opacity=".6" style="animation-delay:-' + ((i % 7) * 0.1).toFixed(1) + 's"/>'; w += "</g>"; }
    if (moon) w += '<rect width="900" height="640" fill="#0a0f2a" opacity=".38"/><circle cx="840" cy="50" r="22" fill="#fff4d6"/><circle cx="840" cy="50" r="46" fill="#fff4d6" opacity=".12"/>';
    wg.innerHTML = w;
    // wren token
    var t = el("g", { "pointer-events": "none", class: "wren" }, plan), p0 = tokPrev || tok;
    t.style.transform = "translate(" + p0[0] + "px," + p0[1] + "px)";
    t.innerHTML = '<g class="hop"><ellipse cx="0" cy="3" rx="8" ry="3" fill="#000" opacity=".35"/><path d="M-9 -6 l-6 -6 l8 2z" fill="#8a5634"/><ellipse cx="0" cy="-5" rx="9" ry="7.5" fill="#b5784a" stroke="#2b2230" stroke-width="1.4"/><ellipse cx="-1" cy="-3" rx="5" ry="3.5" fill="#8a5634"/><circle cx="6" cy="-9" r="5" fill="#b5784a" stroke="#2b2230" stroke-width="1.4"/><path d="M10 -9 l6 1 l-6 2z" fill="#e0a030" stroke="#2b2230" stroke-width="1"/><circle cx="7" cy="-10" r="1.3" fill="#17121e"/></g>';
    if (tokPrev) requestAnimationFrame(function () { requestAnimationFrame(function () { t.style.transform = "translate(" + tok[0] + "px," + tok[1] + "px)"; }); });
    tokPrev = tok.slice();
  }

  function statusText(r) {
    if (r.scenery) return "Scenery.";
    if (isOpen(r)) return "Open. You can walk in.";
    return r.secret ? "A secret nobody has found yet." : "Coming soon.";
  }
  function drawCard() {
    var r = sel; if (!r) return;
    $("rc-level").textContent = D.levels[r.level];
    $("rc-name").textContent = r.secret && !isOpen(r) ? "A secret room" : r.name;
    var st = $("rc-status"); st.textContent = statusText(r); st.className = "status " + (r.scenery ? "" : isOpen(r) ? "open" : r.secret ? "secret" : "soon");
    $("rc-note").textContent = r.secret && !isOpen(r) ? "Somewhere in the walls there is a door that has not been built yet. Come back after the next update." : r.note;
    var box = $("rc-actions"); box.innerHTML = "";
    if (isOpen(r)) {
      var a = document.createElement("a"); a.className = "btn primary"; a.href = avail[r.id].url; a.textContent = "Go in: " + (r.short || r.name.split(":")[0]); box.appendChild(a);
      (r.subpages || []).forEach(function (s) { if (!subAvail[s[1]]) return; var b = document.createElement("a"); b.className = "btn sub"; b.href = s[1]; b.textContent = s[0]; box.appendChild(b); });
    } else if (!r.scenery) {
      var p = document.createElement("p"); p.className = "locked"; p.textContent = r.secret ? "Not found yet" : "The door is locked for now. The lamp lights up when the room is ready."; box.appendChild(p);
    }
  }
  function select(r, silent) {
    sel = r; var sh = r.shape; tok = r.c ? [sh[0], sh[1] - sh[2] + 2] : [sh[0] + sh[2] / 2, sh[1] + 2];
    if (r.level !== lev) lev = r.level;
    if (isOpen(r) && !seen[r.id]) { seen[r.id] = 1; saveSeen(); }
    renderAll(); centerOn(r);
    var h = "#map/" + r.id; if (location.hash !== h) history.replaceState(null, "", h);
  }

  function centerOn(r) {
    var fig = document.querySelector(".map-fig"); if (!fig || fig.scrollWidth <= fig.clientWidth + 2) return;
    var sh = r.shape, cx = r.c ? sh[0] : sh[0] + sh[2] / 2, k = plan.getBoundingClientRect().width / 900;
    fig.scrollLeft = Math.max(0, cx * k - fig.clientWidth / 2);
  }
  function drawLevels() {
    var box = $("levels"); box.innerHTML = "";
    D.levels.forEach(function (n, i) { var b = document.createElement("button"); b.type = "button"; b.className = "chip"; b.textContent = n; b.setAttribute("aria-pressed", String(i === lev)); b.addEventListener("click", function () { lev = i; if (sel && sel.level !== lev) sel = null; renderAll(); }); box.appendChild(b); });
  }
  function drawIndex() {
    var box = $("index"), out = "";
    [[1, "Ground"], [2, "Second floor"], [0, "Below ground"], [3, "Third floor and towers"]].forEach(function (L) {
      var rs = D.rooms.filter(function (r) { return r.level === L[0] && !r.scenery; }); if (!rs.length) return;
      out += "<h4>" + L[1] + '</h4><div class="idx">';
      rs.forEach(function (r) { var open = isOpen(r); out += '<button type="button" class="ix ' + (open ? "open" : "soon") + '" data-id="' + r.id + '"><b>' + (r.n || "\u00b7") + "</b><span>" + esc(r.secret && !open ? "A secret" : r.name) + "</span><small>" + (open ? "Open" : r.secret ? "Secret" : "Soon") + "</small></button>"; });
      out += "</div>";
    });
    box.innerHTML = out;
    Array.prototype.forEach.call(box.querySelectorAll(".ix"), function (b) { b.addEventListener("click", function () { select(byId[b.dataset.id]); $("plan").scrollIntoView({ behavior: ST.get().motion === "off" ? "auto" : "smooth", block: "center" }); }); });
  }
  function drawLegend() {
    var lg = $("legend"); lg.innerHTML = '<span><i class="lamp"></i>open (lamp lit)</span><span><i class="soon"></i>coming soon</span>';
    Object.keys(KIND).forEach(function (k) { if (k === "tower" || k === "glass" || k === "pocket") return; lg.insertAdjacentHTML("beforeend", '<span><i style="background:' + COL[k] + '"></i>' + KIND[k] + "</span>"); });
  }
  function renderAll() {
    drawLevels(); drawMap(); drawIndex();
    if (!sel) { var first = D.rooms.filter(function (r) { return r.level === lev && isOpen(r) && !r.scenery; })[0]; }
    if (sel) drawCard();
    var open = D.rooms.filter(function (r) { return !r.scenery && isOpen(r); }).length, total = D.rooms.filter(function (r) { return !r.scenery; }).length;
    $("open-count").textContent = open + " of " + total + " rooms open";
    var newOpen = D.rooms.some(function (r) { return isOpen(r) && !seen[r.id]; });
    $("news-dot").hidden = !newOpen;
  }
  $("rainBtn").addEventListener("click", function () { rain = !rain; this.setAttribute("aria-pressed", String(rain)); drawMap(); });
  $("moonBtn").addEventListener("click", function () { moon = !moon; this.setAttribute("aria-pressed", String(moon)); drawMap(); });

  /* ---------- dialogs ---------- */
  function dlg(name) { return $("dlg-" + name); }
  function open(name) { var d = dlg(name); if (d.open) return; if (d.showModal) d.showModal(); else d.setAttribute("open", ""); }
  ["settings", "news", "credits"].forEach(function (n) {
    ["menu-" + n, "foot-" + n].forEach(function (id) { var b = $(id); if (b) b.addEventListener("click", function () { open(n); }); });
    var d = dlg(n); d.addEventListener("click", function (e) { if (e.target === d) d.close(); });
  });
  $("open-settings").addEventListener("click", function () { open("settings"); });
  $("enter").addEventListener("click", function () { startSound(); show("hub"); });
  $("back-title").addEventListener("click", function () { show("title"); });

  var news = $("news-list");
  D.news.forEach(function (n) { var li = document.createElement("li"); li.innerHTML = "<time datetime=\"" + n.date + "\">" + new Date(n.date + "T12:00:00").toLocaleDateString(undefined, { day: "numeric", month: "long", year: "numeric" }) + "</time><b>" + esc(n.title) + "</b><span>" + esc(n.text) + "</span>"; news.appendChild(li); });
  $("credits-link").href = ASSETS + "CREDITS.md";

  // settings form
  function syncForm() {
    var s = ST.get();
    ["quality", "motion", "text"].forEach(function (k) { Array.prototype.forEach.call(document.querySelectorAll('input[name="' + k + '"]'), function (i) { i.checked = i.value === s[k]; }); });
    $("set-muted").checked = s.muted; $("set-master").value = s.master; $("set-music").value = s.music; $("set-ambience").value = s.ambience;
  }
  ["quality", "motion", "text"].forEach(function (k) { Array.prototype.forEach.call(document.querySelectorAll('input[name="' + k + '"]'), function (i) { i.addEventListener("change", function () { var p = {}; p[k] = i.value; ST.set(p); }); }); });
  $("set-muted").addEventListener("change", function () { ST.set({ muted: this.checked }); if (!this.checked) startSound(); });
  [["set-master", "master"], ["set-music", "music"], ["set-ambience", "ambience"]].forEach(function (p) { $(p[0]).addEventListener("input", function () { var o = {}; o[p[1]] = +this.value; ST.set(o); }); });
  $("set-reset").addEventListener("click", function () { ST.reset(); syncForm(); });
  ST.onChange(function () { syncForm(); syncMute(); applyVol(); });

  /* ---------- go ---------- */
  scene = window.Wrenhaven.startTitleScene($("scene"));
  scene.onThunder = thunder;
  scanManifest();
  fromHash();
  window.addEventListener("hashchange", fromHash);
  var go = function () { if (screen === "title") scene.start(); };
  (document.fonts && document.fonts.ready ? document.fonts.ready : Promise.resolve()).then(function () { scene.resize(); go(); });
  go();
  probeAll().then(function () { if (screen === "hub") { renderAll(); } else { renderAll(); } });
  window.Wrenhaven.hub = { rooms: D.rooms, avail: avail, show: show, select: function (id) { select(byId[id]); } };
})();
