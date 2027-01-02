extends Node3D
## The lived-in pass (5 December 2026, "polish and improve, full with life, decor and secrets, each room"). One node per
## room, made by wing.gd before you are put in it, from data/room_polish.json (written by scripts/godot/make_room_polish.py,
## never by hand). It does four things a plain generated room lacks:
##   mats   real surfaces: the flat-coloured floor, walls, ceiling and furniture of the generated rooms get full PBR
##          textures (albedo, normal, roughness; model/polish/tex, CC0 Poly Haven), laid world-aligned so nothing stretches
##   boxes  joinery the generator never made: shelves, beams, rugs, hooks, window seats, wainscot (textured boxes)
##   props  real models (model/polish/props: CC0 Poly Haven and the game's own props) on floors, shelves and tables;
##          a prop with a radius blocks the floor round it, so you walk round it
##   life   small moving things: candle flames that flicker, dust in the light, steam, smoke, butterflies and bees by day,
##          fireflies by night, birds that hop and fly off when you come near, a sleeping cat that breathes, fish in
##          a pond, falling leaves, sparkles of working magic, and things that sway, spin or bob
## Lights it adds (lamps, candles, a fire glow) are tagged "lantern", so the castle's dusk and lights-out (rhythm.gd) tend
## them like the rest.

const Kit := preload("res://scripts/fine_kit.gd")
const UvLay := preload("res://scripts/uv_lay.gd")
const HallDress := preload("res://scripts/hall_dress.gd")
const StairProps := preload("res://scripts/stair_props.gd")
const Dress := preload("res://scripts/real_dress.gd")
const SoftBox := preload("res://scripts/soft_box.gd")
const Made := preload("res://scripts/made_mesh.gd")
const TEX := "res://model/polish/tex/%s/%s.jpg"
const PROP := "res://model/polish/props/%s.glb"

var room: Node3D
var id := ""
var spec := {}
var hour := 12.0
var night := false
var player_pos := Vector3.ZERO
var _mats := {}
var _flames := []      # [{light, mesh, base, seed}]
var _movers := []      # {kind, node, ...}
var _t := 0.0
var placed := 0        # how many props, for the check
var blocked := 0       # floor cells the props took

static func load_spec(rid: String) -> Dictionary:
	if not FileAccess.file_exists("res://data/room_polish.json"):
		return {}
	var all = JSON.parse_string(FileAccess.get_file_as_string("res://data/room_polish.json"))
	if all == null:
		return {}
	return all.get("rooms", {}).get(rid, {})

func setup(r: Node3D, rid: String) -> void:
	room = r
	id = rid
	name = "Polish"
	spec = load_spec(rid)
	if spec.is_empty():
		return
	hour = float(CastleTime.at(r).hour) if r.is_inside_tree() else 12.0
	night = hour < 6.5 or hour >= 20.5
	for h in spec.get("hide", []):      # a name ending in $ hides that one mesh only (pil1$ and not pil10)
		var exact: bool = str(h).ends_with("$")
		for n in room.find_children(str(h).trim_suffix("$") if exact else h + "*", "MeshInstance3D", true, false):
			n.visible = false
	_materials(spec.get("mats", []))
	for b in spec.get("boxes", []):
		_box(b)
	_close_row()
	for c in spec.get("cyls", []):
		_cyl(c)
	for b in spec.get("bottles", []):
		_bottle(b)
	if spec.has("leaves") or spec.has("crowns") or spec.has("ivies"):
		_leaves(spec.get("leaves", []) + _crown_leaves(spec.get("crowns", [])) + _ivy_leaves(spec.get("ivies", [])))
	for p in spec.get("props", []):
		_prop(p)
	for h in spec.get("hangings", []):
		_hanging(h)
	for l in spec.get("lights", []):
		_light(l)
	for f in spec.get("life", []):
		_life(f)
	print("polish %s: %d props, %d boxes, %d lights, %d life, %d cells blocked" % [rid, placed, spec.get("boxes", []).size(),
		spec.get("lights", []).size(), spec.get("life", []).size(), blocked])

# ---------------------------------------------------------------- surfaces

func material(key: String, tint := "", scale := 1.0) -> StandardMaterial3D:
	var k := "%s|%s|%s" % [key, tint, scale]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.resource_name = "polish_" + key
	if key == "glow":          # a window's daylight, a lamp's glass
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(tint)
		_mats[k] = m
		return m
	if key == "water":
		m.albedo_color = Color(tint)
		m.roughness = 0.08
		m.metallic = 0.0
		m.metallic_specular = 0.6        # (more, and an open court's sky turns the pool white)
		_mats[k] = m
		return m
	if key == "cloth":         # washing on a line: thin, so the sun shows through it, and never a grey card in the shade
		var c := Color(tint)
		m.albedo_color = c
		m.roughness = 1.0
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.backlight_enabled = true
		m.backlight = c * 0.55
		m.emission_enabled = true
		m.emission = c * 0.22
		_mats[k] = m
		return m
	if key == "plain":      # one colour with nothing on it (mostly the spines on the shelves): book cloth, or what the colour says
		var c := Color(tint)
		m.albedo_color = c
		m.roughness = 0.9
		var on: String = "cloth" if c.v < 0.5 else Dress.by_colour(c, 0.0, 0.9)
		if on != "":
			var w: Array = Dress.WEAR[on]
			Dress.wear(m, w[0], w[1], w[2])
		_mats[k] = m
		return m
	var a: String = TEX % [key, "albedo"]
	if ResourceLoader.exists(a):
		m.albedo_texture = load(a)
		m.normal_enabled = true
		m.normal_texture = load(TEX % [key, "normal"])
		m.normal_scale = 0.8
		m.roughness_texture = load(TEX % [key, "rough"])
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.roughness = 1.0
		if Dress.Real.sets().get(key, {}).get("orm", false):
			m.ao_enabled = true
			m.ao_texture = m.roughness_texture
			m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			m.ao_light_affect = 0.25
	if tint != "":
		m.albedo_color = Color(tint)
	if key in ["copper_hammered", "brass_aged"]:
		m.metallic = 0.45        # metal shines a little in the lamplight
	elif key == "cast_iron":
		m.metallic = 0.1         # (more and the iron goes black: these rooms have no sky to reflect)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 4.0
	m.uv1_scale = Vector3.ONE * (0.5 / scale)       # one picture to about 2 m, unless the room says otherwise
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats[k] = m
	return m

