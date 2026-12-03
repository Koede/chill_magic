// The far coast painted round the lake (drawPanorama in web/tower/kit.js), worked out here on the same 4096 x 1024 canvas:
// sky, stars, moon or low sun, cloud, the wooded north shore, headlands, sea stacks and the castle across the water.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// as painted on the canvas (sRGB)
uniform vec3 sky0;
uniform vec3 sky1;
uniform vec3 sea0;
uniform vec3 sea1;
uniform vec3 cliff;
uniform float stars = 0.0;
uniform float moon = 0.0;
uniform float sun_disc = 0.0;
uniform float cloud = 0.85;
uniform float lamp = 1.0;
varying vec3 local;
const float W = 4096.0, H = 1024.0, HZ = 573.44, PX = 11.3778;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float u(float deg) { return deg * PX; }
float wrapx(float x) { return mod(x + W * 0.5, W) - W * 0.5; }
float cover(float d) { return clamp(0.5 - d, 0.0, 1.0); }
float rect(vec2 p, float x0, float x1, float y0, float y1) { return step(x0, p.x) * step(p.x, x1) * step(y0, p.y) * step(p.y, y1); }
float tri(vec2 p, float cx, float half_w, float top, float base) { float k = (p.y - top) / (base - top); return step(0.0, k) * step(k, 1.0) * step(abs(p.x - cx), half_w * k + 0.5); }
float mound(float dx, float left, float right, float crown) {
	if (dx < -left || dx > right) return 10000.0;
	float t = dx < 0.0 ? -dx / left : dx / right;
	return mix(crown, HZ + 4.0, t * t);
}
void vertex() { local = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	// degrees along the canvas: the web room turns its painted cylinder so that this is the bearing plus a quarter turn
	float az = mod(degrees(atan(local.z, local.x)) + 90.0, 360.0);
	vec2 p = vec2(az * PX, (63.2 - local.y) / 120.0 * H);
	vec3 col = p.y < HZ ? mix(sky0, sky1, clamp(p.y / HZ, 0.0, 1.0)) : mix(sea1, sea0, clamp((p.y - HZ) / (H - HZ), 0.0, 1.0));
	if (stars > 0.0 && p.y < HZ * 0.9) {
		vec2 id = floor(p / 48.0), at = (id + 0.1 + 0.8 * vec2(h(id), h(id + 3.7))) * 48.0;
		float s = mix(0.8, 2.4, h(id + 9.1));
		col = mix(col, vec3(1.0, 0.95, 0.9), cover(length(p - at) - s * 0.7) * mix(0.3, 1.0, h(id + 5.3)) * stars);
	}
	vec2 mp = vec2(wrapx(p.x - u(70.0)), p.y - H * 0.2);
	col = mix(col, vec3(1.0, 0.957, 0.839), moon * max(cover(length(mp) - 26.0), 0.35 * clamp(1.0 - (length(mp) - 20.0) / 120.0, 0.0, 1.0)));
	if (sun_disc > 0.0) {
		float d = clamp((length(vec2(wrapx(p.x - u(95.0)), p.y - (HZ - 60.0))) - 10.0) / 410.0, 0.0, 1.0);
		vec4 g = d < 0.12 ? mix(vec4(1.0, 0.863, 0.588, 1.0), vec4(1.0, 0.745, 0.431, 0.9), d / 0.12) : mix(vec4(1.0, 0.745, 0.431, 0.9), vec4(1.0, 0.588, 0.353, 0.0), (d - 0.12) / 0.88);
		col = mix(col, g.rgb, g.a * sun_disc);
	}
	vec3 cc = mix(vec3(0.863, 0.882, 0.922), vec3(1.0, 0.824, 0.745), sun_disc);
	for (int i = 0; i < 60; i++) {
		vec2 s = vec2(float(i), 91.0);
		vec2 c = vec2(h(s) * W, mix(0.08, 0.45, h(s + 1.3)) * HZ), rad = vec2(mix(120.0, 380.0, h(s + 2.1)), mix(14.0, 40.0, h(s + 4.4)));
		vec2 q = vec2(wrapx(p.x - c.x), p.y - c.y) / rad;
		col = mix(col, cc, smoothstep(1.05, 0.95, length(q)) * cloud * mix(0.05, 0.18, h(s + 7.7)));
	}
	// light paths on the water
	if (p.y > HZ) {
		col = mix(col, vec3(1.0, 0.957, 0.839), moon * 0.28 * clamp(1.0 - abs(wrapx(p.x - u(70.0))) / 90.0, 0.0, 1.0));
		col = mix(col, vec3(1.0, 0.784, 0.471), sun_disc * 0.5 * clamp(1.0 - abs(wrapx(p.x - u(95.0))) / 260.0, 0.0, 1.0));
	}
	// the coast round the north side, and the headland coming in from the east
	float A = az < 20.0 ? az + 360.0 : az;
	float top = 10000.0;
	if (A >= 160.0) top = HZ - 40.0 - sin(A * 0.13) * 22.0 - sin(A * 0.41) * 10.0 - (A > 200.0 && A < 340.0 ? 40.0 : 0.0);
	if (az <= 22.0) top = min(top, HZ - 40.0 + az * 1.2);
	float land = step(top, p.y);
	// a ragged conifer skyline on it
	if (top < 9000.0) {
		float cell = floor(p.x / 8.0), th = mix(10.0, 30.0, h(vec2(cell, 29.0)));
		land = max(land, tri(p, (cell + 0.5) * 8.0, 4.5, top - th, top + 3.0));
	}
	// the lighthouse's headland and the sea stacks
	land = max(land, step(mound(wrapx(p.x - u(118.0)), 260.0, 200.0, HZ - 46.0), p.y) * step(p.y, HZ + 4.0));
	for (int i = 0; i < 3; i++) {
		vec2 s = i == 0 ? vec2(150.0, 46.0) : (i == 1 ? vec2(162.0, 30.0) : vec2(74.0, 26.0));
		float dx = p.x - u(s.x), k = min(clamp((dx + 18.0) / 8.0, 0.0, 1.0), clamp((16.0 - dx) / 10.0, 0.0, 1.0));
		float y = HZ + 4.0 - (s.y + 4.0 - 6.0 * clamp((dx + 10.0) / 16.0, 0.0, 1.0)) * k;
		land = max(land, step(-18.0, dx) * step(dx, 16.0) * step(y, p.y) * step(p.y, HZ + 4.0));
	}
	col = mix(col, cliff, land);
	// the castle on the far shore, hazed by the distance, a few windows lit
	float dx = p.x - u(140.0), by = HZ + 2.0;
	vec2 q = vec2(dx, p.y);
	float castle = step(mound(dx, 190.0, 170.0, by - 30.0), p.y) * step(p.y, by);
	castle = max(castle, rect(q, -54.0, -34.0, by - 70.0, by));
	castle = max(castle, rect(q, -33.0, -7.0, by - 92.0, by));
	castle = max(castle, rect(q, -14.0, 26.0, by - 78.0, by));
	castle = max(castle, rect(q, 19.0, 41.0, by - 104.0, by));
	castle = max(castle, rect(q, 37.0, 55.0, by - 66.0, by));
	castle = max(castle, tri(q, -44.0, 12.0, by - 88.0, by - 70.0));
	castle = max(castle, tri(q, 30.0, 13.0, by - 122.0, by - 104.0));
	if (mod(dx + 50.0, 8.0) < 4.0) castle = max(castle, rect(q, -50.0, 54.0, by - 88.0, by - 84.0));
	col = mix(col, cliff, castle);
	float haze = smoothstep(200.0, 150.0, abs(dx)) * smoothstep(by - 175.0, by - 115.0, p.y) * smoothstep(by + 14.0, by + 2.0, p.y);
	col = mix(col, sky1, 0.38 * haze);
	float lit = max(max(rect(q, -21.0, -18.0, by - 90.0, by - 85.0), rect(q, 5.0, 8.0, by - 86.0, by - 81.0)), max(rect(q, 29.0, 32.0, by - 110.0, by - 105.0), rect(q, -45.0, -42.0, by - 82.0, by - 77.0)));
	col = mix(col, vec3(1.0, 0.812, 0.478), lit * (lamp > 0.6 ? 0.95 : 0.3));
	// cottage lights along the north shore
	for (int i = 0; i < 14; i++) {
		vec2 s = vec2(float(i), 5.0), c = vec2(u(mix(200.0, 340.0, h(s))), HZ - mix(30.0, 80.0, h(s + 2.2)));
		col = mix(col, vec3(1.0, 0.812, 0.478), rect(p, c.x, c.x + 3.0, c.y, c.y + 3.0) * (lamp > 0.6 ? 0.95 : 0.25));
	}
	ALBEDO = pow(col, vec3(2.2));
}
