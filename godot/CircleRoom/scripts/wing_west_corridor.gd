extends "res://scripts/passage_kit.gd"
## The West Corridor, the corridor of winds (26 Dec 2026): sailcloth hangs from the vault and leans in the draught, the
## sea windows lay bars of light across the floor, and a wind cord at each end lets the whole sea wind in: the sails
## swing one after another, the harp of brass pipes rings, and a paper boat comes sailing down with something written in it.

const SAILS := ["#3a7a9e", "#a8462e", "#e2d4b0", "#2e6a5a", "#c08a34"]
const WINDOWS := [6.0, 18.5, 29.0, 35.0]
const NOTES := [
	"Written on the boat: \"Low tide at six. Meet me where the corridor bends (it will).\"",
	"Written on the boat: \"I counted the sails. Thirteen going, fourteen coming back.\"",
	"Written on the boat: \"If you can read this, the wind likes you. It drops the others.\"",
	"Written on the boat: \"Gone to see the gulls. Keep my seat warm. It's the one in the alcove.\"",
]

var sails: Array = []       # [shader material, x]
var pipes: Array = []       # [pivot, x, rung]
var gust_from := 0.0
var gust_t := -1.0
var boat: Node3D
var boat_t := -1.0
var boats := 0
var boat_thing := -1
var rest := 0.0
var sea: ShaderMaterial
var fleet: Array = []      # [boat, how far off it starts, speed, lane, phase, size]
var bars: ShaderMaterial      # the slanting light, as strong as the day is
var days: Array = []          # [light, its strength at noon]

const RainyDay := preload("res://scripts/rainy_day.gd")

func setup(r: Node3D) -> void:
	if not begin(r, 2613):
		return
	indoors = true
	_sails()
	_light_bars()
	_harp()
	_boat()
	_sea()
	for x in [3.6, 36.4]:
		_cord(x)

