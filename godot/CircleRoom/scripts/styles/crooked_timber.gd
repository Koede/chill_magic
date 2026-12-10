extends "res://scripts/style_kit.gd"
## Crooked timber, tea-stained (style 9). The staff needed somewhere to live and cook, and built it themselves from
## ship's timber, quickly and a little wonky; a few hundred years of kettles have stained it the colour of strong tea.
##
##   shape   nothing square: leaning oak posts and knee braces just inside the walls, a sagging boarded ceiling that
##           falls to one side over crooked joists (the flat one is hidden), a low beam or two at 1.72 m, and a floor
##           that steps up a hand's height across one part of the room
##   stuff   tea-brown oak, cream plaster with tea stains, wide boards, a rag rug
##   light   by day the sun leaks through the gaps of a boarded patch high on one wall, in shafts that turn with the
##           hour and fade with the weather; by night amber lanterns hung low on the posts, whose flames shiver when a
##           board creaks under you
##   sound   a crooked little clock ticking on the wall; loose boards that each creak their own note
##   play    you duck under the low beams, the loose boards sing and dip, the floor leans you into its lowest corner,
##           and one loose board lifts to show a tea tin somebody hid (once)
##
## A hero room keeps its own walls: there the kit stands one low beam on two posts across a way through, with a board
## sill under it, a lantern and the clock. Where a low beam would hang by something you reach for, the same frame
## stands head-high and nobody ducks (the Kitchen); where there is no room for that either, a loose board or two (the
## Study). The room's own flames shiver when a board gives.
##
## No low beam hangs within 1.6 m of a thing you use, and the duck fades out near one: your eye must not drop while
## you are aiming at a seat or a shelf (the room check sits you down from where it stands).

