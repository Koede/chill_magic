extends "res://scripts/passage_kit.gd"
## The Catacomb, the ones who stayed (26 Dec 2026): stone ribs meet in a dark dome over a ring of still black water, and
## a cold little flame waits at each niche. Say hello to one and its flame climbs to the dome and becomes a star. When all
## six are up, the stars join into the shape they kept for whoever came to greet them: a cat, bowing.

const MID := Vector3(5.175, 0.0, 4.8)
## [where you greet them, their line]
const SOULS := [
	[Vector3(9.55, 1.55, 2.4), "Tobit, who kept the gardens. \"Mind the third step,\" says the air, fondly."],
	[Vector3(5.2, 1.55, 8.85), "Marrit, the night cook. You smell, very briefly, onions and butter."],
	[Vector3(0.6, 1.55, 7.8), "Little Ansa, who taught the cat to bow. The flame bobs: again, again."],
	[Vector3(0.6, 1.55, 1.9), "Brother Hollis, who rang for supper. One soft bell, a long way up."],
	[Vector3(2.7, 1.55, 0.6), "Nobody remembers this name. You say hello anyway. That flame burns the brightest."],
	[Vector3(8.0, 1.55, 0.6), "Pell, first of the lamp-trimmers. \"Still lit, is it? Good.\""],
]
## the bowing cat, on the dome (x, z from the middle, height)
const STARS := [Vector3(-1.5, 3.95, 0.5), Vector3(-0.75, 3.75, -0.55), Vector3(0.15, 3.9, -0.1), Vector3(0.9, 3.95, -0.45), Vector3(1.55, 3.7, -1.25), Vector3(1.35, 3.75, 0.55)]
const LINES := [[0, 1], [1, 2], [2, 3], [3, 4], [3, 5], [2, 5], [0, 2]]

var souls := []       # [flame, halo, light, up (0..1), greeted, thing]
var joined: Array = []
var lit := 0

func setup(r: Node3D) -> void:
	if not begin(r, 2614):
		return
	indoors = true
	clear_polish(func(_s, at): return at.y > 3.9)      # the straight beams would cross the dome
	_dome()
	_water()
	for i in SOULS.size():
		var at: Vector3 = SOULS[i][0]
		var f := airy(ball(0.05, at, shine("#c8e4ff", 2.2), 1.7, 10)) as MeshInstance3D
		var halo := airy(ball(0.13, at, _halo(), 1.3, 12)) as MeshInstance3D
		var card := QuadMesh.new()      # each is a small cold flame (magic_soul.gdshader), not a ball in a ball
		card.size = Vector2(0.34, 0.34)
		var fire := ShaderMaterial.new()
		fire.shader = preload("res://shaders/magic_soul.gdshader")
		f.mesh = card
		f.material_override = fire
		halo.visible = false
		var l := _light(at, 2.6)
		l.light_color = Color("8ab8ff")
		l.light_energy = 0.55
		souls.append([f, halo, l, 0.0, false, add_thing("say hello to the small flame", at, _greet.bind(i), 2.6)])
	motes(_ring_points(70), "p.y = fract(TIME * 0.05 + s) * 2.6; p.x = sin(TIME * 0.3 + s * 60.0) * 0.15;", 0.008, "#8ab8ff", 0.8, 0.8)

func _halo() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(0.3, 0.5, 1.0, 0.16)
	return m