func _sails() -> void:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled;
uniform vec3 cloth : source_color;
uniform float swing = 0.0;
uniform float own = 0.0;
uniform float day = 1.0;
void vertex() {
	float down = 0.5 - VERTEX.y / 1.7;
	float below = down * 1.7;                                   // how far under its yard
	float blown = swing * (1.15 + 0.12 * sin(TIME * 9.0 + VERTEX.z * 5.0 + own));
	float a = blown * sqrt(down);                               // the hem flies highest
	float belly = sin(down * 3.14159) * (0.16 + 0.05 * sin(TIME * 1.1 + own)) * (1.0 - 0.6 * UV.x * UV.x);
	VERTEX.y = 0.85 - below * cos(a);
	VERTEX.x += below * sin(a) + belly + sin(VERTEX.z * 7.0) * 0.025;
	if (down > 0.99) { VERTEX.y += abs(VERTEX.z) * 0.3; }
}
void fragment() {
	float stripe = step(0.72, fract(UV.y * 3.0));
	float fold = 0.78 + 0.22 * sin(UV.x * 17.0 + sin(UV.y * 4.0 + own));
	vec3 c = mix(cloth, cloth * 0.45 + vec3(0.35, 0.3, 0.22), stripe * 0.6) * fold;
	ALBEDO = c;
	ROUGHNESS = 0.95;
	// the sea light comes through the canvas, even on the dark ones
	EMISSION = (c + vec3(0.04, 0.035, 0.03)) * (0.12 + 0.3 * day + abs(swing) * 0.45) * (0.55 + 0.45 * UV.y);
}"""
	var rope := mat("#8a7450", 0.9)
	var x := 3.0
	var k := 0
	while x < 38.0:
		var z := 1.64 + (0.62 if k % 2 else -0.62)
		var q := PlaneMesh.new()
		q.orientation = PlaneMesh.FACE_X
		q.size = Vector2(1.25, 1.7)
		q.subdivide_width = 12
		q.subdivide_depth = 14
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("cloth", Color(SAILS[k % SAILS.size()]))
		m.set_shader_parameter("own", k * 1.9)
		airy(_mesh(q, m, Vector3(x, 2.88, z)))
		rod(Vector3(x, 3.76, z - 0.7), Vector3(x, 3.76, z + 0.7), 0.028, mat("#5a3c22"), 6)
		for s in [-0.7, 0.7]:
			rod(Vector3(x, 3.76, z + s * 0.85), Vector3(x, 4.38, z + s * 0.6), 0.007, rope, 4)
		sails.append([m, x])
		x += 2.8
		k += 1

## slanting bars of window light, and the dust in them
func _light_bars() -> void:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float day = 1.0;
void fragment() {
	float side = smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x);
	ALBEDO = vec3(1.0, 0.82, 0.55) * 0.11 * day * side * (1.0 - UV.y * 0.75);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	bars = m
	var at: Array[Vector3] = []
	for x in WINDOWS:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var v := [Vector3(x - 0.55, 2.55, 3.22), Vector3(x + 0.55, 2.55, 3.22), Vector3(x + 2.0, 0.035, 0.5), Vector3(x + 0.7, 0.035, 0.5)]
		var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for j in [0, 1, 2, 0, 2, 3]:
			st.set_uv(uv[j])
			st.add_vertex(v[j])
		airy(_mesh(st.commit(), m))
		var l := _light(Vector3(x + 1.2, 0.5, 1.0), 2.2)
		l.light_color = Color("ffcf90")
		days.append([l, 0.5])
		var fill := _light(Vector3(x, 2.4, 2.4), 7.5)      # (and what the pale stone makes of it: the corridor was darker by day than by night)
		fill.light_color = Color(1.0, 0.94, 0.84)
		days.append([fill, 1.5])
		for n in 30:
			var u := rng.randf()
			at.append(Vector3(x + rng.randf_range(-0.4, 0.5) + u * 1.3, 2.4 - u * 2.2, 3.1 - u * 2.4))
	motes(at, "p.x = sin(TIME * 0.3 + s * 50.0) * 0.12; p.y = cos(TIME * 0.23 + s * 31.0) * 0.1;", 0.007, "#ffe0b0", 0.6, 0.6)

## a harp of brass pipes under the vault, all down the corridor
func _harp() -> void:
	var brass := mat("#c89a48", 0.3, 0.8)
	for k in 12:
		var x := 4.4 + k * 2.8
		var pivot := airy(Node3D.new()) as Node3D
		pivot.position = Vector3(x, 4.0, 1.64)
		add_child(pivot)
		for j in 5:
			var h := 0.3 + 0.07 * ((k + j * 2) % 5)
			var p := airy(cyl(0.018, 0.018, h, Vector3.ZERO, brass, 8)) as MeshInstance3D
			p.reparent(pivot, false)
			p.position = Vector3(0, -h / 2.0 - 0.1, (j - 2) * 0.09)
		pipes.append([pivot, x, false])

func _cord(x: float) -> void:
	var red := mat("#9a2c24", 0.8)
	var z := 3.0
	rod(Vector3(x, 4.2, z), Vector3(x, 1.5, z), 0.016, red, 6)
	ball(0.07, Vector3(x, 1.45, z), red)
	cyl(0.075, 0.015, 0.17, Vector3(x, 1.3, z), mat("#c89a48", 0.3, 0.8), 10)
	add_thing("pull the wind cord", Vector3(x, 1.4, z), _wind.bind(x), 2.4)

func _boat() -> void:
	boat = airy(Node3D.new()) as Node3D
	add_child(boat)
	var paper := mat("#f2ead6", 0.9)
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bow := Vector3(0.24, 0.12, 0)
	var stern := Vector3(-0.24, 0.12, 0)
	var keel := Vector3(0, 0, 0)
	for s in [-1.0, 1.0]:
		for v in [bow, Vector3(0, 0.1, s * 0.11), keel, keel, Vector3(0, 0.1, s * 0.11), stern]:
			st.add_vertex(v)
	for v in [Vector3(-0.09, 0.1, 0), Vector3(0.09, 0.1, 0), Vector3(0, 0.28, 0)]:
		st.add_vertex(v)
	st.generate_normals()
	airy(_mesh(st.commit(), paper)).reparent(boat, false)
	boat.visible = false

## the sea comes in with the wind: water-light runs down the flags and a regatta of paper boats rides it
func _sea() -> void:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float from_x = 0.0;
uniform float front = -1.0;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float net(vec2 p) {
	for (int i = 1; i < 4; i++) {
		p += vec2(sin(p.y * 1.3 + TIME * 1.7 + float(i)), cos(p.x * 1.1 - TIME * 1.3)) * 0.55;
	}
	return pow(1.0 - abs(sin(p.x) * sin(p.y)), 7.0);
}
void fragment() {
	float behind = front - abs(at.x - from_x);
	float wet = step(0.0, behind) * exp(-max(behind - 6.0, 0.0) / 14.0);
	float crest = exp(-behind * behind * 0.8);                  // the white edge of the wave
	float banks = smoothstep(0.0, 0.45, UV.y) * smoothstep(1.0, 0.55, UV.y);
	float l = net(vec2(at.x + (at.x > from_x ? TIME : -TIME) * 1.5, at.z) * 3.2);
	ALBEDO = (vec3(0.04, 0.2, 0.26) * wet + vec3(0.35, 0.85, 0.8) * l * wet * 0.55 + vec3(0.8, 0.95, 1.0) * crest * 0.6) * (0.35 + 0.65 * banks);
}"""
	sea = ShaderMaterial.new()
	sea.shader = sh
	var q := PlaneMesh.new()
	q.size = Vector2(39.0, 2.7)
	airy(_mesh(q, sea, Vector3(20.0, 0.075, 1.64)))
	var hull: MeshInstance3D = boat.get_child(0)
	for k in 18:
		var b := airy(Node3D.new()) as Node3D
		add_child(b)
		var m := MeshInstance3D.new()
		m.mesh = hull.mesh
		m.material_override = mat(["#f2ead6", "#f2ead6", "#e8b8a8", "#b8d4e0", "#f0d890"][k % 5], 0.9)
		m.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.material_override.emission_enabled = true
		m.material_override.emission = m.material_override.albedo_color * 0.35
		b.add_child(m)
		b.visible = false
		fleet.append([b, 6.0 + k * 1.3, rng.randf_range(2.8, 4.4), rng.randf_range(0.8, 2.45), rng.randf() * TAU, rng.randf_range(1.5, 2.4)])

