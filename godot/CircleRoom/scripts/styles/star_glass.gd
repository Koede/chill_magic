extends "res://scripts/style_kit.gd"
## STAR-GLASS ROUND TOWERS (style 5). The first towers were round, slim and topped with glass made from starlight.
## Look through star-glass and you see the night sky, whatever the hour.
##
##   shape    every corner is filled with curved limestone, as round as the room's own things allow: whatever stands
##            against a wall there (a window, a seat, a door, a shelf) keeps a deep embrasure cut through the round
##            wall, as a tower's windows have. The flat ceiling goes: a round drum of limestone rises above the walls
##            with a ring of lancets, and over it a tall cone of star-glass on slim ribs, with a brass boss at the top.
##            Blind lancets of star-glass stand in the walls wherever a stretch is free.
##   surface  pale limestone, deep blue glass with gold points, a polished floor inlaid with a star map
##   light    the glass shows the night sky by the way you LOOK, not by where the glass is: walk, and the stars stay
##            put behind it like a real sky. Cool starlight falls from the cone and grows as night comes; the floor's
##            inlay rises with it. At night the constellations come and go in the glass by themselves.
##   play     brass stars are set in the floor. Stand on one and its constellation is drawn in the sky behind the
##            glass (look up), with a glass note; each has its own. E at a lancet: look through.

const SLUG := "star-glass"
const MAX_DEPTH := 0.8        # the deepest embrasure a round wall may have
const MIN_R := 0.7            # a corner rounded less than this is left square
const SEG := 48               # round the drum and the cone
const P_LIT := &"lit"
const P_ENERGY := &"energy"
const P_PULSE := &"pulse"

## the sky behind star-glass: stars by the direction you look in (so it lies at any distance behind the pane), a pale
## band of far stars, a soft horizon, and one constellation drawn in gold when it is lit
const SKY := """shader_type spatial;
render_mode cull_disabled;
uniform vec3 deep : source_color = vec3(0.035, 0.06, 0.17);
uniform vec3 gold : source_color = vec3(1.0, 0.82, 0.48);
uniform float energy = 1.0;
uniform float sheen = 0.25;
uniform float lit = 0.0;
uniform vec3 c_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 c_ex = vec3(1.0, 0.0, 0.0);
uniform vec3 c_ey = vec3(0.0, 0.0, 1.0);
uniform vec2 c_pts[8];
uniform vec2 c_sa[8];
uniform vec2 c_sb[8];
uniform int c_np = 0;
uniform int c_ns = 0;
#include "res://shaders/magic_common.gdshaderinc"
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float h31(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}
float layer(vec3 d, float n, float size, out float id) {
	vec3 p = d * n;
	vec3 c = floor(p);
	id = h31(c);
	vec3 o = vec3(h31(c + 1.7), h31(c + 5.3), h31(c + 9.1)) * 0.5 + 0.25;
	// a point seen through a lens: a pin with a faint skirt, never finer than a pixel (then it dims, and does not wink out)
	float w = size * (0.16 + 0.2 * id * id);
	float pix = length(fwidth(d)) * n * 0.55;
	float see = max(w, pix);
	float r = length(fract(p) - o) / see;
	float mag = 0.25 + 1.6 * pow(max(id - 0.5, 0.0) * 2.0, 4.0);
	return (exp(-r * r) + 0.1 * exp(-r * 0.9) * smoothstep(0.24, 0.1, r * see)) * mag * min(1.0, w * w / (see * see) * 2.5) * step(0.5, id);
}
void fragment() {
	vec3 d = normalize(wp - CAMERA_POSITION_WORLD);
	float up = d.y;
	vec3 col = mix(deep * 1.7 + vec3(0.012, 0.02, 0.035), deep, smoothstep(-0.05, 0.7, up));
	float band = smoothstep(0.4, 0.0, abs(dot(d, normalize(vec3(0.5, 0.45, -0.74)))));
	// the long river of stars, with its dark lanes and its warm heart
	float cloud = mfbm3(d * 5.0);
	float lanes = smoothstep(0.42, 0.62, mfbm3(d * 9.0 + cloud * 2.0));
	col += mix(vec3(0.05, 0.065, 0.13), vec3(0.13, 0.1, 0.1), band * cloud) * band * band * (0.25 + 1.1 * cloud) * (1.0 - 0.6 * lanes) * 2.4;
	float id;
	float s1 = layer(d, 34.0, 0.12, id);
	float tw = 0.7 + 0.3 * sin(TIME * (0.8 + 2.5 * id) + id * 40.0);
	float id2;
	float s2 = layer(d, 15.0, 0.1, id2);
	vec3 sc = mix(mix(gold, vec3(1.0, 0.95, 0.88), 0.5), vec3(0.72, 0.83, 1.0), fract(id * 17.3));      // from ember to ice, as real stars are
	vec3 stars = sc * (s1 * tw * 1.3) + mix(gold, vec3(1.0), 0.3) * s2 * 1.3 * (0.75 + 0.25 * sin(TIME * 1.3 + id2 * 30.0));
	float id3;      // and the faint ones past counting, thick along the river
	stars += vec3(0.8, 0.88, 1.0) * layer(d, 71.0, 0.16, id3) * (0.16 + 1.1 * band * band * (1.0 - 0.7 * lanes));
	float below = smoothstep(0.02, -0.07, up);
	col = mix(col, vec3(0.022, 0.036, 0.075), below);
	stars *= 1.0 - below;
	col += vec3(0.04, 0.06, 0.11) * smoothstep(0.14, 0.0, abs(up)) * (1.0 - 0.5 * below);
	float cz = dot(d, c_dir);
	float line = 0.0;
	float pt = 0.0;
	if (lit > 0.002 && cz > 0.55) {
		vec2 q = vec2(dot(d, c_ex), dot(d, c_ey)) / cz;
		for (int i = 0; i < 8; i++) {
			if (i < c_ns) {
				vec2 pa = q - c_sa[i];
				vec2 ba = c_sb[i] - c_sa[i];
				float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.00001), 0.0, 1.0);
				line = max(line, smoothstep(0.0055, 0.0015, length(pa - ba * h)));
			}
			if (i < c_np) {
				float dd = length(q - c_pts[i]);
				pt = max(pt, max(smoothstep(0.016, 0.005, dd), 0.12 * smoothstep(0.04, 0.0, dd)));
			}
		}
	}
	vec3 em = col + stars + gold * (line * 0.5 + pt * 1.2) * lit;
	float fr = pow(1.0 - abs(dot(NORMAL, VIEW)), 4.0);
	ALBEDO = deep * 0.7;
	ROUGHNESS = 0.5;
	SPECULAR = 0.25;
	EMISSION = em * energy + vec3(0.2, 0.3, 0.55) * fr * sheen;
}
"""

