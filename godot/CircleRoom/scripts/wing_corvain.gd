extends Node3D
## Corvain, the coastal village (docs/art_direction_forest_corvain.md, sections 1b, 5 and 8; scripts/godot/make_village.py).
## Nothing here is a model file: the generator writes the whole village as primitives (boxes, cylinders, triangles) grouped
## by quarter and material, a terrain height grid and the life of the place into data/corvain_village.json, and this builds
## it when the room opens:
##   meshes    one mesh per (group, material); walls, pearl-scale roofs, ship-bone timber, cobbles and rock painted by
##             shaders/style_surface.gdshader; the detail groups (frames, sills, flowers, signs) fade out past 70 m
##   terrain   the knoll and its Lantern Well, the shore, the sea floor: one height grid, four surfaces (grass, cobble,
##             rock, shingle)
##   sea       shaders/corvain_sea.gdshader to the horizon, over the dark bed in corvain.glb; the tide pool at the bottom of the well is the
##             same water, seen down the shaft
##   lamps     jelly lanterns (C4): a slow amber jellyfish of light in each glass bell, drifting, dim and sunk by day; the
##             eight real lights (5.6) follow you to the lanterns nearest you
##   lines     the lantern, laundry and pennant lines across the well, one MultiMesh each (5.6)
##   signs     the painted words on the shop signs, the house names and the old ships' names on the beams (C2)
##   smoke     each trade's chimney its own faint colour (C8): the wand shop violet with sparks, the bakery warm white
##   light     Gull Rock Light 1.2 km out (camera far raised to see it, fog left off its few pieces), its lamp lit from
##             dusk, its beam sweeping every 8 s; each sweep that passes the knoll runs a ripple of glints up the
##             pearl roofs (C7); rain wakes the pearl sheen in them (C1)
## `-- --plainvillage` leaves out the smoke, lines and beam (to compare frame time).

const UvLay := preload("res://scripts/uv_lay.gd")
const FxRain := preload("res://scripts/fx_rain.gd")
const FxStorm := preload("res://scripts/fx_storm.gd")
const Style := preload("res://scripts/style.gd")
const Real := preload("res://scripts/real_surface.gd")
const RainyDay := preload("res://scripts/rainy_day.gd")
const DATA := "res://data/corvain_village.json"
const DETAIL_RANGE := 70.0
const N_LAMPS := 8
const LAMP_REACH := 15.0
const BEAM_PERIOD := 8.0

const JELLY_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 col : source_color = vec3(1.0, 0.62, 0.28);
uniform float energy = 1.0;
uniform float sink = 0.0;
varying float ph;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ph = w.x * 0.71 + w.z * 0.53;
	float t = TIME * 0.45 + ph;
	VERTEX.y += sin(t) * 0.03 - sink * 0.07;
	VERTEX.x += cos(t * 0.7) * 0.008;
	VERTEX.z += sin(t * 0.9) * 0.008;
}
void fragment() {
	float pulse = 0.78 + 0.22 * sin(TIME * 1.3 + ph * 3.0);
	ALBEDO = col * 0.35;
	ROUGHNESS = 0.4;
	EMISSION = col * energy * pulse;
}
"""

const BEAM_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform float strength = 0.0;
void fragment() {
	float along = 1.0 - UV.x;
	float across = 1.0 - abs(UV.y - 0.5) * 2.0;
	ALBEDO = vec3(1.0, 0.93, 0.74) * strength * along * along * across * across;
}
"""

## Windows: dark sky-catching glass by day, amber at night, and not every house is home: a slow noise over the
## village leaves some panes dim and some bright, so the lit town reads as a mosaic instead of one white sheet.
const WINDOW_SHADER := """
shader_type spatial;
uniform float lit_amount = 0.0;
uniform vec3 glow : source_color = vec3(1.0, 0.62, 0.28);
varying vec3 wp;
float h(vec3 p) { return fract(sin(dot(p, vec3(12.99, 78.23, 37.72))) * 43758.55); }
float vn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float home = smoothstep(0.34, 0.62, vn(wp * 0.55));
	float warm = lit_amount * mix(0.1, 1.0, home);
	float curtain = 0.82 + 0.18 * vn(wp * vec3(5.0, 1.6, 5.0));
	vec3 glass = vec3(0.075, 0.115, 0.15) + vec3(0.14, 0.07, 0.01) * home;
	ALBEDO = mix(glass, glow * 0.55, warm);
	ROUGHNESS = mix(0.14, 0.6, warm);
	SPECULAR = 0.7;
	EMISSION = glow * curtain * (0.015 * home + 0.95 * warm * warm);
}
"""