## each boat rides in from far off, then lifts off the water by your feet and spins away up into the vault
func _sail_fleet() -> void:
	var way := 1.0 if gust_from < 20.0 else -1.0
	sea.set_shader_parameter("from_x", gust_from)
	sea.set_shader_parameter("front", gust_t * 11.0 if gust_t >= 0.0 else -1.0)
	for b in fleet:
		var d: float = b[1] - b[2] * maxf(gust_t - 0.6, 0.0)      # still to come, along the corridor
		var up := clampf((2.6 - d) / 3.0, 0.0, 1.0)
		var x: float = gust_from + way * maxf(d, 2.6 - up * 1.2)
		var n: Node3D = b[0]
		n.visible = gust_t > 0.6 and up < 1.0 and x > 0.6 and x < 39.4
		n.position = Vector3(x, 0.08 + absf(sin(gust_t * 3.0 + b[4])) * 0.07 + up * up * 3.4, b[3] + sin(gust_t * 1.6 + b[4]) * 0.18)
		n.rotation = Vector3(sin(gust_t * 4.0 + b[4]) * 0.2 + up * 5.0, (PI if way > 0.0 else 0.0) + sin(gust_t * 2.0 + b[4]) * 0.3 + up * 7.0, 0.0)
		n.scale = Vector3.ONE * b[5] * (1.0 - up * 0.7)