## the constellations: stars as (x right, y up) about their middle, and the lines between them
const FIGURES := [
	{"name": "the Kettle", "hz": 523.25,
		"line": "Look up: you have woken the Kettle. It pours over the castle every night and never spills.",
		"pts": [[-0.8, -0.5], [0.5, -0.5], [0.7, 0.15], [-0.6, 0.25], [1.25, 0.6], [0.0, 0.85]],
		"segs": [[0, 1], [1, 2], [2, 3], [3, 0], [2, 4], [3, 5], [5, 2]]},
	{"name": "the Wren", "hz": 659.26,
		"line": "Look up: the Wren. Seven small stars, and the first one the founders ever wished on.",
		"pts": [[-1.2, 0.35], [-0.75, 0.4], [0.0, 0.1], [0.45, 0.0], [0.9, 0.85], [-0.2, -0.45], [-0.1, -0.95]],
		"segs": [[0, 1], [1, 2], [2, 3], [3, 4], [1, 5], [5, 3], [5, 6]]},
	{"name": "the Sleeping Cat", "hz": 783.99,
		"line": "Look up: the Sleeping Cat. It only stretches when nobody is counting its stars.",
		"pts": [[-0.8, 0.05], [-0.95, 0.45], [-0.55, 0.55], [-0.2, 0.35], [0.7, 0.3], [1.0, -0.35], [0.2, -0.55], [-0.5, -0.35]],
		"segs": [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 7], [7, 0]]}]
const FIG_SCALE := 0.19      # how big a figure is in the sky

static var _sky_shader: Shader

var _glass: ShaderMaterial      # the lancets
var _roof: ShaderMaterial       # the cone
var _brass: StandardMaterial3D
var _iron: StandardMaterial3D
var _st := {}                   # mesh builders by key
var _obs: Array[AABB] = []      # the room's own things, in the room's space
var _obs_top := PackedFloat32Array()      # how high an embrasure for each must be (0 = its own height)
var _flats: Array[AABB] = []    # rugs
var _corners := []              # the four corners as rounded: {r, c, a, b, niches}
var _ctr := Vector3.ZERO
var _drum := 1.2
var _cone := 2.6
var _built := false
var _low := []                  # lancets you can walk up to: [centre, facing]
var _floor_stars := []          # {at, node, mat, fig, dir}
var _on := -1                   # the floor star you stand on
var _fig := -1                  # the figure in the glass now
var _lit := 0.0
var _want := 0.0
var _hold := 0.0
var _t := 0.0
var _night := 0.0
var _night_t := 0.0
var _auto_t := 6.0
var _auto_i := 0
var _chime_t := -1.0
var _chime_hz := 440.0
var _said := {}
var _sky_l: OmniLight3D
var _star_l: OmniLight3D
var _floor_m: ShaderMaterial
var _looks := 0
var _env: Environment
var _exp_base := 1.0             # the room's own exposure, and what this kit last wrote over it
var _exp_wrote := -1.0
var _w := 6.0                   # the room between its walls (the walk grid, which the kit's W and D come from, runs a
var _d := 6.0                   # cell past them)

# ------------------------------------------------------------------ the sky behind the glass

static func sky(energy := 1.0, sheen := 0.25) -> ShaderMaterial:
	if _sky_shader == null:
		_sky_shader = Shader.new()
		_sky_shader.code = SKY
	var m := ShaderMaterial.new()
	m.shader = _sky_shader
	m.set_shader_parameter("energy", energy)
	m.set_shader_parameter("sheen", sheen)
	var a: Dictionary = Style.spec(SLUG)
	if a.get("accent") is Array:
		m.set_shader_parameter("gold", Style.col(a.accent))
	return m

