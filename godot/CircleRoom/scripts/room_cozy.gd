extends Node
## The reading bench, the turning shelf (music box on its far face, the seashell door to the Lantern Bath above it), every
## seat in the room, brewing a pot at the tea table and the wash stand. Ported from the "cozy" section and the blocks
## after it in web/bedroom/playable.html. The moving pieces are the exported model's own nodes, named below.

const BENCH_FRAME := "n1719"      # the wall frame the bench is drawn in (nookW)
const SHELF_FRAME := "n1746"      # the turning shelf's frame on the den wall (cabW)
var TEA_AT := Vector3(1.36, 0.0, 2.1)      # scripts/bubble_kitchen.gd moves it up with the table
const BENCH_TIME := 1.7
const SHELF_TIME := 1.9
const WALTZ := [76, 79, 84, 83, 79, 76, 77, 81, 84, 83, 0, 79, 76, 79, 84, 86, 84, 81, 79, 76, 74, 72, 0, 0, 74, 77, 81, 79, 76, 72, 74, 77, 83, 84, 0, 79, 81, 84, 88, 86, 83, 79, 77, 74, 71, 72, 0, 0]
const BREW_WORDS := ["make a fresh pot of tea", "pour hot water into the pot", "add a pinch of leaves", "the tea is steeping…", "pour the tea", "take a sip"]
const BREW_LINES := {0: "Oh, a fresh pot? Yes. Yes please. I will supervise.", 2: "Not too much! Well. A bit more. There.", 5: "Good? Is it good? Do not say it is good if it is not good. ...Say it is good."}
# the floor cushions: [bearing round the tea table] and [bearing round the den's middle]; the cushion at 325 is the first one
const TEA_CUSHIONS := [85, 150, 118, 250]
const DEN_CUSHIONS := [70, 145, 335]

var hands
var room
var me
var bench := {"on": false, "t": 0.0}
var box := {"on": false, "t": 0.0}
var bench_nodes := {}
var shelf_nodes := {}
var rest := {}                 # node -> its transform as exported (closed)
var bench_frame: Node3D
var shelf_frame: Node3D
var shell_open := 0.0
var shell_want := 0.0
var leaving := false
var tune_left := 0.0
var turn := 0.0
var player: AudioStreamPlayer3D
var tune: AudioStreamWAV
var brew := 0
var steep := 0.0
var tea_liquid: Array = []     # [mesh, material, its colour]
var towel: MeshInstance3D
var towel_mat: StandardMaterial3D
var towel_rest: Transform3D
var towel_step := 0
var damp := 0.0
var wob := 0.0

func setup(h) -> void:
	hands = h
	room = h.room
	me = h.me
	bench_frame = room.nodes[BENCH_FRAME]
	shelf_frame = room.nodes[SHELF_FRAME]
	for p in [["rig", "n1720"], ["cushion", "n1729"], ["bolster", "n1730"], ["back", "n1731"]]:
		bench_nodes[p[0]] = room.nodes[p[1]]
	for p in [["drum", "n1747"], ["lid", "n1769"], ["mech", "n1772"], ["bird", "n1775"], ["crank", "n1780"], ["shell", "n1786"], ["shell_lid", "n1797"]]:
		shelf_nodes[p[0]] = room.nodes[p[1]]
	bench_nodes["back_pad"] = bench_nodes.back.get_child(0)
	for n in bench_nodes.values() + shelf_nodes.values():
		rest[n] = n.transform
	_pose_bench()
	_pose_shelf()
	# the little pink light inside the shell: at the web's strength it burns the shelf white here
	for l in room.lamps:
		if l[0].global_position.distance_to(shelf_nodes.shell.global_position) < 0.12:
			l[1] *= 0.025
	_seashell()
	_things()
	_seats()
	_tea_things()
	_towel_things()
	_mirror()

# The web's shell was two smooth domes with wire hoops round them, which read as a sweet. Forest's pick instead: the
# Clam by Poly by Google (CC-BY 3.0, CREDITS.md), which came gaping a little with its hinge toward -z. Its outer shell is
# one piece, so it is parted at the middle: the lower half and the pink inside stay put, the upper is the lid that opens.
const CLAM_SIZE := 0.0014                    # the model is 200 long
const CLAM_HINGE := Vector3(0, 0, -101.5)    # in the model
const CLAM_GAPE := 0.15                      # radians the lid is let down to shut it

