// The library's tall windows: rain on the glass and the forest beyond, translated from WIN_FS in web/library/index.html.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec2 uSize = vec2(0.5);
uniform vec3 uT = vec3(1.0, 0.0, 0.0);
uniform float uRain = 0.6;
uniform float uFlash = 0.0;
uniform float uWarm = 0.55;
uniform float uSea = 0.0;
uniform float uGold = 0.0;
// broad daylight (0 night, 1 midday): a blue sky with white cloud, a bright sea and green trees. Rooms with no moods of
// their own follow the castle's clock with it (scripts/window_sky.gd); uGold is then the sunrise and sunset glow only
uniform float uDay = 0.0;
uniform float uLight = 1.0;     // how bright the outdoors is to an eye used to the room: glaring by day, nearly nothing by night (window_sky.gd)
uniform float uSnow = 0.0;      // snow lying on the forest in winter (scripts/weather_room.gd)
uniform float uFlakes = 0.0;    // and falling
// the halls' windows (wing.gd _hall_windows): each looks out whichever way its wall faces, so the pane is mirrored onto
// the +z view the sky and forest are drawn for (uMirror), turned a quarter when the pane is in an east or west wall (uSide),
// and forest is forced on (uForest) where the wall faces the trees
uniform float uMirror = 0.0;
uniform float uSide = 0.0;
uniform float uForest = 0.0;
uniform float uNoForest = 0.0;   // a pane with open sea beyond it however it faces (the boathouse's sea doors)
// from the world into the room's own measures: the library's windows seen from the tower hallway (castle_run_library.gd)
uniform mat4 to_room = mat4(1.0);
varying vec3 world;
float ss(float a, float b, float x){ float t = clamp((x-a)/(b-a), 0., 1.); return t*t*(3.-2.*t); }
float h11(float n){ return fract(sin(n*91.345)*47453.5453); }
float h21(vec2 p){ p = fract(p*vec2(123.34,456.21)); p += dot(p,p+45.32); return fract(p.x*p.y); }
float vnoise(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
  return mix(mix(h21(i),h21(i+vec2(1,0)),f.x), mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x), f.y); }
