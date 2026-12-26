extends "res://scripts/passage_kit.gd"
## The Whispering Passage's candle niches and listening grille (25 Dec). The generated props were flat black boxes on the
## wall. Each niche is now a little stone arch with a lit candle that flickers; the grille is a brass lattice with the
## lamplight of the room behind it coming through, rising and falling with the voices. Doors, walls and lamps are untouched.
## (26 Dec) The brass throat: a speaking pipe runs the length of the passage under pointed oak ribs, with five trumpet
## mouths. Whisper into one and a bead of light runs off along the pipe to another mouth, which answers.

const Kit := preload("res://scripts/fine_kit.gd")
## [x, the wall's face z, +1 if the wall faces +z (north wall) else -1]
const NICHES := [[3.0, 0.0, 1.0], [7.0, 1.3, -1.0], [10.5, 0.0, 1.0]]
const GRILLE := [5.0, 0.0, 1.0]

## [x, side: -1 the north wall, +1 the south]
const HORNS := [[1.9, 1], [4.1, 1], [6.1, -1], [8.1, -1], [9.7, 1]]
const REPLIES := [
	"…from the Dining Hall end: \"Is that you? You still owe me a biscuit.\"",
	"…a child's voice, very close: \"I found the warm bit. Don't tell.\"",
	"…someone old, pleased: \"Sit up straight. Yes, I can hear you slouching.\"",
	"…two people at once: \"We were just saying your name!\" They were not.",
	"…nothing, and then a small, polite cough, and a door closing softly.",
]
const PIPE_Y := 2.02
const PIPE_Z := 0.65

var beads := []       # [mesh, light, from x, to x, time, the mouth that answers]
var mouths := []      # [glow material, light, how bright]
var spoken := {}
var flames := []      # [light, flame mesh, phase]
var voices: OmniLight3D
var grille_glow: StandardMaterial3D

func setup(r: Node3D) -> void:
	room = r
	indoors = true
	if not Slot.has(self, "--nodress"):
		_throat()
	for n in ["prop_candle_niche_a", "prop_candle_niche_b", "prop_candle_niche_c", "prop_grille"]:
		if room.nodes.has(n):
			room.nodes[n].visible = false
			room.nodes[n].set_meta("aim_hidden", true)
	var stone := Kit.pbr("dressed_stone", Color("b8a488"), 0.6, 0.9, 0.0, 0.9)
	var soot := Kit.flat(Color("24140c"), 0.95)
	var wax := Kit.flat(Color("e8d8b0"), 0.6)
	var brass := Kit.pbr("brass_aged", Color("c89a48"), 0.3, 0.6, 0.3, 0.4)
	var fire := StandardMaterial3D.new()
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire.albedo_color = Color(2.2, 1.35, 0.55)
	for i in NICHES.size():
		var x: float = NICHES[i][0]
		var z: float = NICHES[i][1]
		var d: float = NICHES[i][2]
		# the back of the recess, its jambs, a sill that stands proud and an arch of seven voussoirs
		_box(soot, Vector3(0.36, 0.34, 0.01), Vector3(x, 1.45, z + d * 0.006))
		_disc(soot, 0.18, Vector3(x, 1.62, z + d * 0.006))
		for s in [-1.0, 1.0]:
			_box(stone, Vector3(0.07, 0.36, 0.09), Vector3(x + s * 0.215, 1.44, z + d * 0.045))
		_box(stone, Vector3(0.56, 0.06, 0.15), Vector3(x, 1.25, z + d * 0.07))
		for k in 7:
			var a := PI * (k + 0.5) / 7.0
			var v := _box(stone, Vector3(0.095, 0.075, 0.09), Vector3(x + cos(a) * 0.215, 1.62 + sin(a) * 0.215, z + d * 0.045))
			v.rotation.z = a - PI / 2.0
		var h := 0.16 - 0.03 * i
		_round(wax, 0.028, h, Vector3(x, 1.28 + h / 2.0, z + d * 0.08))
		_round(brass, 0.05, 0.012, Vector3(x, 1.286, z + d * 0.08))
		var f := _ball(fire, 0.017, Vector3(x, 1.28 + h + 0.028, z + d * 0.08))
		f.scale = Vector3(1.0, 1.9, 1.0)
		var l := _glim(Color("ffaa55"), 0.55, 1.9, Vector3(x, 1.28 + h + 0.06, z + d * 0.16))
		flames.append([l, f, 2.1 * i])
	# the grille: warm light behind crossed brass bars in a riveted frame
	var x: float = GRILLE[0]
	var z: float = GRILLE[1]
	grille_glow = StandardMaterial3D.new()
	grille_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grille_glow.albedo_color = Color(0.62, 0.3, 0.09)
	_box(grille_glow, Vector3(0.6, 0.4, 0.008), Vector3(x, 1.7, z + 0.006))
	for k in range(-5, 6):
		for s in [-1.0, 1.0]:
			# a diagonal bar clipped to the 0.6 x 0.4 opening: y = s * (dx - c)
			var c := k * 0.1
			var x0 := maxf(-0.3, c - 0.2)
			var x1 := minf(0.3, c + 0.2)
			if x1 - x0 < 0.02:
				continue
			var mid := (x0 + x1) / 2.0
			var bar := _box(brass, Vector3((x1 - x0) * sqrt(2.0), 0.012, 0.012), Vector3(x + mid, 1.7 + s * (mid - c), z + 0.02))
			bar.rotation.z = s * PI / 4.0
	for s in [-1.0, 1.0]:
		_box(brass, Vector3(0.68, 0.04, 0.035), Vector3(x, 1.7 + s * 0.22, z + 0.022))
		_box(brass, Vector3(0.04, 0.4, 0.035), Vector3(x + s * 0.32, 1.7, z + 0.022))
		for u in [-1.0, 1.0]:
			_ball(brass, 0.016, Vector3(x + s * 0.32, 1.7 + u * 0.22, z + 0.045))
	voices = _glim(Color("ff9a40"), 0.6, 2.2, Vector3(x, 1.7, z + 0.22))

