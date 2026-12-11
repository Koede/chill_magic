extends RefCounted
## The Entrance Hall's open ways (milestone 2, FWI-331): the arches to the Library and to the East Hall stand open, so
## each shows the room beyond (glimpse.gd, arch_way.gd) instead of a closed door. Called once from wing_entrance_hall.gd
## setup(), before entrance_dress.gd trowels the plaster.
##
## The web room's east wall (n10) had a 1.8 m door hole: it is rebuilt here with the castle.json arch (2.4 x 3.0 at
## z 7.5), 0.3 thick behind the hall's face (x 14 to 14.3). The East Hall's own 0.3 m wall stands back to back with it
## (x 14.3 to 14.6 here), so the two reveals never draw on the same plane. Its wainscot is cut back to the arch's stone.
## The north wall (wing_entrance_hall.gd _passage) already has the Library's hole: here both arches get the same stone
## ring, a stone lining to their reveals and a stone threshold, so no plaster edge or black gap shows through.
## The stone is styled in one place, stone(), and wing_library.gd uses the same pieces on the Library's side.

const Castle := preload("res://scripts/castle.gd")
const STYLES := "res://data/styles.json"
const RING := 0.18           # the stone round an arch, as wide as the web room's own (n47) ...
const PROUD := 0.12          # ... and as proud of the wall
const DOOR_STONE := 0.16     # the stone round a closed door (Castle.door_at)
const INSET := 0.005         # the lining stands this far inside the hole, over the wall's own plaster edge
const EAST := 0.3            # the east wall's thickness behind the face: the East Hall's 0.3 m wall fills the rest of the gap
## the walls this script knows, by a door's facing, and how deep their holes run: the north wall (wing_entrance_hall.gd
## _passage) is 0.6 thick and fills the whole gap to the Library; the east wall is rebuilt here. The west wall is not ours.
const WALLS := {0: 0.6, -90: EAST}

static func hall(eh: Node) -> void:
	var room: Node3D = eh.room
	var doors: Dictionary = Castle.room("entrance-hall").get("doors", {})
	var east := []
	for key in doors:
		var d: Dictionary = doors[key]
		if d.get("kind", "door") != "door" and d.has("build") and WALLS.has(int(d.build[3])):
			if int(d.build[3]) == -90:
				east.append({"x": float(d.build[2]), "w": float(d.get("wide", 2.4)), "sill": 0.0, "top": float(d.get("high", 3.0)), "arch": d.kind == "arch"})
	if not east.is_empty():
		_east_wall(room, east)
	for key in doors:
		var d: Dictionary = doors[key]
		if not d.has("build") or not WALLS.has(int(d.build[3])):
			continue
		var w := float(d.get("wide", 2.2))
		if d.get("kind", "door") != "door":
			var g := opening(room, key, d, "entrance-hall", float(WALLS[int(d.build[3])]))
			_clear(room, g.transform, w, float(d.get("high", 3.0)), d.kind == "arch", w / 2.0 + RING, false)
		elif not east.is_empty() and int(d.build[3]) == -90:      # a door on the rebuilt wall: its panelling stops at its stone
			_clear(room, _face(d), w, float(d.get("high", 2.6)), false, w / 2.0 + DOOR_STONE, true)

## the web room's east wall, with the arches cut through it; its other doors (the Headmaster's) stay on solid wall
static func _east_wall(room: Node3D, holes: Array) -> void:
	for n in _meshes(room):
		var b := _box(room, n)
		if b.position.x > 13.95 and b.end.x < 14.65 and b.size.z > 10.0 and b.size.y > 7.0:
			n.visible = false
	var wall := Castle.part(room, Castle.wall(11.0, 7.2, holes, EAST), Castle.mat("plaster"), Vector3(14.0, 0, 0))
	wall.rotation.y = -PI / 2.0      # its length runs south along z, its face looks west into the hall
	wall.name = "east wall"