func _ring_points(n: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in n:
		var a := rng.randf() * TAU
		var d := rng.randf_range(1.2, 2.3)
		out.append(MID + Vector3(cos(a) * d, 0.05, sin(a) * d))
	return out

## twelve ribs from a ring low on the walls' side up to a boss in the middle, over a midnight ceiling
func _dome() -> void:
	var stone := mat("#8a8a90", 0.85)
	cyl(3.4, 3.4, 0.02, Vector3(MID.x, 4.14, MID.z), mat("#0c1020", 1.0), 48)
	for k in 12:
		var a := TAU * (k + 0.5) / 12.0
		var pts := PackedVector3Array()
		for j in 11:
			var u := j / 10.0
			var d := 3.55 * (1.0 - u) + 0.2 * u
			pts.append(MID + Vector3(cos(a) * d, 2.5 + 1.62 * sin(u * PI / 2.0), sin(a) * d))
		_limb(pts, 0.11, 0.05, stone, 7)
		# a leaning standing stone under each rib's foot
		if k % 3 != 1:
			var foot := MID + Vector3(cos(a) * 3.55, 0.0, sin(a) * 3.55)
			cyl(0.2, 0.1, 2.55, foot + Vector3(0, 1.27, 0), mat("#54545a", 0.95), 6)
	for k in 90:      # the faint stars that were always there
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * 3.2
		ball(rng.randf_range(0.006, 0.016), MID + Vector3(cos(a) * d, 4.1, sin(a) * d), shine("#9ab0e0", 0.9), 1.0, 6)

func _water() -> void:
	var rim := mat("#9a9a94", 0.8)
	var still := StandardMaterial3D.new()
	still.albedo_color = Color("#05070d")
	still.roughness = 0.03
	still.metallic = 0.6
	var disc := func(radius: float, y: float, inner: float, m: Material) -> void:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 64:
			var a := TAU * k / 64.0
			var b := TAU * (k + 1) / 64.0
			var p := [Vector3(cos(a), 0, sin(a)), Vector3(cos(b), 0, sin(b))]
			for v in [p[0] * radius, p[1] * radius, p[1] * inner, p[0] * radius, p[1] * inner, p[0] * inner]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
		_mesh(st.commit(), m, MID + Vector3(0, y, 0))
	disc.call(1.75, 0.026, 1.05, still)
	disc.call(1.86, 0.03, 1.75, rim)
	disc.call(1.05, 0.03, 0.96, rim)

func _greet(i: int) -> void:
	var s: Array = souls[i]
	if s[4]:
		return
	s[4] = true
	lit += 1
	room.enabled[s[5]] = false
	room.sfx("chime", 0, -14.0, [0.5, 0.6, 0.67, 0.75, 0.9, 1.0][lit - 1])
	if lit == SOULS.size():
		found_one("Overhead the six stars join hands. It is a cat, bowing. Somebody down here remembers who taught it.", "Six hellos in the Catacomb made a bowing cat of stars")
	else:
		room.say("\"Hello,\" you say. " + SOULS[i][1], 5.5)

func _star(i: int) -> Vector3:
	return MID + Vector3(STARS[i].x, STARS[i].y, STARS[i].z)

func tick(dt: float) -> void:
	var all_up := true
	for i in souls.size():
		var s: Array = souls[i]
		var home: Vector3 = SOULS[i][0]
		var bob := Vector3(0, sin(t * 1.4 + i * 2.0) * 0.04, 0)
		if s[4]:
			s[3] = minf(1.0, s[3] + dt / 3.5)
		var u := smoothstep(0.0, 1.0, s[3])
		var at := home.lerp(_star(i), u) + Vector3(0, sin(u * PI) * 0.5, 0) + bob * (1.0 - u)
		s[0].position = at
		s[1].position = at
		s[1].scale = Vector3.ONE * (1.0 + 0.12 * sin(t * 3.0 + i))
		s[2].position = at + Vector3(0, -0.15, 0)
		all_up = all_up and s[3] >= 1.0
	if all_up and joined.is_empty():
		_join()

## line by line, each with its note; and the still ring of water keeps the same cat, so you see it without looking up
func _join() -> void:
	var tw := create_tween()
	for k in LINES.size():
		var l: Array = LINES[k]
		for y in [0.0, 1.0]:
			var a := _star(l[0])
			var b := _star(l[1])
			if y == 0.0:
				a.y = 0.05
				b.y = 0.05
			rod(a, b, 0.022, shine("#a8ccff", 1.8 if y > 0.0 else 0.9), 6)
			var line := airy(get_child(get_child_count() - 1)) as MeshInstance3D
			line.visible = false
			joined.append(line)
			tw.parallel().tween_callback(line.show).set_delay(0.0 if y == 0.0 else 0.001)
		tw.tween_callback(func(): room.sfx("chime", 0, -20.0, 0.75 + k * 0.07))
		tw.tween_interval(0.35)
	for i in STARS.size():
		for y in [_star(i).y, 0.05]:
			var p := _star(i)
			p.y = y
			var halo := airy(ball(0.2, p, _halo(), 1.0 if y > 1.0 else 0.04, 16)) as MeshInstance3D
			airy(ball(0.05, p, shine("#e8f2ff", 2.2 if y > 1.0 else 1.3), 1.0 if y > 1.0 else 0.15, 10))
			joined.append(halo)

func script_of_uses() -> Array:
	return spots.keys().map(func(i): return [i, 4.0])