## [name prefix, texture, tint, scale]: every mesh of the room whose name starts with the prefix wears it
## a basin's or a trough's water: it moves, holds the sky, and the rain rings it (court_sky.gd keeps the list)
func _water(tint: String) -> ShaderMaterial:
	var w := ShaderMaterial.new()
	w.shader = load("res://shaders/pond.gdshader")
	w.set_shader_parameter("deep", Color(tint).darkened(0.25))
	w.set_shader_parameter("solid", 1.0)
	w.set_shader_parameter("stir", 0.5)
	if not room.has_meta("ponds"):
		room.set_meta("ponds", [])
	room.get_meta("ponds").append(w)
	return w

func _materials(list: Array) -> void:
	var meshes := room.find_children("*", "MeshInstance3D", true, false)
	for e in list:
		var m := material(e[1], e[2] if e.size() > 2 else "", float(e[3]) if e.size() > 3 else 1.0)
		for n: MeshInstance3D in meshes:
			if str(n.name).begins_with(e[0]) and not n.has_meta("polished"):
				n.material_override = m
				n.set_meta("polished", true)

# ---------------------------------------------------------------- joinery

## how far each stuff's edges are eased (metres): worn stone, planed wood, a bar of iron, stuffed cloth
const EDGES := {"linen": 0.014, "wool_rug": 0.003, "cast_iron": 0.0025, "brass_aged": 0.002, "copper_hammered": 0.002, "plain": 0.002, "paper002": 0.001,
	"stone_wall": 0.012, "rustic_stone_wall": 0.012, "castle_wall_slates": 0.01, "dressed_stone": 0.01, "marble_01": 0.005}
const UNEASED := ["glow", "water", "cloth"]

func _mesh_for(size: Vector3, key: String) -> BoxMesh:
	return SoftBox.make(size, 0.0 if key in UNEASED else float(EDGES.get(key, 0.005)))

var _row := []      # the books of the row being laid: [middle, size, turn], for its pages
## a book on its shelf: [..., 12: "book"], its back toward +z before the turn; the paper of a whole row is one piece
func _book(b: Array) -> void:
	var s := Vector3(b[3], b[4], b[5])
	var at := Vector3(b[0], b[1] + s.y / 2.0, b[2])
	var turn := deg_to_rad(float(b[8]))
	if not _row.is_empty() and (absf(_row[-1][0].y - _row[-1][1].y / 2.0 - float(b[1])) > 0.01 or _row[-1][0].distance_to(at) > 0.15 or _row[-1][2] != turn):
		_close_row()
	_row.append([at, s, turn])
	var mi := MeshInstance3D.new()
	mi.mesh = Made.book(s)
	mi.position = at
	mi.rotation.y = turn
	mi.material_override = material(b[6], b[7], 0.6)
	add_child(mi, true)

func _close_row() -> void:
	if _row.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.name = "pages"
	mi.mesh = Made.pages(_row)
	mi.material_override = material("paper002", "#d8c8a4", 0.3)
	add_child(mi, true)
	var gilt := Made.gilt(_row)
	if gilt != null:
		var g := MeshInstance3D.new()
		g.name = "gilt"
		g.mesh = gilt
		g.material_override = material("brass_aged", "#d0a860", 0.3)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g, true)
	_row.clear()

## [x, y, z, w, h, d, texture, tint, yaw, solid, name, lean, "book"]: y is the bottom
func _box(b: Array) -> MeshInstance3D:
	if b.size() > 12 and b[12] == "book":
		_book(b)
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh_for(Vector3(b[3], b[4], b[5]), b[6])
	mi.position = Vector3(b[0], b[1] + b[4] / 2.0, b[2])
	mi.rotation.y = deg_to_rad(float(b[8])) if b.size() > 8 else 0.0
	if b.size() > 11:
		mi.rotation.x = deg_to_rad(float(b[11]))       # leaned over (a boat's sides, a plank against the wall)
	mi.material_override = _water(b[7] if b.size() > 7 else "#101c1c") if b[6] == "water" else material(b[6], b[7] if b.size() > 7 else "", 0.6)
	if b.size() > 10 and str(b[10]) != "":
		mi.name = str(b[10])
	mi.mesh = UvLay.wear(mi.mesh, mi.material_override, mi.position)
	add_child(mi, true)
	if b.size() > 9 and b[9]:
		_block_rect(b[0], b[2], b[3], b[5], mi.rotation.y)
	return mi

## crowns: [x, y, z, radius, half height, leaves, seed, [colours]]: a tree's crown of single leaves on a ball's skin, made here
## (thousands of leaves would make the room's file heavy); returns them as leaves
func _crown_leaves(arr: Array) -> Array:
	var out := []
	for c in arr:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(c[6])
		var n := int(c[5])
		var cols: Array = c[7]
		for k in n:
			var el := asin(2.0 * (k + 0.5) / n - 1.0)
			var a := k * 2.39996 + rng.randf_range(-0.2, 0.2)
			var o := 1.0 + rng.randf_range(-0.03, 0.06)
			var d := Vector3(cos(el) * cos(a), sin(el), cos(el) * sin(a))
			var sz := rng.randf_range(0.08, 0.14) * (0.8 + 0.2 * float(c[3]))
			out.append([float(c[0]) + d.x * float(c[3]) * o, float(c[1]) + d.y * float(c[4]) * o - sz * 0.35, float(c[2]) + d.z * float(c[3]) * o,
				sz, rad_to_deg(-a) + 90.0 + rng.randf_range(-30, 30), rng.randf_range(-50, 50), cols[rng.randi() % cols.size()], d.x, d.y, d.z])
	return out

