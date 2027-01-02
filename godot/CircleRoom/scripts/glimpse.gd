extends Node3D
## Another room seen through an open arch (arch_way.gd): its model only, as scenery. No wing.gd, no things to use, no
## people, no sounds; it is never walked in. The model loads on another thread (Loading.ask) and is put up once it is
## there, so no frame waits for it. It sits wholly beyond the wall of the room you are in.
##
## Cheap by design: nothing in it throws a shadow, the eye's wall-keeping (sight.gd) never sees it, and it is lit by at
## most three of its own lights: its lamps nearest the arch, and a warm fill just inside it when none of them lights the
## arch itself. It is drawn on its own render layer (LAYER): its lights light that layer only, so they never shine
## through the wall into the room you are in, and the lamps of the room you are in leave it alone (its sun too, unless
## this is open to the sky; the ambient light is the one room's environment and falls on both). A court has no
## ceiling, and a hall's background is nearly black, so a court seen from a hall gets a lid of sky at its wall height.

const Castle := preload("res://scripts/castle.gd")
const LAMPS := 3            # its own lights, at most
const REACH := 14.0         # metres from its door: lamps further in are not worth a light here
const LAYER := 1 << 10      # render layer 11: the glimpse alone (no other script uses it: bath_check 12+, room_cozy 10, wynn 19, mend 20)
const BAND := Vector2(-0.7, 0.5)      # _clear looks this far either side of its door's plane (out, in): the old wall's depth and a board behind it
## the warm fill when none of its own lamps lights the arch, by kit: about as bright as the room is near its door when
## you stand in it (compared by eye with the live rooms: the hall's lamps, the library's candles, a court's lanterns)
## [energy, range, metres in from the arch, height]: a big room's fill stands further in and reaches further
const FILL := {"halls": [1.6, 10.0, 2.4, 2.6], "library": [2.6, 13.0, 3.0, 3.2], "court": [1.0, 8.0, 1.8, 2.2], "tower": [1.2, 8.0, 1.8, 2.2]}
const SKY := {"day": [Color(0.42, 0.58, 0.80), Color(0.80, 0.84, 0.86)], "dawn": [Color(0.46, 0.50, 0.68), Color(0.94, 0.74, 0.62)],
	"golden": [Color(0.38, 0.44, 0.64), Color(0.98, 0.72, 0.48)], "night": [Color(0.03, 0.04, 0.09), Color(0.10, 0.12, 0.20)]}

## a room its own script builds afresh (wing_east_hall.gd) is seen here in its bare model: that model painted like what you
## will find when you walk in. name prefix -> [castle.gd's material, tint]
const PAINT := {"east-hall": {"tile": ["stone", "cdbfa6"], "n_floor": ["stone", "b8ab94"], "prop_runner": ["", "3c1216"], "wain": ["dark", "ffffff"], "skirt": ["dark", "ffffff"],
	"cornice": ["dark", "ffffff"], "rib": ["dark", "ffffff"], "banner": ["", "5e1c22"], "seat": ["dark", "ffffff"], "cushion": ["", "4a1420"], "n_wall": ["plaster", "d8cbb2"], "n_ceiling": ["dark", "ffffff"]}}

var id := ""
var model: Node3D = null
var door := Transform3D()    # its door's frame, in its own metres (+z into it): the lamps nearest this light it
var _path := ""
var _hide := []
var opening := Vector2.ZERO  # the arch's width and height: what stands in it on the far side is put away (_clear)
var gap := 0.6               # metres between the two walls' faces (castle.json door "gap")
var cleared := []            # the names of what _clear put away
var hidden := []             # the names hide_nodes put away (castle.json "glimpse_hide" of its door)
var clipped := []            # the names left out only where a space of the room you are in is seen (_portal)
var open_sky := false        # a court: the sun of the room you are in falls on it too
var room: Node3D = null      # the room you are in: its own lamps are kept off this glimpse (_unlight)
var _lid: MeshInstance3D = null
var _lid_mat: ShaderMaterial = null
var _period := ""
var _wait := 0.0

## show room `room_id` placed at `place` (its own metres into ours); `near`: its door's frame, in its own metres
func setup(room_id: String, place: Transform3D, near: Transform3D) -> void:
	id = room_id
	name = "Glimpse " + room_id
	transform = place
	door = near
	set_meta("sight_skip", true)      # never a wall to the eye, never in front of a prompt
	_path = "res://model/wings/%s.glb" % room_id
	Loading.ask(_path)

## the named pieces left out (a door's own leaves, say); also once it is up
func hide_nodes(names: Array) -> void:
	_hide.append_array(names)
	if model != null:
		_apply_hide()

func ready_() -> bool:
	return model != null

func _process(dt: float) -> void:
	if model == null:
		if _path != "" and Loading.done(_path):
			_build()
		return
	_wait -= dt
	if _wait <= 0.0:
		_wait = 3.0
		_unlight()
		if _lid_mat != null:
			_sky()

