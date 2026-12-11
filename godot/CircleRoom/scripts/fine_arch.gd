extends RefCounted
## The dressed stone round the castle's open arches (milestone 2's three: Entrance Hall to Library, Entrance Hall to East
## Hall, Cloister Walk to Fountain Court), in place of the plain round tube they had. A Gibbs surround, as an old college
## would cut it: a plinth at each foot, quoins up each jamb in alternate long and short blocks, a moulded impost at the
## spring, voussoirs in alternate long and short over the head with a deep keystone carrying a carved boss, a hood
## moulding over all ending in two label stops, and the reveal lined in the same stone. Each side of an arch is dressed
## on its own room's face, in the style that the older room's era gives it (data/styles.json frame colour, as
## hall_vistas.stone), tinting one photographed sandstone (model/polish/tex/dressed_stone).
##
## wing.gd calls room() once the room's doors are placed (Castle.enter): it dresses every arch and open way of the room
## and takes away the rough ring, plinths and keystone the exporters gave it (archring_*, archplinth_*, archkey_*).
## --plainarches leaves them as they were, to compare.

const Kit := preload("res://scripts/fine_kit.gd")
const Castle := preload("res://scripts/castle.gd")
const STYLES := "res://data/styles.json"
const LONG := 0.27          # a long quoin's or voussoir's reach out from the opening
const SHORT := 0.19         # a short one's
const PROUD := 0.075        # how far the dressed stones stand out of the wall
const KEY_PROUD := 0.12
const JOINT := 0.007        # the mortar line between stones
const COURSES := 5          # quoins up each jamb, to the impost
const VOUSSOIRS := 11       # stones over the head, the keystone in the middle (odd)
const LIMESTONE := Color(0.93, 0.88, 0.8)

static func room(r: Node3D) -> void:
	if Slot.has(r, "--plainarches"):
		return
	var id: String = r.id
	for d in Castle.room(id).get("doors", {}).values():
		# the open ways between rooms (vistas.py ARCHES: they carry the gap between the two walls); the Great Stair's
		# landing arches stand in its round wall and are the stair's own to dress
		if not d.has("build") or not d.has("gap") or d.get("kind", "door") not in ["arch", "open"]:
			continue
		var b: Array = d.build
		var turn := Basis(Vector3.UP, deg_to_rad(float(b[3])))
		var face := Transform3D(turn, Vector3(b[0], b[1], b[2]) - turn.z * 0.03)
		var old := _unring(r, face, float(d.get("wide", 2.4)), float(d.get("high", 3.0)))
		var g := Node3D.new()
		g.name = "dressed arch " + str(d.get("sign", d.get("to", "")))
		g.transform = face
		r.add_child(g)
		dress(g, float(d.get("wide", 2.4)), float(d.get("high", 3.0)), d.kind == "arch", tint(id, str(d.get("to", "")).get_slice("/", 0)))
		var made: Array = r.get_meta("fine_arches", [])
		made.append([g, old])      # (wing_look.gd --archpair shows each arch both ways)
		r.set_meta("fine_arches", made)

## the stone colour for an arch between `id` and `other`: the style's frame colour (by the pair, else by the room),
## softened towards limestone so the photograph still reads, else plain warm limestone
static func tint(id: String, other: String) -> Color:
	if FileAccess.file_exists(STYLES):
		var all = JSON.parse_string(FileAccess.get_file_as_string(STYLES))
		if all is Dictionary:
			var links = all.get("links", {})
			var rooms = all.get("rooms", {})
			var slug = links.get(id + "|" + other, links.get(other + "|" + id, rooms.get(id, ""))) if links is Dictionary and rooms is Dictionary else ""
			var s = all.get(str(slug), {})
			var frame = s.get("frame", {}) if s is Dictionary else {}
			var rgb = frame.get("rgb", null) if frame is Dictionary else null
			var c = null
			if rgb is String and Color.html_is_valid(rgb):
				c = Color.html(rgb)
			elif rgb is Array and rgb.size() >= 3:
				var k := 255.0 if maxf(rgb[0], maxf(rgb[1], rgb[2])) > 1.0 else 1.0
				c = Color(rgb[0] / k, rgb[1] / k, rgb[2] / k)
			if c != null:
				return LIMESTONE.lerp(c, 0.55)
	return LIMESTONE