func _seashell() -> void:
	shelf_nodes.shell.position.z += 0.02
	for n in [shelf_nodes.shell.get_node("n1787"), shelf_nodes.shell_lid.get_node("n1798")]:
		n.visible = false
	var model: Node3D = load("res://model/shells/clam.glb").instantiate()
	var mesh: Mesh = model.find_children("*", "MeshInstance3D", true, false)[0].mesh
	var low := ArrayMesh.new()
	var lid := ArrayMesh.new()
	for i in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(i)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var halves := [PackedInt32Array(), PackedInt32Array()]
		var outer: bool = order.size() > 600      # the shell is 396 triangles, the pink inside 80
		for t in range(0, order.size(), 3):
			var middle := (points[order[t]] + points[order[t + 1]] + points[order[t + 2]]) / 3.0
			halves[1 if outer and middle.y > 0.0 else 0].append_array(order.slice(t, t + 3))
		var look: StandardMaterial3D = mesh.surface_get_material(i).duplicate()
		look.cull_mode = BaseMaterial3D.CULL_DISABLED      # open, you see inside it
		look.emission_enabled = true
		look.emission = look.albedo_color
		look.emission_energy_multiplier = 0.05
		for h in 2:
			if halves[h].is_empty():
				continue
			var part: ArrayMesh = [low, lid][h]
			arrays[Mesh.ARRAY_INDEX] = halves[h]
			part.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			part.surface_set_material(part.get_surface_count() - 1, look)
	model.free()
	var small := Basis.from_scale(Vector3.ONE * CLAM_SIZE)
	var under := Vector3(0, -0.01, -0.1)      # the hinge, in the shell's own space
	_half(shelf_nodes.shell, low, Transform3D(small, under - small * CLAM_HINGE))
	var shut := Basis(Vector3.RIGHT, CLAM_GAPE) * small
	var up: Vector3 = under - shelf_nodes.shell_lid.position      # the same hinge, from the lid
	_half(shelf_nodes.shell_lid, lid, Transform3D(shut, up - shut * CLAM_HINGE))