## ivies: [x, z of the patch's foot on the wall, the wall's outward x, z, height, leaves, seed, [colours]]: ivy climbing a court
## wall, small leaves pressed nearly flat on the stone, wide at the foot and a few runners up top
func _ivy_leaves(arr: Array) -> Array:
	var out := []
	for v in arr:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(v[6])
		var nrm := Vector3(float(v[2]), 0, float(v[3]))
		var along := Vector3(-nrm.z, 0, nrm.x)
		var yaw := rad_to_deg(atan2(nrm.x, nrm.z))
		var h := float(v[4])
		var cols: Array = v[7]
		for k in int(v[5]):
			var y := rng.randf_range(0.05, h)
			var spread := 0.75 * (1.0 - 0.6 * y / h)
			var p := Vector3(float(v[0]), y, float(v[1])) + along * rng.randfn(0.0, spread / 2.0) + nrm * rng.randf_range(0.008, 0.035)
			out.append([p.x, p.y, p.z, rng.randf_range(0.05, 0.1), yaw + rng.randf_range(-10, 10), rng.randf_range(-18, 18),
				cols[rng.randi() % cols.size()], nrm.x, 0.0, nrm.z])
	return out

## leaves: [x, y, z, size, yaw deg, tilt deg, colour, outward x, y, z] each; all of a room's leaves are one mesh (one draw, not a thousand)
func _leaves(arr: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for l in arr:
		var b := Basis(Vector3.UP, deg_to_rad(float(l[4]))) * Basis(Vector3.RIGHT, deg_to_rad(float(l[5])))
		var o := Vector3(l[0], l[1], l[2])
		var w: float = float(l[3]) * 0.5
		var h: float = float(l[3]) * 0.35
		var c := Color(str(l[6]))
		var n: Vector3 = (Vector3(l[7], l[8], l[9]) + Vector3.UP * 0.3).normalized() if l.size() > 9 else b * Vector3.BACK      # the crown's own outward: lit as one round crown
		var q := [o + b * Vector3(-w, -h * 0.6, 0), o + b * Vector3(w, -h * 0.6, 0), o + b * Vector3(w * 0.6, h, 0), o + b * Vector3(-w * 0.6, h, 0)]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_color(c)
			st.set_normal(n)
			st.add_vertex(q[i])
	var mi := MeshInstance3D.new()
	mi.name = "leaves"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.75
	m.resource_name = "polish_leaves"
	mi.material_override = m
	add_child(mi, true)

## [x, y, z, bottom radius, top radius, h, texture, tint, tilt x deg, name, solid]: y is the bottom; a ball when h is 0
func _cyl(c: Array) -> void:
	var mi := MeshInstance3D.new()
	if float(c[5]) <= 0.0:
		var s := SphereMesh.new()
		s.radius = c[3]
		s.height = c[3] * 2.0
		mi.mesh = s
		mi.position = Vector3(c[0], c[1] + c[3], c[2])
	else:
		mi.mesh = Made.round_bar(float(c[3]), float(c[4]), float(c[5]))
		mi.position = Vector3(c[0], c[1] + c[5] / 2.0, c[2])
	mi.rotation = Vector3(deg_to_rad(float(c[8])) if c.size() > 8 else 0.0, deg_to_rad(float(c[11])) if c.size() > 11 else 0.0, 0.0)
	mi.material_override = _water(c[7] if c.size() > 7 else "#101c1c") if c[6] == "water" else material(c[6], c[7] if c.size() > 7 else "", 0.6)
	if c.size() > 9 and str(c[9]) != "":
		mi.name = str(c[9])
	add_child(mi, true)
	if c.size() > 10 and c[10]:
		_block_round(c[0], c[2], maxf(c[3], c[4]) + 0.2)

## bottles [x, y0, z, r, h, colour, kind, tilt, yaw]: blown glass turned on the lathe (a body, a shoulder, a neck and its lip;
## kind tonic, wine, ink or jar), the liquid inside it to a fill line, and a cork or a waxed lid; tilt and yaw as cyls'
const BOTTLE_SHAPES := {
	# [r, y] in parts of the bottle's own radius and height: up the outside from the middle of the punt to the lip
	"tonic": [[0.0, 0.03], [0.8, 0.0], [0.97, 0.03], [1.0, 0.1], [1.0, 0.6], [0.94, 0.68], [0.6, 0.76], [0.38, 0.8], [0.36, 0.92], [0.44, 0.94], [0.44, 0.98], [0.36, 1.0]],
	"wine": [[0.0, 0.06], [0.86, 0.0], [0.98, 0.02], [1.0, 0.08], [1.0, 0.58], [0.9, 0.67], [0.5, 0.75], [0.33, 0.8], [0.3, 0.93], [0.36, 0.94], [0.36, 0.99], [0.3, 1.0]],
	"ink": [[0.0, 0.02], [0.9, 0.0], [1.0, 0.06], [1.0, 0.62], [0.92, 0.72], [0.5, 0.78], [0.42, 0.82], [0.42, 0.92], [0.5, 0.94], [0.5, 0.99], [0.42, 1.0]],
	"jar": [[0.0, 0.02], [0.9, 0.0], [1.0, 0.05], [1.0, 0.82], [0.9, 0.88], [0.86, 0.9], [0.9, 0.92], [0.9, 0.98], [0.86, 1.0]],
}
var _bottle_meshes := {}

func _bottle(b: Array) -> void:
	var r: float = b[3]
	var h: float = b[4]
	var col := Color(b[5])
	var kind: String = str(b[6]) if b.size() > 6 else "tonic"
	var shape: Array = BOTTLE_SHAPES.get(kind, BOTTLE_SHAPES.tonic)
	var g := Node3D.new()
	g.position = Vector3(b[0], b[1] + h / 2.0, b[2])
	g.rotation = Vector3(deg_to_rad(float(b[7])) if b.size() > 7 else 0.0, deg_to_rad(float(b[8])) if b.size() > 8 else 0.0, 0.0)
	add_child(g)
	var k := "%s|%.3f|%.3f" % [kind, r, h]
	if not _bottle_meshes.has(k):
		var outer := PackedVector2Array()
		for q in shape:
			outer.append(Vector2(q[0] * r, q[1] * h - h / 2.0))
		var neck: float = shape[shape.size() - 1][0] * r
		var lip_y: float = shape[shape.size() - 1][1] * h - h / 2.0
		var fill := 0.5 if kind != "jar" else 0.74
		var wall := maxf(0.0025, r * 0.07)
		var inner := PackedVector2Array([Vector2(0.0, -h / 2.0 + wall * 1.6), Vector2(r - wall * 1.4, -h / 2.0 + wall * 2.2),
			Vector2(r - wall, -h / 2.0 + h * fill * 0.9), Vector2(0.0, -h / 2.0 + h * fill)])
		var stopper: PackedVector2Array
		if kind == "jar":      # a waxed cloth lid tied over the mouth
			stopper = PackedVector2Array([Vector2(0.0, lip_y - 0.004), Vector2(neck * 1.12, lip_y - 0.02), Vector2(neck * 1.1, lip_y + 0.004), Vector2(neck * 0.6, lip_y + 0.012), Vector2(0.0, lip_y + 0.014)])
		else:                   # a cork, pushed in and standing proud
			stopper = PackedVector2Array([Vector2(0.0, lip_y - 0.012), Vector2(neck * 0.82, lip_y - 0.012), Vector2(neck * 0.9, lip_y + h * 0.06), Vector2(neck * 0.84, lip_y + h * 0.075), Vector2(0.0, lip_y + h * 0.078)])
		_bottle_meshes[k] = [Kit.lathe(outer, 20), Kit.lathe(inner, 16), Kit.lathe(stopper, 12)]
	var ms: Array = _bottle_meshes[k]
	var glass := _glass(col, kind)
	var liquid := _liquid(col, kind)
	var stop := material("linen", "#d8c8a0", 0.3) if kind == "jar" else _cork()
	for pair in [[ms[1], liquid], [ms[0], glass], [ms[2], stop]]:
		var mi := MeshInstance3D.new()
		mi.mesh = pair[0]
		mi.material_override = pair[1]
		g.add_child(mi)

## the glass: thin and clear, tinted its colour, with a hard highlight (dark wine glass lets less through)
func _glass(c: Color, kind: String) -> StandardMaterial3D:
	var k := "glass|%s|%s" % [c.to_html(), kind]
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS if kind == "wine" else BaseMaterial3D.TRANSPARENCY_ALPHA
		var t := c.lightened(0.35) if kind == "tonic" else c
		t.a = 0.82 if kind == "wine" else 0.3
		m.albedo_color = t
		m.roughness = 0.06
		m.metallic_specular = 0.9
		m.rim_enabled = true
		m.rim = 0.25
		m.rim_tint = 0.4
		_mats[k] = m
	return _mats[k]

func _liquid(c: Color, kind: String) -> StandardMaterial3D:
	var k := "liquid|%s|%s" % [c.to_html(), kind]
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c.darkened(0.15) if kind != "jar" else c
		m.roughness = 0.12 if kind != "jar" else 0.35
		m.metallic_specular = 0.7
		if kind == "jar":      # honey and jam glow where the light comes through
			m.subsurf_scatter_enabled = true
			m.subsurf_scatter_strength = 0.6
		_mats[k] = m
	return _mats[k]

func _cork() -> StandardMaterial3D:
	if not _mats.has("cork"):
		var m: StandardMaterial3D = material("wool_rug", "", 0.15).duplicate()      # cork's crumb, from the rug's fibre relief
		m.albedo_texture = null
		m.albedo_color = Color("b08a5e")
		m.uv1_triplanar = true
		m.uv1_world_triplanar = false
		_mats["cork"] = m
	return _mats["cork"]

# ---------------------------------------------------------------- real things

## [model, x, y, z, yaw, scale, radius]: radius > 0 keeps you that far off it
func _prop(p: Array) -> void:
	var path: String = PROP % p[0]
	if not ResourceLoader.exists(path):
		push_warning("polish: no prop " + path)
		return
	var n: Node3D = load(path).instantiate()
	n.position = Vector3(p[1], p[2], p[3])
	n.rotation.y = deg_to_rad(float(p[4]))
	n.scale = Vector3.ONE * float(p[5])
	add_child(n)
	placed += 1
	if str(p[0]).contains("mirror"):
		_silver(n)
	if p[0] == "fancy_picture_frame_01":
		_paint(n)
	if p[0] == "seashell_spiral":
		_lay_shells(n)
	if p.size() > 6 and float(p[6]) > 0.0:
		_block_round(p[1], p[3], float(p[6]))

## A frame's own painting: one of the eight on oils.jpg (make_wall_pictures.py), the next one for each frame along the wall
## and a different first one in each room (the model holds one landscape, and every frame in the castle showed it).
const OILS := "res://model/polish/pictures/oils.jpg"
const TAPESTRIES := "res://model/polish/pictures/tapestries.jpg"
var _painted := 0
var _hung := 0

func _paint(n: Node3D) -> void:
	for c in n.find_children("*canvas*", "MeshInstance3D", true, false):
		c.visible = false
	var k := (absi(id.hash()) + _painted * 3) % 8
	_painted += 1
	_sheet(n, OILS, Rect2((k % 4) / 4.0, (k / 4) / 2.0, 0.25, 0.5), Vector2(0.545, 0.405), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.011)))