## The stone of an open way between `id` and `other`: data/styles.json (scripts/godot/make_styles.py) by the pair,
## else by the room, else the hall's own stone. The one place these arches are styled, so the eras can change under it.
static func stone(id: String, other: String) -> Material:
	if FileAccess.file_exists(STYLES):
		var all = JSON.parse_string(FileAccess.get_file_as_string(STYLES))
		if all is Dictionary:
			var links = all.get("links", {})
			var rooms = all.get("rooms", {})
			var slug = links.get(id + "|" + other, links.get(other + "|" + id, rooms.get(id, ""))) if links is Dictionary and rooms is Dictionary else ""
			var s = all.get(str(slug), {})
			var frame = s.get("frame", {}) if s is Dictionary else {}
			var rgb = frame.get("rgb", null) if frame is Dictionary else null
			if rgb is String and Color.html_is_valid(rgb):
				return Castle.plain(Color.html(rgb), float(frame.get("rough", 0.85)))
			if rgb is Array and rgb.size() >= 3:
				var k := 255.0 if maxf(rgb[0], maxf(rgb[1], rgb[2])) > 1.0 else 1.0
				return Castle.plain(Color(rgb[0] / k, rgb[1] / k, rgb[2] / k), float(frame.get("rough", 0.85)))
	return Castle.mat("stone")

## An open way in a wall of `room`, at door `d` (castle.json; its build stands 3 cm in from the wall's face): the stone
## ring round it, named archring_* so Castle.dress draws no second one, the lining of its reveal `deep` back through
## the wall, and a stone threshold under it. Returns the node it is all in, at the wall's face, +z into the room.
static func opening(room: Node3D, key: String, d: Dictionary, id: String, deep: float) -> Node3D:
	var g := Node3D.new()
	g.name = "open way " + key
	g.transform = _face(d)
	room.add_child(g)
	var w := float(d.get("wide", 2.2))
	var h := float(d.get("high", 3.0))
	var arch: bool = d.get("kind", "arch") == "arch"
	var m := stone(id, str(d.get("to", "")).get_slice("/", 0))
	Castle.part(g, Castle.surround(w, h, RING, PROUD, arch), m).name = "archring_" + key
	Castle.part(g, lining(w, h, deep, arch), m).name = "archlining_" + key
	Castle.box(g, Vector3(-w / 2.0, -0.1, -deep), Vector3(w / 2.0, 0.0, 0.0), m).name = "archsill_" + key
	return g

## the inside of an opening `w` by `h` (a round head if `arch`), from the front of its ring (z PROUD) back to -`deep`:
## jambs and soffit facing in, smooth round the head, over the ring's own inside and the wall's plaster edge
static func lining(w: float, h: float, deep: float, arch: bool) -> ArrayMesh:
	var r := minf(w / 2.0, h) if arch else 0.0
	var mid := Vector2(0, h - r) if arch else Vector2(0, h / 2.0)      # the head's centre: all of it faces this
	var o: PackedVector2Array = Castle._outline(w - INSET * 2.0, h - INSET, arch)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in o.size() - 1:
		var a := o[i]
		var c := o[i + 1]
		var side := Vector2(c.y - a.y, a.x - c.x).normalized()
		if side.dot(mid - (a + c) * 0.5) < 0.0:
			side = -side
		var na := _toward(a, mid) if arch else side
		var nc := _toward(c, mid) if arch else side
		var p := [Vector3(a.x, a.y, PROUD), Vector3(c.x, c.y, PROUD), Vector3(c.x, c.y, -deep), Vector3(a.x, a.y, -deep)]
		var n := [na, nc, nc, na]
		for t in [[0, 1, 2], [0, 2, 3]]:
			var tri: Array = t
			if (p[tri[1]] - p[tri[0]]).cross(p[tri[2]] - p[tri[0]]).dot(Vector3(side.x, side.y, 0)) > 0.0:      # Godot's front faces run clockwise
				tri = [tri[0], tri[2], tri[1]]
			for k in tri:
				st.set_normal(Vector3(n[k].x, n[k].y, 0))
				st.add_vertex(p[k])
	return st.commit()

## the way a point of a round-headed opening's side faces: across on the jambs, to the centre round the head
static func _toward(p: Vector2, mid: Vector2) -> Vector2:
	return (mid - p).normalized() if p.y > mid.y + 0.001 else Vector2(-signf(p.x), 0)