func _half(on: Node3D, mesh: Mesh, at: Transform3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = at
	on.add_child(mi)

func bench_point(x: float, y: float, z: float) -> Vector3:
	return bench_frame.to_global(Vector3(x, y, z))

func shelf_point(x: float, y: float, z: float) -> Vector3:
	return shelf_frame.to_global(Vector3(x, y, z))

func _things() -> void:
	# the bench: a drawer in the panelling between the desk and the cushion cupboard
	hands.add("seat_part", func(): return bench_point(0, 0.46, 1.68).lerp(bench_point(0, 0.3, 1.4), smoothstep(0.0, 1.0, bench.t)), 1.6,
		func(): return "" if hands.seat.get("id") == "bench" else ("push the bench back in" if bench.on else "pull out the reading bench"),
		func():
			bench.on = not bench.on
			hands.sound("drawer_open.ogg", -6.0)
			if bench.on:
				hands.noticed("room.read"))
	hands.add("box_part", hands.at(shelf_point(-0.19, 1.24, 1.68)), 1.45,
		func(): return "turn the shelf back" if box.on else "turn the shelf round",
		func():
			box.on = not box.on
			hands.sound("door_creak_open.ogg", -8.0, shelf_point(0, 1.24, 1.8))
			if box.on:
				hands.noticed("room.puzzleBox"))
	hands.add("musicbox", hands.at(shelf_point(0, 1.08, 1.7)), 1.4,
		func(): return "wind the music box" if box.t > 0.95 and tune_left <= 0.0 and not _other_music() else "",
		wind)
	var shell: Node3D = shelf_nodes.shell
	hands.add("shell", func(): return shell.global_position, 1.5,
		func(): return "open the seashell" if box.t > 0.95 and not leaving and not me.up else "",
		open_shell)

func open_shell() -> void:
	if leaving:
		return
	leaving = true
	shell_want = 1.0
	hands.sound("door_creak_open.ogg", Settings.DOOR_DB)
	await get_tree().create_timer(0.9).timeout
	if room.together != null and room.together.has_method("goodbye"):
		await room.together.goodbye()
	Slot.change_scene(self, "res://scenes/bath.tscn")

func _other_music() -> bool:
	return room.together != null and room.together.music != null and room.together.music.playing

# the box plays the room's waltz, a few soft sine notes of its own
static func melody(notes: Array, beat: float, loud: float) -> AudioStreamWAV:
	const RATE := 22050
	var n := int((notes.size() * beat + 1.8) * RATE)
	var mix := PackedFloat32Array()
	mix.resize(n)
	for i in notes.size():
		if notes[i] == 0:
			continue
		var f := 440.0 * pow(2.0, (notes[i] - 69) / 12.0)
		var from := int((0.2 + i * beat) * RATE)
		for part in [[1.0, loud], [2.0, loud * 0.32]]:
			var step: float = TAU * f * part[0] / RATE
			for j in mini(int(1.5 * RATE), n - from):
				var t := float(j) / RATE
				var env := t / 0.006 if t < 0.006 else exp(-(t - 0.006) * 3.4)
				mix[from + j] += sin(step * j) * env * part[1]
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(mix[i], -1.0, 1.0) * 32767.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = data
	return s

func wind() -> void:
	hands.sound("cup_clink_1.ogg", -10.0)
	if tune == null:
		tune = melody(WALTZ, 0.47, 0.16)
		player = AudioStreamPlayer3D.new()
		player.bus = &"Music"
		player.unit_size = 2.0
		player.max_db = 0.0
		room.add_child(player)
		player.position = shelf_point(0, 1.1, 1.75)
		player.stream = tune
	player.volume_db = 0.0
	player.play()
	tune_left = WALTZ.size() * 0.47 + 1.2
	hands.noticed("room.musicBox")

# ---------------------------------------------------------------- the moving pieces
static func seg(t: float, a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)

static func back(u: float) -> float:      # arrives a tenth too far, and comes home
	u = clampf(u, 0.0, 1.0) - 1.0
	return 1.0 + 2.70158 * u * u * u + 1.70158 * u * u

static func thump(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return 1.0 - absf(cos(u * PI * 2.5)) * (1.0 - u) * (1.0 - u)

# a node of the model, from how it was exported: a new position, extra turn and scale in its own frame
func _put(n: Node3D, pos: Vector3, extra := Basis.IDENTITY, size := Vector3.ONE) -> void:
	var was: Transform3D = rest[n]
	n.transform = Transform3D(was.basis * extra * Basis.from_scale(size), pos)

func _pose_bench() -> void:
	var p: float = bench.t
	var sy := lerpf(0.33, 1.0, back(seg(p, 0.5, 0.88)))
	var sb := lerpf(0.2, 1.0, back(seg(p, 0.66, 1.0)))
	var u := seg(p, 0.4, 0.86)
	var sz := lerpf(0.35, 1.0, smoothstep(0.0, 1.0, u))
	_put(bench_nodes.rig, Vector3(0, 0, -0.36 * back(seg(p, 0.0, 0.62))))
	# the export caught the cushions flat and the back lying down: their scales are set outright
	bench_nodes.cushion.transform = Transform3D(Basis.from_scale(Vector3(1, sy, 1)), Vector3(0, 0.435 + 0.045 * sy, 1.95))
	bench_nodes.bolster.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1, 1, sb)), Vector3(-0.27, 0.435 + 0.09 * sy + 0.065 * sb, 1.95))
	bench_nodes.back.transform = Transform3D(Basis(Vector3.RIGHT, lerpf(-PI / 2.0, 0.12, thump(u))), Vector3(0, lerpf(0.49, 0.468, smoothstep(0.0, 1.0, u)), 2.15))
	bench_nodes.back_pad.transform = Transform3D(Basis.from_scale(Vector3(1, 1, sz)), Vector3(0, 0.16, -0.03 * sz))