## a tapestry's woven picture, one of four, on its wool backing: [x, the middle's height, z, which way it faces]
func _hanging(h: Array) -> void:
	var k := (absi(id.hash()) / 7 + _hung) % 4
	_hung += 1
	_sheet(self, TAPESTRIES, Rect2(k / 4.0, 0.0, 0.25, 1.0), Vector2(0.82, 1.45), Transform3D(Basis(Vector3.UP, deg_to_rad(float(h[3]))), Vector3(h[0], h[1], h[2])))

func _sheet(to: Node3D, path: String, part: Rect2, size: Vector2, at: Transform3D) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(path)
	m.uv1_scale = Vector3(part.size.x, part.size.y, 1.0)
	m.uv1_offset = Vector3(part.position.x, part.position.y, 0.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.95
	m.metallic_specular = 0.2
	var q := QuadMesh.new()
	q.size = size
	var mi := MeshInstance3D.new()
	mi.name = "wall_picture"
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = at
	to.add_child(mi)

## The seashell model is two shells in one mesh, the spiral on its tip and the flat one hanging in the air beside it: each
## is made its own and laid on the table, the spiral on its side (sizes in the model's own units).
func _lay_shells(n: Node3D) -> void:
	var whole: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	whole.visible = false
	for k in [[0, Transform3D(Basis(), Vector3(6.04, 0.178, 1.21))], [1, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(-0.38, 0.543, -0.4))]]:
		var one := ArrayMesh.new()
		one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, (whole.mesh as ArrayMesh).surface_get_arrays(k[0]))
		one.surface_set_material(0, whole.mesh.surface_get_material(k[0]))
		var mi := MeshInstance3D.new()
		mi.mesh = one
		mi.transform = k[1]
		n.add_child(mi)