func _add(mesh: Mesh, mat_: Material, at: Vector3) -> MeshInstance3D:
	var m := _mesh(mesh, mat_, at)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

func _box(mat_: Material, size: Vector3, at: Vector3) -> MeshInstance3D:
	return _add(Kit.block(size, minf(0.006, minf(size.y, size.z) / 3.0)), mat_, at)

func _round(mat_: Material, radius: float, h: float, at: Vector3) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = h
	return _add(c, mat_, at)

func _disc(mat_: Material, radius: float, at: Vector3) -> void:
	_round(mat_, radius, 0.01, at).rotation.x = PI / 2.0

func _ball(mat_: Material, radius: float, at: Vector3) -> MeshInstance3D:
	return _add(ball_mesh(radius, 12), mat_, at)

func _glim(colour: Color, energy: float, reach: float, at: Vector3) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = colour
	l.light_energy = energy
	l.omni_range = reach
	l.position = at
	add_child(l)
	return l

## the ribs, the pipe and its five mouths
func _throat() -> void:
	var oak := mat("#3a2517", 0.75)
	var brass := mat("#b8862e", 0.35, 0.8)
	var x := 0.75
	while x < 12.8:
		# a pointed arch each side of the way, meeting high in the middle
		if absf(x - 11.8) > 0.7:
			for s in [-1.0, 1.0]:
				var pts := PackedVector3Array()
				for k in 9:
					var u := k / 8.0
					pts.append(Vector3(x, lerpf(0.0, 2.28, u if u < 0.6 else 0.6 + (u - 0.6)), 0.65 + s * (0.63 - 0.63 * pow(clampf((u - 0.55) / 0.45, 0.0, 1.0), 2.0))))
				_limb(pts, 0.05, 0.04, oak, 6)
		x += 1.25
	rod(Vector3(0.1, PIPE_Y, PIPE_Z), Vector3(12.9, PIPE_Y, PIPE_Z), 0.035, brass, 10)
	for i in HORNS.size():
		var hx: float = HORNS[i][0]
		var s: float = HORNS[i][1]
		var wall := 0.65 + s * 0.65
		var lip := Vector3(hx, 1.45, wall - s * 0.2)
		var drop_ := PackedVector3Array([Vector3(hx, PIPE_Y, PIPE_Z), Vector3(hx, 1.95, wall - s * 0.1), Vector3(hx, 1.62, wall - s * 0.04), Vector3(hx, 1.45, wall - s * 0.07), lip + Vector3(0, 0, s * 0.08)])
		_limb(drop_, 0.028, 0.028, brass, 8)
		var bell := CylinderMesh.new()
		bell.top_radius = 0.025
		bell.bottom_radius = 0.11
		bell.height = 0.14
		bell.cap_top = false
		bell.cap_bottom = false
		_add(bell, brass, lip + Vector3(0, 0, s * 0.02)).rotation.x = s * PI / 2.0
		var ring := TorusMesh.new()
		ring.inner_radius = 0.1
		ring.outer_radius = 0.125
		_add(ring, brass, lip - Vector3(0, 0, s * 0.05)).rotation.x = PI / 2.0
		var inner := shine("#ffb050", 0.12)
		_disc(inner, 0.055, lip + Vector3(0, 0, s * 0.015))
		mouths.append([inner, _glim(Color("ffb050"), 0.0, 1.4, lip - Vector3(0, 0, s * 0.15)), 0.0])
		add_thing("whisper into the brass horn", lip, _whisper.bind(i), 2.0)