func _pose_shelf() -> void:
	var p: float = box.t
	var lid := back(seg(p, 0.8, 1.0))
	_put(shelf_nodes.drum, Vector3(0, 0, 1.8 + 0.012 * sin(PI * seg(p, 0.0, 0.2))), Basis(Vector3.UP, PI * back(seg(p, 0.12, 0.84))))
	_put(shelf_nodes.lid, rest[shelf_nodes.lid].origin, Basis(Vector3.RIGHT, -1.3 * lid))
	var mech: Node3D = shelf_nodes.mech
	_put(mech, rest[mech].origin, Basis.IDENTITY, Vector3(1, clampf(lid, 0.01, 1.0), 1))
	mech.visible = lid > 0.02
	var bird: Node3D = shelf_nodes.bird
	_put(bird, rest[bird].origin + Vector3(0, 0.002 * sin(turn * 2.0) if tune_left > 0.0 else 0.0, 0), Basis(Vector3.UP, turn))
	_put(shelf_nodes.crank, rest[shelf_nodes.crank].origin, Basis(Vector3.RIGHT, turn * 0.8))

# ---------------------------------------------------------------- the closet mirror (FWI-198)
# The closet's glass drew black: a polished surface with nothing to show. Like the bath's (scripts/bath_mirror.gd) it
# shows the real room from an eye behind the glass, in a small picture of its own, and you in it: your own body, dressed
# (scripts/own_body.gd), drawn for that eye only. The glass ends below your chin, as a plain wall mirror that low does.
const OwnBody := preload("res://scripts/own_body.gd")
const ONLY_IN_GLASS := 1 << 9
var glass: MeshInstance3D
var glass_view: SubViewport
var glass_eye: Camera3D
var glass_box := AABB()
var reflected: Node3D       # you
var glass_wait := 0.0
var glass_drawn := 0