## A mirror's glass is fully metallic, and these rooms have no reflection probe: it mirrored nothing and read as a black
## hole in the wall. Here it is a soft silvered grey that still catches the lamps.
func _silver(n: Node) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m = mi.get_active_material(i)
			if m is StandardMaterial3D:
				var c: StandardMaterial3D = m.duplicate()
				c.metallic_texture = null
				c.metallic = 0.5
				c.roughness_texture = null
				c.roughness = 0.22
				c.albedo_color = Color(0.62, 0.66, 0.7)
				c.emission_enabled = true
				c.emission = Color(0.05, 0.055, 0.065)
				mi.set_surface_override_material(i, c)

# ---------------------------------------------------------------- the floor

func _block_round(x: float, z: float, r: float) -> void:
	var g: Dictionary = room.data.grid
	var cells: String = g.levels[0].cells
	var c: float = g.cell
	var arr := cells.to_utf8_buffer()
	for j in range(maxi(0, int((z - r - g.z0) / c)), mini(int(g.nz), int((z + r - g.z0) / c) + 2)):
		for i in range(maxi(0, int((x - r - g.x0) / c)), mini(int(g.nx), int((x + r - g.x0) / c) + 2)):
			var px: float = g.x0 + i * c
			var pz: float = g.z0 + j * c
			if Vector2(px - x, pz - z).length() <= r and arr[j * int(g.nx) + i] == 49:
				arr[j * int(g.nx) + i] = 48
				blocked += 1
	g.levels[0].cells = arr.get_string_from_utf8()

func _block_rect(x: float, z: float, w: float, d: float, yaw: float) -> void:
	var g: Dictionary = room.data.grid
	var arr: PackedByteArray = str(g.levels[0].cells).to_utf8_buffer()
	var c: float = g.cell
	var reach := Vector2(w, d).length() / 2.0 + 0.3
	for j in range(maxi(0, int((z - reach - g.z0) / c)), mini(int(g.nz), int((z + reach - g.z0) / c) + 2)):
		for i in range(maxi(0, int((x - reach - g.x0) / c)), mini(int(g.nx), int((x + reach - g.x0) / c) + 2)):
			var q := Vector2(g.x0 + i * c - x, g.z0 + j * c - z).rotated(yaw)
			if absf(q.x) <= w / 2.0 + 0.22 and absf(q.y) <= d / 2.0 + 0.22 and arr[j * int(g.nx) + i] == 49:
				arr[j * int(g.nx) + i] = 48
				blocked += 1
	g.levels[0].cells = arr.get_string_from_utf8()

# ---------------------------------------------------------------- light

## [x, y, z, colour, energy, range, flicker 0..1]
func _light(l: Array) -> void:
	var o := OmniLight3D.new()
	o.position = Vector3(l[0], l[1], l[2])
	o.light_color = Color(l[3])
	o.light_energy = float(l[4])
	o.omni_range = float(l[5])
	o.omni_attenuation = 1.4
	o.shadow_enabled = false
	o.set_meta("lantern", true)
	add_child(o)
	if l.size() > 6 and float(l[6]) > 0.0:
		_flames.append({"light": o, "mesh": null, "base": o.light_energy, "amount": float(l[6]), "seed": randf() * 100.0})

# ---------------------------------------------------------------- life

func _life(f: Array) -> void:
	var kind: String = f[0]
	var at := Vector3(f[1], f[2], f[3])
	match kind:
		"flame": _flame(at, f[4] if f.size() > 4 else 0.6)
		"motes": _particles(at, Vector3(f[4], f[5], f[6]), "motes")
		"steam": _particles(at, Vector3(0.12, 0.05, 0.12), "steam") if id in ["laundry", "cove-hut", "bindery"] else _particles(at, Vector3(0.018, 0.004, 0.018), "cup")
		"smoke": _particles(at, Vector3(0.15, 0.05, 0.15), "smoke")
		"sparkle": _particles(at, Vector3(f[4], f[5], f[6]), "sparkle")
		"leaves": _particles(at, Vector3(f[4], f[5], f[6]), "leaves")
		"fireflies":
			if night or hour >= 19.0:
				_particles(at, Vector3(f[4], f[5], f[6]), "fireflies")
		"drips": _particles(at, Vector3(0.05, 0.01, 0.05), "drips")
		"bubbles": _particles(at, Vector3(f[4], f[5], f[6]), "bubbles")
		"butterflies":
			if not night:
				for k in int(f[5]):
					_flier(at, float(f[4]), "butterfly", k)
		"bees":
			if not night:
				for k in int(f[5]):
					_flier(at, float(f[4]), "bee", k)
		"moths":
			if night or hour >= 19.0:
				for k in int(f[5]):
					_flier(at, float(f[4]), "moth", k)
		"birds":
			if not night:
				for k in int(f[6]):
					_bird(at, Vector2(f[4], f[5]), k)
		"cat": _cat(at, float(f[4]), f[5] if f.size() > 5 else "#6a5a4a")
		"fish":
			for k in int(f[5]):
				_fish(at, float(f[4]), k)
		"sway", "spin", "bob", "swing":
			var together := randf() * 10.0       # what bobs, bobs as one (a boat built of planks); what sways, sways each its own way
			for n in room.find_children(str(f[4]) + "*", "Node3D", true, false):
				_movers.append({"kind": kind, "node": n, "rest": n.transform, "amount": float(f[5]), "rate": float(f[6]), "seed": together if kind == "bob" else randf() * 10.0})
		"turn":           # [x, y, z: the axle, name, rate]: everything named turns as one round a vertical axle (a globe and its lands)
			for n in room.find_children(str(f[4]) + "*", "Node3D", true, false):
				_movers.append({"kind": kind, "node": n, "rest": n.transform, "rate": float(f[5]), "pivot": at})
		"pendulum":       # [x, y, z: the pivot, name, amount (radians), rate, axis "x" or "z"]: a swing on its ropes, a bell on its yoke
			var both := randf() * 10.0
			var axis := Vector3.RIGHT if str(f[7]) == "x" else Vector3.BACK
			for n in room.find_children(str(f[4]) + "*", "Node3D", true, false):
				_movers.append({"kind": kind, "node": n, "rest": n.transform, "amount": float(f[5]), "rate": float(f[6]), "seed": both, "pivot": at, "axis": axis})
		"mouse": _mouse(at, Vector3(f[4], f[5], f[6]))