func _build() -> void:
	var packed := Loading.got(_path) as PackedScene
	_path = ""
	if packed == null:
		set_process(false)
		return
	model = packed.instantiate()
	add_child(model)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://model/wings/%s.json" % id)) if FileAccess.file_exists("res://model/wings/%s.json" % id) else {}
	var named := {}
	for n in model.find_children("*", "", true, false):
		named[str(n.name)] = n
		if n is GeometryInstance3D:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if n is MeshInstance3D and n.mesh != null:
			_materials(n)
			_paint(n)
	for h in data.get("hidden", []):
		if named.has(h):
			named[h].visible = false
	_apply_hide()
	_clear()
	_portal()
	_lamps(data, named)
	open_sky = data.get("kit", "") == "court"
	if open_sky:
		_sky_lid()
	for n in find_children("*", "VisualInstance3D", true, false):
		n.layers = LAYER
	_gap_floor()
	_unlight()

# the floor across the gap between the two walls, from its wall's face to ours, a hair under both rooms' own floors: a
# room's sill or threshold that its own script lays (hall_vistas) is not in its bare model. Lit from either side.
func _gap_floor() -> void:
	if opening == Vector2.ZERO:
		return
	var deep: float = gap + 0.06
	var slab := MeshInstance3D.new()
	slab.name = "gap floor"
	var b := BoxMesh.new()
	b.size = Vector3(opening.x + 0.4, 0.1, deep)      # under the jambs too
	slab.mesh = b
	slab.material_override = Castle.mat("stone")
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	slab.layers = 1 | LAYER
	slab.transform = door * Transform3D(Basis(), Vector3(0, -0.056, -deep / 2.0))
	add_child(slab)

# A space of the room you are in that stands out past its walls into where this one is (the Entrance Hall's stair down
# behind the portrait, in the Library): what of this stands in it is left out where that space is seen through its own
# way in (the room's meta "glimpse_clip": {box, hole, face}, in its metres; hall_vistas.portal_clip)
func _portal() -> void:
	if room == null or not room.has_meta("glimpse_clip"):
		return
	var c: Dictionary = room.get_meta("glimpse_clip")
	var back := room.global_transform.affine_inverse()
	var inside := []
	for n in model.find_children("*", "MeshInstance3D", true, false):
		if n.mesh != null and n.visible and (back * n.global_transform * n.mesh.get_aabb()).intersects(c.box):
			inside.append(n)
	load("res://scripts/hall_vistas.gd").portal_clip(room, inside, c.hole, c.face, c.box)
	clipped = inside.map(func(n): return str(n.name))

# the room you are in lights itself, not this: its lamps stop at its walls (there are no shadows here to stop them).
# Its sun is the one sky over both and still falls on this if this is open to the sky (a court); a roofed room it
# would light straight through the roof. Again now and then for lamps lit since (rhythm.gd).
func _unlight() -> void:
	if room == null:
		return
	for l in room.find_children("*", "Light3D", true, false):
		if l.light_cull_mask == LAYER or (l is DirectionalLight3D and open_sky):      # (a glimpse's own lamps light LAYER alone)
			continue
		load("res://scripts/light_look.gd").reach(l, l.light_cull_mask & ~LAYER)

# as wing.gd _index does to the same materials, so they look the same from either side of the arch
var _tins := {}
func _paint(n: MeshInstance3D) -> void:
	var plan: Dictionary = PAINT.get(id, {})
	for k in plan:
		if str(n.name).begins_with(k):
			if not _tins.has(k):
				var c := Color(plan[k][1])
				var m: StandardMaterial3D = Castle.plain(c, 0.95) if plan[k][0] == "" else Castle.mat(plan[k][0]).duplicate()
				if plan[k][0] != "":
					m.albedo_color *= c
				_tins[k] = m
			n.material_override = _tins[k]
			return

func _materials(n: MeshInstance3D) -> void:
	for i in n.mesh.get_surface_count():
		var m: Material = n.mesh.surface_get_material(i)
		if m is BaseMaterial3D:
			if n.mesh is ArrayMesh and n.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR:
				m.vertex_color_use_as_albedo = true
			if m.resource_name.begins_with("fx_add_"):
				m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

# A web room's way through was often painted on its wall: a leaf, a frame, an upright behind them (the library's great
# doors). Its own script takes them away when it is the room you are in (wing_library._great_doors); seen from the
# other side, so is anything standing wholly in the doorway's reveal and in the opening. The arch's own stone stays.
func _clear() -> void:
	if opening == Vector2.ZERO:
		return
	var w := opening.x / 2.0
	var into := door.affine_inverse() * global_transform.affine_inverse()      # its own metres, then its door's frame: x across, z in
	for n in model.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null or str(n.name).begins_with("arch") or str(n.name).begins_with("n_wall"):
			continue
		var to_door: Transform3D = into * n.global_transform
		var b: AABB = to_door * n.mesh.get_aabb()
		if not (b.position.x > -w - 0.2 and b.end.x < w + 0.2 and b.position.z > BAND.x and b.end.z < BAND.y and b.end.y > 0.25):
			continue      # not in the reveal, or a floor tile
		# wholly inside the opening (a ring, a band, a leaf), or across a line of sight through it (an upright, a frame);
		# the stone round the arch has the opening for its hole: wider than it, and crossing none of them
		var inside := b.position.x > -w and b.end.x < w and b.end.y < opening.y
		if inside or _blocks(n.mesh, to_door.affine_inverse(), w):
			n.visible = false
			cleared.append(str(n.name))

