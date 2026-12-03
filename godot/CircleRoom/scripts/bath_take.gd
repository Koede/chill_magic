class_name BathTake
extends BathWash
## The wash played back from a recording of the web bath (data/bath_take.json and model/LBTake.glb, made by
## scripts/godot/export_take_page.js): both attendants with their walking, arm reaches and faces, your own body and
## linen, every prop they pick up and pour, where your eyes go, and each line, splash and pour at its moment.
## Maren has no recording, so with her the plain version in bath_wash.gd runs instead.

const BASINS := [2.85, 4.15]
# where the recording seats you in the tub, and how far your eyes rest away from Elenwë, who sits on your left there
const SEAT := Vector2(3.20, 1.54)
const AWAY := 0.14
const OVER_YOU := ["step0", "step1"]      # the parts whose jugs are poured over you: the hair wash and the rinse
var jugs := 0                              # how many are tipped at once: in the rinse the second starts before the first ends
const IDS := {"elenwe": "elenwe", "wynn": "second"}

var data: Dictionary
var take: Dictionary = {}
var take_name := ""
var t := 0.0
var playing := false
var next_event := 0
var last_eye: Array = []
var stage: Node3D                   # the props and your linen
var props := []                     # nodes, in the recording's order
var cloth := []
var cloth_mesh := {}                # prop index -> MeshInstance3D for the towels, whose shape changes
var cloth_info := {}
var you: Node3D
var you_skel: Skeleton3D
var you_bones := []
var streams := []
var cup_steam: GPUParticles3D
var basin_steam := []
var ease_in := 1.0                  # 0 as a recording starts, 1 once it has her: no jumping into its first pose
const TURN := 14.0                  # radians a second: the recording's wrists and knees never flip faster than this
var steady := {}                    # who -> {"frame": int, "was": [...], "now": [...]}
var ease_from := {}                 # who -> {"q": [...], "xf": Transform3D}

static func available(bath) -> bool:
	return bath.second_name == "wynn" and FileAccess.file_exists("res://data/bath_take.json") and ResourceLoader.exists("res://model/LBTake.glb")

func setup(bath: Node3D) -> void:
	b = bath
	lines = JSON.parse_string(FileAccess.get_file_as_string("res://data/bath_lines.json"))
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/bath_take.json"))
	b.use.on_tub = enter
	b.use.prompt = _prompt
	for c in data.clothInfo:
		cloth_info[int(c.prop)] = c
	_hide_still_props()
	stage = load("res://model/LBTake.glb").instantiate()
	b.add_child(stage)
	for n in data.props:
		props.append(stage.find_child("prop_" + n, true, false))
	var i := 0
	while stage.find_child("cloth_%d" % i, true, false) != null:
		cloth.append(stage.find_child("cloth_%d" % i, true, false))
		i += 1
	_body()
	for k in 3:
		streams.append(_stream())
	cup_steam = _steam(0.05, 0.22, 0.28, 12, 0.10)
	cup_steam.emitting = false
	for z in BASINS:
		var s := _steam(0.12, 0.45, 0.45, 14, 0.07)
		s.position = Vector3(0.36, 0.98, z)
		basin_steam.append(s)
	# everything waits where the recording begins
	var first: Dictionary = data.takes.sit.frames[0]
	for k in props.size():
		_prop(k, first.props[k], first.props[k], 0.0)
	_show_you(false)

# the room model holds a still copy of every prop: hide those meshes
func _hide_still_props() -> void:
	for c in b.room_node.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		var at: Vector3 = mi.global_transform * mi.get_aabb().get_center()
		for p in data.centres:
			if at.distance_squared_to(Vector3(p[0], p[1], p[2])) < 0.0001:
				mi.visible = false
				break

func _body() -> void:
	var path := "res://model/folk/player-body.glb"
	if not ResourceLoader.exists(path):
		push_warning("no player body: run scripts/godot/extract_folk.py player")
		return
	you = load(path).instantiate()
	b.add_child(you)
	Folk.wear_swimsuit(you, false, Folk.YOUR_LINEN, true)
	you_skel = Folk._find_skel(you)
	for n in data.youBones:
		you_bones.append(you_skel.find_bone(n))
	for c in you.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4.0
	# the linen tied round you in the web bath (waist, lap, skirt) is dyed to match the wrap, so they read as one
	var linen := Cloth.linen(Folk.YOUR_LINEN)
	for k in mini(3, cloth.size()):
		for c in cloth[k].find_children("*", "MeshInstance3D", true, false) + [cloth[k]]:
			if c is MeshInstance3D:
				c.material_override = linen
	# the towel she wraps round you and the one Wynn lays over your shoulders: thick terry with rolled edges, not a
	# single sheet that shows as a pale slab from the side
	for k in range(3, cloth.size()):
		for c in cloth[k].find_children("*", "MeshInstance3D", true, false) + [cloth[k]]:
			if c is MeshInstance3D and c.mesh != null:
				c.mesh = Cloth.thick_from(c.mesh, 0.012)
				c.material_override = Cloth.terry(Cloth.CREAM if k == 3 else Cloth.ROSE, Cloth.SAGE)
	_carried_towels()