func _unshaded(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

func _flame(at: Vector3, strength: float) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.062)
	mi.mesh = q
	mi.material_override = Soft.flame(Vector3(1.0, 0.64, 0.25), 3.6)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("soft", "flame")
	mi.position = at + Vector3(0, 0.029, 0)
	add_child(mi)
	var o := OmniLight3D.new()
	o.position = at + Vector3(0, 0.08, 0)
	o.light_color = Color(1.0, 0.66, 0.34)
	o.light_energy = float(strength)
	o.omni_range = 2.6
	o.omni_attenuation = 1.6
	o.set_meta("lantern", true)
	add_child(o)
	_flames.append({"light": o, "mesh": mi, "base": float(strength), "amount": 0.35, "seed": randf() * 100.0})

## the particle kinds: dust in the light, steam, smoke, sparkles, leaves, fireflies, drips
func _particles(at: Vector3, box: Vector3, kind: String) -> void:
	var p := CPUParticles3D.new()
	p.position = at
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	var q := QuadMesh.new()
	var col := Color(1, 0.95, 0.8, 0.5)
	var glow := 0.0
	match kind:
		"motes":
			q.size = Vector2(0.012, 0.012)
			p.amount = 150
			p.lifetime = 11.0
			p.gravity = Vector3(0, -0.004, 0)
			p.initial_velocity_min = 0.01
			p.initial_velocity_max = 0.04
			p.direction = Vector3(0, 1, 0)
			p.spread = 180.0
			col = Color(1.0, 0.93, 0.78, 0.55)
			glow = 1.2
		"steam":
			q.size = Vector2(0.14, 0.14)
			p.amount = 24
			p.lifetime = 2.6
			p.gravity = Vector3(0, 0.12, 0)
			p.initial_velocity_min = 0.08
			p.initial_velocity_max = 0.16
			p.direction = Vector3(0, 1, 0)
			p.spread = 14.0
			p.scale_amount_min = 0.6
			p.scale_amount_max = 2.2
			col = Color(0.95, 0.95, 0.97, 0.16)
		"cup":      # a cup of tea, not a tub: a hand's breadth of it
			q.size = Vector2(0.045, 0.06)
			p.amount = 9
			p.lifetime = 2.2
			p.gravity = Vector3(0, 0.02, 0)
			p.initial_velocity_min = 0.05
			p.initial_velocity_max = 0.08
			p.direction = Vector3(0, 1, 0)
			p.spread = 7.0
			p.scale_amount_max = 1.7
		"smoke":
			q.size = Vector2(0.22, 0.22)
			p.amount = 30
			p.lifetime = 5.0
			p.gravity = Vector3(0.03, 0.1, 0)
			p.initial_velocity_min = 0.1
			p.initial_velocity_max = 0.2
			p.direction = Vector3(0, 1, 0)
			p.spread = 10.0
			p.scale_amount_min = 0.8
			p.scale_amount_max = 3.0
			col = Color(0.55, 0.53, 0.52, 0.18)
		"sparkle":
			q.size = Vector2(0.02, 0.02)
			p.amount = 30
			p.lifetime = 2.4
			p.gravity = Vector3(0, 0.03, 0)
			p.initial_velocity_min = 0.02
			p.initial_velocity_max = 0.08
			p.spread = 180.0
			col = Color(0.75, 0.85, 1.0, 0.9)
			glow = 4.0
		"leaves":
			q.size = Vector2(0.05, 0.035)
			p.amount = 14
			p.lifetime = 7.0
			p.gravity = Vector3(0.05, -0.18, 0.02)
			p.initial_velocity_min = 0.05
			p.initial_velocity_max = 0.2
			p.spread = 60.0
			p.angular_velocity_min = -90.0
			p.angular_velocity_max = 90.0
			col = Color(0.72, 0.5, 0.2, 1.0)
		"fireflies":
			q.size = Vector2(0.025, 0.025)
			p.amount = 26
			p.lifetime = 6.0
			p.gravity = Vector3.ZERO
			p.initial_velocity_min = 0.03
			p.initial_velocity_max = 0.12
			p.spread = 180.0
			col = Color(0.85, 1.0, 0.45, 1.0)
			glow = 6.0
		"bubbles":
			q.size = Vector2(0.035, 0.035)
			p.amount = 14
			p.lifetime = 4.0
			p.gravity = Vector3(0.02, 0.05, 0)
			p.initial_velocity_min = 0.05
			p.initial_velocity_max = 0.15
			p.direction = Vector3(0, 1, 0)
			p.spread = 40.0
			p.scale_amount_min = 0.5
			p.scale_amount_max = 1.6
			col = Color(0.85, 0.95, 1.0, 0.35)
			glow = 0.6
		"drips":
			q.size = Vector2(0.012, 0.03)
			p.amount = 2
			p.lifetime = 1.2
			p.gravity = Vector3(0, -6.0, 0)
			col = Color(0.75, 0.85, 0.95, 0.7)
	match kind:
		"motes":
			q.material = Soft.mote()
		"steam":
			q.material = Soft.puff(Color(0.92, 0.94, 0.97, 0.5), 0.9, 0.06, 0.03)
		"cup":
			q.material = Soft.puff(Color(0.92, 0.94, 0.97, 0.22), 0.9, 0.02, 0.02)
		"smoke":
			q.material = Soft.puff(Color(0.5, 0.49, 0.48, 0.45), 0.35, 0.1, 0.01)
		"leaves":
			q.subdivide_width = 3      # it curls
			q.subdivide_depth = 3
			q.material = Soft.leaf()
		"drips":
			q.material = Soft.drip()
		_:
			var m := _unshaded(col, glow)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			m.vertex_color_use_as_albedo = true
			m.albedo_texture = _soft_dot()      # every speck is a soft round dot, never a square
			q.material = m
	p.mesh = q
	if kind in ["steam", "cup", "smoke"]:      # it leaves small and spreads as it climbs
		var grow := Curve.new()
		grow.add_point(Vector2(0, 0.35))
		grow.add_point(Vector2(1, 1))
		p.scale_amount_curve = grow
		p.scale_amount_min = p.scale_amount_max * 0.7
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.add_point(0.2, Color(1, 1, 1, 1))
	ramp.add_point(0.8, Color(1, 1, 1, 1))
	ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	p.preprocess = p.lifetime
	add_child(p)

