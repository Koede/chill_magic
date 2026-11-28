/* The view through the bedroom's big window: the forest, lake, lighthouse and far castle from web/tower/exterior.html,
 * shown over the page you are standing in. The page underneath is never left, so the room keeps its place, camera and state.
 *   WindowView.open({ mood: 'night'|'rain'|'golden'|'storm', onClose })   WindowView.close()   WindowView.isOpen()
 * A future unified shell can call the same three functions from any room that has a window. */
(function () {
  const src = document.currentScript && document.currentScript.src, base = new URL('../tower/exterior.html', src || location.href);
  let box = null, frame = null, onClose = null, prevFocus = null;
  const css = '#wvBox{position:fixed;inset:0;z-index:99999;background:#0b0d12;opacity:0;transition:opacity .45s}#wvBox.on{opacity:1}' +
    '#wvBox iframe{position:absolute;inset:0;width:100%;height:100%;border:0}' +
    '#wvBack{position:absolute;left:max(16px,env(safe-area-inset-left,0px));bottom:calc(14px + env(safe-area-inset-bottom,0px));font:italic 16px Georgia,serif;color:#f3ead6;background:rgba(11,13,18,.55);border:1px solid rgba(243,234,214,.35);border-radius:3px;padding:7px 14px;cursor:pointer;text-shadow:0 1px 6px #000}' +
    '#wvBack:hover,#wvBack:focus-visible{background:rgba(11,13,18,.8);border-color:#f3ead6;outline:none}@media (prefers-reduced-motion:reduce){#wvBox{transition:none}}';
  function isOpen() { return !!box; }
  function open(o) {
    if (box) return; o = o || {};
    if (!document.getElementById('wvCss')) { const st = document.createElement('style'); st.id = 'wvCss'; st.textContent = css; document.head.appendChild(st); }
    const u = new URL(base); u.searchParams.set('embed', '1'); u.searchParams.set('nopolish', '1'); u.searchParams.set('view', 'window'); if (o.mood) u.searchParams.set('mood', o.mood);
    box = document.createElement('div'); box.id = 'wvBox'; box.setAttribute('role', 'dialog'); box.setAttribute('aria-label', 'The view from the window');
    frame = document.createElement('iframe'); frame.title = 'The view from the window'; frame.allow = 'autoplay'; frame.src = u.href;
    const back = document.createElement('button'); back.id = 'wvBack'; back.type = 'button'; back.textContent = 'back to the room (Esc)'; back.addEventListener('click', close);
    box.append(frame, back); document.body.appendChild(box); onClose = o.onClose || null; prevFocus = document.activeElement;
    requestAnimationFrame(() => box && box.classList.add('on')); frame.addEventListener('load', () => { try { frame.contentWindow.focus(); } catch (e) {} });
  }
  function close() {
    if (!box) return; const b = box, cb = onClose; box = frame = onClose = null; b.classList.remove('on');
    setTimeout(() => b.remove(), 450); try { window.focus(); if (prevFocus && prevFocus.focus) prevFocus.focus(); } catch (e) {}
    if (cb) cb();
  }
  addEventListener('message', e => { if (box && e.source === frame.contentWindow && e.data && e.data.type === 'window-view:close') close(); });
  addEventListener('keydown', e => { if (box && e.code === 'Escape') { e.stopPropagation(); close(); } }, true);
  window.WindowView = { open, close, isOpen };
})();