## hide the exporters' plain ring, plinths and keystone round this opening (not the room beyond's, seen through it)
static func _unring(r: Node3D, face: Transform3D, w: float, h: float) -> Array:
	var hid := []
	var top := face * Vector3(0, h, 0)
	var mid := face * Vector3(0, h * 0.5, 0)
	for n in r.find_children("arch*", "MeshInstance3D", true, false):
		var nm := str(n.name)
		if not (nm.begins_with("archring") or nm.begins_with("archplinth") or nm.begins_with("archkey")):
			continue
		if str(n.get_path()).contains("Glimpse"):
			continue
		var box: AABB = r.global_transform.affine_inverse() * n.global_transform * n.get_aabb()
		if box.grow(0.5).has_point(top) or box.grow(0.5).has_point(mid):
			n.visible = false
			hid.append(n)
	return hid

## The surround of an opening `w` wide and `h` high (a round head if `round`), on a wall face: x across, y up from the
## floor, z out into the room. Built under `g`.
static func dress(g: Node3D, w: float, h: float, round_: bool, c: Color) -> void:
	var stone := Kit.pbr("dressed_stone", c, 0.4, 0.35, 0.0, 0.88)
	var dark := Kit.pbr("dressed_stone", c.darkened(0.42), 0.4, 0.4, 0.0, 1.0)     # the mortar behind the joints
	var half := w / 2.0
	var r := minf(half, h) if round_ else 0.0
	var spring := h - r if round_ else h
	# the mortar bed behind everything, a hair proud of the wall so the joints read dark, never as the plaster behind
	var bed := PackedVector2Array()
	var reach := SHORT + JOINT      # (only as far as the short stones: past them the wall shows between the long ones)
	bed.append(Vector2(-half - reach, 0.0))
	bed.append(Vector2(-half - reach, spring))
	if round_:
		for k in range(1, 24):
			var a := PI - PI * k / 24.0
			bed.append(Vector2(cos(a) * (r + reach), spring + sin(a) * (r + reach)))
	else:
		bed.append(Vector2(0.0, h + reach))
	bed.append(Vector2(half + reach, spring))
	bed.append(Vector2(half + reach, 0.0))
	_ring_bed(g, bed, half, r, spring, round_, dark)
	# plinths
	var plinth_h := 0.42
	for s in [-1.0, 1.0]:
		Kit.put(g, Kit.block(Vector3(LONG + 0.05, plinth_h, PROUD + 0.05), 0.014), stone, Vector3(s * (half + (LONG + 0.05) / 2.0 - 0.0), plinth_h / 2.0, (PROUD + 0.05) / 2.0), "archplinth_fine")
		Kit.put(g, Kit.block(Vector3(LONG + 0.09, 0.05, PROUD + 0.09), 0.01), stone, Vector3(s * (half + (LONG + 0.09) / 2.0 - 0.0), plinth_h + 0.025, (PROUD + 0.09) / 2.0), "archplinth_fine")
	# quoins, long and short in turn, from the plinth to the impost
	var y0 := plinth_h + 0.05
	var impost_h := 0.16
	var run := spring - impost_h - y0
	for i in COURSES:
		var ya := y0 + run * i / COURSES + JOINT / 2.0
		var yb := y0 + run * (i + 1) / COURSES - JOINT / 2.0
		var reach_q := LONG if i % 2 == 0 else SHORT
		for s in [-1.0, 1.0]:
			Kit.put(g, Kit.block(Vector3(reach_q, yb - ya, PROUD), 0.012), stone, Vector3(s * (half + reach_q / 2.0), (ya + yb) / 2.0, PROUD / 2.0), "archquoin_fine")
	# the impost: a moulded band at the spring, a fillet and a deeper cap
	for s in [-1.0, 1.0]:
		var at := spring - impost_h
		Kit.put(g, Kit.block(Vector3(LONG + 0.06, impost_h * 0.55, PROUD + 0.04), 0.01), stone, Vector3(s * (half + (LONG + 0.06) / 2.0 - 0.03), at + impost_h * 0.275, (PROUD + 0.04) / 2.0), "archimpost_fine")
		Kit.put(g, Kit.block(Vector3(LONG + 0.12, impost_h * 0.45, PROUD + 0.08), 0.014), stone, Vector3(s * (half + (LONG + 0.12) / 2.0 - 0.06), at + impost_h * 0.775, (PROUD + 0.08) / 2.0), "archimpost_fine")
	if not round_:      # a square head: a flat lintel of three stones, the middle one a keystone
		Kit.put(g, Kit.block(Vector3(w + 2.0 * LONG, LONG, PROUD), 0.012), stone, Vector3(0, h + LONG / 2.0, PROUD / 2.0), "archkey_fine")
		Kit.put(g, Kit.block(Vector3(0.32, LONG + 0.1, KEY_PROUD), 0.016), stone, Vector3(0, h + (LONG + 0.1) / 2.0, KEY_PROUD / 2.0), "archkey_fine")
		return
	# voussoirs: wedges about the head's centre, long and short in turn, the keystone deeper and prouder
	var step := PI / VOUSSOIRS
	for k in VOUSSOIRS:
		var a0 := PI - step * k - (JOINT / 2.0) / r
		var a1 := PI - step * (k + 1) + (JOINT / 2.0) / r
		var key := k == VOUSSOIRS / 2
		var out := (LONG + 0.1) if key else (LONG if k % 2 == 0 else SHORT)
		var o := PackedVector2Array()
		if key:
			var am := (a0 + a1) / 2.0
			var wide := step * 0.62
			a0 = am + wide
			a1 = am - wide
		o.append(Vector2(cos(a0) * r, spring + sin(a0) * r))
		o.append(Vector2(cos(a0) * (r + out), spring + sin(a0) * (r + out)))
		o.append(Vector2(cos(a1) * (r + out), spring + sin(a1) * (r + out)))
		o.append(Vector2(cos(a1) * r, spring + sin(a1) * r))
		Kit.put(g, Kit.prism(o, -0.02, KEY_PROUD if key else PROUD, 0.014), stone, Vector3.ZERO, "archkey_fine" if key else "archvoussoir_fine")
		if key:      # its boss: a carved round of leaves (a flattened ball in a ring), proud of the key's face
			var boss := Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.004), Vector2(0.075, 0.018), Vector2(0.068, 0.03), Vector2(0.04, 0.042), Vector2(0.0, 0.046)]), 16), stone,
				Vector3(0, spring + r + out * 0.5, KEY_PROUD), "archboss_fine")
			boss.rotation.x = PI / 2.0
	# the hood moulding: a round roll over the voussoirs, from impost to impost, ending in a small block each side
	var hood := r + LONG + 0.05
	var pts := PackedVector3Array()
	for k in 33:
		var a := PI - PI * k / 32.0
		pts.append(Vector3(cos(a) * hood, spring + sin(a) * hood, PROUD * 0.7))
	_tube(g, pts, 0.035, stone)
	for s in [-1.0, 1.0]:
		Kit.put(g, Kit.block(Vector3(0.1, 0.12, PROUD + 0.03), 0.012), stone, Vector3(s * hood, spring - 0.02, (PROUD + 0.03) / 2.0), "archstop_fine")