var _dot: Texture2D
func _soft_dot() -> Texture2D:
	if _dot == null:
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(0.5, 0.0)
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 1, 1, 1))
		gr.set_color(1, Color(1, 1, 1, 0))
		g.gradient = gr
		_dot = g
	return _dot

## a butterfly (two painted wings that beat), a bee (a striped dot) or a moth, wandering round a point
func _flier(at: Vector3, r: float, kind: String, k: int) -> void:
	var body := Node3D.new()
	add_child(body)
	var wings := []
	var cols := {"butterfly": [Color("e8a33a"), Color("f2f0e8"), Color("8ab4e8"), Color("d86a8a")], "bee": [Color("e0b030")], "moth": [Color("d8d0c0")]}
	var c: Color = cols[kind][k % cols[kind].size()]
	if kind == "bee":
		var b := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.012
		s.height = 0.03
		b.mesh = s
		b.rotation.x = PI / 2
		b.material_override = _unshaded(c)
		body.add_child(b)
	else:
		for side in [-1, 1]:
			var w := MeshInstance3D.new()
			var q := QuadMesh.new()
			var size := 0.05 if kind == "butterfly" else 0.035
			q.size = Vector2(size, size * 0.8)
			q.center_offset = Vector3(side * size / 2.0, 0, 0)
			w.mesh = q
			var m := _unshaded(c, 0.6 if kind == "moth" else 0.0)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			w.material_override = m
			w.rotation.x = -PI / 2
			body.add_child(w)
			wings.append([w, side])
	_movers.append({"kind": kind, "node": body, "wings": wings, "home": at, "r": r, "seed": float(k) * 2.3 + randf() * 5.0})

## a small brown bird that hops about a patch of ground and flies off when you come close, then comes back
func _bird(at: Vector3, area: Vector2, k: int) -> void:
	var b := Node3D.new()
	var body := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.045
	s.height = 0.08
	body.mesh = s
	body.scale = Vector3(0.8, 0.8, 1.25)
	body.position.y = 0.05
	var col: Color = [Color("6a4a30"), Color("5a5048"), Color("7a5a3a")][k % 3]
	body.material_override = _shade(col)
	b.add_child(body)
	var head := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.028
	hs.height = 0.056
	head.mesh = hs
	head.position = Vector3(0, 0.1, -0.05)
	head.material_override = _shade(col.darkened(0.1) if k % 3 else Color("c0542e"))
	b.add_child(head)
	var beak := MeshInstance3D.new()
	var bk := CylinderMesh.new()
	bk.top_radius = 0.0
	bk.bottom_radius = 0.008
	bk.height = 0.025
	beak.mesh = bk
	beak.rotation.x = -PI / 2
	beak.position = Vector3(0, 0.1, -0.085)
	beak.material_override = _shade(Color("d8a040"))
	b.add_child(beak)
	var tail := MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(0.03, 0.008, 0.06)
	tail.mesh = tb
	tail.position = Vector3(0, 0.07, 0.07)
	tail.rotation.x = 0.4
	tail.material_override = _shade(col.darkened(0.2))
	b.add_child(tail)
	add_child(b)
	var start := at + Vector3(randf_range(-area.x, area.x), 0, randf_range(-area.y, area.y))
	b.position = start
	_movers.append({"kind": "bird", "node": b, "home": at, "area": area, "seed": float(k) * 1.7, "hop": 0.0, "goal": start, "away": 0.0, "head": head})