func _mirror() -> void:
	var old := room.nodes.get("n2175") as MeshInstance3D
	if old == null:
		push_warning("circle room: the closet mirror is not in the model")
		return
	glass_box = old.global_transform * old.get_aabb()
	glass_view = SubViewport.new()
	glass_view.size = Vector2i(270, int(270.0 * glass_box.size.y / glass_box.size.x))
	glass_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	glass_view.use_hdr_2d = true      # keep what is brighter than white: the room's own tonemap squeezes it afterwards, exactly as it does the real thing
	glass_view.world_3d = room.get_viewport().find_world_3d()
	add_child(glass_view)
	glass_eye = Camera3D.new()
	var env: Environment = glass_view.world_3d.environment
	if env != null:      # plain light for the eye behind the glass: the room tonemaps the picture once more
		env = env.duplicate()
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.tonemap_exposure = 1.0
		env.glow_enabled = false
		env.ssao_enabled = false
		glass_eye.environment = env
	glass_view.add_child(glass_eye)
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D tex : filter_linear, repeat_disable;
void fragment() {
	// the picture is the scene in plain linear light (an HDR viewport, no tonemap, exposure 1); the room tonemaps the glass
	// like everything else, so with no gain at all the mirror shows what looking at the thing itself shows. Measured with
	// patches from 0.05 to 3.0 and three colours: identical pixels (the old 1.15 gain and the 8-bit viewport brightened the
	// darks by 5-27 % and clipped the brights, up to 13 % low).
	ALBEDO = texture(tex, vec2(1.0 - UV.x, UV.y)).rgb;
}
"""
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("tex", glass_view.get_texture())
	var q := QuadMesh.new()
	q.size = Vector2(glass_box.size.x, glass_box.size.y)
	glass = MeshInstance3D.new()
	glass.name = "ClosetGlass"
	glass.mesh = q
	glass.material_override = m
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.visible = false
	room.add_child(glass)
	glass.global_position = Vector3(glass_box.get_center().x, glass_box.get_center().y, glass_box.end.z + 0.0015)
	reflected = OwnBody.new()
	room.add_child(reflected)
	reflected.setup(room)
	if reflected.body.ready_ok:
		for mi in reflected.body.root.find_children("*", "MeshInstance3D", true, false):
			mi.layers = ONLY_IN_GLASS
		hands.me.cull_mask &= ~ONLY_IN_GLASS

func _look_in_glass(dt: float) -> void:
	if glass == null:
		return
	if glass_drawn == 3:      # until its picture has been drawn, what shows is whatever was left in the card's memory
		glass.visible = true
	var me = hands.me
	var eye: Vector3 = me.position
	var face := glass.global_position
	var far := eye.distance_to(face)
	var before: bool = eye.z > face.z + 0.05 and far < 5.5
	var standing: bool = before and far < 2.6 and not me.up and hands.seat.is_empty() and not me.occupied()
	if reflected.body.ready_ok:
		reflected.visible = standing
		reflected.body.visible = standing
		if standing:
			var back := Vector2(sin(me.yaw), cos(me.yaw)) * 0.12
			reflected.body._reset()
			reflected.body._pose_stand()
			reflected.body.global_transform = Transform3D(Basis(Vector3.UP, me.yaw), Vector3(me.pos.x + back.x, me.floor_y, me.pos.y + back.y))
	glass_wait += dt
	# drawn less (Forest, 11 Dec 2026: "the mirror to render less"): only while the glass is in your view, about twelve
	# times a second while you stand near it, once a second from across the room, never from behind it
	var seen: bool = (face - eye).normalized().dot(-me.global_basis.z) > 0.25
	if glass_drawn >= 3 and (not before or not seen or glass_wait < (0.08 if far <= 2.6 else 1.0)):
		return
	glass_wait = 0.0
	glass_drawn += 1
	if not before:
		eye = face + Vector3(0, 0.1, 1.2)
	# a window seen from behind: the eye as far behind the glass as yours is before it, the glass itself as its frame
	var behind := Vector3(eye.x, eye.y, 2.0 * face.z - eye.z)
	var deep := face.z - behind.z
	var near := deep + 0.01
	var grow := near / deep
	glass_eye.global_transform = Transform3D(Basis(Vector3.UP, PI), behind)
	glass_eye.cull_mask = 0xFFFFF
	glass_eye.set_frustum(glass_box.size.y * grow, Vector2(eye.x - face.x, face.y - eye.y) * grow, near, 30.0)
	var env: Environment = glass_view.world_3d.environment
	if env != null and glass_eye.environment != null:      # the hour changes the room's own light
		glass_eye.environment.ambient_light_color = env.ambient_light_color
		glass_eye.environment.ambient_light_energy = env.ambient_light_energy
	glass_view.render_target_update_mode = SubViewport.UPDATE_ONCE

# what the bench takes of the floor while it is out
func solids() -> Array:
	var out := []
	if bench.t > 0.15 and hands.seat.get("id") != "bench":
		for x in [-0.27, 0.0, 0.27]:
			var p := bench_point(x, 0, 1.6)
			out.append({"x0": p.x - 0.15, "x1": p.x + 0.15, "z0": p.z - 0.15, "z1": p.z + 0.15})
	return out

# ---------------------------------------------------------------- sitting: E sits you down, a step or E again and you are up
func _free(p: Vector3) -> bool:
	for who in room.NAMES:
		var q: Vector3 = room.person_pos(who)
		if Vector2(q.x - p.x, q.z - p.z).length() < 0.4:
			return false
	return true

func _seat(id: String, label: String, spot: Callable, up: float, look: Callable, ok: Callable, extra := {}) -> void:
	var eye := func(): return spot.call() + Vector3(0, up, 0)
	hands.add(id, spot, extra.get("reach", 1.6),
		func(): return label if hands.seat.is_empty() and not me.up and ok.call() and _free(spot.call()) else "",
		func(): hands.sit({"id": id, "eye": eye, "look": look, "ok": ok}), {"pri": extra.get("pri", -0.05)})

static func at(p: Vector3) -> Callable:
	return func(): return p

func _seats() -> void:
	var always := func(): return not hands.nook.inside
	var tea_up := func(): return room.parts.tea.t > 0.95
	var table: Callable = at(TEA_AT + Vector3(0, 0.4, 0))
	# the reading bench has a seat of its own: you look back into the room
	var sit_eye: Callable = func(): return bench_point(0.17, 1.25, 1.61)
	var out := bench_point(0.17, 0, 1.1)
	hands.add("bench_sit", func(): return bench_point(0, 0.8, 1.62), 1.7,
		func(): return "sit on the bench" if hands.seat.is_empty() and bench.t > 0.95 and not me.up else "",
		func(): hands.sit({"id": "bench", "eye": sit_eye, "look": at(Vector3(1.36, 0.95, 1.2)), "ok": func(): return bench.on, "out": Vector2(out.x, out.z)}))
	# the cushion nearest the hatch of the tea table has a seat a little back from it
	var first: Vector3 = hands.plan(-0.9 + cos(deg_to_rad(325)) * 0.5, 0.12, sin(deg_to_rad(325)) * 0.5)
	var first_eye: Vector3 = hands.plan(-0.9 + cos(deg_to_rad(325)) * 0.74, 0.66, sin(deg_to_rad(325)) * 0.74)
	_seat("tea_cushion", "sit down on the cushion", func(): return first, 0.0, table, tea_up)
	find_act("tea_cushion", func(): hands.sit({"id": "tea_cushion", "eye": at(first_eye), "look": table, "ok": tea_up}))
	for i in TEA_CUSHIONS.size():
		var a := deg_to_rad(TEA_CUSHIONS[i])
		var p: Vector3 = hands.plan(-0.9 + cos(a) * 0.74, 0.075, sin(a) * 0.74)
		# the cushion against the hearth is boxed in by the hearth and the table: it reaches a little further than the web's
		_seat("tea%d" % i, "sit down on the cushion", at(p), 0.58, table, tea_up, {"reach": 1.75 if i == 1 else 1.6})
	for i in DEN_CUSHIONS.size():
		var a := deg_to_rad(DEN_CUSHIONS[i])
		var p: Vector3 = hands.plan(2.04 + cos(a) * 0.92, -0.33, 2.27 + sin(a) * 0.92)
		_seat("den%d" % i, "sit down", at(p), 0.58, at(Vector3(1.36, 0.95, 1.2)), always)
	# the stool, only while the desk is folded down, and never outranking the desk's own prompt
	_seat("stool", "sit on the stool", at(hands.plan(1.68, 0.43, -0.3)), 0.62, at(hands.plan(2.15, 0.78, 0)), func(): return room.parts.desk.t > 0.5, {"pri": -0.4})
	_seat("bay", "sit in the window seat", at(hands.recess(135, 0, 0.52, 2.12)), 0.6, at(hands.recess(135, 0, 1.25, 2.9)), always)

func find_act(id: String, act: Callable) -> void:
	hands.find(id).act = act

# ---------------------------------------------------------------- brewing a fresh pot: five small steps, no failing it
func _tea_things() -> void:
	for mi: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.mesh is PrimitiveMesh:
			continue
		var c := mi.global_transform * mi.get_aabb().get_center()
		var m := mi.mesh.surface_get_material(0)
		var s := mi.get_aabb().size
		if Vector2(c.x - TEA_AT.x, c.z - TEA_AT.z).length() < 0.3 and s.y < 0.004 and s.x < 0.06 and m is BaseMaterial3D:
			var own: BaseMaterial3D = m.duplicate()
			mi.set_surface_override_material(0, own)
			tea_liquid.append([mi, own, own.albedo_color])
	hands.add("brew", hands.at(TEA_AT + Vector3(0, 0.42, 0)), 1.3,
		func():
			if room.parts.tea.t <= 0.95 or me.up or _bottle_game():
				return ""
			return BREW_WORDS[brew],
		advance, {"wide": true, "pri": 0.1})

func _bottle_game() -> bool:
	return room.together != null and room.together.get("bottle") != null and room.together.bottle.visible

func _tint(k: float) -> void:
	for l in tea_liquid:
		l[0].visible = k > 0.0
		l[1].albedo_color = Color(0.9, 0.85, 0.69).lerp(l[2], k)

func advance() -> void:
	if BREW_LINES.has(brew) and room.folk != null and not room.folk.away("juniper"):
		room.speech.text = "%s   %s" % [room.NAMES.juniper, BREW_LINES[brew]]
		room.speech.modulate.a = 1.0
		room.speech_t = 6.0
		room.folk.talk("juniper")
	match brew:
		0:
			_tint(0.0)
			hands.sound("cup_clink_1.ogg", -6.0, TEA_AT + Vector3.UP * 0.45)
		1, 4:
			hands.sound("tea_pour.ogg", -6.0, TEA_AT + Vector3.UP * 0.45)
			if brew == 1:
				hands.touched("juniper", "touchedKettle")
			if brew == 4:
				_tint(0.55)
		2:
			hands.sound("cloth_blanket_1.ogg", -14.0)
		3:
			return      # steeping: nothing to do but wait
		5:
			hands.sound("cup_clink_1.ogg", -6.0, TEA_AT + Vector3.UP * 0.45)
			_tint(0.25)
			brew = -1
	brew += 1
	if brew == 3:
		steep = 14.0

# ---------------------------------------------------------------- the wash stand: rinse your hands, dry them on the towel
func _towel_things() -> void:
	towel = room.nodes.get("n2179")
	if towel == null:
		return
	towel_mat = towel.mesh.surface_get_material(0).duplicate()
	towel.set_surface_override_material(0, towel_mat)
	towel_rest = towel.transform
	var spot := towel.global_position
	hands.add("wash", hands.at(spot), 1.5,
		func(): return "" if me.up else ("rinse your hands in the basin" if towel_step == 0 else "dry your hands on the towel"),
		wash_hands, {"wide": true})

func wash_hands() -> void:
	if towel_step == 0:
		hands.sound("tea_pour.ogg", -10.0, towel.global_position)
		towel_step = 1
	else:
		hands.sound("cloth_blanket_1.ogg", -8.0)
		wob = 1.0
		damp = minf(1.0, damp + 0.5)
		towel_step = 0
	# your eyes go to the towel for a moment
	var to: Vector3 = towel.global_position - me.position
	var tw := create_tween().set_parallel()
	tw.tween_property(me, "yaw", me.yaw + angle_difference(me.yaw, atan2(-to.x, -to.z)), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(me, "pitch", atan2(to.y, Vector2(to.x, to.z).length()), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _process(dt: float) -> void:
	if room == null:
		return
	for part in [[bench, BENCH_TIME], [box, SHELF_TIME]]:
		var p: Dictionary = part[0]
		var goal := 1.0 if p.on else 0.0
		if p.t != goal:
			var was: float = p.t
			p.t = move_toward(p.t, goal, dt / part[1])
			if p == box and p.t >= 0.8 and was < 0.8:
				hands.sound("cup_clink_1.ogg", -16.0, shelf_point(0, 1.1, 1.75))
			if p == bench:
				_pose_bench()
	if tune_left > 0.0:
		tune_left -= dt
		turn += dt * 4.0
		# never two tunes at once: it falls quiet when a dance or a lullaby begins
		if _other_music():
			tune_left = 0.0
		if tune_left <= 0.0:
			player.stop()
	_pose_shelf()
	_look_in_glass(dt)
	# furniture that arrives where you are standing eases you aside
	if bench.t > 0.0 and bench.t < 1.0 and not me.occupied() and hands.seat.is_empty():
		me.pos = me.collide(me.pos)
	shell_open += (shell_want - shell_open) * minf(1.0, dt * 7.0)
	_put(shelf_nodes.shell_lid, rest[shelf_nodes.shell_lid].origin, Basis(Vector3.RIGHT, -shell_open * 1.25))
	if brew == 3:
		steep -= dt
		if steep <= 0.0:
			brew = 4
			hands.sound("cup_clink_1.ogg", -10.0, TEA_AT + Vector3.UP * 0.45)
	if brew != 0 and not room.parts.tea.on:
		brew = 0
		_tint(1.0)
	if towel != null:
		damp = maxf(0.0, damp - dt / 70.0 * (1.0 + 2.5 * hands.fire.level))
		wob = maxf(0.0, wob - dt * 0.8)
		towel_mat.albedo_color = Color(0.91, 0.88, 0.81).lerp(Color(0.55, 0.56, 0.59), damp * 0.6)
		towel.transform = towel_rest * Transform3D(Basis(Vector3.BACK, sin(room.clock * 14.0) * 0.09 * wob * wob), Vector3())