static func _metal(c: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = 0.5
	return m

# ------------------------------------------------------------------ the three calls

func shape() -> void:
	_glass = sky(1.0, 0.2)
	_roof = sky(0.85, 0.14)
	_brass = _metal(Color(0.86, 0.66, 0.3), 0.36, 0.75)
	_brass.emission_enabled = true
	_brass.emission = Color(1.0, 0.78, 0.4)
	_brass.emission_energy_multiplier = 0.06
	_brass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_iron = _metal(Style.col(s.frame.rgb) * 0.8, 0.45, 0.45)
	_w = W
	_d = D
	var size = Castle.room(room.id).get("size")
	if not hero and size is Array and size.size() >= 3:
		_w = minf(_w, float(size[0]))
		_d = minf(_d, float(size[2]))
	_ctr = o + Vector3(_w * 0.5, 0.0, _d * 0.5)
	_drum = clampf(0.4 * minf(_w, _d), 1.5, 2.2)
	_cone = clampf(0.6 * minf(_w, _d), 2.2, 3.6)
	_gather()
	if not hero:
		for k in ["stone", "over", "roof", "pane", "frame"]:
			var t := SurfaceTool.new()
			t.begin(Mesh.PRIMITIVE_TRIANGLES)
			_st[k] = [t, 0]
		_round()
		if room.get_child_count() > 0:      # the skirting ran across the doorways, and stopped short at the round walls
			for n in room.get_child(0).find_children("skirt*", "MeshInstance3D", true, false):
				n.visible = false
		_wall_lancets()
		if not court:
			_ceiling()
		_commit("stone", mat("wall"), true)
		_commit("over", mat("wall"), false)
		_commit("roof", _roof, false)
		_commit("pane", _glass, false)
		_commit("frame", mat("frame"), false)
		_built = true
	_stars()
	if Slot.has(room, "--styledebug"):
		var spots := []
		for e in _floor_stars:
			spots.append(e.at)
		print("STAR-GLASS ", room.id, " floor stars ", spots, " low lancets ", _low.size(), " meshes ", find_children("*", "MeshInstance3D", true, false).filter(func(n): return n.visible).size())

func start() -> void:
	_floor_m = mat("floor") if not hero else null
	if _floor_m != null:
		wake(_floor_m, 0.55, 0.9, 2.6)
	if _built and not court:
		_sky_l = lamp(_ctr + Vector3(0.0, H + _drum * 0.55, 0.0), Color(0.62, 0.74, 1.0), 0.5, maxf(_w, _d) * 0.8 + H + 1.5, false)
	if not _floor_stars.is_empty():
		_star_l = lamp(Vector3.ZERO, Color(1.0, 0.82, 0.5), 0.0, 3.2, false)
		_star_l.visible = false
	_night = night()
	if _built and room.get("env") is Environment:
		_env = room.env
	for k in mini(2, _low.size()):
		var n := Node3D.new()
		n.position = _low[k][0]
		add_child(n)
		touch("glass%d" % k, n, "look through the star-glass", _look)

func light(c: Color) -> Color:      # daylight goes blue through star-glass; the lamps keep a little of their warmth
	return c.lerp(c * st.tint, 0.8)

func tick(dt: float) -> void:
	_t += dt
	_night_t -= dt
	if _night_t <= 0.0:
		_night_t = 0.7
		_night = night()
	var p := here()
	var on := -1
	for i in _floor_stars.size():
		if p.distance_squared_to(_floor_stars[i].at) < 0.2:
			on = i
	if on != _on:
		_on = on
		if on >= 0:
			_wake_star(on)
	if _on >= 0:
		_hold = 9.0
		_want = 1.0
	elif _hold > 0.0:
		_hold -= dt
		if _hold <= 0.0:
			_want = 0.0
			_auto_t = 10.0
	elif _night > 0.5 and not _floor_stars.is_empty():      # at night the figures come and go by themselves
		_auto_t -= dt
		if _auto_t <= 0.0:
			if _want > 0.0:
				_want = 0.0
				_auto_t = 9.0
			elif _lit < 0.01:
				_auto_i = (_auto_i + 1) % _floor_stars.size()
				_show(_auto_i)
				_want = 0.5
				_auto_t = 14.0
	elif _want > 0.0 and _want < 1.0:
		_want = 0.0
	_lit = move_toward(_lit, _want, dt * (1.2 if _want > _lit else 0.5))
	var breath := 0.5 + 0.5 * sin(_t * 0.7)
	_glass.set_shader_parameter(P_LIT, _lit)
	_roof.set_shader_parameter(P_LIT, _lit)
	_glass.set_shader_parameter(P_ENERGY, 0.8 + 1.5 * _night + 0.2 * _lit)
	_roof.set_shader_parameter(P_ENERGY, 0.7 + 1.3 * _night + 0.2 * _lit)
	if _env != null:      # by night the room gives way a little to the starlight from the cone
		_env.ambient_light_energy = 1.0 - 0.4 * _night
		if absf(_env.tonemap_exposure - _exp_wrote) > 0.0005:      # the room set its exposure afresh (a mood)
			_exp_base = _env.tonemap_exposure
		_exp_wrote = _exp_base * (1.0 - 0.36 * _night)
		_env.tonemap_exposure = _exp_wrote
	if _floor_m != null:
		_floor_m.set_shader_parameter(P_PULSE, 2.0 * _night * (0.8 + 0.2 * breath) + 0.7 * _lit)
	if _sky_l != null:
		_sky_l.light_energy = (0.2 + 2.8 * _night) * (0.94 + 0.06 * breath) + 0.35 * _lit
	if _star_l != null:
		_star_l.visible = _lit > 0.02 and _fig >= 0
		_star_l.light_energy = 0.9 * _lit
	for i in _floor_stars.size():
		var e: Dictionary = _floor_stars[i]
		var m: StandardMaterial3D = e.mat
		m.emission_energy_multiplier = 0.08 + 0.25 * _night + (1.3 * _lit if i == _fig else 0.0)
	if _chime_t >= 0.0:
		_chime_t -= dt
		if _chime_t < 0.0:
			play(note("chime", _chime_hz), -17.0)

# ------------------------------------------------------------------ mesh building

func _tri(k: String, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	var e: Array = _st[k]
	var t: SurfaceTool = e[0]
	if (b - a).cross(c - a).dot(na + nb + nc) > 0.0:      # front faces are wound clockwise
		var v := b
		b = c
		c = v
		var n := nb
		nb = nc
		nc = n
	t.set_normal(na)
	t.add_vertex(a)
	t.set_normal(nb)
	t.add_vertex(b)
	t.set_normal(nc)
	t.add_vertex(c)
	e[1] += 3

func _quad(k: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3) -> void:
	_tri(k, a, b, c, na, nb, nc)
	_tri(k, a, c, d, na, nc, nd)

func _flat(k: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	_quad(k, a, b, c, d, n, n, n, n)

func _commit(k: String, m: Material, solid: bool) -> void:
	var e: Array = _st[k]
	if e[1] == 0:
		return
	var i := Castle.part(self, (e[0] as SurfaceTool).commit(), m)
	i.name = "star_" + k
	if not solid:
		i.set_meta("sight_skip", true)

## a lancet of star-glass in its frame: standing at `foot`, facing `face` (level), w wide and h high
func _lancet(foot: Vector3, face: Vector3, w: float, h: float, thick := 0.07) -> void:
	face.y = 0.0
	face = face.normalized()
	var xf := Transform3D(Basis(Vector3.UP.cross(face), Vector3.UP, face), foot)
	var pts := Style.arch_points(SLUG, w, h, 16)
	var mid: Vector3 = xf * Vector3(0.0, h * 0.45, 0.0)
	for i in pts.size() - 1:
		_tri("pane", mid, xf * Vector3(pts[i].x, pts[i].y, 0.0), xf * Vector3(pts[i + 1].x, pts[i + 1].y, 0.0), face, face, face)
	_tri("pane", mid, xf * Vector3(pts[pts.size() - 1].x, 0.0, 0.0), xf * Vector3(pts[0].x, 0.0, 0.0), face, face, face)
	var fr: Array = _st["frame"]
	(fr[0] as SurfaceTool).append_from(Style.arch_mesh(SLUG, w, h, thick, 0.1), 0, xf)
	fr[1] += 3
	# the sill
	var sx: Vector3 = xf.basis.x * (w * 0.5 + thick)
	var a := foot - sx + face * 0.07
	var b := foot + sx + face * 0.07
	var dn := Vector3(0.0, -0.06, 0.0)
	_flat("frame", a, b, b + dn, a + dn, face)
	_flat("frame", a, b, b - face * 0.1, a - face * 0.1, Vector3.UP)

# ------------------------------------------------------------------ what is in the room already

func _gather() -> void:
	var inv: Transform3D = room.global_transform.affine_inverse()
	for n in room.find_children("*", "MeshInstance3D", true, false):
		if st.is_ancestor_of(n) or n.mesh == null or not n.is_visible_in_tree():
			continue
		var nm := str(n.name)
		var skip := false
		for pre in ["n_floor", "n_wall", "n_ceiling", "skirt", "cornice", "rib", "cc", "lamp", "glow"]:
			if nm.begins_with(pre):
				skip = true
		if skip:
			continue
		var b: AABB = inv * (n.global_transform * n.mesh.get_aabb())
		if b.end.y < 0.02 or b.position.y > H - 0.05 or (b.size.x > _w * 0.8 and b.size.z > _d * 0.8):
			continue
		if b.size.y < 0.07 and b.position.y < 0.15:
			_flats.append(b)
			continue
		_obs.append(b)
		_obs_top.append(0.0)
	for d in doors():      # a door keeps its own embrasure
		if not d.has("at"):
			continue
		var at: Vector2 = d.at
		var half: float = d.wide * 0.5 + 0.3
		var along_x := absf(at.y - o.z) < 0.4 or absf(at.y - (o.z + _d)) < 0.4
		var sz := Vector3(half * 2.0, d.high, 0.24) if along_x else Vector3(0.24, d.high, half * 2.0)
		_obs.append(AABB(Vector3(at.x - sz.x * 0.5, 0.0, at.y - sz.z * 0.5), sz))
		_obs_top.append(d.high + 0.5)

# ------------------------------------------------------------------ the round walls

func _depth(r: float, t: float) -> float:      # how far the round wall stands in front of the flat one, t along from the corner
	if t >= r:
		return 0.0
	t = maxf(t, 0.0)
	return r - sqrt(maxf(0.0, r * r - (r - t) * (r - t)))

## a corner rounded with radius r: the embrasures it needs, or null if it cannot be done
func _try(c: Vector3, a: Vector3, b: Vector3, r: float):
	var raw := [[], []]
	for i in _obs.size():
		var box := _obs[i]
		var xa := (box.position.x - c.x) * a.x
		var xb := (box.end.x - c.x) * a.x
		var za := (box.position.z - c.z) * b.z
		var zb := (box.end.z - c.z) * b.z
		var u0 := maxf(0.0, minf(xa, xb))
		var u1 := maxf(xa, xb)
		var v0 := maxf(0.0, minf(za, zb))
		var v1 := maxf(za, zb)
		if u0 >= r or v0 >= r or u1 <= 0.0 or v1 <= 0.0:
			continue
		if Vector2(r - u0, r - v0).length() <= r - 0.04:
			continue      # it stands clear of the round wall
		var top := _obs_top[i] if _obs_top[i] > 0.0 else box.end.y + 0.1
		if top > H - 0.3:
			top = H
		if v0 <= 0.7 and (v0 <= u0 or u0 > 0.7):
			raw[0].append([u0 - 0.06, u1 + 0.06, top])
		elif u0 <= 0.7:
			raw[1].append([v0 - 0.06, v1 + 0.06, top])
		else:
			return null      # something stands free in the corner
	var niches := []
	for w in 2:
		var list: Array = raw[w]
		list.sort_custom(func(p, q): return p[0] < q[0])
		var merged := []
		for e in list:
			if not merged.is_empty() and e[0] <= merged[-1][1] + 0.3:
				merged[-1][1] = maxf(merged[-1][1], e[1])
				merged[-1][2] = maxf(merged[-1][2], e[2])
			else:
				merged.append(e.duplicate())
		for e in merged:
			var lo := maxf(0.0, e[0])
			var hi := minf(r, e[1])
			if hi - lo < 0.02:
				continue
			if _depth(r, lo) > MAX_DEPTH:
				return null
			# the stretch of the arc this embrasure takes, as angles: the arc runs from (r, 0) round to (0, r)
			var f0 := asin(clampf((r - hi) / r, 0.0, 1.0))
			var f1 := asin(clampf((r - lo) / r, 0.0, 1.0))
			if w == 1:
				f0 = acos(clampf((r - lo) / r, 0.0, 1.0))
				f1 = acos(clampf((r - hi) / r, 0.0, 1.0))
			niches.append({"w": w, "lo": lo, "hi": hi, "top": e[2], "f0": minf(f0, f1), "f1": maxf(f0, f1)})
	for i in niches.size():
		for j in range(i + 1, niches.size()):
			if niches[i].w != niches[j].w and niches[i].f0 < niches[j].f1 + 0.02 and niches[j].f0 < niches[i].f1 + 0.02:
				return null      # two embrasures would cut into each other
	var stand := [Vector2(room.data.spawn.x, room.data.spawn.z)]
	for d in doors():
		if d.has("arrive"):
			stand.append(d.arrive)
	for t in room.data.ix:
		if t.has("pos"):
			stand.append(Vector2(t.pos[0], t.pos[2]))
	for q in stand:
		var u: float = (q.x - c.x) * a.x
		var v: float = (q.y - c.z) * b.z
		if u >= r or v >= r or u < -0.5 or v < -0.5 or Vector2(r - u, r - v).length() <= r - 0.5:
			continue
		var inside := false
		for n in niches:
			var along := u if n.w == 0 else v
			if along > n.lo + 0.1 and along < n.hi - 0.1:
				inside = true
		if not inside:
			return null
	return {"r": r, "c": c, "a": a, "b": b, "niches": niches}

func _round() -> void:
	var cs := [[o, Vector3.RIGHT, Vector3.BACK], [o + Vector3(_w, 0, 0), Vector3.LEFT, Vector3.BACK],
		[o + Vector3(_w, 0, _d), Vector3.LEFT, Vector3.FORWARD], [o + Vector3(0, 0, _d), Vector3.RIGHT, Vector3.FORWARD]]
	var r_max := minf(_w, _d) * 0.5
	for e in cs:
		var got = null
		var r := r_max
		while r >= MIN_R and got == null:
			got = _try(e[0], e[1], e[2], r)
			r -= 0.05
		_corners.append(got if got != null else {"r": 0.0, "c": e[0], "a": e[1], "b": e[2], "niches": []})
		if got != null:
			_fill(got)
	if Slot.has(room, "--styledebug"):
		for c in _corners:
			print("STAR-GLASS ", room.id, " corner r ", c.r, " niches ", c.niches)

func _fill(k: Dictionary) -> void:
	var r: float = k.r
	var c: Vector3 = k.c
	var a: Vector3 = k.a
	var b: Vector3 = k.b
	var mid := c + (a + b) * r
	var fs := []
	for i in 21:
		fs.append(PI * 0.5 * i / 20.0)
	for n in k.niches:
		fs.append(n.f0)
		fs.append(n.f1)
	fs.sort()
	var free0 := 0.0      # the longest stretch of arc with no embrasure, for a lancet
	var free1 := 0.0
	var run0 := 0.0
	var in_run := false
	for i in fs.size() - 1:
		var fa: float = fs[i]
		var fb: float = fs[i + 1]
		var y0 := 0.0
		var cut := false
		if fb - fa > 0.0005:
			var fm := (fa + fb) * 0.5
			for n in k.niches:
				if fm > n.f0 and fm < n.f1:
					y0 = maxf(y0, n.top)
					cut = true
			if y0 < H - 0.01:
				var pa := c + a * (r - r * sin(fa)) + b * (r - r * cos(fa))
				var pb := c + a * (r - r * sin(fb)) + b * (r - r * cos(fb))
				var na := (mid - pa).normalized()
				var nb := (mid - pb).normalized()
				_quad("stone", pa + Vector3(0, y0, 0), pb + Vector3(0, y0, 0), pb + Vector3(0, H, 0), pa + Vector3(0, H, 0), na, nb, nb, na)
		if not cut and fb - fa > 0.0005:
			if not in_run:
				run0 = fa
				in_run = true
			if fb - run0 > free1 - free0:
				free0 = run0
				free1 = fb
		elif cut:
			in_run = false
	for n in k.niches:      # the cheeks and the head of each embrasure
		var x: Vector3 = a if n.w == 0 else b      # along its wall
		var y: Vector3 = b if n.w == 0 else a      # out from it
		var top: float = n.top
		var up := Vector3(0, minf(top, H), 0)
		for end in [n.lo, n.hi]:
			var dep := _depth(r, end)
			if dep < 0.02 or end < 0.02:
				continue
			var p: Vector3 = c + x * end
			_flat("stone", p, p + y * dep, p + y * dep + up, p + up, x if end == n.lo else -x)
		if top < H - 0.01:
			var steps := maxi(2, int((n.hi - n.lo) / 0.15))
			for i in steps:
				var ta: float = lerpf(n.lo, n.hi, float(i) / steps)
				var tb: float = lerpf(n.lo, n.hi, float(i + 1) / steps)
				var p0: Vector3 = c + x * ta + up
				var p1: Vector3 = c + x * tb + up
				_flat("stone", p0, p0 + y * _depth(r, ta), p1 + y * _depth(r, tb), p1, Vector3.DOWN)
	# the floor the masonry stands on
	var niches: Array = k.niches
	var inside := func(q: Vector2) -> bool:
		var u: float = (q.x - c.x) * a.x
		var v: float = (q.y - c.z) * b.z
		if u >= r or v >= r or u < -0.2 or v < -0.2 or Vector2(r - u, r - v).length() <= r - 0.12:
			return false
		for n in niches:
			var along: float = u if n.w == 0 else v
			if along >= n.lo and along <= n.hi:
				return false
		return true
	_take(inside, minf(c.x, mid.x), minf(c.z, mid.z), maxf(c.x, mid.x), maxf(c.z, mid.z))
	# the old corner shafts are inside the masonry now
	var inv: Transform3D = room.global_transform.affine_inverse()
	for n in (room.get_child(0).find_children("cc*", "MeshInstance3D", true, false) if room.get_child_count() > 0 else []):
		if n.mesh == null:
			continue
		var at: Vector3 = inv * (n.global_transform * n.mesh.get_aabb().get_center())
		if absf(at.x - c.x) < r * 0.6 and absf(at.z - c.z) < r * 0.6:
			n.visible = false
	# a lancet in the round wall where there is a stretch for it
	var h := clampf(H - 1.2, 1.8, 2.8)
	if (free1 - free0) * r >= 1.0:
		var f := (free0 + free1) * 0.5
		var p := c + a * (r - r * sin(f)) + b * (r - r * cos(f))
		var face := (mid - p).normalized()
		var w := minf(0.6, (free1 - free0) * r - 0.4)
		_lancet(p + face * (0.03 + w * w / (8.0 * r)) + Vector3(0, 0.5, 0), face, w, h)
		_low.append([p + face * 0.1 + Vector3(0, 0.5 + h * 0.45, 0), face])

## blind lancets in the flat walls, wherever a stretch is free of doors, windows and the room's own things
func _wall_lancets() -> void:
	var h := clampf(H - 1.2, 1.8, 2.8)
	var y0 := 0.5
	var count := 0
	# which corners end each wall: [wall, the corner at its start, the corner at its end]
	for e in [["n", 0, 1], ["e", 1, 2], ["s", 3, 2], ["w", 0, 3]]:
		var wall: String = e[0]
		var x_wall: bool = wall in ["n", "s"]
		var length := _w if x_wall else _d
		var gaps := [[-1.0, float(_corners[e[1]].r) + 0.15], [length - float(_corners[e[2]].r) - 0.15, length + 1.0]] if _corners.size() == 4 else []
		for box in _obs:
			var near := 9.0
			match wall:
				"n":
					near = box.position.z - o.z
				"s":
					near = o.z + _d - box.end.z
				"w":
					near = box.position.x - o.x
				"e":
					near = o.x + _w - box.end.x
			if near > 0.35 or box.end.y < 0.3 or box.position.y > y0 + h + 0.15:
				continue
			gaps.append([box.position.x - o.x - 0.3, box.end.x - o.x + 0.3] if x_wall else [box.position.z - o.z - 0.3, box.end.z - o.z + 0.3])
		gaps.sort_custom(func(p, q): return p[0] < q[0])
		var u0 := 0.0
		gaps.append([length, length + 1.0])
		for g in gaps:
			var run: float = g[0] - u0
			if run >= 1.1:
				var n := clampi(int(run / 1.7), 1, 3)
				for i in n:
					if count >= 10:
						break
					var u := u0 + run * (i + 0.5) / n
					var foot := _at_wall(wall, u, y0, 0.03)
					var face := (_at_wall(wall, u, y0, 1.0) - foot).normalized()
					_lancet(foot, face, 0.62, h)
					_low.append([foot + face * 0.1 + Vector3(0, h * 0.45, 0), face])
					count += 1
			u0 = maxf(u0, g[1])

func _at_wall(wall: String, u: float, y: float, off: float) -> Vector3:
	match wall:
		"n":
			return o + Vector3(u, y, off)
		"s":
			return o + Vector3(u, y, _d - off)
		"w":
			return o + Vector3(off, y, u)
	return o + Vector3(_w - off, y, u)

# ------------------------------------------------------------------ the drum and the cone

func _rim(t: float, y: float, inset := 0.0) -> Vector3:
	return _ctr + Vector3(cos(t) * (_w * 0.5 - inset), y, sin(t) * (_d * 0.5 - inset))

func _inward(t: float) -> Vector3:
	return -Vector3(cos(t) / (_w * 0.5), 0.0, sin(t) / (_d * 0.5)).normalized()

## the height of the roof over a place (x, z)
func _roof_y(x: float, z: float) -> float:
	var k := Vector2((x - _ctr.x) / (_w * 0.5), (z - _ctr.z) / (_d * 0.5)).length()
	return H + _drum + _cone * (1.0 - minf(k, 1.0))

func _ceiling() -> void:
	if room.get_child_count() == 0:
		return
	var model: Node = room.get_child(0)
	for pat in ["n_ceiling*", "rib*", "cornice*"]:
		for n in model.find_children(pat, "MeshInstance3D", true, false):
			n.visible = false
	var top := H + _drum
	var apex := _ctr + Vector3(0, top + _cone, 0)
	for i in SEG:
		var ta := TAU * i / SEG
		var tb := TAU * (i + 1) / SEG
		var ea := _rim(ta, H)
		var eb := _rim(tb, H)
		# the flat of the old ceiling that is left outside the drum
		var da := ea - _ctr - Vector3(0, H, 0)
		var db := eb - _ctr - Vector3(0, H, 0)
		var sa := minf(_w * 0.5 / maxf(absf(da.x), 0.0001), _d * 0.5 / maxf(absf(da.z), 0.0001))
		var sb := minf(_w * 0.5 / maxf(absf(db.x), 0.0001), _d * 0.5 / maxf(absf(db.z), 0.0001))
		if sa > 1.002 or sb > 1.002:
			_flat("over", ea, ea + da * (sa - 1.0), eb + db * (sb - 1.0), eb, Vector3.DOWN)
		# the drum
		var na := _inward(ta)
		var nb := _inward(tb)
		_quad("over", ea, eb, eb + Vector3(0, _drum, 0), ea + Vector3(0, _drum, 0), na, nb, nb, na)
		# the cone of star-glass
		var ca := _rim(ta, top)
		var cb := _rim(tb, top)
		var ra := (ca - apex).cross(Vector3(-sin(ta) * _w, 0, cos(ta) * _d))
		var rb := (cb - apex).cross(Vector3(-sin(tb) * _w, 0, cos(tb) * _d))
		ra = (ra if ra.y < 0.0 else -ra).normalized()
		rb = (rb if rb.y < 0.0 else -rb).normalized()
		for j in 4:
			var s0 := j / 4.0
			var s1 := (j + 1) / 4.0
			if j == 3:
				_tri("roof", ca.lerp(apex, s0), cb.lerp(apex, s0), apex, ra, rb, (ra + rb).normalized())
			else:
				_quad("roof", ca.lerp(apex, s0), cb.lerp(apex, s0), cb.lerp(apex, s1), ca.lerp(apex, s1), ra, rb, rb, ra)
	# the lancets of the drum, and a rib up the cone between each pair
	var round_ := PI * (3.0 * (_w + _d) * 0.5 - sqrt((3.0 * _w * 0.5 + _d * 0.5) * (_w * 0.5 + 3.0 * _d * 0.5)))
	var count := clampi(roundi(round_ / 1.75), 8, 14)
	var lw := clampf(round_ / count * 0.26, 0.36, 0.5)
	var lh := _drum - 0.36
	var still := []
	for i in count:
		var t := TAU * (i + 0.5) / count
		var face := _inward(t)
		_lancet(_rim(t, H + 0.2) + face * (0.025 + lw * lw / (4.0 * minf(_w, _d))), face, lw, lh, 0.06)
		var t2 := TAU * float(i) / count
		still.append(rod(_rim(t2, top, 0.02), apex - Vector3(0, 0.12, 0), 0.03, _iron, 8))
	# two mouldings round the drum, a boss at the top of the cone
	for e in [[H, 0.07], [top, 0.055]]:
		var pts := PackedVector3Array()
		for i in SEG + 1:
			pts.append(_rim(TAU * i / SEG, e[0], 0.01))
		var ring := mesh(Castle.tube(pts, e[1], 8), Vector3.ZERO, mat("trim"), "", false)
		ring.name = "star_ring"
	var boss := lathe([Vector2(0.0, -0.3), Vector2(0.05, -0.27), Vector2(0.03, -0.2), Vector2(0.11, -0.12), Vector2(0.17, 0.0), Vector2(0.11, 0.1), Vector2(0.0, 0.14)], apex - Vector3(0, 0.2, 0), _brass, 24, "star_boss", false)
	boss.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the lamps' chains used to end at the flat ceiling
	var inv: Transform3D = room.global_transform.affine_inverse()
	for c in model.find_children("lampchain*", "MeshInstance3D", true, false):
		if c.mesh == null:
			continue
		var b: AABB = inv * (c.global_transform * c.mesh.get_aabb())
		var at := b.get_center()
		var y1 := _roof_y(at.x, at.z)
		if b.end.y > H - 0.2 and y1 > H + 0.2:
			still.append(rod(Vector3(at.x, b.end.y - 0.02, at.z), Vector3(at.x, y1, at.z), maxf(0.008, b.size.x * 0.5), _iron, 6))
	for i in Castle.merge(self, still):
		i.set_meta("sight_skip", true)
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ------------------------------------------------------------------ the brass stars in the floor

func _star_mesh(r: float) -> ArrayMesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	t.set_normal(Vector3.UP)
	var ring := []
	for k in 16:
		var rr := r * 0.24
		if k % 4 == 0:
			rr = r
		elif k % 2 == 0:
			rr = r * 0.58
		var an := TAU * k / 16.0
		ring.append(Vector3(sin(an) * rr, 0.0, -cos(an) * rr))
	for k in 16:
		for v in [Vector3(0, 0.004, 0), ring[k], ring[(k + 1) % 16]]:
			t.add_vertex(v)
	for k in 32:      # a thin ring round it
		var a0 := TAU * k / 32.0
		var a1 := TAU * (k + 1) / 32.0
		var p0 := Vector3(sin(a0), 0, -cos(a0))
		var p1 := Vector3(sin(a1), 0, -cos(a1))
		for v in [p0 * r * 1.22, p0 * r * 1.3, p1 * r * 1.3, p0 * r * 1.22, p1 * r * 1.3, p1 * r * 1.22]:
			t.add_vertex(v)
	return t.commit()

func _spot_ok(p: Vector2) -> bool:
	for d in [Vector2.ZERO, Vector2(0.36, 0), Vector2(-0.36, 0), Vector2(0, 0.36), Vector2(0, -0.36), Vector2(0.26, 0.26), Vector2(-0.26, -0.26), Vector2(0.26, -0.26), Vector2(-0.26, 0.26)]:
		if not open(p.x + d.x, p.y + d.y):
			return false
	return clear(p, 0.3)

func _stars() -> void:
	var spots := []
	var x := o.x + 0.7
	while x <= o.x + _w - 0.7:
		var z := o.z + 0.7
		while z <= o.z + _d - 0.7:
			if _spot_ok(Vector2(x, z)):
				spots.append(Vector2(x, z))
			z += 0.3
		x += 0.3
	if spots.is_empty():
		return
	var mid := Vector2(_ctr.x, _ctr.z)
	var chosen := []
	var best: Vector2 = spots[0]
	for p in spots:
		if p.distance_to(mid) < best.distance_to(mid):
			best = p
	chosen.append(best)
	var reach := maxf(1.5, 0.36 * maxf(_w, _d))
	for k in 2:
		var far := 0.0
		var pick = null
		for p in spots:
			if p.distance_to(mid) > reach:
				continue
			var near := 99.0
			for q in chosen:
				near = minf(near, p.distance_to(q))
			if near > far:
				far = near
				pick = p
		if pick != null and far >= 1.1:
			chosen.append(pick)
	var m := _star_mesh(0.3)
	for i in chosen.size():
		var p: Vector2 = chosen[i]
		var y := 0.006
		for f in _flats:
			if f.has_point(Vector3(p.x, f.position.y + f.size.y * 0.5, p.y)):
				y = maxf(y, f.end.y + 0.006)
		var bm: StandardMaterial3D = _brass.duplicate()
		var node := mesh(m, Vector3(p.x, y, p.y), bm, "floor_star_%d" % i, false)
		node.rotation.y = rnd("star%d" % i) * TAU
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# its figure stands in the sky over the middle of the room, as seen from the star
		var to := mid - p
		var az := to.normalized() if to.length() > 0.3 else Vector2(0, -1).rotated(i * 2.1)
		var el := deg_to_rad(60.0)
		var dir := Vector3(az.x * cos(el), sin(el), az.y * cos(el))
		_floor_stars.append({"at": p, "y": y, "node": node, "mat": bm, "fig": i % FIGURES.size(), "dir": dir})

## put star i's figure into the glass
func _show(i: int) -> void:
	if i < 0 or i >= _floor_stars.size():
		return
	_fig = i
	var e: Dictionary = _floor_stars[i]
	var f: Dictionary = FIGURES[e.fig]
	var dir: Vector3 = e.dir
	var ex := dir.cross(Vector3.UP).normalized()
	var ey := ex.cross(dir).normalized()
	var pts := PackedVector2Array()
	var sa := PackedVector2Array()
	var sb := PackedVector2Array()
	for p in f.pts:
		pts.append(Vector2(p[0], p[1]) * FIG_SCALE)
	for g in f.segs:
		sa.append(pts[g[0]])
		sb.append(pts[g[1]])
	var np := pts.size()
	var ns := sa.size()
	pts.resize(8)
	sa.resize(8)
	sb.resize(8)
	for m in [_glass, _roof]:
		m.set_shader_parameter("c_dir", dir)
		m.set_shader_parameter("c_ex", ex)
		m.set_shader_parameter("c_ey", ey)
		m.set_shader_parameter("c_pts", pts)
		m.set_shader_parameter("c_sa", sa)
		m.set_shader_parameter("c_sb", sb)
		m.set_shader_parameter("c_np", np)
		m.set_shader_parameter("c_ns", ns)
	if _star_l != null:
		_star_l.position = Vector3(e.at.x, 0.45, e.at.y)

func _wake_star(i: int) -> void:
	if _fig != i:
		_lit = minf(_lit, 0.15)
	_show(i)
	var e: Dictionary = _floor_stars[i]
	var f: Dictionary = FIGURES[e.fig]
	play(note("glass", f.hz), -9.0, 1.0, Vector3(e.at.x, 0.3, e.at.y))
	_chime_hz = f.hz * 1.5
	_chime_t = 0.45
	if not _said.has(i):
		_said[i] = true
		say(f.line, 6.0)
	else:
		say("%s again, right where you left it." % str(f.name).capitalize(), 3.5)

func _look() -> void:
	_looks += 1
	var h := hour()
	play(note("glass", 880.0), -16.0)
	if _night > 0.6:
		say("For once the glass and the sky agree. The stars look rather pleased about it.")
	elif h > 10.0 and h < 15.0:
		say("It is the middle of the day out there, and midnight in the glass. Star-glass has never once agreed with the sun.")
	elif _looks % 2 == 0:
		say("You lean close. Somewhere behind the pane a star you have never seen winks, just for you.")
	else:
		say("You look through, and the night looks back: the same stars the first builders caught in it.")

# ------------------------------------------------------------------ the Great Stair

static func _put(root: Node3D, m: Mesh, look: Material, xf: Transform3D) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.material_override = look
	i.transform = xf
	i.set_meta("sight_skip", true)
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(i)
	return i

## a lancet pane (flat, facing +z, standing on y 0)
static func _pane_mesh(w: float, h: float) -> ArrayMesh:
	var pts := Style.arch_points(SLUG, w, h, 16)
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	t.set_normal(Vector3.BACK)
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		for v in [Vector3(0, h * 0.45, 0), Vector3(b.x, b.y, 0), Vector3(a.x, a.y, 0)]:
			t.add_vertex(v)
	return t.commit()

func dress_band(band: Dictionary) -> void:
	var root = band.get("root")
	if not (root is Node3D) or not is_instance_valid(root):
		return
	var sp: Dictionary = Style.spec(SLUG)
	if sp.is_empty():
		return
	var looks := {}
	for part in ["wall", "floor", "ceil", "trim", "frame"]:
		if sp.get(part) is Dictionary:
			looks[part] = Style.surface(sp[part], {"accent": Style.col(sp.get("accent", [1.0, 0.82, 0.48]))})
	var centre: Vector3 = band.get("centre") if band.get("centre") is Vector3 else Vector3.ZERO
	if looks.has("floor"):
		looks.floor.set_shader_parameter("centre", centre)
		looks.floor.set_shader_parameter("glow", 0.5)
	var parts = band.get("parts", {})
	if parts is Dictionary:
		var uses := {"tread": "floor", "riser": "wall", "soffit": "wall", "string": "trim", "rail": "frame", "wall": "wall", "floor": "floor", "ceiling": "ceil"}
		for key in uses:
			var list = parts.get(key, [])
			if not (list is Array) or not looks.has(uses[key]):
				continue
			for n in list:
				if n is MeshInstance3D and is_instance_valid(n):
					n.material_override = looks[uses[key]]
	var y0 := float(band.get("y0", 0.0))
	var y1 := float(band.get("y1", y0 + 3.0))
	var r_in := maxf(1.0, float(band.get("wall_r_in", 4.8)))
	var r_well := float(band.get("r_well", 2.2))
	var r_out := float(band.get("r_stair_out", r_in))
	var frame: Material = looks.get("frame", _metal(Color(0.16, 0.25, 0.48), 0.4, 0.3))
	var glass := sky(1.15, 0.2)
	var taken := []      # [bearing, half width in degrees] of what is on the wall already
	var doors_ = band.get("doors", [])
	if doors_ is Array:
		for d in doors_:
			if not (d is Dictionary):
				continue
			var wide := float(d.get("wide", 1.6))
			var high := minf(float(d.get("high", 2.4)), maxf(1.6, y1 - y0 - 0.2))
			taken.append([float(d.get("bearing", 0.0)), rad_to_deg((wide * 0.5 + 0.5) / r_in)])
			if d.get("transform") is Transform3D:      # the door in a slim lancet frame of blue iron
				_put(root, Style.arch_mesh(SLUG, wide, high, 0.2, 0.4), frame, d.get("transform"))
	var wins = band.get("windows", [])
	if wins is Array:
		for w in wins:
			if w is Dictionary:
				taken.append([float(w.get("bearing", 0.0)), rad_to_deg(1.0 / r_in)])
	var b0 := float(band.get("u0", 0.0))
	var b1 := float(band.get("u1", b0 + 60.0))
	var arc = band.get("landing_arc", [])
	if arc is Array and arc.size() >= 2:
		b0 = float(arc[0])
		b1 = float(arc[1])
	if b1 < b0:
		b1 += 360.0
	# two or three blind lancets of star-glass on the landing's wall, where nothing else is
	var h := clampf(y1 - y0 - 0.9, 1.4, 2.6)
	var w_l := 0.6
	var need := rad_to_deg((w_l * 0.5 + 0.25) / r_in)
	var steps := maxi(4, int((b1 - b0) / 5.0))
	var made := 0
	var last := -999.0
	var pane := _pane_mesh(w_l, h)
	var arch_ := Style.arch_mesh(SLUG, w_l, h, 0.07, 0.1)
	for k in steps:
		if made >= 3:
			break
		var b := lerpf(b0, b1, (k + 0.5) / steps)
		if b - last < need * 2.0 + 6.0:
			continue
		var ok := true
		for t in taken:
			if absf(wrapf(b - float(t[0]), -180.0, 180.0)) < float(t[1]) + need:
				ok = false
		if not ok:
			continue
		var br := deg_to_rad(b)
		var out := Vector3(sin(br), 0.0, -cos(br))      # bearings run clockwise from north (-z)
		var face := -out
		var foot := centre + out * (r_in - 0.04) + Vector3(0.0, y0 + 0.5, 0.0)
		var xf := Transform3D(Basis(Vector3.UP.cross(face), Vector3.UP, face), foot)
		_put(root, pane, glass, xf)
		_put(root, arch_, frame, xf)
		last = b
		made += 1
	# a landing with no room on its wall: the lancets climb the flight's wall instead, at the stair's own height there
	var u1 := float(band.get("u1", b1))
	if u1 < b1:
		u1 += 360.0
	if made < 2 and u1 - b1 > 20.0:
		var n2 := maxi(4, int((u1 - b1) / 12.0))
		for k in n2:
			if made >= 3:
				break
			var b := lerpf(b1, u1, (k + 0.5) / n2)
			if b - last < need * 2.0 + 14.0:
				continue
			var ok := true
			for t in taken:
				if absf(wrapf(b - float(t[0]), -180.0, 180.0)) < float(t[1]) + need:
					ok = false
			if not ok:
				continue
			var br := deg_to_rad(b)
			var out := Vector3(sin(br), 0.0, -cos(br))
			var face := -out
			var hh := minf(h, 1.6)
			var foot := centre + out * (r_in - 0.04) + Vector3(0.0, lerpf(y0, y1, (b - b1) / (u1 - b1)) + 1.0, 0.0)
			var xf := Transform3D(Basis(Vector3.UP.cross(face), Vector3.UP, face), foot)
			_put(root, _pane_mesh(w_l, hh), glass, xf)
			_put(root, Style.arch_mesh(SLUG, w_l, hh, 0.07, 0.1), frame, xf)
			last = b
			made += 1
	# a brass star set in the landing's floor
	var bm := deg_to_rad((b0 + b1) * 0.5)
	var at := centre + Vector3(sin(bm), 0.0, -cos(bm)) * ((r_well + r_out) * 0.5) + Vector3(0.0, y0 + 0.012, 0.0)
	var brass := _metal(Color(0.86, 0.66, 0.3), 0.36, 0.75)
	brass.emission_enabled = true
	brass.emission = Color(1.0, 0.78, 0.4)
	brass.emission_energy_multiplier = 0.25
	_put(root, _star_mesh(0.3), brass, Transform3D(Basis.IDENTITY, at))