func _shade(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m

## a cat asleep in a curl, breathing, with now and then a flick of the tail and an ear
func _cat(at: Vector3, yaw: float, colour: String) -> void:
	# asleep in a curl, nose to the tip of its tail: the same cat as the stair's Pip (stair_props.gd), in this one's coat
	var c := Node3D.new()
	c.name = "cat"
	c.position = at
	c.rotation.y = deg_to_rad(yaw)
	add_child(c)
	var hd := HallDress.new()
	hd.root = c
	var made: Dictionary = StairProps.cat(hd, c, Color(colour), false)
	hd.free()
	_movers.append({"kind": "cat", "node": c, "body": made.breathe, "seed": randf() * 10.0})

## a fish going round a pond
func _fish(at: Vector3, r: float, k: int) -> void:
	var f := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.035
	s.height = 0.07
	f.mesh = s
	f.scale = Vector3(0.6, 0.5, 2.0)
	f.material_override = _shade([Color("e8743a"), Color("f2efe6"), Color("d8a43a")][k % 3])
	add_child(f)
	_movers.append({"kind": "fish", "node": f, "home": at, "r": r * (0.5 + 0.2 * (k % 3)), "seed": float(k) * 2.1, "dir": 1.0 if k % 2 else -1.0})

## a mouse that runs along a wall now and then and is gone
func _mouse(a: Vector3, b: Vector3) -> void:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.025
	s.height = 0.04
	m.mesh = s
	m.scale = Vector3(0.8, 0.7, 1.6)
	m.material_override = _shade(Color("6a6058"))
	m.visible = false
	add_child(m)
	_movers.append({"kind": "mouse", "node": m, "a": a, "b": b, "next": randf_range(6.0, 20.0), "run": -1.0})

# ---------------------------------------------------------------- every frame

func _process(dt: float) -> void:
	_t += dt
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		player_pos = cam.global_position
	for f in _flames:
		var n: float = sin(_t * 9.0 + f.seed) * 0.5 + sin(_t * 23.0 + f.seed * 2.0) * 0.3 + sin(_t * 3.1 + f.seed) * 0.2
		f.light.light_energy = f.base * (1.0 + n * f.amount * 0.4)
		if f.mesh != null:
			f.mesh.scale = Vector3(1, 1.0 + n * 0.25, 1)
	for m in _movers:
		match m.kind:
			"butterfly", "bee", "moth":
				var sp := 0.5 if m.kind == "butterfly" else (1.4 if m.kind == "bee" else 0.8)
				var t: float = _t * sp + m.seed
				var r: float = m.r
				var p: Vector3 = m.home + Vector3(sin(t * 0.9) * r + sin(t * 2.3) * r * 0.2, sin(t * 1.7) * 0.25 + 0.1, cos(t * 0.7) * r + cos(t * 2.9) * r * 0.2)
				var was: Vector3 = m.node.position
				m.node.position = p
				if (p - was).length() > 0.0001:
					m.node.look_at(p + (p - was).normalized(), Vector3.UP)
				for w in m.wings:
					w[0].rotation.z = w[1] * (0.2 + 0.9 * absf(sin(_t * (14.0 if m.kind == "butterfly" else 20.0) + m.seed)))
			"bird":
				_bird_step(m, dt)
			"cat":      # slow breaths, asleep
				var br := sin(_t * 1.4 + m.seed) * 0.5 + 0.5
				m.body.scale = Vector3(1.0 + br * 0.015, 1.0 + br * 0.045, 1.0 + br * 0.015)
			"fish":
				var a: float = _t * 0.45 * m.dir + m.seed
				var p2: Vector3 = m.home + Vector3(cos(a) * m.r, sin(_t * 1.3 + m.seed) * 0.02, sin(a) * m.r)
				m.node.look_at_from_position(p2, p2 + Vector3(-sin(a) * m.dir, 0, cos(a) * m.dir), Vector3.UP)
			"sway":
				var n2: Node3D = m.node
				n2.transform = m.rest
				n2.rotate_object_local(Vector3.RIGHT, sin(_t * m.rate + m.seed) * m.amount)
			"swing":
				var n3: Node3D = m.node
				n3.transform = m.rest
				n3.rotate_object_local(Vector3.FORWARD, sin(_t * m.rate + m.seed) * m.amount)
			"spin":
				m.node.rotate_object_local(Vector3.UP, dt * m.rate)
			"turn":
				var bt := Basis(Vector3.UP, _t * m.rate)
				m.node.transform = Transform3D(bt, m.pivot - bt * m.pivot) * m.rest
			"pendulum":
				var b := Basis(m.axis, sin(_t * m.rate + m.seed) * m.amount)
				m.node.transform = Transform3D(b, m.pivot - b * m.pivot) * m.rest
			"bob":
				var n4: Node3D = m.node
				n4.transform = m.rest
				n4.position.y += sin(_t * m.rate + m.seed) * m.amount
				n4.rotate_object_local(Vector3.FORWARD, sin(_t * m.rate * 0.7 + m.seed) * m.amount * 0.6)
			"mouse":
				m.next -= dt
				if m.run < 0.0 and m.next <= 0.0:
					m.run = 0.0
					m.node.visible = true
				if m.run >= 0.0:
					m.run += dt / 1.8
					var p3: Vector3 = m.a.lerp(m.b, minf(m.run, 1.0))
					m.node.position = p3 + Vector3(0, 0.02, 0)
					if p3.distance_to(m.b) > 0.01:
						m.node.look_at(m.b + Vector3(0, 0.02, 0), Vector3.UP)
					if m.run >= 1.0:
						m.run = -1.0
						m.node.visible = false
						m.next = randf_range(25.0, 70.0)
						var swap: Vector3 = m.a
						m.a = m.b
						m.b = swap

func _bird_step(m: Dictionary, dt: float) -> void:
	var b: Node3D = m.node
	var near := Vector2(player_pos.x - b.global_position.x, player_pos.z - b.global_position.z).length() < 1.8
	if near and m.away <= 0.0:
		m.away = randf_range(8.0, 16.0)
		m.goal = b.position + Vector3(randf_range(-3, 3), 4.0, randf_range(-3, 3))
	if m.away > 0.0:
		m.away -= dt
		b.position = b.position.move_toward(m.goal, dt * 3.0)
		b.visible = b.position.y < 3.8
		if m.away <= 0.0:
			b.position = m.home + Vector3(randf_range(-m.area.x, m.area.x), 0, randf_range(-m.area.y, m.area.y))
			b.visible = true
			m.goal = b.position
		return
	m.hop -= dt
	if m.hop <= 0.0:
		m.hop = randf_range(0.4, 2.2)
		if randf() < 0.55:
			m.goal = m.home + Vector3(randf_range(-m.area.x, m.area.x), 0, randf_range(-m.area.y, m.area.y))
			var d: Vector3 = m.goal - b.position
			if d.length() > 0.6:
				m.goal = b.position + d.normalized() * 0.4
			if (m.goal - b.position).length() > 0.01:
				b.look_at(Vector3(m.goal.x, b.position.y, m.goal.z), Vector3.UP)
		else:
			m.head.position.y = 0.08 if m.head.position.y > 0.09 else 0.1      # a peck at the ground, or up again
	var to: Vector3 = m.goal - b.position
	if to.length() > 0.01:
		b.position = b.position.move_toward(m.goal, dt * 0.9)
		b.position.y = m.home.y + absf(sin(to.length() * 12.0)) * 0.03