## what of the web room stood in or round the opening now open: its door's stone and the dark board behind it, the
## gallery's bracket over the crown, and the wainscot, which is cut back to the ring (its pieces stretched, not redrawn,
## so they keep their own grain)
static func _clear(room: Node3D, face: Transform3D, w: float, h: float, arch: bool, stone_edge: float, panels_only: bool) -> void:
	var edge := stone_edge - 0.02      # the wainscot ends just inside the stone, which stands prouder
	var to_g := face.affine_inverse()
	for n in _meshes(room):
		if not n.visible:
			continue
		var b := to_g * _box(room, n)       # in the opening's own metres: x across, y up, z into the room
		var across := b.position.x < stone_edge + 0.3 and b.end.x > -stone_edge - 0.3
		if not across or b.position.z < -0.7 or b.end.z > 0.35 or b.position.y > h + RING + 0.1:
			continue
		if b.end.y < 1.45 and b.size.z < 0.12 and b.position.z > -0.02:
			_cut(room, n, b, edge, face)
			continue
		if panels_only:
			continue
		# in front of the opening and its ring: a door's surround, the board behind it, the bracket over the crown
		var u := clampf(0.0, b.position.x, b.end.x)
		var r := minf(w / 2.0, h) if arch else 0.0
		var over := h + RING if not arch else h - r + sqrt(maxf(0.0, pow(r + RING, 2.0) - u * u))
		if absf(u) < stone_edge and b.position.y < over:
			n.visible = false

## a door's wall face in the room's metres, +z into the room (its build stands 3 cm in from it)
static func _face(d: Dictionary) -> Transform3D:
	var b: Array = d.build
	var turn := Basis(Vector3.UP, deg_to_rad(float(b[3])))
	return Transform3D(turn, Vector3(b[0], b[1], b[2]) - turn.z * 0.03)

## a wainscot piece across an opening: stretched to end at the ring on its side, or two pieces if it ran right across
static func _cut(room: Node3D, n: MeshInstance3D, b: AABB, edge: float, from_g: Transform3D) -> void:
	var keep := []
	if b.position.x < -edge - 0.05:
		keep.append([b.position.x, minf(b.end.x, -edge)])
	if b.end.x > edge + 0.05:
		keep.append([maxf(b.position.x, edge), b.end.x])
	if keep.is_empty():
		n.visible = false
		return
	var e := from_g.basis.x.normalized()       # along the wall, in the room's metres
	var base := room.global_transform.affine_inverse() * n.global_transform
	for i in keep.size():
		var k: float = (keep[i][1] - keep[i][0]) / b.size.x
		var c: Vector3 = from_g * Vector3(b.position.x, 0, 0)      # where the piece started, along the wall
		var s := Basis(Vector3.RIGHT + (k - 1.0) * e * e.x, Vector3.UP + (k - 1.0) * e * e.y, Vector3.BACK + (k - 1.0) * e * e.z)
		var t := Transform3D(s, c - s * c + e * (keep[i][0] - b.position.x)) * base
		var piece: MeshInstance3D = n if i == 0 else n.duplicate()
		if i > 0:
			piece.name = str(n.name) + "_cut"
			n.get_parent().add_child(piece)
		piece.global_transform = room.global_transform * t

static func _meshes(room: Node3D) -> Array:
	return room.nodes.values().filter(func(n): return n is MeshInstance3D and n.mesh != null)

## a mesh's box in the room's metres
static func _box(room: Node3D, n: MeshInstance3D) -> AABB:
	return room.global_transform.affine_inverse() * n.global_transform * n.mesh.get_aabb()

# ---------------------------------------------------------------- pieces the Library's side uses too

