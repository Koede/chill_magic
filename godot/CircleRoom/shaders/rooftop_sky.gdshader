// The sky over Wrenhaven from its roofs: a gradient by the hour, a real moon with a little phase, the sun at dawn and
// golden hour, stars that twinkle and thin toward the horizon, a band of galaxy, drifting cloud that dims them, and
// the flash of lightning. Set by scripts/rooftops.gd.
shader_type sky;
uniform vec3 zen : source_color = vec3(0.02, 0.03, 0.09);
uniform vec3 hor : source_color = vec3(0.09, 0.12, 0.24);
uniform vec3 under : source_color = vec3(0.02, 0.03, 0.06);
uniform vec3 moon_dir = vec3(-0.8, 0.45, -0.35);
uniform vec3 sun_dir = vec3(0.7, 0.05, 0.1);
uniform vec3 sun_col : source_color = vec3(1.0, 0.7, 0.45);
uniform float moon_i = 1.0;
uniform float sun_i = 0.0;
uniform float stars = 1.0;
uniform float cloud = 0.2;
uniform vec3 cloud_col : source_color = vec3(0.12, 0.14, 0.22);
uniform float flash = 0.0;
uniform float shoot = 0.0;               // a shooting star: 0 none, 0..1 along its streak
uniform vec3 shoot_from = vec3(0.3, 0.7, 0.2);
uniform vec3 shoot_to = vec3(0.6, 0.55, -0.2);
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float h31(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 5; i++) { s += a * vn(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }
void sky() {
	vec3 d = normalize(EYEDIR);
	float y = d.y;
	vec3 c = mix(hor, zen, pow(clamp(y, 0.0, 1.0), 0.42));
	c = mix(c, under, smoothstep(0.0, -0.25, y) * 0.0 + clamp(-y * 5.0, 0.0, 1.0));
	vec3 md = normalize(moon_dir);
	vec3 sd = normalize(sun_dir);
	float mu = max(dot(d, md), 0.0);
	float su = max(dot(d, sd), 0.0);
	// the sun: a glow that lies along the horizon, and a disc
	c += sun_col * sun_i * (pow(su, 5.0) * 0.28 + pow(su, 60.0) * 0.5 + smoothstep(0.99955, 0.99985, su) * 9.0);
	c += sun_col * sun_i * 0.22 * exp(-abs(y) * 9.0) * pow(su, 2.0);
	float cl = 0.0;
	if (y > -0.02) {
		vec2 q = d.xz / (y + 0.22) * 1.1 + vec2(TIME * 0.006, 0.0);
		float f = fbm(q * 1.4);
		cl = smoothstep(0.42, 0.78, f + cloud * 0.55 - 0.18) * smoothstep(-0.02, 0.16, y) * clamp(cloud * 1.7 + 0.12, 0.0, 1.0);
	}
	if (!AT_CUBEMAP_PASS) {
		// stars, and the galaxy's band
		float vis = stars * (1.0 - cl) * smoothstep(0.0, 0.18, y);
		if (vis > 0.01) {
			vec3 g = d * 240.0;
			vec3 cell = floor(g);
			float r = h31(cell);
			vec3 fp = fract(g) - 0.5;
			float star = step(0.9935, r) * smoothstep(0.35, 0.0, length(fp));
			float tw = 0.65 + 0.35 * sin(TIME * (1.0 + r * 4.0) + r * 80.0);
			vec3 sc = mix(vec3(0.75, 0.82, 1.0), vec3(1.0, 0.9, 0.75), h31(cell + 3.0));
			c += sc * star * tw * 1.6 * vis;
			vec3 gp = d * 60.0;
			float band = exp(-pow(dot(d, normalize(vec3(0.2, 0.55, 0.8))) * 4.2, 2.0));
			c += vec3(0.07, 0.08, 0.12) * band * (0.5 + fbm(vec2(gp.x + gp.z, gp.y) * 1.3)) * vis * 0.9;
		}
	}
	// the moon: a disc with its dark side a little lit, and a halo
	float md_ = acos(clamp(mu, -1.0, 1.0));
	float disc = smoothstep(0.0215, 0.0195, md_);
	vec3 side = normalize(cross(md, vec3(0.0, 1.0, 0.0)));
	float lit = smoothstep(-0.006, 0.012, dot(d - md, side) + 0.006);      // a thick crescent, lit from the sun's side
	vec3 mc = vec3(0.92, 0.94, 1.0) * (0.45 + 0.75 * lit) * (0.85 + 0.15 * vn(vec2(dot(d, side), d.y) * 300.0));
	c = mix(c, mc * 2.2, disc * moon_i);
	c += vec3(0.5, 0.6, 0.9) * moon_i * (pow(mu, 40.0) * 0.12 + pow(mu, 600.0) * 0.5) * (1.0 - cl * 0.6);
	// cloud, lit by the moon or the sun from beneath
	vec3 cc = cloud_col * (1.0 + 2.5 * (pow(mu, 14.0) * moon_i + pow(su, 8.0) * sun_i * 1.3));
	cc += sun_col * sun_i * 0.35 * smoothstep(0.1, 0.0, y) ;
	c = mix(c, cc, cl * 0.92);
	// the shooting star
	if (shoot > 0.0) {
		vec3 head = normalize(mix(shoot_from, shoot_to, shoot));
		vec3 tail = normalize(mix(shoot_from, shoot_to, max(shoot - 0.14, 0.0)));
		vec3 ax = tail - head;
		float t = clamp(dot(d - head, ax) / dot(ax, ax), 0.0, 1.0);
		float dist = length(d - (head + ax * t));
		c += vec3(0.9, 0.95, 1.0) * smoothstep(0.0016, 0.0, dist) * (1.0 - t) * 3.5 * (1.0 - shoot * shoot);
	}
	c += vec3(0.55, 0.6, 0.8) * flash * (0.35 + cl * 0.9);
	COLOR = c;
}