## Washing and pennants on the well's lines: they hang from the line (local y 0) and swing more the lower they hang.
const CLOTH_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform float wind = 0.3;
void vertex() {
	float ph = dot(MODEL_MATRIX[3].xyz, vec3(1.7, 2.3, 1.1));
	float d = clamp(-VERTEX.y, 0.0, 1.0);
	VERTEX.z += d * wind * (sin(TIME * (1.6 + wind) + ph) * 0.35 + 0.12 * sin(TIME * 4.3 + ph + VERTEX.x * 5.0));
}
void fragment() {
	ALBEDO = COLOR.rgb * (0.86 + 0.14 * step(0.5, fract(UV.y * 3.0)));
	ROUGHNESS = 1.0;
	BACKLIGHT = COLOR.rgb * 0.25;
}
"""

## Falling rain round you; nothing falls under the pavilion's upturned boat.
## The mountains across the water stand far past the engine's fog, so they take the weather themselves: they sink into the
## haze in rain and all but vanish in sea fog, instead of standing sharp behind stacks that have gone grey.
const RIDGE_SHADER := """
shader_type spatial;
render_mode fog_disabled;
uniform vec3 base : source_color;
uniform vec3 haze : source_color = vec3(0.6, 0.66, 0.72);
uniform float dim = 0.85;
uniform float k = 0.0;
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;      // a photographed rock face, read at two sizes
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float rock_is = 0.35;      // its average light
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 w = pow(abs(wn), vec3(4.0));
	w /= w.x + w.y + w.z;
	float big = 0.0;
	float small = 0.0;
	vec3 bend = vec3(0.0);
	vec2 uv[3] = {wp.zy, wp.xz, wp.xy};
	vec3 across[3] = {vec3(0.0, 0.0, 1.0), vec3(1.0, 0.0, 0.0), vec3(1.0, 0.0, 0.0)};
	vec3 along[3] = {vec3(0.0, 1.0, 0.0), vec3(0.0, 0.0, 1.0), vec3(0.0, 1.0, 0.0)};
	for (int i = 0; i < 3; i++) {
		big += dot(texture(rock, uv[i] / 61.0).rgb, vec3(0.333)) * w[i];
		small += dot(texture(rock, uv[i] / 17.0 + 0.37).rgb, vec3(0.333)) * w[i];
		vec2 n = texture(rock_n, uv[i] / 61.0).rg * 2.0 - 1.0;
		bend += (across[i] * n.x + along[i] * (i == 1 ? -n.y : n.y)) * w[i];
	}
	float cut = clamp(mix(1.0, big / rock_is, 0.9) * mix(1.0, small / rock_is, 0.55), 0.25, 1.9);
	float steep = 1.0 - smoothstep(0.35, 0.8, wn.y + 0.25 * (big / rock_is - 1.0));
	vec3 bare = mix(vec3(dot(base, vec3(0.333))), base, 0.45) * 0.8;
	vec3 woods = bare * vec3(0.5, 0.56, 0.42);      // firs and heather hold on the gentler ground; bare rock where it is steep
	ALBEDO = mix(woods, bare, steep) * cut * dim * (1.0 - k);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn + bend * 1.4, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = haze * k;
}
"""

var room: Node3D
var d: Dictionary
var root: Node3D
var mats := {}
var lamp_mats := {}
var roof_mats := []
var far_mats: Array[StandardMaterial3D] = []
var far_base := {}
var jelly_mats: Array[ShaderMaterial] = []
var lamps := PackedVector3Array()
var night := 0.0
var night_to := 0.0
var rain := 0.0
var sea_m: ShaderMaterial
var rain_to := 0.0
var storm := 0.0
var storm_to := 0.0
var wet := 0.1
var beam_node: Node3D
var beam_mat: ShaderMaterial
var beam_ang := 0.0
var ripple := -1.0
var light_pos := Vector3.ZERO
var knoll := Vector2.ZERO
var lamp_clock := 0.0
var lamp_mat: StandardMaterial3D
var cloth_mat: ShaderMaterial
var lightning: FxStorm
var ridge_mats := {}      # material -> its paleness 0..2
var mist := 0.0           # 1 in the sea fog
var haze := Color(0.6, 0.66, 0.72)
var rain_fx: FxRain
var plain := false
var folk: Node

func setup(r: Node3D) -> void:
	room = r
	plain = Slot.has(r, "--plainvillage")
	d = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	root = Node3D.new()
	root.name = "Corvain"
	r.add_child(root)
	knoll = Vector2(d.knoll[0], d.knoll[1])
	light_pos = Vector3(d.light[0], d.light[1], d.light[2])
	for p in d.lamps:
		lamps.append(Vector3(p[0], p[1], p[2]))
	_materials()
	_prims()
	_terrain()
	_sea()
	_signs()
	if not plain:
		_lines()
		_smoke()
		_beam()
	_rainfall()
	_far()
	_glow()
	# the interactables thread's sockets (data/corvain.json, docs/corvain_sockets.md): Marker3D socket_<id> where they stand here
	for id in d.get("markers", {}):
		var mk := Marker3D.new()
		mk.name = "socket_%s" % id
		var p: Array = d.markers[id]
		mk.position = Vector3(p[0], p[1], p[2])
		root.add_child(mk)
	# the people and the alley's small things (corvain_folk.gd)
	folk = load("res://scripts/corvain_folk.gd").new()
	folk.setup(r, root)

# ---------------------------------------------------------------- materials

## the village's flat colours -> the scan each is made of (by the start of the name; "needles" is the drawn surface with moss under it)
const WORN := {"needle": "needles", "leaf": "needles", "bark": "timber_turned", "linen": "cloth", "wash_": "cloth", "canvas": "cloth", "net": "cloth",
	"rope": "cloth", "boat_": "timber", "accent_": "timber_turned", "far_rock": "cave_rock", "far_white": "plaster", "far_red": "plaster"}

func _worn(name: String) -> String:
	for k in WORN:
		if name.begins_with(k):
			return WORN[k]
	return ""

func _materials() -> void:
	for name in d.mats:
		var m: Dictionary = d.mats[name]
		var rgb := Color(m.rgb[0], m.rgb[1], m.rgb[2])
		var g := str(m.grain)
		var mat: Material
		if m.get("lamp", "") == "window":
			var wm := ShaderMaterial.new()
			wm.shader = _shader(WINDOW_SHADER)
			mat = wm
		elif str(name).begins_with("far_ridge"):
			var rm := ShaderMaterial.new()
			rm.shader = _shader(RIDGE_SHADER)
			rm.set_shader_parameter("base", rgb)
			rm.set_shader_parameter("rock", load("res://model/polish/tex/cave_rock/albedo.jpg"))
			rm.set_shader_parameter("rock_n", load("res://model/polish/tex/cave_rock/normal.jpg"))
			rm.set_shader_parameter("rock_is", float(Real.sets().cave_rock.mean[1]))
			ridge_mats[rm] = int(str(name).right(1))
			mat = rm
		elif m.get("drift", false):
			var jm := ShaderMaterial.new()
			jm.shader = _shader(JELLY_SHADER)
			var e: Array = m.get("emit", [1.0, 0.62, 0.28])
			jm.set_shader_parameter("col", Color(e[0], e[1], e[2]))
			jelly_mats.append(jm)
			mat = jm
		elif _worn(str(name)) != "":      # plain paint in the village's data: the photographed stuff it is made of
			var on := _worn(str(name))
			mat = Style.surface({"grain": "needles", "rgb": m.rgb, "rough": 0.95}) if on == "needles" else Real.make(on, rgb, float(m.rough))
			if m.get("fogless", false):
				mat.disable_fog = true
				far_mats.append(mat)
				far_base[mat] = mat.albedo_color
		elif m.get("fogless", false) or m.has("emit") or g in ["none", "glow"] or float(m.get("alpha", 1.0)) < 1.0:
			var sm := StandardMaterial3D.new()
			sm.albedo_color = rgb
			sm.roughness = float(m.rough)
			sm.metallic = float(m.get("metal", 0.0))
			if m.has("emit"):
				sm.emission_enabled = true
				sm.emission = Color(m.emit[0], m.emit[1], m.emit[2])
			if float(m.get("alpha", 1.0)) < 1.0:
				sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				sm.albedo_color.a = float(m.alpha)
			if m.get("fogless", false):
				sm.disable_fog = true
				far_mats.append(sm)
				far_base[sm] = rgb
			mat = sm
		else:
			var more := {"moss": float(m.get("moss", 0.0)), "scale": float(m.get("scale", 1.0)), "wet": float(m.get("wet", 0.0)),
				"stain": float(m.get("stain", 0.0)), "flip": float(m.get("flip", 0.0))}
			if g == "scales":
				more["shape"] = int(m.get("shape", 0))
				more["centre"] = Vector3(knoll.x, 0.0, knoll.y)
				more["glow"] = 1.0
			var sm2 = Style.surface({"grain": g, "rgb": m.rgb, "rough": float(m.rough), "metal": float(m.get("metal", 0.0))}, more)
			if g == "scales":
				roof_mats.append(sm2)
			mat = sm2
		if m.has("lamp"):
			if not lamp_mats.has(m.lamp):
				lamp_mats[m.lamp] = []
			lamp_mats[m.lamp].append(mat)
		mats[name] = mat

var _shaders := {}
func _shader(code: String) -> Shader:
	if not _shaders.has(code):
		var s := Shader.new()
		s.code = code
		_shaders[code] = s
	return _shaders[code]

func _style(grain: String, hexs: String, more := {}):
	var c := Color(hexs)
	return Style.surface({"grain": grain, "rgb": [c.r, c.g, c.b], "rough": 0.9}, more)

# ---------------------------------------------------------------- the village's primitives

static func _f32(s: String) -> PackedFloat32Array:
	return Marshalls.base64_to_raw(s).to_float32_array()

## a quad (a, b, c, e in order round it) facing nrm; Godot's front faces wind clockwise, so each triangle is turned to suit
static func _quad(v: PackedVector3Array, n: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, e: Vector3, nrm: Vector3) -> void:
	_tri(v, n, a, b, c, nrm)
	_tri(v, n, a, c, e, nrm)

static func _tri(v: PackedVector3Array, n: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, nrm: Vector3) -> void:
	if (b - a).cross(c - a).dot(nrm) > 0.0:
		v.append_array([a, c, b])
	else:
		v.append_array([a, b, c])
	n.append_array([nrm, nrm, nrm])

static func _boxes(f: PackedFloat32Array, v: PackedVector3Array, n: PackedVector3Array) -> void:
	var i := 0
	while i + 11 < f.size():
		var c := Vector3(f[i], f[i + 1], f[i + 2])
		var ax := Vector3(f[i + 3], f[i + 4], f[i + 5])
		var ay := Vector3(f[i + 6], f[i + 7], f[i + 8])
		var az := Vector3(f[i + 9], f[i + 10], f[i + 11])
		i += 12
		for k in 3:
			var p: Vector3 = [ax, ay, az][k]
			var q: Vector3 = [ay, az, ax][k]
			var r: Vector3 = [az, ax, ay][k]
			if p.length_squared() < 1e-10:
				continue
			for sg: float in [-1.0, 1.0]:
				var o: Vector3 = c + p * sg
				var nrm: Vector3 = p.normalized() * sg
				_quad(v, n, o - q - r, o + q - r, o + q + r, o - q + r, nrm)

static func _cyls(f: PackedFloat32Array, v: PackedVector3Array, n: PackedVector3Array) -> void:
	var i := 0
	while i + 7 < f.size():
		var base := Vector3(f[i], f[i + 1], f[i + 2])
		var r0 := f[i + 3]
		var r1 := f[i + 4]
		var h := f[i + 5]
		var sides := int(f[i + 6])
		var turn := f[i + 7]
		i += 8
		var top := base + Vector3(0, h, 0)
		var slope := (r0 - r1) / maxf(h, 0.001)
		var smooth := sides >= 8
		for k in sides:
			var a0 := turn + TAU * k / sides
			var a1 := turn + TAU * (k + 1) / sides
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var p0 := base + d0 * r0
			var p1 := base + d1 * r0
			var p2 := top + d1 * r1
			var p3 := top + d0 * r1
			if smooth:
				var n0 := (d0 + Vector3(0, slope, 0)).normalized()
				var n1 := (d1 + Vector3(0, slope, 0)).normalized()
				var fn := ((d0 + d1) * 0.5 + Vector3(0, slope, 0)).normalized()
				if (p1 - p0).cross(p2 - p0).dot(fn) > 0.0:
					v.append_array([p0, p2, p1, p0, p3, p2])
					n.append_array([n0, n1, n1, n0, n0, n1])
				else:
					v.append_array([p0, p1, p2, p0, p2, p3])
					n.append_array([n0, n1, n1, n0, n1, n0])
			else:
				var fn2 := ((d0 + d1) * 0.5 + Vector3(0, slope, 0)).normalized()
				_quad(v, n, p0, p1, p2, p3, fn2)
			if r1 > 0.01:
				_tri(v, n, top, p3, p2, Vector3.UP)
			_tri(v, n, base, p0, p1, Vector3.DOWN)

static func _tris(f: PackedFloat32Array, v: PackedVector3Array, n: PackedVector3Array) -> void:
	var i := 0
	while i + 8 < f.size():
		var a := Vector3(f[i], f[i + 1], f[i + 2])
		var b := Vector3(f[i + 3], f[i + 4], f[i + 5])
		var c := Vector3(f[i + 6], f[i + 7], f[i + 8])
		i += 9
		var nrm := -(b - a).cross(c - a)       # as written: the face whose corners run clockwise is the front
		if nrm.length_squared() < 1e-12:
			continue
		v.append_array([a, b, c])
		nrm = nrm.normalized()
		n.append_array([nrm, nrm, nrm])

func _prims() -> void:
	for grp in d.groups:
		var bymat: Dictionary = d.groups[grp]
		var detail := str(grp).begins_with("det_")
		for mname in bymat:
			var e: Dictionary = bymat[mname]
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			if e.has("box"):
				_boxes(_f32(e.box), v, n)
			if e.has("cyl"):
				_cyls(_f32(e.cyl), v, n)
			if e.has("tri"):
				_tris(_f32(e.tri), v, n)
			if v.is_empty():
				continue
			var lo := v[0]
			var hi := v[0]
			for p in v:
				lo = lo.min(p)
				hi = hi.max(p)
			var c := (lo + hi) * 0.5
			for k in v.size():
				v[k] -= c
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = n
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var mi := MeshInstance3D.new()
			mi.name = "%s_%s" % [grp, mname]
			mi.mesh = UvLay.wear(am, mats.get(mname), c)
			mi.material_override = mats.get(mname)
			mi.position = c
			if detail:
				mi.visibility_range_end = DETAIL_RANGE + (hi - lo).length() * 0.5
				mi.visibility_range_end_margin = 10.0
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if str(grp) == "far" or str(mname) in ["window", "window_dark", "lantern", "bell", "jelly", "glass"]:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
			if str(grp) == "far" and OS.get_cmdline_user_args().has("--corvaindebug"):
				print("far ", mname, " at ", c, " size ", hi - lo, " verts ", v.size())

# ---------------------------------------------------------------- the ground

func _terrain() -> void:
	var t: Dictionary = d.terrain
	var nn := int(t.n)
	var x0 := float(t.x0)
	var z0 := float(t.z0)
	var s := float(t.step)
	var H := _f32(t.heights)
	var K := Marshalls.base64_to_raw(t.kind)
	var v := PackedVector3Array()
	var nor := PackedVector3Array()
	v.resize(nn * nn)
	nor.resize(nn * nn)
	for j in nn:
		for i in nn:
			var k := j * nn + i
			v[k] = Vector3(x0 + i * s, H[k], z0 + j * s)
			var hl := H[k - 1] if i > 0 else H[k]
			var hr := H[k + 1] if i < nn - 1 else H[k]
			var hu := H[k - nn] if j > 0 else H[k]
			var hd := H[k + nn] if j < nn - 1 else H[k]
			nor[k] = Vector3(hl - hr, 2.0 * s, hu - hd).normalized()
	var i0 := PackedInt32Array()       # (packed arrays are values: one variable per surface, not an array of them)
	var i1 := PackedInt32Array()
	var i2 := PackedInt32Array()
	var i3 := PackedInt32Array()
	for j in nn - 1:
		for i in nn - 1:
			var a := j * nn + i
			var kind := K[a]
			if kind != 1 and (K[a + 1] == 1 or K[a + nn] == 1 or K[a + nn + 1] == 1):
				kind = 1         # the paving wins at its edges
			# a steep cell is always rock: where the street meets the Lantern Well's wall the paving used to leak down in rows of
			# sawteeth (the known seam on the well's north side)
			if maxf(maxf(H[a], H[a + 1]), maxf(H[a + nn], H[a + nn + 1])) - minf(minf(H[a], H[a + 1]), minf(H[a + nn], H[a + nn + 1])) > 2.2:
				kind = 2
			var q := PackedInt32Array([a, a + 1, a + nn, a + 1, a + nn + 1, a + nn])
			match kind:
				0: i0.append_array(q)
				1: i1.append_array(q)
				2: i2.append_array(q)
				_: i3.append_array(q)
	var idx := [i0, i1, i2, i3]
	var looks := [_style("moss", "#4A5A36", {"moss": 0.4, "scale": 1.6}), _style("flags", "#5B5650", {"scale": 0.42, "wet": 0.3, "moss": 0.25}),
		_style("rock", "#3B3C3D", {"moss": 0.35, "scale": 1.4, "wet": 0.2}), _style("pebble", "#6A6458", {"scale": 0.8, "wet": 0.3})]
	for kind in 4:
		if (idx[kind] as PackedInt32Array).is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nor
		arr[Mesh.ARRAY_INDEX] = idx[kind]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.name = "terrain_%s" % t.kinds[kind]
		mi.mesh = UvLay.wear(am, looks[kind])
		mi.material_override = looks[kind]
		root.add_child(mi)

func _sea() -> void:
	var sm := ShaderMaterial.new()
	sea_m = sm
	sm.shader = load("res://shaders/corvain_sea.gdshader")
	sm.set_shader_parameter("shallow", Color(0.16, 0.33, 0.35))
	sm.set_shader_parameter("deep", Color(0.03, 0.1, 0.13))
	sm.set_shader_parameter("scale", 1.0)
	sm.set_shader_parameter("strength", 0.6)
	var sea := float(d.sea)
	for part in [[Vector2(-1400, -1400), Vector2(1600, 2400)]]:
		var a: Vector2 = part[0]
		var b: Vector2 = part[1]
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = b - a
		pm.subdivide_width = 24
		pm.subdivide_depth = 24
		mi.mesh = pm
		mi.material_override = sm
		mi.position = Vector3((a.x + b.x) / 2.0, sea, (a.y + b.y) / 2.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.name = "sea"
		root.add_child(mi)

## streaks of rain in a box that goes where you go
func _rainfall() -> void:
	rain_fx = FxRain.new(true, 5600, Vector2(2.2, 0.7))
	rain_fx.name = "rainfall"
	root.add_child(rain_fx)
	lightning = FxStorm.new(true)
	lightning.far = 1500.0
	lightning.high = 560.0
	lightning.foot = float(d.sea)
	lightning.struck.connect(func(after: float):
		get_tree().create_timer(after).timeout.connect(room.sfx.bind("weather/thunder_" + ("near" if after < 4.5 else ("mid" if after < 7.0 else "far")), 0, -8.0, 1.0)))
	root.add_child(lightning)

func _rain_move() -> void:
	var on := rain > 0.05
	rain_fx.emitting = on
	rain_fx.amount_ratio = clampf(0.25 + rain * 0.45 + storm * 0.3, 0.0, 1.0)
	rain_fx.tint(Color(0.55, 0.58, 0.62).lerp(Color(0.1, 0.14, 0.22), night))
	lightning.storming = storm > 0.6
	if cloth_mat != null:
		cloth_mat.set_shader_parameter("wind", 0.22 + 0.25 * rain + 0.6 * storm)

## the sea follows the hour and the weather: dark and steel at night, grey and choppy in rain, white-capped in a storm
func _sea_mood() -> void:
	var calm := Color(0.16, 0.33, 0.35)
	var calm_d := Color(0.03, 0.1, 0.13)
	var sh := calm.lerp(Color(0.07, 0.14, 0.24), night).lerp(Color(0.2, 0.25, 0.27), rain * 0.8).lerp(Color(0.16, 0.24, 0.22), storm * 0.7)
	var dp := calm_d.lerp(Color(0.025, 0.055, 0.11), night).lerp(Color(0.05, 0.08, 0.1), rain * 0.8).lerp(Color(0.03, 0.06, 0.06), storm * 0.7)
	sea_m.set_shader_parameter("shallow", sh)
	sea_m.set_shader_parameter("deep", dp)
	sea_m.set_shader_parameter("strength", 0.6 + 0.6 * rain + 0.9 * storm)
	sea_m.set_shader_parameter("storm", storm)
	sea_m.set_shader_parameter("glint", night * (1.0 - 0.6 * rain))
	sea_m.set_shader_parameter("haze", Color(0.6, 0.67, 0.73).lerp(Color(0.09, 0.14, 0.24), night).lerp(Color(0.42, 0.44, 0.46), rain * 0.8))
	sea_m.set_shader_parameter("foam", clampf(0.3 * smoothstep(0.4, 1.0, rain) + 0.75 * storm, 0.0, 1.0))

# ---------------------------------------------------------------- the painted words

func _signs() -> void:
	for s in d.signs:
		var p := Vector3(s.pos[0], s.pos[1], s.pos[2])
		var yaw := float(s.yaw)
		var board: Array = s.get("board", [0.9, 0.4])
		var frag := str(s.get("shape", "")) == "fragment"
		var faces := [0.0, PI] if s.get("both", false) else [0.0]
		for f in faces:
			var b := Basis(Vector3.UP, yaw + f)
			var out := b.z * (float(s.get("lift", 0.02)) + 0.012)
			var lines := [str(s.text)]
			if str(s.get("sub", "")) != "" and not s.get("small", false):
				lines.append(str(s.sub))
			for li in lines.size():
				var l := Label3D.new()
				l.text = lines[li]
				l.font_size = 64
				l.outline_size = 0
				var chars := maxf(4.0, float(lines[li].length()))
				var wide := float(board[0]) * (0.86 if li == 0 else 0.92)
				var px := wide / (chars * 64.0 * 0.56)
				var tall := float(board[1]) * (0.42 if lines.size() > 1 and li == 0 else (0.22 if li > 0 else 0.62))
				px = minf(px, tall / 64.0)
				if li > 0:
					l.autowrap_mode = TextServer.AUTOWRAP_WORD
					l.width = wide / maxf(px, 0.0001)
					px = minf(float(board[1]) * 0.12 / 64.0, wide / (minf(chars, 26.0) * 64.0 * 0.56))
				l.pixel_size = px
				l.shaded = true
				l.double_sided = false
				l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
				l.modulate = Color(0.86, 0.8, 0.66, 0.55) if frag or s.get("faded", false) else Color(0.95, 0.88, 0.7)
				if s.get("small", false):
					l.modulate = Color(0.2, 0.17, 0.14)
				var dy := 0.0
				if lines.size() > 1:
					dy = float(board[1]) * (0.12 if li == 0 else -0.26)
				l.position = p + out + Vector3(0, dy, 0)
				l.basis = b
				l.visibility_range_end = 40.0 if not frag else 18.0
				root.add_child(l)

# ---------------------------------------------------------------- the lines across the well

func _lines() -> void:
	var rope := MultiMesh.new()
	var lant := MultiMesh.new()
	var flags := MultiMesh.new()
	var rope_x: Array[Transform3D] = []
	var lant_x: Array[Transform3D] = []
	var shapes := _washing()
	var cloth_x: Array = []
	var cloth_c: Array = []
	for i in shapes.size():
		cloth_x.append([] as Array[Transform3D])
		cloth_c.append([] as Array[Color])
	var flag_x: Array[Transform3D] = []
	var flag_c: Array[Color] = []
	var linen := [Color("e8e0cc"), Color("e8e0cc"), Color("7fa39a"), Color("b98a3c"), Color("c8998d")]
	var pen := [Color("5a2f2a"), Color("2f6470"), Color("b98a3c"), Color("e8dfc8"), Color("7fa39a")]
	for ln in d.lines:
		var a := Vector3(ln.a[0], ln.a[1], ln.a[2])
		var b := Vector3(ln.b[0], ln.b[1], ln.b[2])
		var sag := float(ln.sag)
		var rnd := RandomNumberGenerator.new()
		rnd.seed = int(ln.seed)
		var at := func(t: float) -> Vector3: return a.lerp(b, t) - Vector3(0, sag * sin(PI * t), 0)
		var segs := 10
		for k in segs:
			var p0: Vector3 = at.call(float(k) / segs)
			var p1: Vector3 = at.call(float(k + 1) / segs)
			var dirv := p1 - p0
			var xf := Transform3D(Basis.looking_at(dirv.normalized(), Vector3.UP).scaled(Vector3(1, 1, dirv.length())), (p0 + p1) * 0.5)
			rope_x.append(xf)
		var nitems := int(ln.n)
		var kind := str(ln.kind)
		var side := (b - a).normalized()
		var yaw := atan2(side.x, side.z)
		for k in nitems:
			var t := (k + 0.5) / nitems
			var p: Vector3 = at.call(t)
			if kind == "lantern":
				lant_x.append(Transform3D(Basis(), p - Vector3(0, 0.16, 0)))
			elif kind == "laundry":
				if rnd.randf() < 0.55:
					continue
				var w := rnd.randf_range(0.42, 0.6)
				var h := rnd.randf_range(0.5, 0.8)
				var sh := rnd.randi() % shapes.size()
				cloth_x[sh].append(Transform3D(Basis(Vector3.UP, yaw + PI / 2).scaled_local(Vector3(w, h, 1)), p - Vector3(0, 0.01, 0)))
				cloth_c[sh].append(linen[rnd.randi() % linen.size()])
			else:
				flag_x.append(Transform3D(Basis(Vector3.UP, yaw + PI / 2), p - Vector3(0, 0.02, 0)))
				flag_c.append(pen[k % pen.size()])
	var rm := BoxMesh.new()
	rm.size = Vector3(0.022, 0.022, 1.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color("8a7650")
	rmat.roughness = 1.0
	rm.material = rmat
	_mm(rope, rm, rope_x, [], "well_ropes")
	var jm := CylinderMesh.new()
	jm.top_radius = 0.05
	jm.bottom_radius = 0.09
	jm.height = 0.2
	jm.radial_segments = 8
	jm.rings = 1
	jm.material = mats.get("jelly")
	_mm(lant, jm, lant_x, [], "well_lanterns")
	cloth_mat = ShaderMaterial.new()
	cloth_mat.shader = _shader(CLOTH_SHADER)
	for k in shapes.size():
		shapes[k].surface_set_material(0, cloth_mat)
		_mm(MultiMesh.new(), shapes[k], cloth_x[k], cloth_c[k], "well_laundry_%d" % k)
	var tri := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.12, 0, 0), Vector3(0.12, 0, 0), Vector3(0, -0.27, 0)])
	arr[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	tri.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	tri.surface_set_material(0, cloth_mat)
	_mm(flags, tri, flag_x, flag_c, "well_pennants")

## washing that reads as washing from across the well: a shirt, a pair of long socks, a towel with a swinging hem.
## Unit shapes hanging from y 0.
static func _washing() -> Array[ArrayMesh]:
	var outlines := [
		[[-0.28, 0], [0.28, 0], [0.55, -0.22], [0.42, -0.4], [0.27, -0.3], [0.3, -1], [-0.3, -1], [-0.27, -0.3], [-0.42, -0.4], [-0.55, -0.22]],
		[[-0.34, 0], [-0.1, 0], [-0.1, -0.72], [0.02, -0.86], [-0.06, -1], [-0.28, -0.9], [-0.34, -0.76]],
		[[-0.45, 0], [0.45, 0], [0.5, -0.9], [0.25, -1], [0.0, -0.9], [-0.25, -1], [-0.5, -0.9]],
	]
	var out: Array[ArrayMesh] = []
	for k in outlines.size():
		var parts: Array = [outlines[k]]
		if k == 1:      # the second sock beside the first
			parts.append(outlines[k].map(func(p): return [p[0] + 0.5, p[1] * 0.92]))
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		for part in parts:
			var poly := PackedVector2Array()
			for p in part:
				poly.append(Vector2(p[0], p[1]))
			for i in Geometry2D.triangulate_polygon(poly):
				v.append(Vector3(poly[i].x, poly[i].y, 0))
				uv.append(Vector2(poly[i].x, -poly[i].y))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		var n := PackedVector3Array()
		n.resize(v.size())
		n.fill(Vector3.BACK)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.append(m)
	return out

func _mm(mm: MultiMesh, mesh: Mesh, xs: Array[Transform3D], cs: Array[Color], nm: String) -> void:
	if xs.is_empty():
		return
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not cs.is_empty()
	mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
		if mm.use_colors:
			mm.set_instance_color(i, cs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.name = nm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

# ---------------------------------------------------------------- trade smoke

func _smoke() -> void:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	tex.gradient = gr
	tex.width = 64
	tex.height = 64
	var pm := StandardMaterial3D.new()
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pm.vertex_color_use_as_albedo = true
	pm.albedo_texture = tex
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var quad := QuadMesh.new()
	quad.size = Vector2(1.5, 1.5)
	quad.material = Soft.puff(Color(0.95, 0.95, 0.96, 1.0), 0.2, 0.6, 0.015)
	var sq := QuadMesh.new()
	sq.size = Vector2(0.06, 0.06)
	var spm := pm.duplicate()
	sq.material = spm
	var scurve := Curve.new()
	scurve.add_point(Vector2(0, 0.35))
	scurve.add_point(Vector2(1, 2.4))
	for c in d.chimneys:
		var rate := float(c[3])
		var col: Array = c[4]
		var p := CPUParticles3D.new()
		p.mesh = quad
		p.amount = int(20 + 14 * rate)
		p.lifetime = 7.0
		p.preprocess = 7.0
		p.position = Vector3(c[0], c[1], c[2])
		p.direction = Vector3(0, 1, 0)
		p.spread = 12.0
		p.initial_velocity_min = 0.35 * rate + 0.2
		p.initial_velocity_max = 0.6 * rate + 0.3
		p.gravity = Vector3(0.18, 0.06, 0.08)
		p.damping_min = 0.05
		p.scale_amount_curve = scurve
		var ramp := Gradient.new()
		ramp.set_color(0, Color(col[0], col[1], col[2], 0.6))
		ramp.set_color(1, Color(col[0], col[1], col[2], 0.0))
		p.color_ramp = ramp
		p.visibility_range_end = 140.0
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(p)
		if c.size() > 5 and c[5]:          # the wand shop's sparks
			var sp := CPUParticles3D.new()
			sp.mesh = sq
			sp.amount = 14
			sp.lifetime = 2.2
			sp.position = p.position
			sp.direction = Vector3(0, 1, 0)
			sp.spread = 35.0
			sp.initial_velocity_min = 0.6
			sp.initial_velocity_max = 1.4
			sp.gravity = Vector3(0, -0.2, 0)
			var sr := Gradient.new()
			sr.set_color(0, Color(0.85, 0.7, 1.0, 1.0))
			sr.set_color(1, Color(0.6, 0.4, 1.0, 0.0))
			sp.color_ramp = sr
			sp.visibility_range_end = 90.0
			root.add_child(sp)

# ---------------------------------------------------------------- Gull Rock Light

func _beam() -> void:
	beam_node = Node3D.new()
	beam_node.name = "gull_rock_beam"
	beam_node.position = light_pos + Vector3(0, -2.0, 0)
	root.add_child(beam_node)
	beam_mat = ShaderMaterial.new()
	beam_mat.shader = _shader(BEAM_SHADER)
	var L := 520.0
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	for sg in [1.0, -1.0]:          # two beams back to back
		for flat in [true, false]:
			var w0 := 1.4
			var w1 := 34.0
			var a := Vector3(0, -w0, 0) if not flat else Vector3(0, 0, -w0)
			var b := Vector3(0, w0, 0) if not flat else Vector3(0, 0, w0)
			var c := Vector3(sg * L, w1, 0) if not flat else Vector3(sg * L, 0, w1)
			var e := Vector3(sg * L, -w1, 0) if not flat else Vector3(sg * L, 0, -w1)
			v.append_array([a, b, c, a, c, e])
			uv.append_array([Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = beam_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 600.0
	beam_node.add_child(mi)

func _far() -> void:
	if room.player != null:
		room.player.far = 2600.0
	for m in lamp_mats.get("light", []):
		lamp_mat = m

# ---------------------------------------------------------------- the hour and the weather

## wing.gd calls this with each mood's id (the hour, then the weather)
func mood(id: String) -> void:
	match id:
		"time_dawn": night_to = 0.45
		"time_day": night_to = 0.0
		"time_golden": night_to = 0.6
		"time_night", "time_moon": night_to = 1.0
		"rain_off": rain_to = 0.0
		"rain_drizzle": rain_to = 0.4
		"rain_steady": rain_to = 0.6
		"rain_storm": rain_to = 1.0
		"rain_fog": rain_to = 0.35
	storm_to = 1.0 if id == "rain_storm" else 0.0
	if id.begins_with("rain_"):
		mist = 1.0 if id == "rain_fog" else 0.0
		for md in room.data.moods:
			if str(md.id) == id:
				var c: Array = md.env.fog.color
				haze = Color(c[0], c[1], c[2])
		_glow()

func _glow() -> void:
	for m in lamp_mats.get("window", []):
		(m as ShaderMaterial).set_shader_parameter("lit_amount", maxf(smoothstep(0.1, 0.9, night), 0.5 * smoothstep(0.3, 1.0, rain)))
	for m in lamp_mats.get("bell", []):
		(m as StandardMaterial3D).emission_energy_multiplier = lerpf(0.1, 1.0, night)
	for m in lamp_mats.get("lantern", []):
		if m is StandardMaterial3D:
			m.emission_energy_multiplier = lerpf(0.15, 1.7, night)
	for jm in jelly_mats:
		jm.set_shader_parameter("energy", lerpf(0.12, 1.7, night))
		jm.set_shader_parameter("sink", 1.0 - smoothstep(0.2, 0.6, night))
	for m in ridge_mats:
		var far_ := float(ridge_mats[m])
		var k := clampf(maxf(0.62 * smoothstep(0.1, 1.0, rain), mist * 0.9) + far_ * 0.12 * maxf(rain, mist), 0.0, 0.96)
		(m as ShaderMaterial).set_shader_parameter("k", k)
		(m as ShaderMaterial).set_shader_parameter("haze", haze * lerpf(1.45, 0.3, night))      # the engine's fog renders brighter than its colour
		(m as ShaderMaterial).set_shader_parameter("dim", lerpf(0.85, 0.2, night))
	for m in far_mats:
		if m != lamp_mat:
			m.albedo_color = (far_base[m] as Color) * lerpf(0.85, 0.22, night)

## jump the slow fades to where the mood is heading (the visual check takes its pictures at once)
func snap() -> void:
	night = night_to
	rain = rain_to
	storm = storm_to
	wet = 0.12 + 0.78 * rain if rain > 0.05 else 0.12
	_glow()
	_rain_move()
	rain_fx._k = rain_fx.amount_ratio if rain_fx.emitting else 0.0
	if sea_m != null:
		_sea_mood()
	for m in roof_mats:
		m.set_shader_parameter("wet", wet)

func _process(dt: float) -> void:
	if room == null or room.player == null:
		return
	if room.player.far < 2000.0:
		room.player.far = 2600.0
	var was := night
	night = move_toward(night, night_to, dt * 0.25)
	var rain_was := rain
	rain = move_toward(rain, rain_to, dt * 0.2)
	var storm_was := storm
	storm = move_toward(storm, storm_to, dt * 0.2)
	var wet_to := 0.12 + 0.78 * rain if RainyDay.raining() or rain > 0.05 else 0.12
	var wet_was := wet
	wet = move_toward(wet, wet_to, dt * 0.1)
	if absf(was - night) > 0.0001 or absf(rain_was - rain) > 0.0001:
		_glow()
	_rain_move()
	if sea_m != null and (absf(was - night) > 0.0001 or absf(rain_was - rain) > 0.0001 or absf(storm_was - storm) > 0.0001):
		_sea_mood()
	if absf(wet_was - wet) > 0.0001:
		for m in roof_mats:
			m.set_shader_parameter("wet", wet)
	lamp_clock -= dt
	if lamp_clock <= 0.0:
		lamp_clock = 0.4
		_lamp_pool()
	if beam_node != null:
		var was_ang := beam_ang
		beam_ang = fmod(beam_ang + TAU * dt / BEAM_PERIOD, TAU)
		beam_node.rotation.y = beam_ang
		var lit := smoothstep(0.3, 0.7, night)
		beam_mat.set_shader_parameter("strength", lit * (0.22 + 0.18 * rain))
		# the beam's direction (+x of the node) against the way to the knoll and to you
		var to_k := Vector2(knoll.x - beam_node.position.x, knoll.y - beam_node.position.z)
		var ang_k := atan2(-to_k.y, to_k.x)
		if lit > 0.05 and _crossed(was_ang, beam_ang, ang_k):
			ripple = 0.0
		if lamp_mat != null:
			var to_p := Vector2(room.player.global_position.x - beam_node.position.x, room.player.global_position.z - beam_node.position.z)
			var off := absf(angle_difference(beam_ang, atan2(-to_p.y, to_p.x)))
			off = minf(off, absf(angle_difference(beam_ang + PI, atan2(-to_p.y, to_p.x))))
			lamp_mat.emission_energy_multiplier = lerpf(0.4, 5.0, lit) + lit * 40.0 * exp(-pow(off / 0.05, 2.0))
	if ripple >= 0.0:
		ripple += dt / 3.2
		var str_ := sin(PI * clampf(ripple, 0.0, 1.0)) * smoothstep(0.3, 0.8, night)
		for m in roof_mats:
			m.set_shader_parameter("beam_glint", Vector2(str_, 1.0 - ripple))
		if ripple > 1.0:
			ripple = -1.0
			for m in roof_mats:
				m.set_shader_parameter("beam_glint", Vector2.ZERO)

static func _crossed(a0: float, a1: float, target: float) -> bool:
	for t in [target, target + PI]:
		var d0 := angle_difference(a0, t)
		var d1 := angle_difference(a1, t)
		if signf(d0) != signf(d1) and absf(d0) < 0.5:
			return true
	return false

## the eight real lamp lights go to the jelly lanterns nearest you, within 15 m (5.6); the rest are glow alone
func _lamp_pool() -> void:
	var me: Vector3 = room.player.global_position
	var near: Array = []
	for p in lamps:
		var dd := p.distance_squared_to(me)
		if dd < LAMP_REACH * LAMP_REACH:
			near.append([dd, p])
	near.sort_custom(func(x, y): return x[0] < y[0])
	for i in N_LAMPS:
		var n: Node3D = room.nodes.get("vl%d" % i)
		if n == null:
			continue
		n.global_position = (near[i][1] as Vector3) - Vector3(0, 0.8, 0) if i < near.size() else Vector3(0, -400, 0)