## a flat wall of one quad (a web room's, `n`) remade with a hole `{x, w, top, arch}` through it, keeping its picture
## where it was: the quad's corners give how its map runs. Facing +z, in the quad's own plane.
static func holed_plane(n: MeshInstance3D, hole: Dictionary) -> ArrayMesh:
	var arrays := n.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var lo := v[0]
	var hi := v[0]
	for p in v:
		lo = lo.min(p)
		hi = hi.max(p)
	# its map: u and v run square to the quad's sides (a web wall's quad is square to its axes)
	var map := func(_p: Vector3) -> Vector2:
		return Vector2.ZERO
	var ix := 0
	var iy := 0
	for i in v.size():
		if absf(v[i].y - v[0].y) < 0.001 and absf(v[i].x - v[0].x) > 0.01:
			ix = i
		if absf(v[i].x - v[0].x) < 0.001 and absf(v[i].y - v[0].y) > 0.01:
			iy = i
	if uv.size() == v.size() and ix > 0 and iy > 0:
		var du := (uv[ix] - uv[0]) / (v[ix].x - v[0].x)
		var dv := (uv[iy] - uv[0]) / (v[iy].y - v[0].y)
		var o0 := uv[0] - du * v[0].x - dv * v[0].y
		map = func(p: Vector3) -> Vector2:
			return o0 + du * p.x + dv * p.y
	var z := lo.z
	var x0: float = hole.x - hole.w / 2.0
	var x1: float = hole.x + hole.w / 2.0
	var top: float = hole.top
	var r: float = minf(hole.w / 2.0, top) if hole.get("arch", true) else 0.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> void:
		var p := [Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(c.x, c.y, z), Vector3(d.x, d.y, z)]
		for t in [[0, 1, 2], [0, 2, 3]]:
			var tri: Array = t
			if (p[tri[1]] - p[tri[0]]).cross(p[tri[2]] - p[tri[0]]).z > 0.0:
				tri = [tri[0], tri[2], tri[1]]
			for k in tri:
				st.set_normal(Vector3.BACK)
				st.set_uv(map.call(p[k]))
				st.add_vertex(p[k])
	quad.call(Vector2(lo.x, lo.y), Vector2(x0, lo.y), Vector2(x0, hi.y), Vector2(lo.x, hi.y))
	quad.call(Vector2(x1, lo.y), Vector2(hi.x, lo.y), Vector2(hi.x, hi.y), Vector2(x1, hi.y))
	quad.call(Vector2(x0, top), Vector2(x1, top), Vector2(x1, hi.y), Vector2(x0, hi.y))
	if r > 0.0:      # the spandrels: between the round head and the square above it
		for k in Castle.SEG:
			var ua: float = x0 + hole.w * (0.5 - 0.5 * cos(PI * k / Castle.SEG))
			var ub: float = x0 + hole.w * (0.5 - 0.5 * cos(PI * (k + 1) / Castle.SEG))
			var ya := top - r + sqrt(maxf(0.0, r * r - pow(ua - hole.x, 2.0)))
			var yb := top - r + sqrt(maxf(0.0, r * r - pow(ub - hole.x, 2.0)))
			quad.call(Vector2(ua, ya), Vector2(ub, yb), Vector2(ub, top), Vector2(ua, top))
	var mesh := st.commit()
	mesh.surface_set_material(0, n.mesh.surface_get_material(0))
	return mesh

## One leaf of a pair of doors that close a round-headed opening `w` wide and `h` high: the hinge at x 0, the leaf
## running to +x for `long`, `thick` deep and centred on z 0. Its head falls from the crown to the spring at the hinge.
static func leaf(w: float, h: float, long: float, thick: float, arch := true) -> ArrayMesh:
	var r := minf(w / 2.0, h) if arch else 0.0
	var o := PackedVector2Array([Vector2(long, 0), Vector2(0, 0)])
	for k in int(Castle.SEG / 2.0) + 1:      # from the hinge's spring up round the quarter to the crown at the meeting edge
		var a := PI - PI / 2.0 * k / (Castle.SEG / 2.0)
		var x := long + cos(a) * long
		o.append(Vector2(x, h - r + sin(a) * r if arch else h))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mid := Vector2(long / 2.0, (h - r) / 2.0)
	for i in o.size():
		var a := o[i]
		var b := o[(i + 1) % o.size()]
		for z in [thick / 2.0, -thick / 2.0]:
			Castle._tri(st, Vector3(mid.x, mid.y, z), Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(0, 0, signf(z)))
		var out := Vector2(b.y - a.y, a.x - b.x).normalized()
		if out.dot((a + b) * 0.5 - mid) < 0.0:
			out = -out
		Castle._quad(st, Vector3(a.x, a.y, thick / 2.0), Vector3(b.x, b.y, thick / 2.0), Vector3(b.x, b.y, -thick / 2.0), Vector3(a.x, a.y, -thick / 2.0), Vector3(out.x, out.y, 0))
	return st.commit()