# The recording carries the towels by their transform only (its towels were cloth sheets with nothing to export). The two
# folded towels on the rail in the room are those towels: they go where the recording takes them, and away when it parks them.
var rail := {}           # prop index -> [MeshInstance3D, its transform at rest, the prop's transform at rest]
func _carried_towels() -> void:
	var first: Dictionary = data.takes.sit.frames[0]
	for i in cloth_info:
		var e: Dictionary = first.props[i]
		if not _placed(e):
			continue
		var home := _xf(e.x, e.x, 0.0)
		var best: MeshInstance3D = null
		var near := 0.35
		for mi: MeshInstance3D in b.room_node.find_children("*", "MeshInstance3D", true, false):
			var at: Vector3 = mi.global_transform * mi.get_aabb().get_center()
			if at.distance_to(home.origin) < near and mi.get_aabb().size.length() < 0.9 and not rail.values().any(func(r): return r[0] == mi):
				near = at.distance_to(home.origin)
				best = mi
		if best != null:
			rail[i] = [best, best.global_transform, home]

func _show_you(on: bool) -> void:
	if you != null:
		you.visible = on
	if not on:
		for c in cloth:
			c.visible = false

# Started while she is still on her way about the room, a recording slides her to its first place in EASE seconds, and the
# straight line there can lead through your head (FWI-105). Then she slides round you: [how far along she is nearest you,
# the step aside there], nothing at either end. Not if she hardly moves, and never into furniture, the water or the other.
const EASE := 0.6
const CLEAR := 0.5
func _bump(e: float, peak: float) -> float:
	return smoothstep(0.0, peak, e) if e < peak else 1.0 - smoothstep(peak, 1.0, e)

func _ease_round(who: String) -> Array:
	var start: Vector3 = ease_from[who].xf.origin
	var line := []      # [eased, where she would be, you, the other]
	for n in 25:
		var f: Dictionary = take.frames[mini(int(n / 24.0 * EASE * float(data.fps)), take.frames.size() - 1)]
		var e := smoothstep(0.0, 1.0, n / 24.0)
		var at := {}
		for name_ in IDS:
			if ease_from.has(IDS[name_]):
				var x: Array = f.figs[name_].x
				var s: Vector3 = ease_from[IDS[name_]].xf.origin
				at[IDS[name_]] = Vector2(s.x, s.z).lerp(Vector2(x[0], x[2]), e)
		var other: Array = at.keys().filter(func(w): return w != who)
		line.append([e, at[who], Vector2(f.eye[0], f.eye[2]), at[other[0]] if other else Vector2.INF])
	var near: Array = line[0]
	for l in line:
		if l[1].distance_to(l[2]) < near[1].distance_to(near[2]):
			near = l
	var way: Vector2 = line[-1][1] - Vector2(start.x, start.z)
	if near[1].distance_to(near[2]) > CLEAR - 0.05 or way.length() < 0.3 or near[0] < 0.05 or near[0] > 0.95:
		return []
	var out := way.normalized().orthogonal()
	if out.dot(near[1] - near[2]) < 0.0:
		out = -out
	for apart in [CLEAR, CLEAR - 0.1]:
		for far in [CLEAR, CLEAR - 0.08, CLEAR - 0.16]:
			for side in [out, -out]:
				var off: Vector2 = near[2] + side * far - near[1]
				if line.all(func(l): return _ease_clear(l, l[1] + off * _bump(l[0], near[0]), apart)):
					return [near[0], Vector3(off.x, 0.0, off.y)]
	return []

# no deeper into the furniture or the water there than on the straight line, and as far from the other
func _ease_clear(l: Array, p: Vector2, apart: float) -> bool:
	return b._collide(p).distance_to(p) <= b._collide(l[1]).distance_to(l[1]) + 0.12 and b._floor(p) > b._floor(l[1]) - 0.06 and (p.distance_to(l[3]) > apart or p.distance_to(l[3]) >= l[1].distance_to(l[3]))

func _stream() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.008
	cyl.bottom_radius = 0.014
	cyl.height = 1.0
	cyl.radial_segments = 8
	m.mesh = cyl
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/lion_stream.gdshader")
	m.material_override = sm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	b.add_child(m)
	return m