const DUCK := 0.3            # how far you duck, metres
const BEAM_Y := 1.72         # the underside of a low beam
const STEP := 0.1            # a hand's height
const HZ := [196.0, 246.9, 220.0, 293.7, 261.6, 329.6]      # the loose boards' notes
const SHAFT := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color = vec3(1.0, 0.9, 0.7);
uniform float power = 0.0;
void fragment() {
	float along = (1.0 - UV.y) * (1.0 - UV.y) * smoothstep(0.0, 0.06, UV.y);
	float across = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x);
	float dust = 0.8 + 0.2 * sin(UV.y * 31.0 + TIME * 0.35 + UV.x * 5.0);
	ALBEDO = tint;
	ALPHA = clamp(along * across * dust * power, 0.0, 1.0);
}"""

static var _told := {}       # lines said once a game: room + line

var x0 := 0.0                # the room inside its walls
var x1 := 4.0
var z0 := 0.0
var z1 := 4.0
var hc := 2.8                # the flat ceiling that was
var _axis := 0               # the ceiling falls along x (0) or z (1) ...
var _rev := false            # ... towards the low end of that axis
var _drop := 0.0
var _t0 := 0.3
var _tw := 0.04
var _ph := 0.0
var _any_height := false     # (while looking for somewhere to stand a frame nobody ducks under)
var _beam_y := BEAM_Y         # ... lifted a finger's width where somebody taller than that lives
var _things := PackedVector2Array()      # what you use here (not the doors): no ducking where you stand to use one
var _keep: Array[Vector3] = []           # (x, z, radius): doors, ways in, the start and usable things
var _said_duck := false
var _said_board := false
var _said_lean := false
var _obst: Array[AABB] = []  # what stands in the room
var _folk := []              # [where a resident stands, how far they wander]
var _soft := []              # still pieces your eye may pass
var _hard := []              # still pieces it may not
var _posts := []             # {wall, u, foot: Vector3, top: Vector3, into: Vector3, corner}
var _beams := []             # {a: Vector2, b: Vector2, axis, c}
var _loose := []             # the loose boards
var _lamps := []             # {l, base, k, flame, ph}
var _plat := Rect2()         # the raised floor
var _rug := Rect2()
var _corner := Vector2.ZERO  # the lowest corner
var _has_corner := false
var _duck := 0.0
var _dip := 0.0
var _lean := 0.0
var _rolled := false
var _gut := 0.0              # the lanterns' flames shiver
var _t := 0.0
var _slow := 0.0
var _dark := 0.0             # 0 by day .. 1 after dusk (set four times a second)
var _sun: OmniLight3D
var _slit: StandardMaterial3D
var _shaft: ShaderMaterial
var _rays: MeshInstance3D
var _ray_x := Vector3.RIGHT
var _ray_in := Vector3.BACK
var _ray_y := 2.0
var _motes: CPUParticles3D
var _pend: Node3D
var _hand_h: Node3D
var _hand_m: Node3D
var _tick: AudioStreamPlayer3D
var _beat := -1
var _sky: GDScript
var _mend: GDScript
var _oak: ShaderMaterial
var _oak_up: ShaderMaterial
var _pale: ShaderMaterial
var _iron: StandardMaterial3D
var _tin: StandardMaterial3D
var _glass: StandardMaterial3D
var _fire: StandardMaterial3D

# ------------------------------------------------------------------ the room is built

func shape() -> void:
	_mend = load("res://scripts/wing_mend.gd")
	_materials()
	_folk_here()
	x0 = o.x
	x1 = o.x + W
	z0 = o.z
	z1 = o.z + D
	hc = H
	_ph = rnd("ph") * TAU
	_usable_things()
	if hero:
		# a web room is its own shape: its walk grid is all that is known of it
		var g: Dictionary = room.data.grid
		x0 = float(g.x0)
		x1 = float(g.x0) + float(g.nx) * float(g.cell)
		z0 = float(g.z0)
		z1 = float(g.z0) + float(g.nz) * float(g.cell)
		_gather()
		_portal()
	else:
		_measure()
		_strip()
		_gather()
		_surfaces()
		_pick_slope()
		_low_corner()
		_ceiling()
		_frame()
		_platform()
		_low_beams()
		_slits()
		_lanterns()
		_clock_on_wall()
		_rag_rug()
		_loose_boards()
	_weld()
	# the room's lamps were coloured before this kit was here to be asked: ask again
	for l in room.data.lights:
		if l is Dictionary and l.has("color") and room.lights.has(l.n) and not (room.lights[l.n] is DirectionalLight3D):
			room.set_light(l.n, {"color": l.color})

func _materials() -> void:
	var tea := Color(0.2, 0.125, 0.07)
	_oak = paint("timber", Color(0.4, 0.262, 0.155), 0.78, {"tint2": tea, "stain": 0.5, "bump": 1.3})
	_oak_up = paint("timber", Color(0.4, 0.262, 0.155), 0.78, {"tint2": tea, "stain": 0.5, "bump": 1.3, "flip": 1.0})
	_pale = paint("boards", Color(0.6, 0.45, 0.29), 0.8, {"tint2": tea, "stain": 0.3, "scale": 1.5})
	_iron = plain(Color(0.13, 0.12, 0.11), 0.55, 0.6)
	_tin = plain(Color(0.42, 0.37, 0.29), 0.45, 0.7)
	_glass = StandardMaterial3D.new()
	_glass.albedo_color = Color(1.0, 0.86, 0.6, 0.3)
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass.roughness = 0.2
	_glass.emission_enabled = true
	_glass.emission = Color(1.0, 0.72, 0.4)
	_glass.emission_energy_multiplier = 0.15
	_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_fire = glowing(Color(1.0, 0.76, 0.4), 1.8)

## the castle's people who stand in this room (data/residents.json): nothing low is hung over them
func _folk_here() -> void:
	var path := "res://data/residents.json"
	if not FileAccess.file_exists(path):
		return
	var all = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (all is Dictionary) or not (all.get("residents") is Array):
		return
	for r in all.residents:
		if not (r is Dictionary):
			continue
		var far: float = float(r.get("wander", 0.0)) if r.get("wander") != null else 0.0
		var spots := [r]
		if r.get("alt") is Array:
			spots.append_array(r.alt)
		for e in spots:
			if e is Dictionary and str(e.get("room", "")) == str(room.id) and e.get("spot") is Array and e.spot.size() >= 3:
				_folk.append([Vector2(float(e.spot[0]), float(e.spot[2])), far])
				if r.get("look") is Dictionary and (r.look.get("height") is float or r.look.get("height") is int):
					_beam_y = clampf(float(r.look.height) + 0.03, _beam_y, 1.8)

## the things you use in this room, and everything that must be kept clear (as clear() in the kit base, but gathered
## once: the searches below ask many thousands of times)
func _usable_things() -> void:
	var sp: Dictionary = room.data.spawn
	_keep.append(Vector3(float(sp.x), float(sp.z), 0.5))
	for d in doors():
		if d.has("at"):
			_keep.append(Vector3(d.at.x, d.at.y, float(d.wide) * 0.5 + 0.4))
		if d.has("arrive"):
			_keep.append(Vector3(d.arrive.x, d.arrive.y, 0.6))
	for t in room.data.ix:
		if not (t is Dictionary):
			continue
		var at := Vector2.ZERO
		if t.get("pos") is Array and t.pos.size() >= 3:
			at = Vector2(float(t.pos[0]), float(t.pos[2]))
		else:
			# a web room's things are their meshes: the middle of them
			var box := AABB()
			var names: Array = (t.get("nodes", []) as Array).duplicate() if t.get("nodes") is Array else []
			names.append(t.get("root", ""))
			for name_ in names:
				var b := _box_of(room.nodes.get(str(name_)))
				if b.size != Vector3.ZERO:
					box = b if box.size == Vector3.ZERO else box.merge(b)
			if box.size == Vector3.ZERO:
				continue
			at = Vector2(box.get_center().x, box.get_center().z)
		_keep.append(Vector3(at.x, at.y, 0.5))
		var way_out := false
		for step in t.get("steps", []):
			if step is Dictionary:
				for e in step.get("events", []):
					if e is Dictionary and str(e.get("type", "")) == "go":
						way_out = true
		if not way_out:
			_things.append(at)

func _clear(p: Vector2, r: float) -> bool:
	for k in _keep:
		if p.distance_to(Vector2(k.x, k.y)) < r + k.z:
			return false
	return true

func _box_of(n: Node) -> AABB:
	var mi := n as MeshInstance3D
	if mi == null or mi.mesh == null or not mi.is_inside_tree():
		return AABB()
	return room.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()

## the room as it was built, not as its walk grid rounds it
func _measure() -> void:
	var f := _box_of(piece("n_floor"))
	if f.size.x > 1.0 and f.size.z > 1.0:
		x0 = f.position.x
		x1 = f.end.x
		z0 = f.position.z
		z1 = f.end.z
	var c := _box_of(piece("n_ceiling"))
	if c.size.x > 1.0 and c.position.y > 1.9:
		hc = c.position.y

## the flat ceiling, its cornice and its straight beams go; so do floor tiles (this is a boarded floor)
func _strip() -> void:
	if court:
		return
	var top := piece("n_ceiling")
	if top != null:
		top.visible = false
	for n in room.get_child(0).find_children("*", "MeshInstance3D", true, false):
		var name_ := str(n.name)
		if name_.begins_with("cornice") or name_.begins_with("beam"):
			n.visible = false
		elif name_.begins_with("tile") and _box_of(n).size.y < 0.03:
			n.visible = false
	var polish: Node = room.get_node_or_null("Polish")
	if polish != null:
		for n in polish.find_children("*", "MeshInstance3D", true, false):
			var b := _box_of(n)
			if b.end.y > hc - 0.08 and b.position.y > hc - 0.5 and b.size.y < 0.45 and (b.size.x > 0.6 * (x1 - x0) or b.size.z > 0.6 * (z1 - z0)):
				n.visible = false

## everything that stands, hangs or is fixed in the room (not its shell, not what this kit builds)
func _gather() -> void:
	_obst.clear()
	for n in room.find_children("*", "MeshInstance3D", true, false):
		if st.is_ancestor_of(n) or not n.is_visible_in_tree() or n.mesh == null:
			continue
		if str(n.get_meta("style_part", "")) in ["wall", "floor", "ceil", "trim"]:
			continue
		var name_ := str(n.name)
		if name_.begins_with("wain") or name_.begins_with("tile") or name_.begins_with("lamp") or name_.begins_with("glow_p"):
			continue
		var b := _box_of(n)
		if b.size == Vector3.ZERO or b.end.y < 0.06 or b.position.y > hc + 0.02:
			continue
		if b.size.x > 0.8 * (x1 - x0) and b.size.z > 0.8 * (z1 - z0):
			continue      # the room itself, or its sky
		_obst.append(b)

func _free(b: AABB) -> bool:
	for e in _obst:
		if e.intersects(b):
			return false
	return true

func _surfaces() -> void:
	var tea := Color(0.56, 0.4, 0.22)
	# a shade deeper than the card's cream: three lanterns and a stove on pale plaster come close to white
	mat("wall").set_shader_parameter("tint", Color(0.83, 0.765, 0.635))
	mat("wall").set_shader_parameter("stain", 0.9)
	mat("wall").set_shader_parameter("tint2", tea)
	mat("floor").set_shader_parameter("scale", 1.5)
	mat("floor").set_shader_parameter("stain", 0.45)
	mat("floor").set_shader_parameter("tint2", Color(0.2, 0.125, 0.07))
	mat("trim").set_shader_parameter("tint", Color(0.4, 0.262, 0.155))
	mat("frame").set_shader_parameter("tint", Color(0.4, 0.262, 0.155))

# ------------------------------------------------------------------ the sagging ceiling

## t runs from the high side (0) to the low side (1), s across
func _at(t: float, s: float) -> Vector2:
	if _rev:
		t = 1.0 - t
	if _axis == 0:
		return Vector2(lerpf(x0, x1, t), lerpf(z0, z1, s))
	return Vector2(lerpf(x0, x1, s), lerpf(z0, z1, t))

func _ceil(x: float, z: float) -> float:
	var u := clampf((x - x0) / (x1 - x0), 0.0, 1.0)
	var v := clampf((z - z0) / (z1 - z0), 0.0, 1.0)
	var t := u if _axis == 0 else v
	var s := v if _axis == 0 else u
	if _rev:
		t = 1.0 - t
	return hc - _tw * 0.5 - _drop * smoothstep(_t0, 1.0, t) + _tw * sin(t * 2.6 + _ph) * (s - 0.5)

## which way the ceiling falls, and how far: as far as the doors, windows and tall things let it
func _pick_slope() -> void:
	_drop = 0.0
	if court:
		return
	var cap := hc - _tw - 0.01      # what already touched the flat ceiling may touch this one
	var need: Array[Vector3] = []   # (x, the least ceiling there, z)
	for d in doors():
		if not d.has("at"):
			continue
		var at: Vector2 = d.at
		var along := Vector2(1, 0) if (absf(at.y - z0) < 0.4 or absf(at.y - z1) < 0.4) else Vector2(0, 1)
		var hw: float = float(d.wide) * 0.5
		for k in [-1.0, -0.6, 0.0, 0.6, 1.0]:
			var top: float = float(d.high) - hw + sqrt(maxf(0.0, 1.0 - k * k)) * hw + 0.2
			var p: Vector2 = at + along * k * hw
			need.append(Vector3(clampf(p.x, x0, x1), minf(top, cap), clampf(p.y, z0, z1)))
	for b in _obst:
		if b.end.y < 1.9 or b.end.y > hc - 0.06 or b.position.x > x1 or b.end.x < x0 or b.position.z > z1 or b.end.z < z0:
			continue
		for cx in [b.position.x, b.end.x]:
			for cz in [b.position.z, b.end.z]:
				need.append(Vector3(clampf(cx, x0, x1), minf(b.end.y + 0.04, cap), clampf(cz, z0, z1)))
	var wish := clampf(hc - 2.2, 0.0, 0.7)
	if wish < 0.15:
		return
	var face := Vector2.ZERO        # the way you look as you come in: the high wall is best ahead of you
	for d in Castle.room(room.id).get("doors", {}).values():
		if d is Dictionary and d.get("arrive") is Array and d.arrive.size() >= 3:
			face += Vector2(-sin(float(d.arrive[2])), -cos(float(d.arrive[2])))
	var best := -1.0
	var pick := [0, false, 0.3, 0.0]
	for axis in 2:
		for rev in [false, true]:
			for t0 in [0.0, 0.2, 0.4, 0.55, 0.7]:
				_axis = axis
				_rev = rev
				_t0 = t0
				var drop := wish
				while drop > 0.14:
					_drop = drop
					var fits := true
					for q in need:
						if _ceil(q.x, q.z) < q.y:
							fits = false
							break
					if fits:
						break
					drop -= 0.05
				if drop <= 0.14:
					continue
				var high := (Vector2(1, 0) if rev else Vector2(-1, 0)) if axis == 0 else (Vector2(0, 1) if rev else Vector2(0, -1))
				var score: float = drop * (1.0 - 0.45 * t0) + 0.04 * clampf(face.dot(high), -1.0, 1.0) + 0.01 * rnd("slope%d%s" % [axis, rev])
				if score > best:
					best = score
					pick = [axis, rev, t0, drop]
	_axis = pick[0]
	_rev = pick[1]
	_t0 = pick[2]
	_drop = pick[3] if best > 0.0 else 0.0

## the corner the floor leans into: under the lowest of the ceiling (or, under a level one, the far corner)
func _low_corner() -> void:
	var a := _at(1.0, 0.0)
	var b := _at(1.0, 1.0)
	if _drop <= 0.1:
		var sp: Dictionary = room.data.spawn
		var far := -1.0
		for c in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x0, z1), Vector2(x1, z1)]:
			if c.distance_to(Vector2(sp.x, sp.z)) > far:
				far = c.distance_to(Vector2(sp.x, sp.z))
				a = c
		b = a
	_corner = a if _ceil(a.x, a.y) <= _ceil(b.x, b.y) else b
	_corner.x = clampf(_corner.x, x0 + 0.4, x1 - 0.4)
	_corner.y = clampf(_corner.y, z0 + 0.4, z1 - 0.4)
	_has_corner = true

func _ceiling() -> void:
	if court:
		return
	var nt := 24
	var ns := 6
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in nt + 1:
		for j in ns + 1:
			var p := _at(float(i) / nt, float(j) / ns)
			var y := _ceil(p.x, p.y)
			var gx := (_ceil(p.x + 0.05, p.y) - _ceil(p.x - 0.05, p.y)) / 0.1
			var gz := (_ceil(p.x, p.y + 0.05) - _ceil(p.x, p.y - 0.05)) / 0.1
			# a hair past the walls, so no seam shows
			v.append(Vector3(lerpf(x0 - 0.04, x1 + 0.04, (p.x - x0) / (x1 - x0)), y, lerpf(z0 - 0.04, z1 + 0.04, (p.y - z0) / (z1 - z0))))
			nrm.append(Vector3(gx, -1.0, gz).normalized())
			uv.append(p)
	var a0 := 0
	var b0 := ns + 1
	var c0 := ns + 2
	var swap := (v[b0] - v[a0]).cross(v[c0] - v[a0]).dot(Vector3.DOWN) > 0.0      # Godot's front faces run clockwise
	for i in nt:
		for j in ns:
			var a := i * (ns + 1) + j
			var b := a + ns + 1
			var c := b + 1
			var d := a + 1
			if swap:
				idx.append_array([a, c, b, a, d, c])
			else:
				idx.append_array([a, b, c, a, c, d])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	# boards laid across the joists: along the fall
	var boards := paint("boards", Color(0.6, 0.44, 0.28), 0.86, {"tint2": Color(0.3, 0.19, 0.1), "stain": 0.55, "scale": 1.25, "flip": 0.0 if _axis == 0 else 1.0, "bump": 1.2})
	mesh(m, Vector3.ZERO, boards, "crooked_ceiling", false)
	# the joists: each a straight timber from side to side, none of them quite square to the room
	var across := (x1 - x0) if _axis == 0 else (z1 - z0)
	var n := maxi(3, roundi(across / 0.66))
	for j in n:
		var t := (j + 0.5 + (rnd("jt%d" % j) - 0.5) * 0.3) / n
		var skew := (rnd("js%d" % j) - 0.5) * 0.11 / across
		var a := _at(t - skew, 0.0)
		var b := _at(t + skew, 1.0)
		_tim(Vector3(a.x, _ceil(a.x, a.y) - 0.055, a.y), Vector3(b.x, _ceil(b.x, b.y) - 0.055, b.y), 0.1, 0.14, _oak)
	# a wall plate under the boards all the way round, following the sag
	for wall in ["n", "s", "w", "e"]:
		var long_ := _len(wall)
		var bent: bool = _drop > 0.0 and ((wall in ["n", "s"]) == (_axis == 0))
		var parts := 8 if bent else 1
		for k in parts:
			var a := _wall(wall, long_ * k / parts, 0.0, 0.075)
			var b := _wall(wall, long_ * (k + 1) / parts, 0.0, 0.075)
			a.y = _ceil(a.x, a.z) - 0.07
			b.y = _ceil(b.x, b.z) - 0.07
			_tim(a - (b - a).normalized() * 0.03, b + (b - a).normalized() * 0.03, 0.13, 0.15, _oak)

# ------------------------------------------------------------------ the frame

func _len(wall: String) -> float:
	return (x1 - x0) if wall in ["n", "s"] else (z1 - z0)

## a point on a wall: u along it from its west or north end, y up, `off` into the room
func _wall(wall: String, u: float, y: float, off := 0.0) -> Vector3:
	match wall:
		"n":
			return Vector3(x0 + u, y, z0 + off)
		"s":
			return Vector3(x0 + u, y, z1 - off)
		"w":
			return Vector3(x0 + off, y, z0 + u)
	return Vector3(x1 - off, y, z0 + u)

func _into(wall: String) -> Vector3:
	return {"n": Vector3(0, 0, 1), "s": Vector3(0, 0, -1), "w": Vector3(1, 0, 0)}.get(wall, Vector3(-1, 0, 0))

func _along(wall: String) -> Vector3:
	return Vector3(1, 0, 0) if wall in ["n", "s"] else Vector3(0, 0, 1)

## a timber from a to b with its edges eased
func _tim(a: Vector3, b: Vector3, wide: float, high: float, m: Material, solid := false, r := 0.016) -> MeshInstance3D:
	var long_ := maxf(0.02, a.distance_to(b))
	var shape_: Mesh = _mend.rounded_box(AABB(Vector3(-wide, -high, -long_) * 0.5, Vector3(wide, high, long_)), minf(r, minf(wide, high) * 0.3))
	var i := Castle.part(self, shape_, m, (a + b) * 0.5)
	var d := (b - a).normalized()
	i.basis = Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.99 else Vector3.RIGHT)
	if solid:
		_hard.append(i)
	else:
		i.set_meta("sight_skip", true)
		_soft.append(i)
	return i

func _near_door(p: Vector2, more := 0.2) -> bool:
	for d in doors():
		if d.has("at") and p.distance_to(d.at) < float(d.wide) * 0.5 + more:
			return true
	return false

## a post standing just inside a wall, leaning its own way. false if something is in its way.
func _post(wall: String, u: float, key: String, corner := false) -> bool:
	var foot := _wall(wall, u, 0.0, 0.11)
	if corner:      # in the corner, a post's width from both walls
		foot = Vector3(clampf(foot.x, x0 + 0.11, x1 - 0.11), 0.0, clampf(foot.z, z0 + 0.11, z1 - 0.11))
	var high := _ceil(foot.x, foot.z) - 0.02
	if _near_door(Vector2(foot.x, foot.z)) or not _free(AABB(Vector3(foot.x - 0.11, 0.08, foot.z - 0.11), Vector3(0.22, high - 0.1, 0.22))):
		return false
	var lean := deg_to_rad(lerpf(2.0, 4.0, rnd(key + "a"))) * (1.0 if rnd(key + "b") > 0.5 else -1.0)
	if corner:
		lean *= 0.5
	var top := foot + _along(wall) * tan(lean) * high + _into(wall) * (0.01 + 0.035 * rnd(key + "c"))
	top.x = clampf(top.x, x0 + 0.1, x1 - 0.1)
	top.z = clampf(top.z, z0 + 0.1, z1 - 0.1)
	top.y = _ceil(top.x, top.z) - 0.02
	_tim(foot - Vector3(0, 0.02, 0), top, 0.17, 0.17, _oak_up, true, 0.02)
	_posts.append({"wall": wall, "u": u, "foot": foot, "top": top, "into": _into(wall), "corner": corner})
	return true

## a knee brace from a post up to the wall plate, `side` along the wall
func _brace(p: Dictionary, side: float, key: String) -> void:
	var wall: String = p.wall
	var reach := lerpf(0.42, 0.58, rnd(key))
	var u: float = float(p.u) + side * reach
	if u < 0.2 or u > _len(wall) - 0.2:
		return
	var top: Vector3 = p.top
	var foot: Vector3 = p.foot
	var a: Vector3 = foot.lerp(top, (top.y - reach * 1.05) / top.y) + _along(wall) * side * 0.06
	var b := _wall(wall, u, 0.0, 0.085)
	b.y = _ceil(b.x, b.z) - 0.1
	if _near_door(Vector2(b.x, b.z), 0.05) or not _free(AABB(Vector3(minf(a.x, b.x) - 0.05, a.y, minf(a.z, b.z) - 0.05), Vector3(absf(a.x - b.x) + 0.1, b.y - a.y, absf(a.z - b.z) + 0.1))):
		return
	_tim(a, b, 0.09, 0.11, _oak)

func _frame() -> void:
	var k := 0
	for c in [["n", 0.0], ["n", _len("n")], ["s", 0.0], ["s", _len("s")]]:
		_post(c[0], c[1], "corner%d" % k, true)
		k += 1
	for wall in ["n", "s", "w", "e"]:
		var long_ := _len(wall)
		var at: Array[float] = []
		for run in wall_runs(wall, 0.5):
			var a: float = clampf(run[0], 0.0, long_)
			var b: float = clampf(run[1], 0.0, long_)
			if a > 0.5:
				at.append(a + 0.1)      # a jamb post beside the door or window
			if b < long_ - 0.5:
				at.append(b - 0.1)
			var from := maxf(a, 0.3)
			var to := minf(b, long_ - 0.3)
			var n := int((to - from) / 1.45)
			for i in n:
				at.append(from + (to - from) * (i + 1.0) / (n + 1.0) + (rnd("%s%d%d" % [wall, i, k]) - 0.5) * 0.2)
		at.sort()
		var last := -9.0
		for u in at:
			if u < 0.5 or u > long_ - 0.5 or u - last < 0.55:
				continue
			for shift in [0.0, 0.22, -0.22, 0.44, -0.44]:      # beside whatever is in its way
				var v: float = u + shift
				if v > 0.5 and v < long_ - 0.5 and v - last >= 0.55 and _post(wall, v, "%s%d" % [wall, k]):
					last = v
					break
			k += 1
	var j := 0
	for p in _posts:
		for side in [-1.0, 1.0]:
			var crowded := false      # two braces would cross between posts this close
			for q in _posts:
				var gap: float = (float(q.u) - float(p.u)) * side
				if str(q.wall) == str(p.wall) and not q.corner and gap > 0.01 and gap < 1.2:
					crowded = true
			if rnd("brace%d" % j) < 0.75 and not p.corner and not crowded:
				_brace(p, side, "reach%d" % j)
			j += 1

# ------------------------------------------------------------------ the floor steps up a hand's height

func _platform() -> void:
	var g: Dictionary = room.data.grid
	if not (g.get("heights", []) as Array).is_empty() or (g.levels as Array).size() != 1:
		return      # the room has floors of its own
	var total := str(g.levels[0].cells).count("1")
	var best := 0.0
	var pick := Rect2()
	for wall in ["n", "s", "w", "e"]:
		var long_ := _len(wall)
		var deep_most := 0.45 * ((z1 - z0) if wall in ["n", "s"] else (x1 - x0))
		for size in [long_, 3.0, 2.2, 1.5]:
			if size > long_:
				continue
			var a := 0.0
			while a <= long_ - size + 0.001:
				for deep in [1.7, 1.5, 1.3, 1.15, 1.0]:
					if deep > deep_most:
						continue
					var p := _wall(wall, a, 0.0)
					var q := _wall(wall, a + size, 0.0, deep)
					var r := Rect2(Vector2(minf(p.x, q.x), minf(p.z, q.z)), Vector2(absf(p.x - q.x), absf(p.z - q.z)))
					var score := _platform_score(r, wall, total)
					if score > best:
						best = score
						pick = r
				a += 0.35 if size < long_ else 99.0
	if best <= 0.0:
		return
	_plat = pick
	var cell: float = float(g.cell) * 2.0
	var wide := int(ceil(g.nx / 2.0))
	var rows := int(ceil(g.nz / 2.0))
	var hts := []
	hts.resize(wide * rows)
	hts.fill(0.0)
	for j in rows:
		for i in wide:
			if _plat.has_point(Vector2(float(g.x0) + i * cell, float(g.z0) + j * cell)):
				hts[j * wide + i] = STEP
	g.heights = hts
	# the boards of the step run the other way to the floor's, and are a shade newer
	var top := paint("boards", Color(0.5, 0.36, 0.23), 0.78, {"tint2": Color(0.2, 0.125, 0.07), "stain": 0.4, "scale": 1.5, "flip": 1.0})
	var lo := Vector3(_plat.position.x, 0.0, _plat.position.y)
	var hi := Vector3(_plat.end.x, STEP, _plat.end.y)
	for side in ["n", "s", "w", "e"]:      # under the skirting on a wall side
		var w := _wall(side, 0.0, 0.0)
		if side == "n" and absf(lo.z - w.z) < 0.4:
			lo.z = w.z
		elif side == "s" and absf(hi.z - w.z) < 0.4:
			hi.z = w.z
		elif side == "w" and absf(lo.x - w.x) < 0.4:
			lo.x = w.x
		elif side == "e" and absf(hi.x - w.x) < 0.4:
			hi.x = w.x
	_plat = Rect2(Vector2(lo.x, lo.z), Vector2(hi.x - lo.x, hi.z - lo.z))
	box(lo, hi, top, "step_floor", false)
	# a worn oak nosing on every edge that is not a wall
	var y := STEP * 0.5 + 0.006
	if lo.z > z0 + 0.05:
		_tim(Vector3(lo.x, y, lo.z), Vector3(hi.x, y, lo.z), 0.07, STEP + 0.012, _oak, false, 0.02)
	if hi.z < z1 - 0.05:
		_tim(Vector3(lo.x, y, hi.z), Vector3(hi.x, y, hi.z), 0.07, STEP + 0.012, _oak, false, 0.02)
	if lo.x > x0 + 0.05:
		_tim(Vector3(lo.x, y, lo.z), Vector3(lo.x, y, hi.z), 0.07, STEP + 0.012, _oak, false, 0.02)
	if hi.x < x1 - 0.05:
		_tim(Vector3(hi.x, y, lo.z), Vector3(hi.x, y, hi.z), 0.07, STEP + 0.012, _oak, false, 0.02)

## how good a raised floor r would be (0: not at all): open floor on it, a step you can walk up, nothing stood on it
func _platform_score(r: Rect2, wall: String, total: int) -> float:
	for b in _obst:
		if b.position.y < STEP + 0.04 and b.end.x > r.position.x - 0.05 and b.position.x < r.end.x + 0.05 and b.end.z > r.position.y - 0.05 and b.position.z < r.end.y + 0.05:
			return 0.0
	var inside := 0
	var x := r.position.x + 0.04
	while x < r.end.x:
		var z := r.position.y + 0.04
		while z < r.end.y:
			if open(x, z):
				inside += 1
				var p := Vector2(x, z)
				if not _clear(p, 0.3):
					return 0.0
				for f in _folk:
					if p.distance_to(f[0]) < float(f[1]) + 0.6:
						return 0.0
			z += 0.16
		x += 0.16
	inside *= 4      # (sampled every second cell each way)
	if inside < 110 or inside > 0.55 * total:
		return 0.0
	# its edges: a step is somewhere you walk up (open floor going on beyond it), never a sliver beside the way
	var steps := 0
	var slivers := 0
	for e in 4:
		var from := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)][e] as Vector2
		var to := [Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position][e] as Vector2
		var out := [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)][e] as Vector2
		var mid := (from + to) * 0.5 + out * 0.3
		if mid.x < x0 or mid.x > x1 or mid.y < z0 or mid.y > z1:
			continue      # that side is a wall
		var n := int(from.distance_to(to) / 0.08)
		for i in n:
			var p := from.lerp(to, (i + 0.5) / n)
			if not open(p.x - out.x * 0.2, p.y - out.y * 0.2):
				continue
			if open(p.x + out.x * 0.2, p.y + out.y * 0.2) and open(p.x + out.x * 0.5, p.y + out.y * 0.5):
				steps += 1
			elif open(p.x + out.x * 0.1, p.y + out.y * 0.1):
				slivers += 1
	if steps < 6 or slivers > 5:
		return 0.0
	return inside + steps * 6.0

func _floor(p: Vector2) -> float:
	return STEP if _plat.size.x > 0.0 and _plat.has_point(p) else 0.0

# ------------------------------------------------------------------ the low beams

## where a low beam may go, best first: [{a, b, axis, c, wa, wb (that end is at a wall), open, score}]. In a web room
## it stands on two posts of its own, in the floor's margin either side of a way through.
func _beam_spots() -> Array:
	var out := []
	var stay: Array[Vector2] = []      # where you come in and start: no beam within a metre
	var sp: Dictionary = room.data.spawn
	stay.append(Vector2(sp.x, sp.z))
	for d in doors():
		if d.has("arrive"):
			stay.append(d.arrive)
	var slab: Array[AABB] = []         # only what reaches a beam's height
	for b in _obst:
		if b.end.y > _beam_y - 0.05 and b.position.y < _beam_y + (0.52 if _any_height else 0.27):
			slab.append(b)
	for axis in 2:
		var lo: float = x0 if axis == 0 else z0      # the beam runs from lo to hi, at c across
		var hi: float = x1 if axis == 0 else z1
		var c: float = (z0 if axis == 0 else x0) + 0.8
		var c_end: float = (z1 if axis == 0 else x1) - 0.8
		var n := int((hi - lo) / 0.08)
		while c <= c_end:
			var line: Array[AABB] = []
			for b in slab:
				if (axis == 0 and b.end.z > c - 0.14 and b.position.z < c + 0.14) or (axis == 1 and b.end.x > c - 0.14 and b.position.x < c + 0.14):
					line.append(b)
			var ok := PackedByteArray()
			var op := PackedByteArray()
			ok.resize(n)
			op.resize(n)
			for i in n:
				var u := lo + (i + 0.5) * 0.08
				var p := Vector2(u, c) if axis == 0 else Vector2(c, u)
				op[i] = 1 if open(p.x, p.y) else 0
				var good := not _near_door(p, 0.35) and not (_plat.size.x > 0.0 and _plat.grow(0.3).has_point(p))
				for q in stay:
					if p.distance_to(q) < 1.0:
						good = false
				for f in _folk:      # not over where somebody stands (they pass under it as you do)
					if p.distance_to(f[0]) < minf(float(f[1]), 0.3) + 0.5:
						good = false
				for q in _things:      # you stand up straight where you sit down, read or reach for something
					if not _any_height and p.distance_to(q) < 1.6:
						good = false
				if good:
					var bx := AABB(Vector3(p.x - 0.13, _beam_y - 0.04, p.y - 0.13), Vector3(0.26, 0.55 if _any_height else 0.3, 0.26))
					for b in line:
						if b.intersects(bx):
							good = false
							break
				ok[i] = 1 if good else 0
			var side := Vector2(0, 0.45) if axis == 0 else Vector2(0.45, 0)
			var i := 0
			while i < n:
				if ok[i] == 0:
					i += 1
					continue
				var j := i
				var through := 0      # floor you cross it on: open here and a good step either side
				while j < n and ok[j] == 1:
					if op[j] == 1:
						var u := lo + (j + 0.5) * 0.08
						var p := Vector2(u, c) if axis == 0 else Vector2(c, u)
						if open(p.x + side.x, p.y + side.y) and open(p.x - side.x, p.y - side.y):
							through += 1
					j += 1
				if hero:
					_portal_spots(out, axis, c, lo, i, j, op, stay)
				elif through * 0.08 >= 0.45 and (j - i) * 0.08 >= (1.2 if (i == 0 or j == n) else 1.7):
					var a := lo + i * 0.08
					var b := lo + j * 0.08
					out.append(_spot(axis, c, a, b, i == 0, j == n, through * 0.08, stay))
				i = j
			c += 0.2
	out.sort_custom(func(a, b): return a.score > b.score)
	return out

func _spot(axis: int, c: float, a: float, b: float, wa: bool, wb: bool, open_: float, stay: Array[Vector2]) -> Dictionary:
	var pa := Vector2(a, c) if axis == 0 else Vector2(c, a)
	var pb := Vector2(b, c) if axis == 0 else Vector2(c, b)
	var near := 99.0
	for q in stay:
		near = minf(near, q.distance_to(Geometry2D.get_closest_point_to_segment(q, pa, pb)))
	var score := minf(open_, 2.5) + 0.2 * minf(b - a, 4.0) + (0.8 if near < 2.5 else 0.0) + (0.3 if wa else 0.0) + (0.3 if wb else 0.0) \
		+ 0.05 * rnd("beam%d%d" % [axis, int(c * 10.0)])
	return {"a": pa, "b": pb, "axis": axis, "c": c, "wa": wa, "wb": wb, "open": open_, "score": score}

## in a web room: each way through (a run of open floor, shut both sides) inside the clear stretch i..j of a line
func _portal_spots(out: Array, axis: int, c: float, lo: float, i: int, j: int, op: PackedByteArray, stay: Array[Vector2]) -> void:
	var k := i
	while k < j:
		if op[k] == 0:
			k += 1
			continue
		var e := k
		while e < j and op[e] == 1:
			e += 1
		var wide := (e - k) * 0.08
		var a := lo + k * 0.08 - 0.14
		var b := lo + e * 0.08 + 0.14
		if wide >= 0.9 and wide <= 2.6 and k - 2 >= i and e + 2 <= j:
			var pa := Vector2(a, c) if axis == 0 else Vector2(c, a)
			var pb := Vector2(b, c) if axis == 0 else Vector2(c, b)
			if _post_spot(pa) and _post_spot(pb):
				# a way you go through, not a nook: open floor a good step either side of the line
				var mid := (pa + pb) * 0.5
				var side := Vector2(0, 1) if axis == 0 else Vector2(1, 0)
				if open(mid.x + side.x * 0.8, mid.y + side.y * 0.8) and open(mid.x - side.x * 0.8, mid.y - side.y * 0.8):
					var s := _spot(axis, c, a, b, false, false, wide, stay)
					s.score -= absf(wide - 1.6) * 0.5
					out.append(s)
		k = e

## may a post of the kit's own stand at p in a web room? Only in the floor's margin, where nobody walks and nothing is
func _post_spot(p: Vector2) -> bool:
	for d in [Vector2.ZERO, Vector2(0.08, 0), Vector2(-0.08, 0), Vector2(0, 0.08), Vector2(0, -0.08)]:
		if open(p.x + d.x, p.y + d.y):
			return false
	if p.x < x0 + 0.15 or p.x > x1 - 0.15 or p.y < z0 + 0.15 or p.y > z1 - 0.15:
		return false
	return _clear(p, 0.1) and _free(AABB(Vector3(p.x - 0.1, 0.06, p.y - 0.1), Vector3(0.2, 2.4, 0.2)))

func _clash(s: Dictionary) -> bool:
	for e in _beams:
		if int(e.axis) == int(s.axis):
			if absf(float(e.c) - float(s.c)) < 1.6:
				return true
		elif Geometry2D.segment_intersects_segment(e.a - (e.b - e.a).normalized() * 0.3, e.b + (e.b - e.a).normalized() * 0.3, s.a, s.b) != null:
			return true
	return false

func _low_beams() -> void:
	var most := 2 if (x1 - x0) * (z1 - z0) >= 20.0 else 1
	for s in _beam_spots():
		if _beams.size() >= most:
			break
		if not _clash(s) and _raise(s):
			_beams.append(s)

## a low beam across the room: into the wall on a post where it meets one, hung from the joists where it stops short
func _raise(s: Dictionary) -> bool:
	var ends := []
	var key := "low%d" % _beams.size()
	var dir: Vector2 = (s.b - s.a).normalized()
	for e in 2:
		var p: Vector2 = s.a if e == 0 else s.b
		var at_wall: bool = s.wa if e == 0 else s.wb
		var inward: Vector2 = dir if e == 0 else -dir
		var y := _beam_y + 0.1 + 0.035 * rnd(key + str(e))
		if at_wall:
			ends.append([Vector3(p.x, y, p.y) + Vector3(inward.x, 0, inward.y) * 0.04, true])
			continue
		var found := false
		for step in 3:      # a hanger up to the joists needs clear air
			var q := p + inward * (0.12 + 0.25 * step)
			if _free(AABB(Vector3(q.x - 0.08, y + 0.1, q.y - 0.08), Vector3(0.16, maxf(0.1, _ceil(q.x, q.y) - y - 0.15), 0.16))):
				ends.append([Vector3(q.x, y, q.y), false])
				found = true
				break
		if not found:
			return false
	var a: Vector3 = ends[0][0]
	var b: Vector3 = ends[1][0]
	if a.distance_to(b) < 1.1:
		return false
	var skew := Vector3(dir.y, 0, -dir.x) * (rnd(key + "k") - 0.5) * 0.08
	a += skew
	b -= skew
	_tim(a, b, 0.17, 0.2, _oak, false, 0.012)
	s.a = Vector2(a.x, a.z)
	s.b = Vector2(b.x, b.z)
	for e in 2:
		var p: Vector3 = a if e == 0 else b
		var inward := Vector3(dir.x, 0, dir.y) * (1.0 if e == 0 else -1.0)
		if ends[e][1]:
			# a post under it against the wall, and a strut over it up to the post
			var foot := Vector3(p.x, 0.0, p.z) + inward * 0.07
			var high := _ceil(foot.x, foot.z) - 0.02
			if _free(AABB(Vector3(foot.x - 0.1, 0.08, foot.z - 0.1), Vector3(0.2, high - 0.1, 0.2))):
				var lean := Vector3(-inward.z, 0, inward.x) * tan(deg_to_rad(lerpf(-3.0, 3.0, rnd(key + "l" + str(e))))) * high
				_tim(foot - Vector3(0, 0.02, 0) - lean * 0.5, Vector3(foot.x, high, foot.z) + lean * 0.5, 0.17, 0.17, _oak_up, true, 0.02)
				if high > p.y + 0.75:
					_tim(p + inward * 0.5 + Vector3(0, 0.08, 0), Vector3(foot.x, p.y + 0.6, foot.z) + inward * 0.06, 0.09, 0.11, _oak)
		else:
			var top := p + Vector3((rnd(key + "h" + str(e)) - 0.5) * 0.1, 0, (rnd(key + "g" + str(e)) - 0.5) * 0.1) + inward * 0.1
			top.y = _ceil(top.x, top.z) - 0.02
			_tim(p + inward * 0.1 + Vector3(0, 0.06, 0), top, 0.11, 0.11, _oak_up, false, 0.012)
	return true

## a web room: one low beam on two posts of its own across a way through, a board sill under it, a lantern, the clock
func _portal() -> void:
	var spots := _beam_spots()
	var lift := 0.0
	if spots.is_empty():
		# nowhere a low beam is safe (too near something you reach for): the same frame with its lintel over your
		# head, so nobody ducks, and it keeps the creaking sill, the lantern and the clock
		_any_height = true
		spots = _beam_spots()
		_any_height = false
		lift = 0.22
	if spots.is_empty():
		_duckboard()
		return
	var s: Dictionary = spots[0]
	var dir: Vector2 = (s.b - s.a).normalized()
	var d3 := Vector3(dir.x, 0, dir.y)
	var y := _beam_y + 0.1 + lift
	var a := Vector3(s.a.x, y + 0.02 * rnd("pa"), s.a.y)
	var b := Vector3(s.b.x, y + 0.03 * rnd("pb"), s.b.y)
	var tops := []
	for e in 2:
		var p: Vector3 = a if e == 0 else b
		var lean := d3 * (0.07 if e == 0 else -0.05) * (1.0 if rnd("pl" + str(e)) > 0.3 else -1.0)
		var foot := Vector3(p.x, 0.0, p.z) - lean * 0.5
		var top := Vector3(p.x, 2.14 + lift + 0.06 * rnd("pt" + str(e)), p.z) + lean * 0.5
		_tim(foot, top, 0.17, 0.17, _oak_up, true, 0.02)
		_tim(top + Vector3(0, 0.0, 0) - d3 * 0.13, top + d3 * 0.13, 0.22, 0.06, _oak)      # a cap
		tops.append(top)
		# a knee brace over the beam, back to the post
		var inward := d3 * (1.0 if e == 0 else -1.0)
		_tim(p + inward * 0.44 + Vector3(0, 0.09, 0), Vector3(p.x, 2.08 + lift, p.z) + inward * 0.07, 0.08, 0.1, _oak)
	_tim(a - d3 * 0.16, b + d3 * 0.16, 0.17, 0.2, _oak, false, 0.03)
	if lift == 0.0:
		_beams.append(s)
	# the sill: three boards laid across the way, all of them loose
	var mid: Vector2 = (s.a + s.b) * 0.5
	var long_: float = (s.a as Vector2).distance_to(s.b) - 0.3
	var side := Vector2(-dir.y, dir.x)
	var yaw := atan2(-dir.y, dir.x)
	for k in 3:
		_board(mid + side * (k - 1) * 0.215, yaw + (rnd("sill%d" % k) - 0.5) * 0.03, long_ - 0.06 * k, 0.2, 0.03, k)
	# a lantern of the kit's own on the first post, into the way you come from
	var from: Vector3 = Vector3(a.x, 1.72, a.z) + Vector3(side.x, 0, side.y) * 0.09
	var hang := from + Vector3(side.x, 0, side.y) * 0.26 - Vector3(0, 0.26, 0)
	if _free(AABB(hang - Vector3(0.11, 0.14, 0.11), Vector3(0.22, 0.42, 0.22))) and block_round(hang.x, hang.z, 0.07, 0.13):
		var flame := _lantern(hang, from)
		var l := lamp(hang + Vector3(side.x, 0, side.y) * 0.12, light(Color(1.0, 0.72, 0.4)), 0.9, 4.0)
		_lamps.append({"l": l, "base": 0.9, "k": 1.0, "flame": flame, "ph": rnd("lph") * 9.0, "own": true})
	_clock(Vector3(b.x, 1.58, b.z) - Vector3(side.x, 0, side.y) * 0.1, d3, -Vector3(side.x, 0, side.y))

## a web room with nowhere safe for a beam: a duckboard of three loose boards laid where you will cross it, beside
## something (a counter, a dresser, a hearth) if it can be
func _duckboard() -> void:
	var stay: Array[Vector2] = []
	var sp: Dictionary = room.data.spawn
	stay.append(Vector2(sp.x, sp.z))
	for d in doors():
		if d.has("arrive"):
			stay.append(d.arrive)
	var best := -1e9
	var pick := Vector2.ZERO
	var turned := false
	for pass_ in [Vector2(1.2, 0.4), Vector2(0.85, 0.4), Vector2(0.85, 0.25)]:      # a small room: nearer the ways in, never on one
		if best > -1e8:
			break
		var least: float = pass_.x
		var room_: float = pass_.y
		var x := x0 + 0.7
		while x < x1 - 0.7:
			var z := z0 + 0.7
			while z < z1 - 0.7:
				var c := Vector2(x, z)
				var near := 99.0
				for q in stay:
					near = minf(near, c.distance_to(q))
				var ok := near >= least and _clear(c, room_)
				for f in _folk:
					if c.distance_to(f[0]) < 0.8:
						ok = false
				for dx in [-0.4, 0.0, 0.4]:
					for dz in [-0.4, 0.0, 0.4]:
						if ok and not open(x + dx, z + dz):
							ok = false
				if ok:
					var by_x := not open(x + 0.72, z) or not open(x - 0.72, z)      # something stands beside it
					var by_z := not open(x, z + 0.72) or not open(x, z - 0.72)
					var score := -near + (1.5 if by_x or by_z else 0.0) + 0.3 * rnd("duck%d%d" % [int(x * 5.0), int(z * 5.0)])
					if score > best:
						best = score
						pick = c
						turned = by_x and not by_z
				z += 0.2
			x += 0.2
	if best < -1e8:
		_loose_boards(2)      # not even that: a loose board or two where there is room for one
		return
	var yaw := PI / 2.0 if turned else 0.0
	var side := Vector2(1, 0) if turned else Vector2(0, 1)
	for k in 3:
		_board(pick + side * (k - 1) * 0.215, yaw + (rnd("duckb%d" % k) - 0.5) * 0.04, 0.7 - 0.04 * k, 0.2, 0.028, k)

# ------------------------------------------------------------------ daylight through the gaps between boards

func _high_wall() -> String:
	if _drop <= 0.0:
		return ""
	if _axis == 0:
		return "e" if _rev else "w"
	return "s" if _rev else "n"

func _slits() -> void:
	if court:
		return
	var order := ["n", "s", "w", "e"]
	var high := _high_wall()
	if high != "":
		order.erase(high)
		order.push_front(high)
	for wall in order:
		var runs := wall_runs(wall, 1.1)
		runs.sort_custom(func(a, b): return a[1] - a[0] > b[1] - b[0])
		for run in runs:
			var a: float = clampf(run[0], 0.0, _len(wall)) + 0.25
			var b: float = clampf(run[1], 0.0, _len(wall)) - 0.25
			for most in [1.7, 1.25, 0.9]:
				var wide := minf(b - a, most)
				if wide < 0.8:
					continue
				for k in 3:      # the middle of the run first, then either end
					var mid: float = [(a + b) * 0.5, a + wide * 0.5, b - wide * 0.5][k]
					var p0 := _wall(wall, mid - wide * 0.5, 0.0)
					var p1 := _wall(wall, mid + wide * 0.5, 0.0)
					var top := minf(_ceil(p0.x, p0.z), _ceil(p1.x, p1.z)) - 0.24
					var low := top - 0.52
					if low < 1.75:
						continue
					var lo := _wall(wall, mid - wide * 0.5 - 0.08, low - 0.08, 0.0)
					var hi := _wall(wall, mid + wide * 0.5 + 0.08, top + 0.08, 0.3)
					if _free(AABB(lo.min(hi), (hi - lo).abs())):
						_slit_patch(wall, mid, wide, low, top)
						return

## a patch of the wall boarded over where the plaster fell: the day shows through the gaps
func _slit_patch(wall: String, mid: float, wide: float, low: float, top: float) -> void:
	var along := _along(wall)
	var into := _into(wall)
	var boards := paint("boards", Color(0.5, 0.39, 0.27), 0.9, {"tint2": Color(0.24, 0.16, 0.1), "stain": 0.5, "flip": 1.0, "scale": 0.75})
	var a := _wall(wall, mid - wide * 0.5, low, 0.0)
	var b := _wall(wall, mid + wide * 0.5, top, 0.03)
	_soft.append(box(a.min(b), a.max(b), boards, "slit_boards", false))
	for e in 2:      # two rails nailed across, not level
		var y := lerpf(low, top, 0.1 + 0.8 * e)
		_tim(_wall(wall, mid - wide * 0.5 - 0.06, y + 0.02 * (rnd("rail%d" % e) - 0.5), 0.045), _wall(wall, mid + wide * 0.5 + 0.06, y + 0.03 * (rnd("rail_%d" % e) - 0.5), 0.045), 0.03, 0.075, _oak, false, 0.008)
	_slit = glowing(Color(1.0, 0.9, 0.7), 1.0)
	var n := maxi(3, roundi(wide / 0.27))
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in n:
		var u := mid - wide * 0.5 + wide * (i + 0.5 + (rnd("gap%d" % i) - 0.5) * 0.4) / n
		var y0 := low + 0.09 + 0.1 * rnd("g0%d" % i)
		var y1 := top - 0.09 - 0.12 * rnd("g1%d" % i)
		var tilt := (rnd("gt%d" % i) - 0.5) * 0.05
		var gap := 0.012 + 0.01 * rnd("gw%d" % i)
		var p := _wall(wall, u - tilt * 0.5, y0, 0.034)
		var q := _wall(wall, u + tilt * 0.5, y1, 0.034)
		var s := Castle.part(self, _gap_mesh(p, q, along * gap * 0.5), _slit)
		s.set_meta("sight_skip", true)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_soft.append(s)
		# its shaft: across the gap's height (x of the uv), out along the ray (y); the node's own z is the ray
		var first := v.size()
		v.append_array([Vector3(u - mid, y0 - low, 0.0), Vector3(u - mid, y1 - low, 0.0), Vector3(u - mid, y1 - low, 1.0), Vector3(u - mid, y0 - low, 1.0)])
		uv.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		idx.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var code := Shader.new()
	code.code = SHAFT
	_shaft = ShaderMaterial.new()
	_shaft.shader = code
	_rays = mesh(m, _wall(wall, mid, low, 0.05), _shaft, "day_shafts", false)
	_rays.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rays.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	_ray_x = along
	_ray_in = into
	_ray_y = low
	_rays.basis = Basis(along, Vector3.UP, into * 1.5 - Vector3.UP * 0.9)
	# the day itself, as light: not a lantern, so the castle's night leaves it to the sky
	_sun = lamp(_wall(wall, mid, (low + top) * 0.5 - 0.1, 0.75), Color(1.0, 0.93, 0.8), 0.0, maxf(x1 - x0, z1 - z0) * 1.5, false)
	_sun.omni_attenuation = 0.7
	# dust in the shafts
	_motes = CPUParticles3D.new()
	_motes.amount = 26
	_motes.lifetime = 9.0
	_motes.preprocess = 9.0
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.emission_box_extents = Vector3(absf(along.x) * wide * 0.5 + absf(into.x) * 0.7, 0.55, absf(along.z) * wide * 0.5 + absf(into.z) * 0.7)
	_motes.position = _wall(wall, mid, low - 0.35, 0.9)
	_motes.gravity = Vector3(0, -0.008, 0)
	_motes.direction = Vector3(0.3, 0.2, 0.3)
	_motes.spread = 180.0
	_motes.initial_velocity_min = 0.01
	_motes.initial_velocity_max = 0.04
	var dot := QuadMesh.new()
	dot.size = Vector2(0.012, 0.012)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dm.albedo_color = Color(1.0, 0.9, 0.7, 0.5)
	dm.vertex_color_use_as_albedo = true
	dot.material = dm
	_motes.mesh = dot
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.3, Color(1, 1, 1, 1))
	fade.add_point(0.7, Color(1, 1, 1, 1))
	_motes.color_ramp = fade
	_motes.set_meta("sight_skip", true)
	add_child(_motes)

## a thin bright sliver from p to q, `half` wide either side
func _gap_mesh(p: Vector3, q: Vector3, half: Vector3) -> ArrayMesh:
	var stl := SurfaceTool.new()
	stl.begin(Mesh.PRIMITIVE_TRIANGLES)
	for vtx in [p - half, q - half, q + half, p - half, q + half, p + half, p - half, q + half, q - half, p - half, p + half, q + half]:
		stl.set_normal(Vector3.UP)
		stl.add_vertex(vtx)
	return stl.commit()

# ------------------------------------------------------------------ lanterns set low

static func _warm(c: Color) -> bool:
	return c.r >= 0.85 and c.b <= c.r * 0.8 and c.g >= c.b

## a little tin lantern hanging at `at` from an iron bracket that leaves the timber at `from`. Returns its flame.
func _lantern(at: Vector3, from: Vector3) -> MeshInstance3D:
	var n := Node3D.new()
	n.name = "lantern"
	n.position = at
	add_child(n)
	var r := from - at
	var arm := 0.26
	var parts := []
	parts.append(Castle.rod(n, Vector3(r.x, arm, r.z), Vector3(0, arm, 0), 0.011, _iron, 8))
	parts.append(Castle.rod(n, Vector3(r.x, arm - 0.19, r.z), Vector3(r.x * 0.3, arm, r.z * 0.3), 0.008, _iron, 8))
	parts.append(Castle.rod(n, Vector3(0, arm, 0), Vector3(0, 0.185, 0), 0.006, _iron, 8))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.012
	ring.outer_radius = 0.02
	ring.rings = 16
	ring.ring_segments = 6
	var rg := Castle.part(n, ring, _iron, Vector3(0, 0.178, 0))
	rg.rotation.x = PI / 2.0
	parts.append(rg)
	parts.append(Castle.part(n, Castle.lathe([Vector2(0.0, 0.0), Vector2(0.058, 0.0), Vector2(0.064, 0.014), Vector2(0.05, 0.03), Vector2(0.0, 0.03)], 24), _tin, Vector3(0, -0.1, 0)))
	parts.append(Castle.part(n, Castle.lathe([Vector2(0.07, 0.0), Vector2(0.074, 0.012), Vector2(0.036, 0.052), Vector2(0.014, 0.068), Vector2(0.014, 0.082), Vector2(0.0, 0.086)], 24), _tin, Vector3(0, 0.08, 0)))
	for k in 4:
		var p := Vector3(cos(k * PI / 2.0 + 0.6), 0, sin(k * PI / 2.0 + 0.6)) * 0.054
		parts.append(Castle.rod(n, p + Vector3(0, -0.075, 0), p + Vector3(0, 0.085, 0), 0.0045, _tin, 6))
	for m in Castle.merge(n, parts):
		m.set_meta("sight_skip", true)
	for p in parts:
		p.queue_free()
	var glass := Castle.part(n, Castle.lathe([Vector2(0.045, 0.0), Vector2(0.052, 0.05), Vector2(0.052, 0.1), Vector2(0.045, 0.15)], 24), _glass, Vector3(0, -0.07, 0))
	glass.set_meta("sight_skip", true)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var flame := Castle.part(n, Castle.lathe([Vector2(0.0, 0.0), Vector2(0.013, 0.012), Vector2(0.011, 0.028), Vector2(0.004, 0.045), Vector2(0.0, 0.052)], 16), _fire, Vector3(0, -0.055, 0))
	flame.set_meta("sight_skip", true)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return flame

## the room's own lamps come down off the ceiling: each to the nearest post with room for a lantern at 1.4 m
func _lanterns() -> void:
	var used := []
	for name_ in room.lights:
		var l := room.lights[name_] as OmniLight3D
		if l == null or not _warm(l.light_color):
			continue
		var was: Vector3 = room.to_local(l.global_position)
		var best := -1
		var near := 1e9
		for i in _posts.size():
			var p: Dictionary = _posts[i]
			if p.corner or i in used:
				continue
			var foot: Vector3 = p.foot
			var d := Vector2(foot.x, foot.z).distance_to(Vector2(was.x, was.z))
			for u in used:
				if (_posts[u].foot as Vector3).distance_to(foot) < 1.6:
					d += 50.0
			if d >= near:
				continue
			var hang := _hang(p)
			if hang.y > _ceil(hang.x, hang.z) - 0.5 or not _free(AABB(hang - Vector3(0.12, 0.14, 0.12), Vector3(0.24, 0.5, 0.24))) or _near_door(Vector2(hang.x, hang.z), 0.3):
				continue
			near = d
			best = i
		if best < 0:
			continue
		var post: Dictionary = _posts[best]
		var at := _hang(post)      # (in the floor's margin by the wall: nobody's eye comes there)
		used.append(best)
		var base: Vector3 = post.foot
		var top: Vector3 = post.top
		var flame := _lantern(at, base.lerp(top, (at.y + 0.26) / top.y) + (post.into as Vector3) * 0.085)
		for n in room.get_child(0).find_children("*", "MeshInstance3D", true, false):      # the old fitting goes
			if (str(n.name).begins_with("lamp") or str(n.name).begins_with("glow_p")) and _box_of(n).get_center().distance_to(was) < 0.5:
				n.visible = false
		l.global_position = room.to_global(at + (post.into as Vector3) * 0.34 + Vector3(0, 0.02, 0))
		l.omni_range = maxf(l.omni_range, 5.0)
		l.omni_attenuation = 1.0
		l.shadow_enabled = false
		_lamps.append({"l": l, "base": l.light_energy, "k": clampf(0.5 / maxf(0.1, l.light_energy), 0.08, 1.0), "flame": flame, "ph": rnd("lamp" + str(name_)) * 9.0, "own": false})

func _hang(p: Dictionary) -> Vector3:
	var foot: Vector3 = p.foot
	var top: Vector3 = p.top
	var on: Vector3 = foot.lerp(top, 1.42 / top.y)
	return Vector3(on.x, 1.42, on.z) + (p.into as Vector3) * 0.2

# ------------------------------------------------------------------ the clock

func _clock_on_wall() -> void:
	var order := ["n", "s", "w", "e"]
	order.sort_custom(func(a, b): return rnd("clock" + a) < rnd("clock" + b))
	for wall in order:
		for run in wall_runs(wall, 0.7):
			var a: float = clampf(run[0], 0.0, _len(wall))
			var b: float = clampf(run[1], 0.0, _len(wall))
			for k in 5:
				var u := lerpf(a + 0.3, b - 0.3, (k + 0.5) / 5.0)
				var ok := true
				for p in _posts:
					if str(p.wall) == wall and absf(float(p.u) - u) < 0.42:
						ok = false
				for l in _lamps:
					if (l.l as Node3D).global_position.distance_to(room.to_global(_wall(wall, u, 1.5, 0.2))) < 0.9:
						ok = false
				var at := _wall(wall, u, 1.6, 0.0)
				if not ok or at.y + 0.3 > _ceil(at.x, at.z) - 0.2:
					continue
				var lo := _wall(wall, u - 0.16, 1.2, 0.0)
				var hi := _wall(wall, u + 0.16, 1.85, 0.2)
				if _free(AABB(lo.min(hi), (hi - lo).abs())):
					_clock(at, _along(wall), _into(wall))
					return

## a crooked little wall clock at `at` (the middle of its case, on the wall), facing `into`: it ticks, and tells the hour
func _clock(at: Vector3, along: Vector3, into: Vector3) -> void:
	var n := Node3D.new()
	n.name = "clock"
	n.basis = Basis(Vector3.UP.cross(into).normalized(), Vector3.UP, into.normalized())
	n.position = at
	add_child(n)
	n.rotate_object_local(Vector3(0, 0, 1), deg_to_rad(lerpf(-5.0, 5.0, rnd("clocktilt"))))
	var wood := paint("timber", Color(0.52, 0.35, 0.2), 0.7, {"flip": 1.0})
	var brass := plain(Color(0.78, 0.6, 0.3), 0.4, 0.7)
	var parts := []
	parts.append(Castle.soft_box(n, Vector3(-0.1, -0.12, 0.0), Vector3(0.1, 0.13, 0.075), 0.02, wood))
	parts.append(Castle.soft_box(n, Vector3(-0.125, 0.12, 0.0), Vector3(0.125, 0.16, 0.095), 0.015, wood))      # its little roof
	parts.append(Castle.soft_box(n, Vector3(-0.07, -0.42, 0.0), Vector3(0.07, -0.12, 0.05), 0.015, wood))       # the pendulum's case
	var face := Castle.part(n, Castle.lathe([Vector2(0.0, 0.0), Vector2(0.074, 0.0), Vector2(0.074, 0.006), Vector2(0.066, 0.008), Vector2(0.0, 0.008)], 28), plain(Color(0.93, 0.87, 0.72), 0.7), Vector3(0, 0.02, 0.075))
	face.rotation.x = PI / 2.0
	parts.append(face)
	for m in Castle.merge(n, parts):
		m.set_meta("sight_skip", true)
	for p in parts:
		p.queue_free()
	var dark := plain(Color(0.1, 0.08, 0.07), 0.6)
	_hand_h = Node3D.new()
	_hand_h.position = Vector3(0, 0.02, 0.086)
	n.add_child(_hand_h)
	Castle.box(_hand_h, Vector3(-0.005, -0.006, 0), Vector3(0.005, 0.04, 0.003), dark).set_meta("sight_skip", true)
	_hand_m = Node3D.new()
	_hand_m.position = Vector3(0, 0.02, 0.089)
	n.add_child(_hand_m)
	Castle.box(_hand_m, Vector3(-0.0035, -0.006, 0), Vector3(0.0035, 0.06, 0.003), dark).set_meta("sight_skip", true)
	_pend = Node3D.new()
	_pend.position = Vector3(0, -0.13, 0.056)
	n.add_child(_pend)
	Castle.rod(_pend, Vector3.ZERO, Vector3(0, -0.2, 0), 0.004, brass, 8).set_meta("sight_skip", true)
	var bob := Castle.part(_pend, Castle.lathe([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.03, 0.008), Vector2(0.0, 0.008)], 24), brass, Vector3(0, -0.22, -0.004))
	bob.rotation.x = PI / 2.0
	bob.set_meta("sight_skip", true)
	_tick = AudioStreamPlayer3D.new()
	_tick.stream = note("tick", 1500.0)
	_tick.volume_db = -25.0
	_tick.unit_size = 2.5
	_tick.max_distance = 14.0
	_tick.bus = &"Effects"
	n.add_child(_tick)

# ------------------------------------------------------------------ a rag rug, and the loose boards

func _rag_rug() -> void:
	var best := -1e9
	var pick := Vector2.ZERO
	var turned := false
	var mid := Vector2((x0 + x1) * 0.5, (z0 + z1) * 0.5)
	for turn in 2:
		var half := Vector2(0.62, 0.42) if turn == 0 else Vector2(0.42, 0.62)
		var x := x0 + 0.6
		while x < x1 - 0.6:
			var z := z0 + 0.6
			while z < z1 - 0.6:
				var c := Vector2(x, z)
				var ok := open(x, z)
				var on := _floor(c)
				for k in 12:
					var p := c + Vector2(cos(k * TAU / 12.0) * half.x, sin(k * TAU / 12.0) * half.y)
					if not ok or not open(p.x, p.y) or _floor(p) != on:
						ok = false
						break
				for b in _beams:
					if c.distance_to(Geometry2D.get_closest_point_to_segment(c, b.a, b.b)) < 0.3:
						ok = false
				if ok:
					var score := -c.distance_to(mid) + 0.1 * rnd("rug%d%d" % [int(x * 5.0), int(z * 5.0)])
					if score > best:
						best = score
						pick = c
						turned = turn == 1
				z += 0.2
			x += 0.2
	if best < -1e8:
		return
	var half := Vector2(0.62, 0.42) if not turned else Vector2(0.42, 0.62)
	_rug = Rect2(pick - half, half * 2.0)
	var rags := [Color(0.62, 0.3, 0.26), Color(0.86, 0.8, 0.66), Color(0.33, 0.42, 0.48), Color(0.78, 0.6, 0.28), Color(0.47, 0.54, 0.39),
		Color(0.86, 0.8, 0.66), Color(0.55, 0.33, 0.24), Color(0.33, 0.42, 0.48), Color(0.62, 0.3, 0.26)]
	var stl := SurfaceTool.new()
	stl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 32
	var rings := rags.size()
	for r in rings:
		var k0 := float(r) / rings
		var k1 := float(r + 1) / rings
		var y0 := 0.012
		var y1 := 0.012 if r < rings - 1 else 0.0
		stl.set_color(rags[rings - 1 - r] * (0.94 + 0.12 * rnd("rag%d" % r)))
		for i in sides:
			var a0 := TAU * i / sides
			var a1 := TAU * (i + 1) / sides
			var w0 := 1.0 + 0.012 * sin(a0 * 5.0 + r)      # hand-braided: not quite true
			var w1 := 1.0 + 0.012 * sin(a1 * 5.0 + r)
			var p00 := Vector3(cos(a0) * half.x * k0 * w0, y0, sin(a0) * half.y * k0 * w0)
			var p01 := Vector3(cos(a1) * half.x * k0 * w1, y0, sin(a1) * half.y * k0 * w1)
			var p10 := Vector3(cos(a0) * half.x * k1 * w0, y1, sin(a0) * half.y * k1 * w0)
			var p11 := Vector3(cos(a1) * half.x * k1 * w1, y1, sin(a1) * half.y * k1 * w1)
			Castle._tri(stl, p00, p10, p11, Vector3.UP)
			if r > 0:
				Castle._tri(stl, p00, p11, p01, Vector3.UP)
	var cloth := StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo = true
	cloth.roughness = 1.0
	var i := mesh(stl.commit(), Vector3(pick.x, _floor(pick) + 0.012, pick.y), cloth, "rag_rug", false)
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## one loose board: its long edge is the hinge it lifts on
func _board(at: Vector2, yaw: float, long_: float, wide: float, thick: float, k: int) -> void:
	var y := _floor(at)
	var n := Node3D.new()
	n.name = "loose_board"
	n.rotation.y = yaw
	var edge := Vector3(sin(yaw), 0, cos(yaw)) * wide * 0.5      # the board's own +z
	n.position = Vector3(at.x, y + 0.001, at.y) - edge
	add_child(n)
	var look := paint("boards", Color(0.6, 0.45, 0.3) * (0.92 + 0.14 * rnd("lb%d" % k)), 0.8, {"scale": 3.0, "tint2": Color(0.3, 0.2, 0.12), "stain": 0.2})
	var m: MeshInstance3D = Castle.part(n, _mend.rounded_box(AABB(Vector3(-long_ * 0.5, 0.0, 0.0), Vector3(long_, thick, wide)), minf(0.005, thick * 0.4)), look)
	m.set_meta("sight_skip", true)
	_loose.append({"at": at, "half": Vector2(long_ * 0.5 + 0.04, wide * 0.5 + 0.07), "yaw": yaw, "n": n, "y": y + 0.001, "hz": HZ[k % HZ.size()], "on": false,
		"tip": 0.0, "lift": 0.0, "up": false, "tin": null, "hole": null, "snd": null, "side": 1.0 if rnd("lbs%d" % k) > 0.5 else -1.0})

func _loose_boards(most := 4) -> void:
	var stay: Array[Vector2] = []
	var sp: Dictionary = room.data.spawn
	stay.append(Vector2(sp.x, sp.z))
	for d in doors():
		if d.has("arrive"):
			stay.append(d.arrive)
	var found := []      # [score, place, turned]
	var x := x0 + 0.5
	while x < x1 - 0.5:
		var z := z0 + 0.5
		while z < z1 - 0.5:
			var c := Vector2(x, z)
			var near := 99.0
			for q in stay:
				near = minf(near, c.distance_to(q))
			var ok := open(x, z) and near >= 0.8 and _clear(c, 0.0)
			if ok and _rug.size.x > 0.0 and _rug.grow(0.2).has_point(c):
				ok = false
			if ok and _plat.size.x > 0.0 and (_plat.grow(0.3).has_point(c) != _plat.grow(-0.3).has_point(c)):
				ok = false      # not across the step
			if ok:
				for turn in 2:
					var along := Vector2(0.32, 0) if turn == 0 else Vector2(0, 0.32)
					var across := Vector2(0, 0.1) if turn == 0 else Vector2(0.1, 0)
					if open(x + along.x, z + along.y) and open(x - along.x, z - along.y) and open(x + across.x, z + across.y) and open(x - across.x, z - across.y):
						found.append([near + 0.5 * rnd("lbp%d%d" % [int(x * 8.0), int(z * 8.0)]) + 0.6 * turn, c, turn == 1])
						break
			z += 0.125
		x += 0.125
	found.sort_custom(func(a, b): return a[0] < b[0])
	for e in found:      # the nearest the way in first, then others well apart
		if _loose.size() >= most:
			break
		var c: Vector2 = e[1]
		var apart := true
		for b in _loose:
			if (b.at as Vector2).distance_to(c) < 1.0:
				apart = false
		if apart:
			_board(c, (PI / 2.0 if e[2] else 0.0) + (rnd("lby%d" % _loose.size()) - 0.5) * 0.09, 0.72, 0.27, 0.012, _loose.size())

## the still timbers are drawn as a few meshes; what your eye may pass stays so
func _weld() -> void:
	for group in [[_soft, true], [_hard, false]]:
		var list: Array = group[0]
		if list.size() < 2:
			continue
		for m in Castle.merge(self, list, 8.0):
			if group[1]:
				m.set_meta("sight_skip", true)
		for p in list:
			p.queue_free()
	_soft.clear()
	_hard.clear()

# ------------------------------------------------------------------ you are in the room

func start() -> void:
	_sky = load("res://scripts/weather.gd")
	var found: bool = _tin_line() in room.journal
	var far := -1.0
	var hide: Dictionary = {}
	var sp: Dictionary = room.data.spawn
	for b in _loose:
		var p := AudioStreamPlayer3D.new()
		p.stream = note("creak", float(b.hz))
		p.volume_db = -9.0
		p.unit_size = 3.0
		p.max_distance = 20.0
		p.bus = &"Effects"
		p.position = Vector3(0, 0.1, 0)
		(b.n as Node3D).add_child(p)
		b.snd = p
		var d: float = (b.at as Vector2).distance_to(Vector2(sp.x, sp.z))
		if d > far:
			far = d
			hide = b
	if not found and not hide.is_empty():
		_hide_tin(hide)
	if hero and not _loose.is_empty():
		# the room's own flames, near the boards, shiver when one gives
		var mid: Vector2 = _loose[0].at
		for name_ in room.lights:
			var l := room.lights[name_] as OmniLight3D
			if l == null or not _warm(l.light_color) or _lamps.size() >= 6:
				continue
			var at: Vector3 = room.to_local(l.global_position)
			if Vector2(at.x, at.z).distance_to(mid) < 6.0:
				_lamps.append({"l": l, "base": l.light_energy, "k": 1.0, "flame": null, "ph": rnd("hl" + str(name_)) * 9.0, "own": false, "shook": false})
	_slow = 1.0      # the day, the hands and the weather are set on the first frame

func _tin_line() -> String:
	return "Under a loose board in %s: a small tea tin somebody hid, and forgot." % str(room.data.get("title", "this room")).replace("The ", "the ")

## the one board that lifts, and what is under it
func _hide_tin(b: Dictionary) -> void:
	var n: Node3D = b.n
	var half: Vector2 = b.half
	var wide := (half.y - 0.07) * 2.0
	var long_ := (half.x - 0.04) * 2.0
	var tin := Node3D.new()
	tin.name = "tea_tin"
	tin.position = (n.position + Vector3(sin(n.rotation.y), 0, cos(n.rotation.y)) * wide * 0.5)
	tin.rotation.y = n.rotation.y + 0.35
	tin.visible = false
	add_child(tin)
	var dark := Castle.box(n.get_parent(), Vector3.ZERO, Vector3(long_ - 0.06, 0.003, wide - 0.04), plain(Color(0.07, 0.05, 0.04), 1.0))
	dark.position = tin.position + Vector3(0, 0.0015, 0)
	dark.rotation.y = n.rotation.y
	dark.visible = false
	dark.set_meta("sight_skip", true)
	b.hole = dark
	var body := Castle.soft_box(tin, Vector3(-0.055, 0.003, -0.036), Vector3(0.055, 0.026, 0.036), 0.008, plain(Color(0.23, 0.4, 0.33), 0.4, 0.55))
	body.set_meta("sight_skip", true)
	var label := Castle.soft_box(tin, Vector3(-0.034, 0.0255, -0.022), Vector3(0.034, 0.0275, 0.022), 0.0008, plain(Color(0.92, 0.85, 0.66), 0.8))
	label.set_meta("sight_skip", true)
	b.tin = tin
	touch("tin", n, func(): return "" if b.up else "lift the loose board", func(): _lift(b), Vector3(0, 0.4, wide * 0.5))

func _lift(b: Dictionary) -> void:
	if b.up:
		return
	b.up = true
	if b.tin != null:
		(b.tin as Node3D).visible = true
		(b.hole as Node3D).visible = true
	play(note("creak", float(b.hz) * 0.75), -8.0, 1.0, (b.n as Node3D).global_position)
	play(note("chime", 880.0), -20.0, 1.0, (b.n as Node3D).global_position)
	say("Under the board, a little tea tin. Somebody's secret Lapsang, saved for a rainy day.", 6.0)
	room.keep(_tin_line())

func _once(key: String, text: String) -> void:
	var k := str(room.id) + key
	if _told.has(k):
		return
	_told[k] = true
	say(text, 5.0)

func tick(dt: float) -> void:
	var you = room.player
	if you == null or _sky == null:
		return
	_t += dt
	var at: Vector2 = you.pos
	var free: bool = you.seat.is_empty() and you.ride.is_empty()
	# you duck under a low beam
	var want := 0.0
	if free:
		for b in _beams:
			var d: float = at.distance_to(Geometry2D.get_closest_point_to_segment(at, b.a, b.b))
			want = maxf(want, 1.0 - smoothstep(0.35, 0.8, d))
		for q in _things:
			want = minf(want, smoothstep(1.15, 1.7, at.distance_to(q)))
	var was := _duck
	_duck = lerpf(_duck, want, 1.0 - exp(-dt * 9.0))
	if _duck > 0.6 and was <= 0.6:
		_gut = maxf(_gut, 0.5)
		if not _said_duck:
			_said_duck = true
			_once("duck", "Mind your head. Whoever hung this beam was shorter than you.")
	# the loose boards
	for b in _loose:
		var n: Node3D = b.n
		var rel: Vector2 = (at - (b.at as Vector2)).rotated(float(b.yaw))
		var half: Vector2 = b.half
		var on: bool = free and not b.up and absf(rel.x) < half.x and absf(rel.y) < half.y
		if on and not b.on:
			_dip = -0.035
			_gut = 1.0
			if b.snd != null:
				(b.snd as AudioStreamPlayer3D).pitch_scale = 0.97 + 0.06 * fposmod(_t, 1.0)
				(b.snd as AudioStreamPlayer3D).play()
			if not _said_board:
				_said_board = true
				_once("board", "That board has a note of its own. The staff know them all by heart.")
		b.on = on
		b.tip = lerpf(float(b.tip), 1.0 if on else 0.0, 1.0 - exp(-dt * 12.0))
		b.lift = lerpf(float(b.lift), 1.0 if b.up else 0.0, 1.0 - exp(-dt * 3.0))
		n.rotation.x = 0.022 * float(b.tip) * float(b.side) - 1.25 * float(b.lift)
		n.position.y = float(b.y) - 0.004 * float(b.tip)
	_dip = lerpf(_dip, 0.0, 1.0 - exp(-dt * 5.0))
	# the floor leans into its lowest corner
	var k := 0.0
	if _has_corner and free:
		k = 1.0 - smoothstep(0.6, 2.2, at.distance_to(_corner))
	_lean = lerpf(_lean, k, 1.0 - exp(-dt * 4.0))
	if free and (_lean > 0.002 or _rolled):
		var to := (_corner - at).normalized()
		you.rotation.z = -deg_to_rad(1.4) * _lean * (cos(you.yaw) * to.x - sin(you.yaw) * to.y)
		_rolled = _lean > 0.002
		if _lean > 0.7 and not _said_lean:
			_said_lean = true
			_once("lean", "The floor leans toward this corner. So, gently, do you.")
	st.eye_offset = -DUCK * _duck + _dip - 0.045 * _lean
	st.walk = 1.0 - 0.2 * _duck
	# the lanterns: a flame that breathes, and shivers when the floor is shaken
	_gut = maxf(0.0, _gut - dt * 1.4)
	for e in _lamps:
		var l: OmniLight3D = e.l
		var ph: float = e.ph
		var near: float = 1.0 - smoothstep(1.5, 4.5, l.global_position.distance_to(you.global_position))
		var f: float = 1.0 + 0.05 * sin(_t * 7.3 + ph) + 0.035 * sin(_t * 12.7 + ph * 2.1) - 0.55 * _gut * near * (0.6 + 0.4 * sin(_t * 31.0 + ph))
		var base: float = float(e.base) if e.own else float(l.get_meta("energy", e.base)) * float(e.k)
		var flame: MeshInstance3D = e.flame
		if flame == null:
			# a web room's own lamp: it is left to the room, but for the shiver when a board gives under you
			if _gut > 0.0 or e.shook:
				e.shook = _gut > 0.0
				l.light_energy = base * (1.0 - 0.4 * _gut * near * (0.6 + 0.4 * sin(_t * 31.0 + ph)))
			continue
		# however high the room turns its lamps up for the evening, a tin lantern is a small flame
		base = minf(base, lerpf(0.5, minf(0.33, 0.7 / _lamps.size()), _dark))
		l.light_energy = base * f
		flame.scale = Vector3(1.0, 0.75 + 0.35 * f, 1.0)
		flame.rotation.z = 0.25 * _gut * near * sin(_t * 23.0 + ph)
	# the clock
	if _pend != null:
		_pend.rotation.z = 0.2 * sin(_t * PI)
		var beat := int(_t)
		if beat != _beat:
			_beat = beat
			_tick.pitch_scale = 1.0 if beat % 2 == 0 else 0.86
			_tick.play()
	# the day through the gaps, the clock's hands (four times a second is plenty)
	_slow += dt
	if _slow >= 0.25:
		_slow = 0.0
		_day()

func _day() -> void:
	var h: float = _sky.hour(room)
	if _hand_h != null:
		_hand_h.rotation.z = -TAU * fposmod(h, 12.0) / 12.0
		_hand_m.rotation.z = -TAU * fposmod(h, 1.0)
	var dark: float = clampf(maxf(smoothstep(18.0, 20.5, h), 1.0 - smoothstep(5.0, 7.5, h)), 0.0, 1.0)
	_dark = dark
	if _sun == null:
		return
	var sky := 1.0
	match str(_sky.kind(room)):
		"drizzle":
			sky = 0.75
		"rain":
			sky = 0.6
		"storm":
			sky = 0.42
		"fog":
			sky = 0.65
		"snow":
			sky = 0.9
	var up: float = clampf(sin(PI * (h - 5.5) / 14.0), 0.0, 1.0)      # how high the sun stands
	var sun := Color(1.0, 0.8, 0.56).lerp(Color(1.0, 0.94, 0.82), up)
	var moon := Color(0.56, 0.66, 0.9)
	var c := sun.lerp(moon, dark)
	var power: float = lerpf(sky, 0.16, dark)
	_slit.albedo_color = c * lerpf(1.0, 0.6, dark)
	_slit.emission = c
	_slit.emission_energy_multiplier = lerpf(0.9 + 0.5 * sky, 0.45, dark)
	_sun.light_color = c
	_sun.light_energy = 0.95 * power * (0.65 + 0.35 * up)
	# cream plaster throws back far more than the dark boards the room's fill light was set for: ease it, and let
	# the lanterns' hour be the deeper one
	var fill: float = room.env.ambient_light_color.get_luminance()
	room.env.ambient_light_energy = clampf(0.57 / maxf(0.05, fill), 0.6, 1.0) * lerpf(1.0, 0.55, dark)
	_shaft.set_shader_parameter("tint", c)
	_shaft.set_shader_parameter("power", 0.5 * power * (1.0 if sky > 0.7 or dark > 0.5 else 0.75))
	# the shafts turn with the sun: across the wall through the day, steep at noon
	var swing: float = deg_to_rad(lerpf(-38.0, 38.0, clampf((h - 6.0) / 13.0, 0.0, 1.0)))
	var rise: float = deg_to_rad(lerpf(24.0, 52.0, up))
	var ray := (_ray_in * cos(swing) + _ray_x * sin(swing)) * cos(rise) + Vector3.DOWN * sin(rise)
	_rays.basis = Basis(_ray_x, Vector3.UP, ray * minf(2.7, (_ray_y - 0.5) / maxf(0.2, sin(rise))))
	var dusty := dark < 0.4
	if _motes.emitting != dusty:
		_motes.emitting = dusty

## warm amber, but not so deep that cream plaster turns orange; a light that is not a flame keeps its own colour
func light(c: Color) -> Color:
	if not _warm(c):
		return c.lerp(c * st.tint, 0.3)
	var amber := Color(1.0, 0.77, 0.5)
	return c.lerp(amber, 0.3 if hero else 0.8)

# ------------------------------------------------------------------ the great stair

## one band of the great stair in crooked timber: oak treads on oak strings, plaster between dark beams overhead,
## a leaning door frame at each door, and two or three leaning posts with knee braces and a lantern on the landing wall
func dress_band(band: Dictionary) -> void:
	var root = band.get("root")
	if not (root is Node3D) or not is_instance_valid(root):
		return
	var sp: Dictionary = Style.spec("crooked-timber")
	if sp.is_empty():
		return
	var tea := Color(0.2, 0.125, 0.07)
	var oak := Style.surface({"grain": "timber", "rgb": [0.45, 0.3, 0.18], "rough": 0.78}, {"tint2": tea, "stain": 0.5, "bump": 1.3})
	var oak_up := Style.surface({"grain": "timber", "rgb": [0.45, 0.3, 0.18], "rough": 0.78}, {"tint2": tea, "stain": 0.5, "bump": 1.3, "flip": 1.0})
	var boards := Style.surface(sp.get("floor", {"grain": "boards", "rgb": [0.42, 0.29, 0.18]}), {"scale": 1.5, "stain": 0.45, "tint2": tea})
	var plaster := Style.surface(sp.get("wall", {"grain": "plaster", "rgb": [0.89, 0.82, 0.69]}), {"stain": 0.9, "tint2": Color(0.56, 0.4, 0.22)})
	var over := Style.surface({"grain": "beams", "rgb": [0.85, 0.78, 0.64], "rough": 0.9}, {"tint2": Color(0.4, 0.27, 0.16), "stain": 0.6})
	var looks := {"tread": boards, "riser": oak, "soffit": over, "string": oak, "rail": oak, "wall": plaster, "floor": boards, "ceiling": over}
	var parts = band.get("parts", {})
	if parts is Dictionary:
		for key in looks:
			var list = parts.get(key, [])
			if list is Array:
				for n in list:
					if n is MeshInstance3D and is_instance_valid(n):
						n.material_override = looks[key]
	var holder := Node3D.new()
	holder.name = "crooked_timber_" + str(band.get("id", "band"))
	root.add_child(holder)
	var seed_ := str(band.get("id", "")) + str(band.get("name", ""))
	var rand := func(key: String) -> float: return float(hash(seed_ + key) % 10007) / 10007.0
	# each door in a leaning timber frame
	var shut := []      # bearings where nothing may stand: [degrees, half width in degrees]
	var r_in: float = float(band.get("wall_r_in", 4.8)) if (band.get("wall_r_in") is float or band.get("wall_r_in") is int) else 4.8
	var doors_ = band.get("doors", [])
	if doors_ is Array:
		for d in doors_:
			if not (d is Dictionary):
				continue
			var w := 1.6
			var h := 2.4
			for key in ["wide", "w", "width"]:
				if d.get(key) is float or d.get(key) is int:
					w = float(d.get(key))
			for key in ["high", "h", "height"]:
				if d.get(key) is float or d.get(key) is int:
					h = float(d.get(key))
			if d.get("size") is Vector2:
				w = d.size.x
				h = d.size.y
			if d.get("bearing") is float or d.get("bearing") is int:
				shut.append([float(d.bearing), rad_to_deg(asin(clampf((w * 0.5 + 0.45) / maxf(1.0, r_in), 0.0, 1.0)))])
			if d.get("transform") is Transform3D:
				var frame := MeshInstance3D.new()
				frame.mesh = Style.arch_mesh("crooked-timber", w, h, 0.2, 0.44)
				frame.material_override = oak_up
				frame.set_meta("sight_skip", true)
				holder.add_child(frame)
				frame.transform = d.transform
	var wins = band.get("windows", [])
	if wins is Array:
		for wn in wins:
			if wn is Dictionary and (wn.get("bearing") is float or wn.get("bearing") is int):
				var ww := 1.2
				if wn.get("size") is Vector2:
					ww = wn.size.x
				shut.append([float(wn.bearing), rad_to_deg(asin(clampf((ww * 0.5 + 0.4) / maxf(1.0, r_in), 0.0, 1.0)))])
	# the bones on the landing wall: leaning posts, a knee brace each side, a plate over them, a lantern on the middle one
	if not (band.get("centre") is Vector3) or not (band.get("landing_arc") is Array) or (band.landing_arc as Array).size() < 2:
		return
	var centre: Vector3 = band.centre
	for k in 2:
		if not (band.landing_arc[k] is float or band.landing_arc[k] is int):
			return
	var y0: float = float(band.get("y0", centre.y)) if (band.get("y0") is float or band.get("y0") is int) else centre.y
	var y1: float = float(band.get("y1", y0 + 3.0)) if (band.get("y1") is float or band.get("y1") is int) else y0 + 3.0
	var from := float(band.landing_arc[0])
	var to := float(band.landing_arc[1])
	if to < from:
		to += 360.0
	var high := clampf(y1 - y0 - 0.1, 1.2, 2.7)
	var at := func(deg: float, y: float, off: float) -> Vector3:
		return centre + Vector3(sin(deg_to_rad(deg)) * (r_in - off), y - centre.y, -cos(deg_to_rad(deg)) * (r_in - off))
	var mend: GDScript = load("res://scripts/wing_mend.gd")
	var pieces := []
	var timber := func(a: Vector3, b: Vector3, wide: float, deep: float, m: Material) -> void:
		var long_ := maxf(0.02, a.distance_to(b))
		var i := Castle.part(holder, mend.rounded_box(AABB(Vector3(-wide, -deep, -long_) * 0.5, Vector3(wide, deep, long_)), 0.016), m, (a + b) * 0.5)
		var dir := (b - a).normalized()
		i.basis = Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
		i.set_meta("sight_skip", true)
		pieces.append(i)
	var clear_at := func(deg: float) -> bool:
		for e in shut:
			if absf(wrapf(deg - float(e[0]), -180.0, 180.0)) < float(e[1]):
				return false
		return true
	var step_deg := rad_to_deg(0.5 / maxf(1.0, r_in))
	var lit := false
	for k in 3:
		var deg := lerpf(from, to, [0.14, 0.5, 0.86][k])
		if not clear_at.call(deg):
			continue
		var lean := lerpf(2.0, 4.0, rand.call("lean%d" % k)) * (1.0 if rand.call("way%d" % k) > 0.5 else -1.0)
		var foot: Vector3 = at.call(deg, y0, 0.11)
		var top: Vector3 = at.call(deg + rad_to_deg(tan(deg_to_rad(lean)) * high / maxf(1.0, r_in)), y0 + high, 0.13)
		timber.call(foot, top, 0.17, 0.17, oak_up)
		for side in [-1.0, 1.0]:
			if clear_at.call(deg + side * step_deg):
				timber.call(foot.lerp(top, 0.76) , at.call(deg + side * step_deg * 1.1, y0 + high - 0.1, 0.09), 0.09, 0.11, oak)
		if not lit and k >= 1:      # one low lantern a band: its glass is the light you see
			lit = true
			var hang: Vector3 = at.call(deg, y0 + 1.42, 0.46)
			var arm: Vector3 = at.call(deg, y0 + 1.68, 0.2)
			var iron := StandardMaterial3D.new()
			iron.albedo_color = Color(0.13, 0.12, 0.11)
			iron.metallic = 0.6
			iron.roughness = 0.55
			pieces.append(Castle.rod(holder, arm, Vector3(hang.x, arm.y, hang.z), 0.011, iron, 8))
			pieces.append(Castle.rod(holder, Vector3(hang.x, arm.y, hang.z), hang + Vector3(0, 0.1, 0), 0.006, iron, 8))
			pieces.append(Castle.part(holder, Castle.lathe([Vector2(0.07, 0.0), Vector2(0.074, 0.012), Vector2(0.036, 0.052), Vector2(0.0, 0.07)], 24), iron, hang + Vector3(0, 0.07, 0)))
			pieces.append(Castle.part(holder, Castle.lathe([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.05, 0.03), Vector2(0.0, 0.03)], 24), iron, hang + Vector3(0, -0.1, 0)))
			var glow := StandardMaterial3D.new()
			glow.albedo_color = Color(1.0, 0.76, 0.42)
			glow.emission_enabled = true
			glow.emission = Color(1.0, 0.76, 0.42)
			glow.emission_energy_multiplier = 1.4
			glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			var glass := Castle.part(holder, Castle.lathe([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.052, 0.07), Vector2(0.045, 0.15), Vector2(0.0, 0.15)], 24), glow, hang + Vector3(0, -0.07, 0))
			glass.set_meta("sight_skip", true)
			glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.8, 0.55)
			l.light_energy = 1.2
			l.omni_range = 5.0
			l.omni_attenuation = 1.0
			l.shadow_enabled = false
			l.set_meta("lantern", true)
			holder.add_child(l)
			l.position = at.call(deg, y0 + 1.45, 0.7)
	# the plate over the posts, bending round with the wall
	var n := maxi(2, int(ceil((to - from) / 12.0)))
	for i in n:
		var d0 := lerpf(from, to, float(i) / n)
		var d1 := lerpf(from, to, float(i + 1) / n)
		if clear_at.call(d0) and clear_at.call(d1) or high > 2.55:
			timber.call(at.call(d0 - 0.4, y0 + high + 0.02 * sin(i * 1.7), 0.085), at.call(d1 + 0.4, y0 + high + 0.02 * sin((i + 1) * 1.7), 0.085), 0.13, 0.15, oak)
	for p in pieces:
		p.set_meta("sight_skip", true)
	if holder.is_inside_tree() and pieces.size() > 6:
		for m in Castle.merge(holder, pieces):
			m.set_meta("sight_skip", true)
		for p in pieces:
			p.queue_free()