# ---------------------------------------------------------------- a way down seen only through its own door

## The hall's stair down behind the portrait (wing_entrance_hall.gd _passage) is built out past the north wall, where
## the Library now stands beyond its arch. Seen through the arch, its walls would stand in the Library; seen through
## the open portrait, the Library's floor and furniture would stand in it. So each side is drawn only where it can be
## seen: the passage (`box` empty) only through its own opening in the wall (`hole`: x0, x1, y0, y1 on the wall's hall
## face, z = `face`, in the room's metres) or from inside it (the eye in its column, x0 to x1, behind that face); and
## what of the Library's glimpse stands in the passage (`box`) everywhere but there. Pixels are left out, not meshes,
## so from the hall both show at once, each through its own way. Each mesh of `nodes` (and below them) keeps its look:
## the same albedo and map (by the metre, triplanar, or by its UVs), normal map, roughness and metal as its own
## material. Materials it cannot copy (see-through, glowing) are left as they were.
static func portal_clip(room: Node3D, nodes: Array, hole: Vector4, face: float, box := AABB()) -> void:
	var made := {}
	var to_room := Projection(room.global_transform.affine_inverse())
	for top in nodes:
		var all: Array = [top] + top.find_children("*", "MeshInstance3D", true, false)
		for n in all:
			if not n is MeshInstance3D or n.mesh == null:
				continue
			var over: Material = n.material_override
			for i in n.mesh.get_surface_count():
				var src: Material = over if over != null else n.get_active_material(i)
				if not _copyable(src):
					continue
				if not made.has(src):
					made[src] = _clipped(src, to_room, hole, face, box, n.mesh is ArrayMesh and n.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR != 0)
				n.set_surface_override_material(i, made[src])
			if over != null and _copyable(over):
				n.material_override = null
			n.set_meta("portal_clip", true)

static func _copyable(m: Material) -> bool:
	return m is StandardMaterial3D and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not m.emission_enabled \
		and m.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL

static var _clip_shaders := {}