# does this mesh cross a line straight through the opening? (`back`: from the door's frame to the mesh's own)
func _blocks(mesh: Mesh, back: Transform3D, w: float) -> bool:
	var tri := mesh.generate_triangle_mesh()
	if tri == null:
		return false
	for x in [-0.7, -0.35, 0.0, 0.35, 0.7]:
		for y in [0.4, 1.1, 1.7, opening.y * 0.75]:
			if not tri.intersect_segment(back * Vector3(x * w, y, BAND.x), back * Vector3(x * w, y, BAND.y)).is_empty():
				return true
	return false

func _apply_hide() -> void:
	for n in _hide:
		var found := model.find_child(str(n), true, false)
		if found is Node3D:
			found.visible = false
			if not str(n) in hidden:
				hidden.append(str(n))

# its own lamps nearest the arch (what you see through it is what they light), and, unless one of them is near enough
# to light the arch itself, a warm fill just inside it, so the opening is never a dark hole. Each lights this glimpse only.
func _lamps(data: Dictionary, named: Dictionary) -> void:
	var tune: Dictionary = load("res://scripts/wing.gd").TUNE.get(data.get("kit", "halls"), {"light": 1.0})
	var near := []
	var lit := false      # one of them lights the arch itself
	for l in data.get("lights", []):
		if not l.get("type", "") in ["point", "spot"] or not named.has(l.n) or float(l.get("intensity", 0.0)) <= 0.0:
			continue
		var at: Vector3 = to_local(named[l.n].global_position)
		var off := at.distance_to(door.origin)
		if off <= REACH and (at - door.origin).dot(door.basis.z) > -0.2:      # in it, not behind its wall
			near.append([off, at, l])
	near.sort_custom(func(a, b): return a[0] < b[0])
	for e in near.slice(0, LAMPS):
		var far := float(e[2].range) if float(e[2].get("range", 0.0)) > 0.0 else 14.0
		lit = lit or e[0] < far * 0.7      # (its light fades to nothing at its range)
	for e in near.slice(0, LAMPS if lit else LAMPS - 1):
		var l: Dictionary = e[2]
		var o := OmniLight3D.new()
		var c: Array = l.color
		o.light_color = Color(c[0], c[1], c[2]).linear_to_srgb()
		o.light_energy = float(l.intensity) * float(tune.light) / (PI if data.get("physical", false) else 1.0)
		o.omni_range = float(l.range) if float(l.get("range", 0.0)) > 0.0 else 14.0
		o.omni_attenuation = 2.0 if data.get("physical", false) else 0.8
		o.shadow_enabled = false
		o.light_specular = 0.4
		o.light_cull_mask = LAYER
		o.position = e[1]
		add_child(o)
	if not lit:
		var fill := OmniLight3D.new()
		fill.name = "fill"
		fill.light_color = Color(1.0, 0.78, 0.55)
		var f: Array = FILL.get(data.get("kit", "halls"), FILL.halls)
		fill.light_energy = f[0]
		fill.omni_range = f[1]
		fill.omni_attenuation = 1.0
		fill.shadow_enabled = false
		fill.light_specular = 0.3
		fill.light_cull_mask = LAYER
		fill.position = door.origin + Vector3(0, f[3], 0) + door.basis.z * f[2]      # in from the far side of the opening
		add_child(fill)

# a court's open top: a sky-coloured lid at the height of its walls, brighter towards the edges as a sky is lower down
func _sky_lid() -> void:
	var r: Dictionary = Castle.room(id)
	var size: Array = r.get("size", [12, 7.5, 12])
	var q := PlaneMesh.new()
	q.size = Vector2(float(size[0]) + 0.8, float(size[2]) + 0.8)
	q.flip_faces = true      # seen from below
	_lid_mat = ShaderMaterial.new()
	_lid_mat.shader = Shader.new()
	_lid_mat.shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 top : source_color;
uniform vec3 low : source_color;
varying vec2 at;
void vertex() { at = UV * 2.0 - 1.0; }
void fragment() {
	float k = smoothstep(0.15, 1.0, max(abs(at.x), abs(at.y)));
	ALBEDO = mix(top, low, k * 0.8);
}"""
	_lid = MeshInstance3D.new()
	_lid.name = "sky lid"
	_lid.mesh = q
	_lid.material_override = _lid_mat
	_lid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lid.position = Vector3(float(size[0]) / 2.0, float(size[1]) + 0.02, float(size[2]) / 2.0)
	add_child(_lid)
	_sky()

func _sky() -> void:
	var p: String = load("res://scripts/weather.gd").period(self)
	if p == _period:
		return
	_period = p
	var c: Array = SKY.get(p, SKY.golden)
	_lid_mat.set_shader_parameter("top", c[0])
	_lid_mat.set_shader_parameter("low", c[1])