func _wind(x: float) -> void:
	if gust_t >= 0.0:
		return
	gust_from = x
	gust_t = 0.0
	for p in pipes:
		p[2] = false
	room.sfx("../window_rattle_gust", 0, -12.0, 0.9)
	room.say("The cord gives, a shutter opens on the whole sea, and the sea comes in to look.", 4.0)
	# the boat comes from the far end and grounds near you
	boat_t = 0.0
	boat.visible = true
	if boat_thing >= 0:
		room.enabled[boat_thing] = false

func _read_boat() -> void:
	room.sfx("paper/paper_handle", 0, -10.0, 1.0)
	room.say(NOTES[(boats - 1) % NOTES.size()], 6.0)
	if boats == 3:
		found_one("Under the writing, very small: \"Third boat. You are a sailor of corridors now.\"", "A paper boat out of the West Corridor's wind")

func _by_day() -> void:
	var h: float = float(CastleTime.at(room).get("hour", 12.0))
	var day := smoothstep(6.0, 9.0, h) * (1.0 - smoothstep(16.5, 19.5, h)) * (0.65 if RainyDay.raining() else 1.0)
	for e in days:
		e[0].light_energy = e[1] * day
		e[0].visible = day > 0.01
	for e in sails:
		e[0].set_shader_parameter("day", day)
	if bars != null:
		bars.set_shader_parameter("day", day * day)

func tick(dt: float) -> void:
	_by_day()
	_sail_fleet()
	if gust_t >= 0.0:
		gust_t += dt
		var front := gust_t * 8.0
		for s in sails:
			var since: float = front - absf(s[1] - gust_from)
			var a := 0.0 if since < 0.0 else exp(-since / 36.0) * clampf(since / 1.5, 0.0, 1.0)
			s[0].set_shader_parameter("swing", a * (1.0 if gust_from < 20.0 else -1.0))
		for i in pipes.size():
			var p: Array = pipes[i]
			var since: float = front - absf(p[1] - gust_from)
			if since >= 0.0:
				p[0].rotation.z = sin(since * 1.1) * 0.35 * exp(-since / 16.0)
				if not p[2]:
					p[2] = true
					if i % 2 == 0:
						room.sfx("chime", 0, -22.0, [0.5, 0.6, 0.67, 0.75, 0.9, 1.0][(i / 2) % 6])
		if gust_t > 9.0:
			gust_t = -1.0
			for s in sails:
				s[0].set_shader_parameter("swing", 0.0)
	if boat_t >= 0.0:
		boat_t += dt
		var u := clampf(boat_t / 5.0, 0.0, 1.0)
		var from := 30.0 if gust_from < 20.0 else 10.0
		var to := gust_from + (1.6 if gust_from < 20.0 else -1.6)
		boat.position = Vector3(lerpf(from, to, u), lerpf(2.4, 0.04, smoothstep(0.35, 1.0, u)) + sin(boat_t * 5.0) * 0.08 * (1.0 - u), 1.9 + sin(boat_t * 2.0) * 0.5 * (1.0 - u))
		boat.rotation = Vector3(sin(boat_t * 4.0) * 0.3 * (1.0 - u), 0.0 if gust_from >= 20.0 else PI, 0.0)
		if u >= 1.0:
			boat_t = -1.0
			boats += 1
			var at := boat.position + Vector3(0, 0.15, 0)
			if boat_thing < 0:
				boat_thing = add_thing("read the paper boat", at, _read_boat, 2.6)
			else:
				room.data.ix[boat_thing].pos = [at.x, at.y, at.z]
				room.enabled[boat_thing] = true

func script_of_uses() -> Array:
	var cord: int = spots.keys().min()
	var out: Array = []
	for k in 3:
		out.append([cord, 10.0])
		out.append([-2, 1.0])      # the boat, once it has landed
	return out

func resolve(i: int) -> int:
	return boat_thing if i == -2 else i