## StandardMaterial3D's own albedo, map, normal map, roughness and metal, with the portal test first
static func _clip_code(outside: bool, triplanar: bool, normal: bool, cull: String) -> String:
	var c := "shader_type spatial;\nrender_mode blend_mix, depth_draw_opaque, cull_%s, diffuse_burley, specular_schlick_ggx;\n" % cull
	c += """uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D texture_albedo : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float roughness : hint_range(0.0, 1.0) = 1.0;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float specular : hint_range(0.0, 1.0) = 0.5;
uniform vec3 uv1_scale = vec3(1.0);
uniform vec3 uv1_offset = vec3(0.0);
uniform float uv1_blend_sharpness = 1.0;
uniform bool vertex_colour = false;
uniform mat4 to_room;
uniform vec4 hole;          // x0, x1, y0, y1 of the way in, on the plane z = face (room metres)
uniform float face;
uniform vec3 box_lo;        // what stands in the passage (outside mode)
uniform vec3 box_hi;
"""
	if normal:
		c += "uniform sampler2D texture_normal : hint_roughness_normal, filter_linear_mipmap, repeat_enable;\nuniform float normal_scale = 1.0;\n"
	if triplanar:
		c += """varying vec3 uv1_triplanar_pos;
varying vec3 uv1_power_normal;
void vertex() {
	uv1_power_normal = pow(abs(NORMAL), vec3(uv1_blend_sharpness));
	uv1_triplanar_pos = VERTEX * uv1_scale + uv1_offset;
	uv1_power_normal /= dot(uv1_power_normal, vec3(1.0));
	uv1_triplanar_pos *= vec3(1.0, -1.0, 1.0);
}
vec4 triplanar_texture(sampler2D p_sampler, vec3 p_weights, vec3 p_triplanar_pos) {
	vec4 samp = vec4(0.0);
	samp += texture(p_sampler, p_triplanar_pos.xy) * p_weights.z;
	samp += texture(p_sampler, p_triplanar_pos.xz) * p_weights.y;
	samp += texture(p_sampler, p_triplanar_pos.zy * vec2(-1.0, 1.0)) * p_weights.x;
	return samp;
}
"""
	else:
		c += "void vertex() {\n\tUV = UV * uv1_scale.xy + uv1_offset.xy;\n}\n"
	c += """bool through_hole(vec3 eye, vec3 w) {      // seen through the way in, or from inside the passage
	if (eye.z > face) {
		if (w.z >= face) {
			return false;
		}
		vec3 at = mix(eye, w, (eye.z - face) / (eye.z - w.z));
		return at.x >= hole.x && at.x <= hole.y && at.y >= hole.z && at.y <= hole.w;
	}
	return eye.x >= hole.x && eye.x <= hole.y;
}
void fragment() {
	vec3 w = (to_room * (INV_VIEW_MATRIX * vec4(VERTEX, 1.0))).xyz;
	vec3 eye = (to_room * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
"""
	if outside:
		c += "\tif (all(greaterThan(w, box_lo)) && all(lessThan(w, box_hi)) && through_hole(eye, w)) {\n\t\tdiscard;\n\t}\n"
	else:
		c += "\tif (w.z < face && !through_hole(eye, w)) {\n\t\tdiscard;\n\t}\n"
	if triplanar:
		c += "\tvec4 albedo_tex = triplanar_texture(texture_albedo, uv1_power_normal, uv1_triplanar_pos);\n"
	else:
		c += "\tvec4 albedo_tex = texture(texture_albedo, UV);\n"
	c += "\tif (vertex_colour) {\n\t\talbedo_tex *= COLOR;\n\t}\n"
	c += "\tALBEDO = albedo.rgb * albedo_tex.rgb;\n\tMETALLIC = metallic;\n\tROUGHNESS = roughness;\n\tSPECULAR = specular;\n"
	if normal:
		c += "\tNORMAL_MAP = texture(texture_normal, UV).rgb;\n\tNORMAL_MAP_DEPTH = normal_scale;\n"
	return c + "}\n"

static func _clipped(src: StandardMaterial3D, to_room: Projection, hole: Vector4, face: float, box: AABB, colours: bool) -> ShaderMaterial:
	var outside := box.size != Vector3.ZERO
	var triplanar := src.uv1_triplanar
	var normal := src.normal_enabled and src.normal_texture != null and not triplanar
	var cull: String = ["back", "front", "disabled"][src.cull_mode]
	var key := "%s %s %s %s" % [outside, triplanar, normal, cull]
	if not _clip_shaders.has(key):
		var sh := Shader.new()
		sh.code = _clip_code(outside, triplanar, normal, cull)
		_clip_shaders[key] = sh
	var m := ShaderMaterial.new()
	m.shader = _clip_shaders[key]
	m.resource_name = src.resource_name
	m.set_shader_parameter("albedo", src.albedo_color)
	if src.albedo_texture != null:
		m.set_shader_parameter("texture_albedo", src.albedo_texture)
	if normal:
		m.set_shader_parameter("texture_normal", src.normal_texture)
		m.set_shader_parameter("normal_scale", src.normal_scale)
	m.set_shader_parameter("roughness", src.roughness)
	m.set_shader_parameter("metallic", src.metallic)
	m.set_shader_parameter("specular", src.metallic_specular)
	m.set_shader_parameter("uv1_scale", src.uv1_scale)
	m.set_shader_parameter("uv1_offset", src.uv1_offset)
	m.set_shader_parameter("uv1_blend_sharpness", src.uv1_triplanar_sharpness)
	m.set_shader_parameter("vertex_colour", colours and src.vertex_color_use_as_albedo)
	m.set_shader_parameter("to_room", to_room)
	m.set_shader_parameter("hole", hole)
	m.set_shader_parameter("face", face)
	m.set_shader_parameter("box_lo", box.position)
	m.set_shader_parameter("box_hi", box.end)
	return m
