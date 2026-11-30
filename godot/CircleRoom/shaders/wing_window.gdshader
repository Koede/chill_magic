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
vec3 sky(vec3 d){
  float y = d.y; float az = atan(d.x, abs(d.z));
  vec3 zen = mix(vec3(.05,.075,.12), vec3(.30,.38,.56), uGold), hor = mix(vec3(.19,.25,.30), vec3(1.05,.64,.34), uGold);
  float cl = fbm(vec2(az*2.6+TIME*.006, y*7.+TIME*.004));
  vec3 col = mix(hor, zen, pow(clamp(y*1.7+.04,0.,1.),.45)); col *= .6+.7*cl;
  col += uFlash*vec3(.75,.85,1.)*(.35+cl);
  { vec3 sd = normalize(vec3(-.35,.07,1.)); float sa = max(dot(normalize(vec3(d.x,d.y,abs(d.z))), sd), 0.);
    col += uGold*(vec3(1.,.78,.45)*pow(sa,90.)*2.2 + vec3(1.,.55,.25)*pow(sa,6.)*.45); }
  if(uSea > .5){
    if(y < 0.){ float k = clamp(-y*5.,0.,1.); vec3 sea = mix(hor*.5, vec3(.012,.026,.03)+zen*.25, pow(k,.4));
      float wv = vnoise(vec2(az*60., 3./(-y+.03)+TIME*.6)); col = sea*(.8+.4*wv) + uFlash*vec3(.2,.25,.3)*wv; }
    float st = max(.07*(1.-pow(abs((az+.2)/.05),2.2)), .1*(1.-pow(abs((az-.3)/.06),2.6)));
    if(y > -.01 && y < st) col = mix(col, vec3(.02,.025,.03)+hor*.08, .9);
    vec3 ld = normalize(vec3(.55,.05,1.)); float la = acos(clamp(dot(vec3(d.x,d.y,abs(d.z)),ld),-1.,1.));
    float sweep = pow(.5+.5*cos(TIME*.55), 24.);
    col += vec3(1.,.9,.7)*(exp(-la*220.)*(.35+2.2*sweep) + exp(-la*14.)*sweep*.22);
  } else {
    float firs = .02 + .16*pow(abs(fract(az*9.+.3)-.5)*2., 1.6)*(.6+.5*vnoise(vec2(az*20.,1.))) + .05*vnoise(vec2(az*70.,2.));
    if(y < firs) col = mix(vec3(.006,.012,.01)+hor*.04, vec3(.07,.045,.03), uGold) + uFlash*.06;
    if(y < -.05) col = vec3(.004,.008,.006);
  }
  vec3 fog = mix(hor, zen, .35)*1.1 + uFlash*.3;
  col = mix(col, fog, exp(-abs(y)*9.)*(.25+.45*uRain));
  float fall = vnoise(vec2(az*240.+y*12., y*9.+TIME*7.));
  col += pow(fall,9.)*uRain*.06*(1.+3.*uFlash);
  return col;
}
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
  vec3 dir = normalize(world - CAMERA_POSITION_WORLD);
  float t = TIME; vec2 uv = vec2(UV.x, 1.0 - UV.y) * uSize;
  vec3 a = beads(uv, t, 22., .18+.5*uRain);
  vec3 b = beads(uv+3.7, t, 48., .15+.45*uRain);
  vec3 c = runs(uv, t, 9., .08+.42*uRain*uRain+.1*uRain);
  vec3 e = runs(uv+11.3, t*1.35, 15., .32*uRain);
  vec2 off = a.xy*.9 + b.xy*.6 + c.xy + e.xy*.8;
  float m = clamp(a.z + b.z*.7 + c.z + e.z, 0., 1.);
  vec3 dd = normalize(dir - (uT*off.x + vec3(0.,1.,0.)*off.y)*.55);
  vec3 col = sky(dd);
  col = mix(col, sky(normalize(dir+uT*.04)), (.12+.2*uRain)*(1.-m));
  col *= 1.-.25*m*ss(.2,1.,length(off));
  col += vec3(1.,.62,.28)*uWarm*m*(.05+.22*max(off.y,0.));
  col += (h21(FRAGCOORD.xy+t)-.5)*.012;
  ALBEDO = max(col, vec3(0.0)) * 1.3;
}