func _whisper(i: int) -> void:
	var j: int = (i + 1 + rng.randi() % (HORNS.size() - 1)) % HORNS.size()
	mouths[i][2] = 1.0
	spoken[i] = true
	room.sfx("pipe/pipe_puff", 0, -14.0, 1.4)
	room.say("You whisper. The words go off along the pipe without you.", 2.0)
	var bead := airy(_ball(shine("#ffd890", 2.4), 0.055, Vector3(HORNS[i][0], PIPE_Y, PIPE_Z))) as MeshInstance3D
	beads.append([bead, _glim(Color("ffc070"), 0.9, 1.8, bead.position), HORNS[i][0], HORNS[j][0], 0.0, j])

func _arrive(j: int) -> void:
	mouths[j][2] = 1.4
	room.sfx("chime", 0, -20.0, 0.6 + 0.08 * j)
	if spoken.size() == HORNS.size():
		spoken[-1] = true
		found_one("From all five horns at once, in your own voice, the first thing you ever whispered here: \"hello?\" The passage has kept it for you.",
			"The Whispering Passage keeps what you tell it")
	else:
		room.say(REPLIES[j], 5.0)

func tick(dt: float) -> void:
	for i in range(beads.size() - 1, -1, -1):
		var b: Array = beads[i]
		b[4] += dt
		var u := clampf(b[4] / (0.6 + absf(b[3] - b[2]) * 0.25), 0.0, 1.0)
		b[0].position.x = lerpf(b[2], b[3], smoothstep(0.0, 1.0, u))
		b[1].position = b[0].position + Vector3(0, -0.12, 0)
		if u >= 1.0:
			b[0].queue_free()
			b[1].queue_free()
			beads.remove_at(i)
			_arrive(b[5])
	for m in mouths:
		m[2] = maxf(0.0, m[2] - dt * 0.35)
		m[1].light_energy = m[2] * 1.1
		m[0].albedo_color = Color("#ffb050") * (0.12 + m[2] * 1.8)
	for f in flames:
		var k: float = 1.0 + 0.13 * sin(t * 9.0 + f[2]) + 0.08 * sin(t * 23.0 + f[2] * 3.0)
		f[0].light_energy = 0.55 * k
		f[1].scale = Vector3(1.0, 1.9 * k, 1.0)
	if voices != null:
		# somebody talking on the other side: slow swells with a quicker chatter on top
		var v := 0.75 + 0.2 * sin(t * 1.3) + 0.12 * sin(t * 5.7) * maxf(0.0, sin(t * 0.7))
		voices.light_energy = 0.6 * v
		grille_glow.albedo_color = Color(0.62, 0.3, 0.09) * v

func script_of_uses() -> Array:
	return spots.keys().map(func(i): return [i, 3.5])
