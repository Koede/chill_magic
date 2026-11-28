/* Loads a cozy room with the classic r128 engine (default) or the render kit (?kit=hero | ?kit=painterly).
 * <script src="../shared/cozy-boot.js" data-room="study.js"></script> */
(function () {
  const me = document.currentScript, room = me.dataset.room, q = new URLSearchParams(location.search).get('kit');
  const S = (src) => '<script src="' + src + '"><\/script>';
  const common = S('../shared/cozy-assets.js') + S('../shared/cozy-models.js') + S('../shared/prop-kit.js');
  if (!q || location.protocol === 'file:') {
    document.write(S('https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js') + S('https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/loaders/GLTFLoader.js') + common + S('../shared/cozy-core.js') + S('../shared/cozy-props.js') + S(room));
    return;
  }
  window.__KIT = q === 'painterly' ? 'painterly' : 'photoreal-hero';
  document.write('<script type="importmap">{"imports":{"three":"https://cdn.jsdelivr.net/npm/three@0.170.0/build/three.module.js","three/addons/":"https://cdn.jsdelivr.net/npm/three@0.170.0/examples/jsm/"}}<\/script>');
  document.write(common);
  document.write('<script type="module">import "../shared/cozy-kit-boot.js?room=' + room + '";<\/script>');
})();
