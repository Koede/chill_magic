extends "res://scripts/passage_kit.gd"
## The West Corridor, the corridor of winds (26 Dec 2026): sailcloth hangs from the vault and leans in the draught, the
## sea windows lay bars of light across the floor, and a wind cord at each end lets the whole sea wind in: the sails
## swing one after another, the harp of brass pipes rings, and a paper boat comes sailing down with something written in it.

const SAILS := ["#27506e", "#a8462e", "#e2d4b0", "#2e6a5a", "#c08a34"]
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
	for x in [3.6, 36.4]:
		_cord(x)

func _sails() -> void:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled;
uniform vec3 cloth : source_color;
uniform float swing = 0.0;
uniform float own = 0.0;
void vertex() {
	float down = 0.5 - VERTEX.y / 1.7;
	float w = sin(TIME * 1.1 + own + VERTEX.z * 2.0) * 0.05 + swing * (0.75 + 0.2 * sin(TIME * 7.0 + VERTEX.z * 5.0 + own));
	VERTEX.x += w * down * down + sin(VERTEX.z * 7.0) * 0.025;
	VERTEX.y += abs(w) * down * down * 0.4;
	if (down > 0.99) { VERTEX.y += abs(VERTEX.z) * 0.28; }
}
void fragment() {
	float stripe = step(0.72, fract(UV.y * 3.0));
	ALBEDO = mix(cloth, cloth * 0.55 + vec3(0.18), stripe * 0.6);
	ROUGHNESS = 0.95;
	BACKLIGHT = cloth * 0.4;
}"""
	var rope := mat("#8a7450", 0.9)
	var x := 3.0
	var k := 0
	while x < 38.0:
		var z := 1.64 + (0.62 if k % 2 else -0.62)
		var q := PlaneMesh.new()
		q.orientation = PlaneMesh.FACE_X
		q.size = Vector2(1.45, 1.7)
		q.subdivide_width = 12
		q.subdivide_depth = 14
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("cloth", Color(SAILS[k % SAILS.size()]))
		m.set_shader_parameter("own", k * 1.9)
		airy(_mesh(q, m, Vector3(x, 3.02, z)))
		rod(Vector3(x, 3.9, z - 0.8), Vector3(x, 3.9, z + 0.8), 0.028, mat("#5a3c22"), 6)
		for s in [-0.7, 0.7]:
			rod(Vector3(x, 3.9, z + s), Vector3(x, 4.38, z + s * 0.6), 0.007, rope, 4)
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

func _wind(x: float) -> void:
	if gust_t >= 0.0:
		return
	gust_from = x
	gust_t = 0.0
	for p in pipes:
		p[2] = false
	room.sfx("../window_rattle_gust", 0, -12.0, 0.9)
	room.say("The cord gives, and somewhere a shutter opens on the whole sea.", 3.0)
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
	if bars != null:
		bars.set_shader_parameter("day", day * day)

func tick(dt: float) -> void:
	_by_day()
	if gust_t >= 0.0:
		gust_t += dt
		var front := gust_t * 8.0
		for s in sails:
			var since: float = front - absf(s[1] - gust_from)
			var a := 0.0 if since < 0.0 else exp(-since / 14.0) * clampf(since / 2.0, 0.0, 1.0)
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