# a thin column of steam, for the cup and the basins
func _steam(spread: float, rise: float, size: float, amount: int, alpha: float) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 10.0
	pm.initial_velocity_min = rise / 4.0 * 0.7
	pm.initial_velocity_max = rise / 4.0 * 1.2
	pm.gravity = Vector3.ZERO
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = spread * 0.5
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.0))
	g.set_color(1, Color(1, 1, 1, 0.0))
	g.add_point(0.35, Color(1, 1, 1, 1.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size * 0.45
	q.material = Soft.material(Color(0.93, 0.95, 0.97, alpha * 2.2))
	var p := GPUParticles3D.new()
	p.process_material = pm
	p.draw_pass_1 = q
	p.amount = amount
	p.lifetime = 4.0
	p.preprocess = 2.0
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(p)
	return p

# ---------------------------------------------------------------- the presses
func _prompt():
	if not on or busy:
		return null
	if step < data.steps.size() - 1:
		return [data.steps[step + 1].label, press]
	return ["ask for your pipe", ask_for_pipe]

func enter() -> void:
	if on or busy or leaving:
		return
	on = true
	busy = true
	step = -1
	washed = false
	tea_done = false
	b.use.locked = true
	_play("sit")

func press() -> void:
	if not on or busy or step >= data.steps.size() - 1:
		return
	step += 1
	busy = true
	_play(data.steps[step].take)

func leave() -> void:
	if not on or busy and take_name == "finish":
		return
	washed = tea_done
	if not washed:
		_leave_early()
		return
	busy = true
	_play("finish")

# The recorded goodbye begins on the settee, so it only follows the tea. Standing up before that, you climb out on your own
# feet from wherever you are and the two of them go back to their places (FWI-177).
var leaving := false
func _leave_early() -> void:
	leaving = true
	var from := Vector3(b.pos.x, b.eye, b.pos.y)
	var in_water: bool = from.y < 1.55 and from.x > 1.7 and from.z < 4.0
	_done(false)      # they stay as they are while you climb out: setting off now, they would pass over you
	b.use.locked = true
	b.eye = from.y
	b.use._note(_line(_first_note("finish", 0)), 6.0)
	if in_water:
		var tw := create_tween()
		for way in OUT:
			if way.z < from.z - 0.2 or way.x > from.x + 0.3:
				continue      # already past it: you were still on your way in
			tw.tween_property(b, "pos", Vector2(way.x, way.z), 0.55)
			tw.parallel().tween_property(b, "eye", way.y, 0.55)
			tw.parallel().tween_property(b, "yaw", b.yaw + angle_difference(b.yaw, PI / 2), 0.55)
		await tw.finished
	else:
		var tw := create_tween()
		tw.tween_property(b, "eye", b.EYE, 0.5)
		await tw.finished
	b.eye = b.EYE
	b.use.locked = false
	leaving = false
	_send_back()
	await get_tree().create_timer(1.5).timeout
	if not on:
		b.use._note(_line(_first_note("finish", 1)), 6.0)
		b.actors.talk("second")

const OUT := [Vector3(3.20, 0.75, 1.75), Vector3(3.20, 0.75, 2.30), Vector3(3.00, 0.80, 2.90), Vector3(2.45, 1.10, 3.20), Vector3(2.15, 1.35, 3.25), Vector3(1.55, 1.62, 3.30)]

func _first_note(take_: String, n: int) -> String:
	var notes: Array = data.takes[take_].events.filter(func(e): return e[1] == "note")
	return str(notes[n][2][0]) if n < notes.size() else ""

var pipe_next := false
var tea_done := false

func ask_for_pipe() -> void:
	if on and not busy:
		pipe_next = true
		leave()

func _play(n: String) -> void:
	take_name = n
	take = data.takes[n]
	jugs = 0
	t = 0.0
	next_event = 0
	playing = true
	for who in b.folk:
		if b.actors != null:
			b.actors.driven[who] = false
	var e: Array = take.frames[0].eye.duplicate()
	e[3] = _from_her(e[3], Vector2(e[0], e[2])) + off_her      # as turned from her as the part before left you
	b.yaw = e[3]
	b.pitch = e[4]
	last_eye = e
	ease_in = 0.0
	ease_from = {}
	steady = {}
	for who in b.folk:
		var skel := Folk._find_skel(b.folk[who])
		var q := []
		for i in skel.get_bone_count():
			q.append(skel.get_bone_pose_rotation(i))
		ease_from[who] = {"q": q, "xf": b.folk[who].global_transform}
	for who in ease_from:
		ease_from[who].round = _ease_round(who)
	for name_ in take.pack:
		if IDS.has(name_):
			continue      # hers go back every frame in _pose(), under her skirt's drape: here they would show for a frame
		var still: Dictionary = take.pack[name_].still
		var skel := _skeleton(name_)
		if skel == null:
			continue
		for k in still:
			_set_bone(skel, name_, int(k), _quat(still[k]))

func _skeleton(name_: String) -> Skeleton3D:
	if name_ == "you":
		return you_skel
	var who: String = IDS.get(name_, "")
	if who == "" or not b.folk.has(who):
		return null
	return Folk._find_skel(b.folk[who])

func _set_bone(skel: Skeleton3D, name_: String, index: int, q: Quaternion) -> void:
	var i: int
	if name_ == "you":
		i = you_bones[index]
	else:
		i = skel.find_bone(data.bones[name_][index])
	if i >= 0:
		skel.set_bone_pose_rotation(i, q)

func _quat(a: Array, at := 0) -> Quaternion:
	return Quaternion(a[at], a[at + 1], a[at + 2], a[at + 3]).normalized()

# a towel parked out of sight has no transform in the recording (null, or a row of nulls)
func _placed(e: Dictionary) -> bool:
	var x = e.get("x")
	return x is Array and x.size() >= 10 and not x.has(null)

# a recorded transform: position, rotation, scale
func _xf(a: Array, c: Array, k: float) -> Transform3D:
	var p := Vector3(a[0], a[1], a[2]).lerp(Vector3(c[0], c[1], c[2]), k)
	var q := _quat(a, 3).slerp(_quat(c, 3), k)
	var s := Vector3(a[7], a[8], a[9])
	return Transform3D(Basis(q) * Basis.from_scale(s.max(Vector3.ONE * 0.0001)), p)

func _prop(i: int, e0: Dictionary, e1: Dictionary, k: float) -> void:
	var n: Node3D = props[i]
	if n == null:
		return
	if rail.has(i):
		var r: Array = rail[i]
		r[0].visible = e0.show and _placed(e0)
		if not r[0].visible:
			return
		r[0].global_transform = _xf(e0.x, e1.x if _placed(e1) else e0.x, k) * (r[2] as Transform3D).affine_inverse() * (r[1] as Transform3D)
		return
	if cloth_info.has(i):
		# a towel is drawn from its recorded shape rather than moved as a solid thing
		n.visible = false
		if e0.has("verts"):
			_towel_shape(i, e0)
		if cloth_mesh.has(i):
			cloth_mesh[i].visible = e0.show
			cloth_mesh[i].global_transform = _xf(e0.vx, e0.vx, 0.0) if e0.has("vx") else cloth_mesh[i].global_transform
		return
	n.visible = e0.show
	n.global_transform = _xf(e0.x, e1.x, k)

# a jug or ewer held in a lap sits against her, not inside her: the recording's own people are a little slimmer
const TORSO := 0.13
func _clear_of_bodies(i: int) -> void:
	var n: Node3D = props[i]
	if n == null or not n.visible or cloth_info.has(i):
		return
	var r := 0.0
	var mid := n.global_position
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		var box: AABB = mi.global_transform * mi.get_aabb()
		mid = box.get_center()
		r = maxf(r, box.size.length() * 0.3)
	for who in b.folk:
		var skel := Folk._find_skel(b.folk[who])
		var lo: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Hips")).origin
		var hi: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_C_UpperChest")).origin
		var on := Geometry3D.get_closest_point_to_segment(mid, lo, hi)
		var away := mid - on
		away.y = 0.0
		var need := TORSO + r - away.length()
		if need > 0.0 and away.length() > 0.01:
			n.global_position += away.normalized() * need

func _towel_shape(i: int, e: Dictionary) -> void:
	var info: Dictionary = cloth_info[i]
	if info.index == null:
		return
	var v: Array = e.verts
	var verts := PackedVector3Array()
	verts.resize(v.size() / 3)
	for j in verts.size():
		verts[j] = Vector3(v[j * 3], v[j * 3 + 1], v[j * 3 + 2])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in verts:
		st.add_vertex(p)
	var index: Array = info.index
	# three.js winds triangles the other way from Godot
	for j in range(0, index.size(), 3):
		st.add_index(index[j])
		st.add_index(index[j + 2])
		st.add_index(index[j + 1])
	st.generate_normals()
	if not cloth_mesh.has(i):
		var mi := MeshInstance3D.new()
		var m := StandardMaterial3D.new()
		var c: Array = info.color
		m.albedo_color = Color(c[0], c[1], c[2]).linear_to_srgb()
		m.roughness = 1.0
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
		b.add_child(mi)
		cloth_mesh[i] = mi
	cloth_mesh[i].mesh = st.commit()

func _pose(dt: float) -> void:
	var frames: Array = take.frames
	ease_in = minf(1.0, ease_in + dt / EASE)
	var at := clampf(t * float(data.fps), 0.0, frames.size() - 1.0)
	var i := int(at)
	var j := mini(i + 1, frames.size() - 1)
	var k := at - i
	var f0: Dictionary = frames[i]
	var f1: Dictionary = frames[j]
	for name_ in IDS:
		var who: String = IDS[name_]
		if not b.folk.has(who):
			continue
		var node: Node3D = b.folk[who]
		var g0: Dictionary = f0.figs[name_]
		node.visible = g0.show
		node.global_transform = _xf(g0.x, f1.figs[name_].x, k)
		var eased := smoothstep(0.0, 1.0, ease_in)
		if ease_in < 1.0 and ease_from.has(who):
			node.global_transform = (ease_from[who].xf as Transform3D).interpolate_with(node.global_transform, eased)
			var off: Array = ease_from[who].round
			if not off.is_empty():
				node.global_position += off[1] * _bump(eased, off[0])
		if who == "second":
			drawn = _draw_back()
			at_second = node.global_position
			node.global_position += drawn
			_step_round(node, dt)
		_out_of_your_view(who, node)
		var skel := _skeleton(name_)
		# the bones the recording holds still go back first, every frame: the drape and her breathing are laid on top
		var still: Dictionary = take.pack[name_].still
		for s in still:
			_set_bone(skel, name_, int(s), _quat(still[s]))
		var moving: Array = take.pack[name_].moving
		for m in moving.size():
			_set_bone(skel, name_, int(moving[m]), _quat(g0.q[m]).slerp(_quat(f1.figs[name_].q[m]), k))
		if ease_in < 1.0 and ease_from.has(who):
			var from: Array = ease_from[who].q
			for n in from.size():
				skel.set_bone_pose_rotation(n, (from[n] as Quaternion).slerp(skel.get_bone_pose_rotation(n), eased))
		var actor: Dictionary = b.actors.folk_ids[who]
		actor.walker.reset()      # the recording's own steps are the web's walk
		_steady(who, skel, dt)
		if who == "second":
			b.actors.drape(who)
		b.actors.clear_arms(b.actors.folk_ids[who], dt)      # her hands never hang inside her skirt
		if playing:
			var fig: Dictionary = b.actors.folk_ids[who]
			for s in data.face.size():
				b.actors._shape(fig, data.face[s], lerpf(g0.face[s], f1.figs[name_].face[s], k))
		else:
			# between presses they keep breathing, blinking and watching you
			var fig: Dictionary = b.actors.folk_ids[who]
			for bone in fig.base:
				fig.base[bone] = skel.get_bone_pose_rotation(fig.bones[bone])
			for s in fig.sway:
				s[1] = skel.get_bone_pose_rotation(s[0])
			b.actors._animate(fig, dt, b.cam.global_position)
	if you != null and f0.you != null:
		you.visible = f0.you.show
		you_skel.global_transform = _xf(f0.you.x, f1.you.x, k)
		for s in take.pack.you.still:      # back first, every frame, so reaching for the rail never builds on itself
			_set_bone(you_skel, "you", int(s), _quat(take.pack.you.still[s]))
		var moving: Array = take.pack.you.moving
		for m in moving.size():
			_set_bone(you_skel, "you", int(moving[m]), _quat(f0.you.q[m]).slerp(_quat(f1.you.q[m]), k))
		var root: int = you_bones[0]
		if root >= 0:
			you_skel.set_bone_pose_position(root, Vector3(f0.you.p[0], f0.you.p[1], f0.you.p[2]))
		legs_up = _legs_up()
		BathBody.legs_to_rail(you_skel, legs_up, MAKE_ROOM)
		# no head in this model: fold the neck away so looking down never shows into it
		var neck := you_skel.find_bone("J_Bip_C_Neck")
		if neck >= 0:
			you_skel.set_bone_pose_scale(neck, Vector3.ONE * 0.001)
	for p in props.size():
		_prop(p, f0.props[p], f1.props[p], k)
		if drawn.length() > 0.01:
			_carry_along(p, f0.props[p].has("vx"))
		_clear_of_bodies(p)
	for c in cloth.size():
		cloth[c].visible = f0.cloth[c].show
		cloth[c].global_transform = _xf(f0.cloth[c].x, f1.cloth[c].x, k)
		if c == 1 and legs_up > 0.04:      # the loose linen over your lap is laid aside: your wrap, which is you, goes with your legs
			cloth[c].visible = false
	# water running from whatever is tipped
	for s in streams.size():
		var on_: bool = s < f0.lips.size()
		streams[s].visible = on_
		if on_:
			var lip := Vector3(f0.lips[s][0], f0.lips[s][1], f0.lips[s][2])
			var over_tub := lip.x > 2.0 and lip.x < 4.4 and lip.z > 1.3 and lip.z < 4.5
			var bottom := -0.12 if over_tub else 0.56
			var length := clampf(lip.y - bottom, 0.02, 1.2)
			streams[s].global_transform = Transform3D(Basis.from_scale(Vector3(1, length, 1)), lip - Vector3(0, length * 0.5, 0))
	# your eyes go where the web bath takes them; the mouse still looks about on top of that
	if playing:
		var e0: Array = f0.eye
		var e1: Array = f1.eye
		b.pos = Vector2(lerpf(e0[0], e1[0], k), lerpf(e0[2], e1[2], k))
		b.floor_y = 0.0
		b.eye = lerpf(e0[1], e1[1], k)
		if take_name == "step2" and b.pos.x > 1.9:      # the recorded climb ducks you under the water (FWI-160)
			b.eye = maxf(b.eye, e0[1] if i < 2 else 0.38)
		var yaw_now := _from_her(lerp_angle(e0[3], e1[3], k), b.pos)
		yaw_now = _off_her(yaw_now, dt)
		var pitch_now := lerpf(e0[4], e1[4], k)
		b.yaw += angle_difference(last_eye[3], yaw_now)
		b.pitch = clampf(b.pitch + pitch_now - last_eye[4], -1.4, 1.4)
		last_eye = [0, 0, 0, yaw_now, pitch_now]

# Your view is turned a little further from Elenwë than the recording's (design bible rows 42 and 68): seated in the tub
# it never turns round her way and rests a little to the other side, so it stays on hands, water, foam and the room. Away
# from the seat it is the recording's own again, and the two pass into each other as you sit down and climb out.
func _from_her(yaw: float, at: Vector2) -> float:
	var left := angle_difference(PI, yaw)      # the tub is faced at PI; her side is the positive one
	var seated := 1.0 - smoothstep(0.15, 0.6, at.distance_to(SEAT))
	return yaw + seated * (minf(left, 0.0) - AWAY - left)

# And at the towel and the tea, where she stands or sits a step from you, your view is turned from her as far as keeps her
# out of the picture (turn_off in bath_wash.gd), easing in and out as she walks up and settles.
var off_her := 0.0
func _off_her(yaw: float, dt: float) -> float:
	var want := 0.0
	if TURN_FROM_HER.has(take_name) and b.folk.has("elenwe"):
		var skel := Folk._find_skel(b.folk["elenwe"])
		var her: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Hips")).origin
		want = turn_off(yaw, b.pos, Vector2(her.x, her.z), TURN_FROM_HER[take_name])
	off_her = move_toward(off_her, want, dt * 3.0)
	return yaw + off_her

# The recording walks the second attendant straight through Elenwë on the way to the towels. She steps round her
# instead: whenever the two would come closer than ROUND, she is moved aside (to the side she is already on, away from
# Elenwë's line), easing in and out so she never jumps.
const ROUND := 0.62
var aside := Vector3.ZERO
# and at the towel step she draws back in good time to let Elenwë by, then comes in again: [frames she starts, is there,
# starts back, is back, how far]. She drifts, as ghosts do; what she carries goes with her.
const DRAW_BACK := {"step2": [28, 40, 76, 92, Vector3(-0.66, 0, -0.5)],      # early: she comes up beside your way out
	"step3": [0, 6, 20, 34, Vector3(0, 0, -0.35)]}      # and sets off for the tea a moment after you, not through you (FWI-105)
var drawn := Vector3.ZERO
func _draw_back() -> Vector3:
	if not DRAW_BACK.has(take_name):
		return Vector3.ZERO
	var d: Array = DRAW_BACK[take_name]
	var f := t * float(data.fps)
	return d[4] * smoothstep(d[0], d[1], f) * (1.0 - smoothstep(d[2], d[3], f))

func _step_round(node: Node3D, dt: float) -> void:
	var want := Vector3.ZERO
	if b.folk.has("elenwe") and b.folk["elenwe"].visible and node.visible:
		var d: Vector3 = node.global_position - b.folk["elenwe"].global_position
		d.y = 0.0
		if d.length() < ROUND:
			var away := d.normalized() if d.length() > 0.02 else node.global_basis.x.normalized()
			want = away * (ROUND - d.length())
	aside = aside.move_toward(want, dt * 2.0)
	node.global_position += aside
	drawn += aside

# The leg wash (design bible row 73): in the rinse, as she comes to your feet with the brush, your legs reach out and your
# heels lie on the rail, and stay there until you climb out. [frames: they start, they are there] and in the climb the same back.
const LEGS_OUT := {"step1": [112, 146]}
const LEGS_IN := {"step2": [0, 20]}
var legs_up := 0.0
func _legs_up() -> float:
	var f := t * float(data.fps)
	if LEGS_OUT.has(take_name):
		return smoothstep(LEGS_OUT[take_name][0], LEGS_OUT[take_name][1], f)
	if LEGS_IN.has(take_name):
		return 1.0 - smoothstep(LEGS_IN[take_name][0], LEGS_IN[take_name][1], f)
	return 0.0

# The recorded way to her place in the sit goes straight over the water in front of you, looked up at as you go down, and
# at your feet she hangs just above it. Instead she comes round behind the bath along the deck, over the same frames, and
# at your feet she kneels down into the water (design bible rows 42 and 69). Frames are the recording's.
const COME_ROUND := {"sit": [24, 73]}                          # leaves her place by the basins, is at the tub's edge
const KNEEL_IN := {"step1": [150, 166, 196, 212, 0.1]}         # starts down, is down, starts up, is up, how far
# in the goodbye Elenwe's way cuts across the corner of the water: she goes by on the deck
# in the rinse your feet are on the rail (row 73), a little to the far side of her, so she kneels by them and not through
# them.
const MAKE_ROOM := 0.19
const PAST_CORNER := {"finish": [20, 32, 40, 52, 0.16]}       # starts aside, is aside, starts back, is back, how far (x)
func _out_of_your_view(who: String, node: Node3D) -> void:
	var f := t * float(data.fps)
	if who == "elenwe":
		if PAST_CORNER.has(take_name):
			var c: Array = PAST_CORNER[take_name]
			node.global_position.x += c[4] * smoothstep(c[0], c[1], f) * (1.0 - smoothstep(c[2], c[3], f))
		return
	if KNEEL_IN.has(take_name):
		var d: Array = KNEEL_IN[take_name]
		node.global_position.y -= d[4] * smoothstep(d[0], d[1], f) * (1.0 - smoothstep(d[2], d[3], f))
	if not COME_ROUND.has(take_name):
		return
	var span: Array = COME_ROUND[take_name]
	if f <= span[0] or f >= span[1]:
		return
	var way: Array = b.actors.anim.paths.elenweRimToTowel.slice(3, 7).map(func(p): return Vector2(p[0], p[1]))
	way.reverse()
	for end in [[0, span[0]], [way.size() + 1, span[1]]]:      # from where the recording has her, to where it puts her
		var x: Array = take.frames[end[1]].figs["wynn"].x
		way.insert(end[0], Vector2(x[0], x[2]))
	var length := 0.0
	for i in way.size() - 1:
		length += way[i].distance_to(way[i + 1])
	var go := smoothstep(span[0], span[1], f) * length
	var i := 0
	while i < way.size() - 2 and go > way[i].distance_to(way[i + 1]):
		go -= way[i].distance_to(way[i + 1])
		i += 1
	var to: Vector2 = way[i + 1] - way[i]
	var at: Vector2 = way[i] + to.normalized() * go
	var turn := angle_difference(node.global_rotation.y, atan2(-to.x, -to.y))
	turn *= smoothstep(span[0], span[0] + 8.0, f) * (1.0 - smoothstep(span[1] - 8.0, span[1], f))
	node.global_transform = Transform3D(Basis(Vector3.UP, turn) * node.global_basis, Vector3(at.x, node.global_position.y, at.y))

# the recording is sampled 15 times a second, and here and there a joint goes right round between two samples
func _steady(who: String, skel: Skeleton3D, dt: float) -> void:
	var frame := Engine.get_process_frames()
	var s: Dictionary = steady.get_or_add(who, {"frame": -1, "was": [], "now": []})
	if s.frame != frame:
		s.was = s.now.duplicate()
		s.frame = frame
	if s.now.size() != skel.get_bone_count():
		s.now.resize(skel.get_bone_count())
	var step := TURN * dt
	for i in skel.get_bone_count():
		var want := skel.get_bone_pose_rotation(i).normalized()
		if i < s.was.size() and s.was[i] != null:
			var was: Quaternion = s.was[i]
			var turn := 2.0 * acos(minf(1.0, absf(was.dot(want))))
			if turn > step:
				want = was.slerp(want, step / turn).normalized()
				skel.set_bone_pose_rotation(i, want)
		s.now[i] = want

# The recording holds the words said on the day it was made. Each stands for its speaker and its place in the wash, and
# one of her lines for that place is said instead; standing up once the tea is drunk has its own (FWI-177).
# A line the port leaves out (LEFT_OUT in extract_bath_lines.js) is still in the recording: another of that place's stands for it.
const PLACE_OF := {"sit": "sit"}
func _line(text: String, part := take_name) -> String:
	for who in IDS:
		var nm: String = "Elenwë" if who == "elenwe" else who.capitalize()
		if not text.begins_with(nm + ": "):
			continue
		var words: String = text.substr(nm.length() + 2)
		var tab: Dictionary = lines.get(who, {})
		for key in tab:
			if tab[key].has(words):
				var place_: String = "finish" if key == "early" and washed and tab.has("finish") else key
				return "%s: %s" % [nm, draw(who, place_, tab[place_])]
		if PLACE_OF.has(part) and tab.has(PLACE_OF[part]):
			return "%s: %s" % [nm, draw(who, PLACE_OF[part], tab[PLACE_OF[part]])]
	return text

# what the second attendant holds goes aside with her
var at_second := Vector3.ZERO
func _carry_along(i: int, placed: bool) -> void:
	for n: Node3D in [props[i], rail[i][0] if rail.has(i) else null, cloth_mesh.get(i) if placed else null]:
		if n == null or not n.visible:
			continue
		var at: Vector3 = n.global_transform * n.get_aabb().get_center() if n is MeshInstance3D else n.global_position
		if at.y > 0.4 and Vector2(at.x - at_second.x, at.z - at_second.z).length() < 0.5 and at.x < 1.9:
			n.global_position += drawn

func _cue(kind: String, a: Array) -> void:
	match kind:
		"note":
			b.use._note(_line(str(a[0])), 6.0)
		"pour":
			if a[1] == "lion":
				_fx("pour", [a[0]])
			else:
				jugs = maxi(0, jugs + (1 if a[0] else -1))
				b.sound.pour(jugs > 0)      # heard for as long as any jug pours
				if take_name in OVER_YOU:      # your view is turned from the one pouring: the water falls in front of you (row 69)
					_fx("hair_pour", [jugs > 0])
		"steam":
			_fx("steam", [a[0]])
		"splash":
			_fx("splash", [a[0], a[1]])
		"lather":
			if a[1]:
				_fx("foam", [0.7])
			elif a[0] == "all":
				_fx("foam", [0.35])
		"snd":
			match str(a[0]):
				"pop":
					b.sound.pop()
				"scrub":
					b.sound.scrub()
				"cloth":
					b.sound.cloth()
				"file":
					if str(a[1]).begins_with("tea/tea_pour"):
						_fx("tea_pour")
						cup_steam.emitting = true

func _process(dt: float) -> void:
	# the basins steam while a tap runs, and a little after hands are washed
	for i in basin_steam.size():
		basin_steam[i].emitting = b.use.sinks_on[i]
	var cup: int = data.props.find("cup")
	if cup >= 0 and props[cup] != null:
		cup_steam.global_position = props[cup].global_position + Vector3.UP * 0.07
		if not props[cup].visible:
			cup_steam.emitting = false
	if take.is_empty():
		return
	if playing:
		t += dt
		while next_event < take.events.size() and take.events[next_event][0] <= t:
			_cue(take.events[next_event][1], take.events[next_event][2])
			next_event += 1
		if t >= take.seconds:
			playing = false
			busy = false
			tea_done = tea_done or step >= data.steps.size() - 1
			_pose(dt)
			if take_name == "finish":
				_done()
				return
	else:
		t = take.seconds
		# after the tea you are on the settee: a walk key stands you up
		if on and step >= data.steps.size() - 1:
			for key in [KEY_W, KEY_A, KEY_S, KEY_D]:
				if Slot.down(self, key):
					leave()
					return
	if not take.is_empty():
		_pose(dt)

func _done(send := true) -> void:
	on = false
	off_her = 0.0
	take = {}
	b.use.locked = false
	b.use.seat = null
	b.eye = b.EYE
	_fx("pour", [false])
	b.sound.pour(false)
	_fx("hair_pour", [false])
	jugs = 0
	cup_steam.emitting = false
	_show_you(false)
	for s in streams:
		s.visible = false
	if send:
		_send_back()
	if pipe_next and b.pipe_ritual != null:
		pipe_next = false
		b.pipe_ritual.start()
		return
	pipe_next = false
	if washed and not leaving:
		b.use._note("Scrubbed, rinsed, towelled and full of tea. You have never been this clean.", 6.0)

# the two of them, upright again, back to their places
func _send_back() -> void:
	for who in b.folk:
		var node: Node3D = b.folk[who]
		var yaw_now := node.global_rotation.y
		var size: float = b.actors.folk_ids[who].size
		node.global_transform = Transform3D(Basis(Vector3.UP, yaw_now) * Basis.from_scale(Vector3.ONE * size), node.global_position)
		node.visible = true
		b.actors.take_over(who)
		b.actors.driven[who] = true
		b.actors.go(who, "idle")

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_Q and on and take_name != "finish":
		busy = false
		leave()