## the dark bed behind the stones: a flat band round the opening, its inner edge on the opening
static func _ring_bed(g: Node3D, outer: PackedVector2Array, half: float, r: float, spring: float, round_: bool, m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inner := PackedVector2Array()
	inner.append(Vector2(-half, 0.0))
	inner.append(Vector2(-half, spring))
	if round_:
		for k in range(1, 24):
			var a := PI - PI * k / 24.0
			inner.append(Vector2(cos(a) * r, spring + sin(a) * r))
	else:
		inner.append(Vector2(0.0, spring))
	inner.append(Vector2(half, spring))
	inner.append(Vector2(half, 0.0))
	var z := 0.004
	for i in inner.size() - 1:
		var q := [Vector3(inner[i].x, inner[i].y, z), Vector3(outer[i].x, outer[i].y, z), Vector3(outer[i + 1].x, outer[i + 1].y, z), Vector3(inner[i + 1].x, inner[i + 1].y, z)]
		for t in [0, 2, 1, 0, 3, 2]:
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(q[t].x, q[t].y))
			st.add_vertex(q[t])
	st.generate_tangents()
	var i := MeshInstance3D.new()
	i.mesh = st.commit()
	i.material_override = m
	i.name = "archbed_fine"
	g.add_child(i)

## a round tube of radius `rr` along `pts`
static func _tube(g: Node3D, pts: PackedVector3Array, rr: float, m: Material, sides := 10) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	for i in pts.size():
		var t := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := t.cross(Vector3.BACK).normalized()
		var up := Vector3.BACK
		var ring := []
		for k in sides:
			var a := TAU * k / sides
			var n := side * cos(a) + up * sin(a)
			ring.append([pts[i] + n * rr, n])
		rings.append(ring)
	for i in pts.size() - 1:
		for k in sides:
			var k2 := (k + 1) % sides
			var q := [rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]]
			for t in [0, 2, 1, 0, 3, 2]:
				st.set_normal(q[t][1])
				st.set_uv(Vector2(float(i) * 0.1, float(k) / sides))
				st.add_vertex(q[t][0])
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.name = "archhood_fine"
	g.add_child(mi)