float fbm(vec2 p){ float a=.5, s=0.; for(int i=0;i<4;i++){ s+=a*vnoise(p); p=p*2.03+7.1; a*=.5; } return s; }
vec3 beads(vec2 uv, float t, float sc, float dens){
  vec2 g = uv*sc; vec2 id = floor(g); vec2 f = fract(g)-.5;
  float n = h21(id+sc); if(n > dens) return vec3(0.);
  vec2 c = (vec2(h21(id+3.1), h21(id+7.7))-.5)*.6;
  float life = fract(t*.035*(.5+n)+n*13.);
  float rad = (.07+.2*h21(id+1.7))*ss(0.,.1,life)*ss(1.,.85,life);
  vec2 dp = f-c; float m = ss(rad, rad*.35, length(dp));
  return vec3(dp/max(rad,.001)*m, m);
}
vec3 runs(vec2 uv, float t, float sc, float dens){
  vec2 g = uv*vec2(sc, sc*.22);
  float col = floor(g.x); float r = h11(col*7.13+sc);
  g.y += t*(.22+.55*r) + r*17.;
  vec2 id = floor(g); vec2 f = fract(g)-.5;
  float n = h21(id+sc*3.1); if(n > dens) return vec3(0.);
  float x = f.x - (n-.5)*.45 - sin(uv.y*11.+n*6.28)*.13;
  float hy = -.3 + .15*sin(t*(.6+n)+n*30.);
  vec2 dp = vec2(x, (f.y-hy)/.22);
  float rad = .13+.09*n;
  float head = ss(rad, rad*.3, length(dp*vec2(1.,.75)));
  float up = f.y-hy;
  float trail = ss(rad*.55, 0., abs(x))*ss(0.,.03,up)*ss(.8,.0,up);
  trail *= .55+.45*sin(up*60.+n*9.);
  float m = max(head, trail*.6);
  return vec3(dp/rad*head + vec2(x/rad,0.)*trail*.6, m);
}
vec3 sw(vec3 v){
  if(uMirror < .5) return v;
  return uSide > .5 ? vec3(v.z, v.y, abs(v.x)) : vec3(v.x, v.y, abs(v.z));
}
vec3 sky(vec3 d){
  float y = d.y; float az = atan(d.x, abs(d.z));
  vec3 zen = mix(vec3(.05,.075,.12), vec3(.30,.38,.56), uGold), hor = mix(vec3(.19,.25,.30), vec3(1.05,.64,.34), uGold);
  // by day: a deep blue overhead paling to a hazy white-blue at the horizon; rain greys it
  vec3 dzen = mix(vec3(.10,.28,.68), vec3(.42,.46,.50), uRain*.8), dhor = mix(vec3(.55,.73,.93), vec3(.62,.64,.66), uRain*.8);
  float dk = uDay*(1.-.6*uGold);
  zen = mix(zen, dzen, dk); hor = mix(hor, dhor, dk);
  float cl = fbm(vec2(az*2.6+TIME*.006, y*7.+TIME*.004));
  vec3 col = mix(hor, zen, pow(clamp(y*1.7+.04,0.,1.),.45));
  // at night and dusk the clouds are shade on the sky; by day they are white, lit on top and grey underneath
  vec3 dimmed = col*(.6+.7*cl);
  float puff = ss(.46, .74, cl + .15*uRain);
  vec3 white = mix(vec3(.78,.80,.84), vec3(.97,.97,.96), ss(.5,.9,cl)) * mix(1., .72, uRain);
  col = mix(dimmed, mix(col, white, puff*(.85+.15*uRain)), dk);
  col += uFlash*vec3(.75,.85,1.)*(.35+cl);
  { vec3 sd = normalize(vec3(-.35,.07,1.)); float sa = max(dot(normalize(vec3(d.x,d.y,abs(d.z))), sd), 0.);
    col += uGold*(vec3(1.,.78,.45)*pow(sa,90.)*2.2 + vec3(1.,.55,.25)*pow(sa,6.)*.45); }
  { vec3 sd = normalize(vec3(.25,.75,1.)); float sa = max(dot(normalize(vec3(d.x,d.y,abs(d.z))), sd), 0.);
    col += dk*(1.-uRain)*(vec3(1.,.97,.9)*pow(sa,40.)*.6 + vec3(.9,.9,.85)*pow(sa,4.)*.12); }      // the high sun's glare, from above the frame
  if(uSea > .5){
    if(y < 0.){ float k = clamp(-y*5.,0.,1.); vec3 sea = mix(hor*.5, vec3(.012,.026,.03)+zen*.25, pow(k,.4));
      vec3 dsea = mix(hor*.62, mix(vec3(.05,.20,.28), vec3(.16,.20,.22), uRain*.8), pow(k,.35));
      sea = mix(sea, dsea, dk);
      float wv = vnoise(vec2(az*60., 3./(-y+.03)+TIME*.6)); col = sea*(.8+.4*wv) + uFlash*vec3(.2,.25,.3)*wv;
      // the sun on the water: glints that come and go on the wave tops, thickest under the sun
      float gl = pow(vnoise(vec2(az*420., 14./(-y+.02)+TIME*1.7)), 14.)*(1.-k*.6);
      col += dk*(1.-uRain)*vec3(1.,.97,.9)*gl*3.0; }
    float st = max(.07*(1.-pow(abs((az+.2)/.05),2.2)), .1*(1.-pow(abs((az-.3)/.06),2.6)));
    if(y > -.01 && y < st) col = mix(col, mix(vec3(.02,.025,.03)+hor*.08, hor*.62 + vec3(-.08,-.05,-.03), dk), .9);
    vec3 ld = normalize(vec3(.55,.05,1.)); float la = acos(clamp(dot(vec3(d.x,d.y,abs(d.z)),ld),-1.,1.));
    float sweep = pow(.5+.5*cos(TIME*.55), 24.);
    col += (1.-dk)*vec3(1.,.9,.7)*(exp(-la*220.)*(.35+2.2*sweep) + exp(-la*14.)*sweep*.22);      // the lighthouse, lit only after dark
  } else {
    float firs = .02 + .16*pow(abs(fract(az*9.+.3)-.5)*2., 1.6)*(.6+.5*vnoise(vec2(az*20.,1.))) + .05*vnoise(vec2(az*70.,2.));
    if(y < firs) col = mix(mix(vec3(.006,.012,.01)+hor*.04, vec3(.07,.045,.03), uGold), vec3(.07,.11,.07)+hor*.12, dk) + uFlash*.06;
    if(y < -.05) col = mix(vec3(.004,.008,.006), vec3(.05,.07,.04), dk);
  }
  vec3 fog = mix(hor, zen, .35)*1.1 + uFlash*.3;
  col = mix(col, fog, exp(-abs(y)*9.)*(.25+.45*uRain));
  float fall = vnoise(vec2(az*240.+y*12., y*9.+TIME*7.));
  col += pow(fall,9.)*uRain*.06*(1.+3.*uFlash);
  return col;
}
// The forest a few metres off (design bible 5.1): five rows of spruce and cedar standing in planes beyond the glass, and
// ferns along the nearest, each where the ray through the pane meets its plane, so they pass each other as you walk and
// as you climb to the galleries. Only where the pane faces the forest (the great north windows).
float spruce(vec2 p, float id, float w, float far) {
  float tall = 8.5 + 8.*h11(id+3.3), wide = w*(.36+.2*h11(id+8.1));
  float y = (p.y+2.5)/tall; if(y < 0. || y > 1.) return 0.;
  float tiers = 7.+floor(5.*h11(id+1.9));
  float k = fract(y*tiers);
  float droop = mix(1., .56, k);                       // each tier is widest at its hem
  float hem = .9+.1*sin(p.x*(9.+4.*h11(id)) + id*5.);  // and its hem is uneven
  float r = wide*pow(1.-y, .85)*droop*hem;
  float edge = .03+.012*far;
  float tree = ss(edge, -edge, abs(p.x)-r) * step(.09, y);
  float trunk = ss(edge, -edge, abs(p.x)-.14*(1.-y*.5)) * step(y, .2);
  return max(tree, trunk);
}
vec3 forest(vec3 col, vec3 from, vec3 d) {
  if(uNoForest > .5 || (abs(uT.x) < .5 && uForest < .5) || d.z < .02) return col;
  vec3 hor = mix(mix(vec3(.19,.25,.30), vec3(1.05,.64,.34), uGold), mix(vec3(.72,.80,.88), vec3(.62,.64,.66), uRain*.8), uDay*(1.-.6*uGold));
  for(int i = 4; i >= 0; i--) {
    float far = float(i);
    float z = 3.2 + far*far*1.5 + far*1.4;
    vec3 p = from + d*(z/d.z);
    float w = 2.6 + far*.55;
    float sway = sin(TIME*(.7+.1*far)+p.x*.6)*.02*(.3+uRain)*max(p.y+1., 0.)*.35;
    float gap = (p.x+sway)/w + far*.37;
    float cover = 0., id0 = floor(gap);
    float shade = 0.;
    for(float c = -1.; c <= 1.; c += 1.) {
      float id = id0+c+far*57.;
      if(i == 0 && h11(id+.7) > .55) continue;          // the nearest row is open: you see between its trees
      float x = (gap-(id0+c)-.5-(h11(id)-.5)*.5)*w;
      float m = spruce(vec2(x, p.y), id, w, far);
      if(m > cover) { cover = m; shade = vnoise(vec2(x*5.+id*7., p.y*6.))*.6 + .4*ss(1.2, -1.2, x); }
    }
    // ferns and salal at the feet of the nearest rows
    if(i < 2) {
      float fx = p.x*(2.1-.5*far)+far*3.1; float fid = floor(fx); float f = fract(fx)-.5;
      float h = -1.1 + .9*h11(fid+20.*far) - abs(f)*abs(f)*2.6 + .22*abs(sin(f*26.+fid));
      float fern = ss(.05, -.05, p.y-h);
      if(fern > cover) { cover = fern; shade = .35+.5*vnoise(vec2(p.x*14., p.y*14.)); }
    }
    vec3 bark = mix(mix(vec3(.010,.022,.016), vec3(.085,.075,.030), uGold), vec3(.045,.085,.050), uDay*(1.-.6*uGold)) * (.55+1.3*shade);
    bark += uFlash*vec3(.16,.19,.24)*(.4+shade);
    bark = mix(bark, hor*.55 + vec3(.05,.06,.08), uSnow*ss(.45,.8,shade + vnoise(vec2(p.x*9., p.y*3.))*.35)*.8);
    vec3 mist = hor*mix(.34, .42, uGold);
    float haze = clamp(.10 + far*.17 + uRain*.05*far, 0., .85);
    col = mix(col, mix(bark, mist, haze), cover*.97);
  }
  return col;
}
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
  vec3 at = (to_room * vec4(world, 1.0)).xyz;
  vec3 dir = normalize(at - (to_room * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz);
  float t = TIME; vec2 uv = vec2(UV.x, 1.0 - UV.y) * uSize;
  vec3 a = beads(uv, t, 22., .18+.5*uRain);
  vec3 b = beads(uv+3.7, t, 48., .15+.45*uRain);
  vec3 c = runs(uv, t, 9., .08+.42*uRain*uRain+.1*uRain);
  vec3 e = runs(uv+11.3, t*1.35, 15., .32*uRain);
  vec2 off = a.xy*.9 + b.xy*.6 + c.xy + e.xy*.8;
  float m = clamp(a.z + b.z*.7 + c.z + e.z, 0., 1.);
  vec3 dd = normalize(dir - (uT*off.x + vec3(0.,1.,0.)*off.y)*.55);
  vec3 col = forest(sky(sw(dd)), sw(at), sw(dd));
  vec3 d2 = normalize(dir+uT*.04);
  col = mix(col, forest(sky(sw(d2)), sw(at), sw(d2)), (.12+.2*uRain)*(1.-m));
  if(uFlakes > .01) {
    float az = atan(dd.x, abs(dd.z));
    for(int i = 0; i < 3; i++) {
      float sc = 26. + float(i)*22.;
      vec2 g = vec2(az*sc + sin(t*(.4+.2*float(i)) + dd.y*6.)*.8, dd.y*sc + t*(1.1+.6*float(i)));
      float f = step(.9, h21(floor(g)+float(i)*13.)) * ss(.3, .08, length(fract(g)-.5));
      col = mix(col, vec3(.72,.75,.82)*(.35+.65*max(uGold,uDay)) + vec3(.06), f*uFlakes*(.85-.2*float(i)));
    }
  }
  col *= 1.-.25*m*ss(.2,1.,length(off));
  col += vec3(1.,.62,.28)*uWarm*m*(.05+.22*max(off.y,0.));
  col += (h21(FRAGCOORD.xy+t)-.5)*.012;
  ALBEDO = max(col, vec3(0.0)) * 1.3 * uLight;
}
