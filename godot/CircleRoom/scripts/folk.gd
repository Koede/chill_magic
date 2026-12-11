class_name Folk
extends RefCounted
## Joins a head glb and a body glb onto one skeleton (what web/shared/folk/folk.js does), scales to a height, optional ghost tint.
## Files come from scripts/godot/extract_folk.py. Returns a Node3D whose child "Skel" is the Skeleton3D, or null if the files are missing.

const WRAP_COLOUR := Color(0.16, 0.27, 0.52)      # deep lantern blue
const YOUR_LINEN := Color(0.46, 0.17, 0.25)        # madder-dyed linen: no skin and no water has this colour

static func load_folk(name: String, height: float, ghost := 0.0, towel := false) -> Node3D:
	var bp := "res://model/folk/%s-body.glb" % name
	var hp := "res://model/folk/%s-head.glb" % name
	if not ResourceLoader.exists(bp) or not ResourceLoader.exists(hp):
		push_warning("no model for " + name)
		return null
	var body: Node3D = load(bp).instantiate()
	var head: Node3D = load(hp).instantiate()
	var sk := _find_skel(body)
	var hsk := _find_skel(head)
	if sk == null or hsk == null:
		return null
	# bones only the head file has (hair, ears) join the body skeleton by name, so the head's weights still land
	for i in hsk.get_bone_count():
		var n := hsk.get_bone_name(i)
		if sk.find_bone(n) != -1:
			continue
		var j := sk.add_bone(n)
		var pn := hsk.get_bone_parent(i)
		if pn >= 0:
			sk.set_bone_parent(j, sk.find_bone(hsk.get_bone_name(pn)))
		sk.set_bone_rest(j, hsk.get_bone_rest(i))
		sk.set_bone_pose_position(j, hsk.get_bone_rest(i).origin)
		sk.set_bone_pose_rotation(j, hsk.get_bone_rest(i).basis.get_rotation_quaternion())
	for m in hsk.get_children():
		if m is MeshInstance3D:
			var mi: MeshInstance3D = m
			hsk.remove_child(mi)
			mi.owner = null         # before the add, so the engine does not warn that the owner is inconsistent
			sk.add_child(mi)
			mi.skeleton = NodePath("..")
	head.free()          # it is in no tree: freed now, so nothing is left for a scene that closes at once to trip over
	var root := Node3D.new()
	root.name = name
	root.add_child(body)
	sk.name = "Skel"
	var box := _bounds(body)
	if box.size.y > 0.01:
		body.scale = Vector3.ONE * (height / box.size.y)
	_style(body, ghost, towel)
	return root

## Puts the swimsuit on a loaded figure and only then takes her dress off: if the suit cannot be built, the dress stays.
## With shorts true it adds solid shorts in the given colour and leaves the clothes on.
## With wrap true your own body is redrawn with a linen bathing wrap on it, solid from the neck to just above the knees:
## cloth and skin are one surface, so no skin can show through it, from any side or down the folded neck.
static func wear_swimsuit(root: Node3D, shorts := false, colour := Color(0.357, 0.541, 0.447), wrap := false, style := 0, fit := 1.0, stand := false) -> bool:
	var body: MeshInstance3D = null
	var surface := -1
	var dress := []
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m == null:
				continue
			if "Body_00_SKIN" in m.resource_name:
				body = mi
				surface = s
			elif ("CLOTH" in m.resource_name and not "Bubble" in m.resource_name) or "Tops" in m.resource_name:      # every piece of her own clothes (the web hides /CLOTH/)
				dress.append([mi, s])
	if body == null or body.skin == null:
		push_warning("swimsuit: no body mesh; she keeps her dress")
		return false
	if style >= STYLE_HALTER_SET:
		return _wear_tailored(root, body, surface, dress, colour, style, stand)
	var skel: Skeleton3D = body.get_node(body.skeleton)
	var arm_bind := {}
	var limb := RegEx.create_from_string("UpperArm|LowerArm|Hand|Thumb|Index|Middle|Ring|Little")
	for i in body.skin.get_bind_count():
		var n := String(body.skin.get_bind_name(i))
		if n == "":
			n = skel.get_bone_name(body.skin.get_bind_bone(i))
		arm_bind[i] = limb.search(n) != null
	var a := body.mesh.surface_get_arrays(surface)
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / verts.size()
	var custom := PackedFloat32Array()
	custom.resize(verts.size() * 4)
	for v in verts.size():
		var arm := 0.0
		for k in per:
			if arm_bind.get(bones[v * per + k], false):
				arm += weights[v * per + k]
		custom[v * 4] = verts[v].x
		custom[v * 4 + 1] = verts[v].y
		custom[v * 4 + 2] = verts[v].z
		custom[v * 4 + 3] = arm
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_INDEX]:
		out[k] = a[k]
	out[Mesh.ARRAY_CUSTOM0] = custom
	var flags := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if per == 8:
		flags |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, flags)
	if mesh.get_surface_count() == 0:
		push_warning("swimsuit: could not be built; she keeps her dress")
		return false
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/swimsuit.gdshader")
	mat.set_shader_parameter("shorts", shorts)
	mat.set_shader_parameter("colour", colour)
	mat.set_shader_parameter("wrap", wrap)
	mat.set_shader_parameter("style", style)
	mat.set_shader_parameter("fit", fit)
	var suit := MeshInstance3D.new()
	suit.name = "Wrap" if wrap else ("Shorts" if shorts else ("Towel" if style == 2 else "Swimsuit"))
	suit.mesh = mesh
	suit.skin = body.skin
	suit.material_override = mat
	body.get_parent().add_child(suit)
	suit.transform = body.transform
	suit.skeleton = body.skeleton
	if wrap:
		var under := body.mesh.surface_get_material(surface) as BaseMaterial3D
		if under != null:
			mat.set_shader_parameter("skin", under.albedo_texture)
		body.visible = false
	if shorts or wrap:
		return true
	_remove_dress(dress)
	return true

## Her own clothes go entirely: not drawn, and no shadow from them either (a see-through material still left a dark dress showing)
static func _remove_dress(dress: Array) -> void:
	var gone := ShaderMaterial.new()
	gone.shader = Shader.new()
	gone.set_meta("gone", true)
	gone.shader.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nvoid fragment() { discard; }\n"
	for d in dress:
		var mi: MeshInstance3D = d[0]
		mi.set_surface_override_material(d[1], gone)
		if mi.mesh.get_surface_count() == 1:
			mi.visible = false
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

const STYLE_HALTER_SET := 3      # real tailored cloth (scripts/swim_tailor.gd): a halter top and high-waisted briefs
const STYLE_TANK_SET := 4        # the same briefs with a full tank-style top
const SWIM_DIR := "res://art/swim/"

static func _fabric(tex: String, colour: Color, thread: Color, normal_depth: float, sheen: float, seams: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/swimwear.gdshader")
	m.set_shader_parameter("albedo_tex", load(SWIM_DIR + tex + "_albedo.png"))
	m.set_shader_parameter("normal_tex", load(SWIM_DIR + tex + "_normal.png"))
	m.set_shader_parameter("rough_tex", load(SWIM_DIR + tex + "_rough.png"))
	m.set_shader_parameter("colour", colour)
	m.set_shader_parameter("thread", thread)
	m.set_shader_parameter("normal_depth", normal_depth)
	m.set_shader_parameter("sheen", sheen)
	m.set_shader_parameter("seams", seams)
	return m

## The suit cut by SwimTailor: its own skinned mesh on her body (named "Swimsuit", like the shell it replaces), cloth,
## rolled bindings in a trim colour and a small gilt ring, all PBR. Her dress goes only once the suit has been built.
static func _wear_tailored(root: Node3D, body: MeshInstance3D, surface: int, dress: Array, colour: Color, style: int, stand: bool) -> bool:
	var pose := {}
	if stand and FileAccess.file_exists("res://data/bath_anim.json"):
		# cut her standing, as the bath poses her, not in the seated pose her file holds
		var anim: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/bath_anim.json"))
		var fig: Dictionary = anim.figures.elenwe
		for i in fig.bones.size():
			var q: Array = fig.poses.stand[i]
			pose[fig.bones[i]] = Quaternion(q[0], q[1], q[2], q[3]).normalized()
	var sc := 1.0
	var up: Node = body
	while up != null and up is Node3D:
		sc *= (up as Node3D).scale.y
		up = up.get_parent()
	var top: Callable = SwimPatterns.tank if style == STYLE_TANK_SET else SwimPatterns.halter
	var mesh := SwimTailor.tailor(body, surface, SwimPatterns.two_piece(top, SwimPatterns.brief), {"scale": sc, "thickness": 0.0040, "pipe": 0.0030}, pose)
	if mesh.get_surface_count() == 0:
		push_warning("swimsuit: could not be cut; she keeps her dress")
		return false
	var thread := colour.lerp(Color(0.93, 0.88, 0.78), 0.78)
	mesh.surface_set_material(0, _fabric("knit", colour, thread, 1.0, 0.35, true))
	if mesh.get_surface_count() > 1:
		mesh.surface_set_material(1, _fabric("rib", thread.darkened(0.06), thread, 1.0, 0.25, false))
	if mesh.get_surface_count() > 2:
		var gold := StandardMaterial3D.new()
		gold.albedo_color = Color(0.83, 0.66, 0.33)
		gold.metallic = 1.0
		gold.metallic_specular = 0.6
		gold.roughness = 0.28
		mesh.surface_set_material(2, gold)
	var suit := MeshInstance3D.new()
	suit.name = "Swimsuit"
	suit.mesh = mesh
	suit.skin = body.skin
	body.get_parent().add_child(suit)
	suit.transform = body.transform
	suit.skeleton = body.skeleton
	_remove_dress(dress)
	return true

const HALTER := Color(0.247, 0.361, 0.525)      # Elenwe's slate-blue crossed halter (0x3f5c86 on the web page)
const JUNIPER_SUIT := Color(0.231, 0.455, 0.431)   # deep teal bikini: sits against her pink hair and Elenwe's slate and Wynn's white

## Juniper's bath outfit (design bible row 90): a teal tank-style top and high-waisted briefs, tailored to her body by SwimTailor (the cut
## scales with her own landmarks, so her smaller frame needs no fit factor).
static func wear_juniper_suit(root: Node3D) -> bool:
	if not wear_swimsuit(root, false, JUNIPER_SUIT, false, STYLE_TANK_SET, 1.0, true):
		return false
	bare_skin(root, "res://art/swim/juniper_skin.png")
	return true

## Her body texture has a camisole and stockings painted into it (VRoid). In a swimsuit those would show, so her body is
## drawn with the same texture repainted as bare skin (scripts/make_juniper_skin.py).
static func bare_skin(root: Node3D, path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m is BaseMaterial3D and "Body_00_SKIN" in m.resource_name:
				var bare: BaseMaterial3D = m.duplicate()
				bare.albedo_texture = load(path)
				mi.set_surface_override_material(s, bare)

const TOWEL := Color(0.953, 0.925, 0.878)       # terry white (0xf3ece0)

## Wynn's bath outfit from the web page (wearTowel in lb-figures.js): a white terry bandeau and wrap skirt over her body,
## and a wrapped towel on her head. Her own top and shorts go.
static func wear_towel(root: Node3D) -> bool:
	if not wear_swimsuit(root, false, TOWEL, false, 2):
		return false
	for c in root.find_children("Shorts", "MeshInstance3D", true, false):
		c.visible = false
	var skel := _find_skel(root)
	var head := skel.find_bone("J_Bip_C_Head") if skel != null else -1
	if head < 0:
		return true
	var at := BoneAttachment3D.new()
	at.name = "Turban"
	skel.add_child(at)
	at.bone_idx = head
	var mat := StandardMaterial3D.new()
	mat.albedo_color = TOWEL
	mat.roughness = 1.0
	mat.emission_enabled = true
	mat.emission = Color(0.125, 0.235, 0.267)
	mat.emission_energy_multiplier = 0.35
	var grp := Node3D.new()
	grp.scale = Vector3.ONE * 0.9
	at.add_child(grp)
	var part := func(mesh: Mesh, pos: Vector3, rot: Vector3, scl := Vector3.ONE) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = pos
		mi.basis = Basis.from_euler(rot, EULER_ORDER_XYZ) * Basis.from_scale(scl)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("turban", true)
		grp.add_child(mi)
	var dome := SphereMesh.new()
	dome.radius = 0.14
	dome.height = 0.28
	part.call(dome, Vector3(0, 0.215, -0.01), Vector3.ZERO, Vector3(1.0, 0.62, 1.12))
	part.call(_ring(0.125, 0.024, TAU), Vector3(0, 0.165, 0.005), Vector3(PI / 2 - 0.22, 0, 0))
	for sgn in [-1.0, 1.0]:
		part.call(_ring(0.13, 0.016, PI), Vector3(0, 0.2, -0.01), Vector3(0.5, 0, sgn * 0.55 + PI / 2))
	var tail := SphereMesh.new()
	tail.radius = 0.06
	tail.height = 0.12
	part.call(tail, Vector3(0.075, 0.3, -0.06), Vector3(0, 0, -0.65), Vector3(1.9, 0.75, 1.0))
	return true

# a torus (or an arc of one) in the XY plane, like three.js's TorusGeometry
static func _ring(radius: float, tube: float, arc: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rs := 28
	var ts := 10
	var pt := func(i: int, j: int) -> Vector3:
		var u := arc * i / rs
		var v := TAU * j / ts
		var c := Vector3(cos(u) * radius, sin(u) * radius, 0.0)
		var n := Vector3(cos(v) * cos(u), cos(v) * sin(u), sin(v))
		return c + n * tube
	for i in rs:
		for j in ts:
			var a: Vector3 = pt.call(i, j)
			var b: Vector3 = pt.call(i + 1, j)
			var c: Vector3 = pt.call(i + 1, j + 1)
			var d: Vector3 = pt.call(i, j + 1)
			for tri in [[a, b, c], [a, c, d]]:
				for v in tri:
					st.add_vertex(v)
	st.generate_normals()
	return st.commit()

## Under a dress her body is drawn in to lie a little way beneath the cloth, as if it had been fitted to her: no skin
## can come out through it when she moves. Nothing outside the dress is touched.
static func tuck_under_dress(root: Node3D, gap := 0.014) -> void:
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		var skin_s := -1
		var cloth := PackedVector3Array()
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m != null and "Body_00_SKIN" in m.resource_name:
				skin_s = s
			elif m != null and "Tops" in m.resource_name:
				var ca := mi.mesh.surface_get_arrays(s)
				for i in ca[Mesh.ARRAY_INDEX]:
					cloth.append(ca[Mesh.ARRAY_VERTEX][i])
		if skin_s < 0 or cloth.is_empty() or mi.skin == null:
			continue
		var tri := TriangleMesh.new()
		tri.create_from_faces(cloth)
		var skel: Skeleton3D = mi.get_node(mi.skeleton)
		var all := []
		for s in mi.mesh.get_surface_count():
			all.append(mi.mesh.surface_get_arrays(s))
		var a: Array = all[skin_s]
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / v.size()
		for i in v.size():
			var best := 0
			for k in per:
				if weights[i * per + k] > weights[i * per + best]:
					best = k
			var bind := bones[i * per + best]
			var n := String(mi.skin.get_bind_name(bind))
			var bone := skel.find_bone(n) if n != "" else mi.skin.get_bind_bone(bind)
			while bone >= 0 and not skel.get_bone_name(bone).begins_with("J_Bip"):
				bone = skel.get_bone_parent(bone)
			if bone < 0:
				continue
			var core := skel.get_bone_global_rest(bone).origin
			for k in skel.get_bone_children(bone):
				if skel.get_bone_name(k).begins_with("J_Bip"):
					var q := Geometry3D.get_closest_point_to_segment(v[i], skel.get_bone_global_rest(bone).origin, skel.get_bone_global_rest(k).origin)
					if q.distance_squared_to(v[i]) < core.distance_squared_to(v[i]):
						core = q
			var out := v[i] - core
			var r := out.length()
			if r < 0.005:
				continue
			out /= r
			# where the cloth lies on the way out from the bone: the skin stops short of it
			var hit := tri.intersect_segment(core + out * r * 0.35, v[i] + out * gap)
			if not hit.is_empty():
				v[i] = core + out * clampf(core.distance_to(hit.position) - gap, r * 0.45, r)
		a[Mesh.ARRAY_VERTEX] = v
		var mesh := ArrayMesh.new()
		for s in all.size():
			var eight: bool = all[s][Mesh.ARRAY_BONES].size() == all[s][Mesh.ARRAY_VERTEX].size() * 8
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all[s], [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if eight else 0)
			mesh.surface_set_material(s, mi.mesh.surface_get_material(s))
		var worn := []
		for s in mi.mesh.get_surface_count():
			worn.append(mi.get_surface_override_material(s))
		mi.mesh = mesh
		for s in worn.size():
			mi.set_surface_override_material(s, worn[s])

static func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var r := _find_skel(c)
		if r:
			return r
	return null

static func _bounds(n: Node) -> AABB:
	var b := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		var a := mi.get_aabb()
		if first:
			b = a
			first = false
		else:
			b = b.merge(a)
	return b

static func _style(n: Node, ghost: float, towel: bool) -> void:
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s)
			if m is BaseMaterial3D:
				var bm: BaseMaterial3D = m.duplicate()
				bm.metallic = 0.0
				bm.roughness = 0.5 if "HAIR" in bm.resource_name else (0.95 if "CLOTH" in bm.resource_name else 0.7)
				if ghost > 0.0 and not "Bubble" in bm.resource_name:
					# never see-through: a pale blue tint and a faint light of her own make her the ghost
					bm.albedo_color = Color(bm.albedo_color.r * 0.72, bm.albedo_color.g * 0.9, bm.albedo_color.b, bm.albedo_color.a)
					bm.emission_enabled = true
					bm.emission = Color(0.17, 0.62, 0.82)
					bm.emission_energy_multiplier = 0.14
					if "CLOTH" in bm.resource_name:
						bm.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
				if towel and "Bubble" in bm.resource_name:
					bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					bm.albedo_color.a = 0.0   # Wynn in the bath: no pearl-bubble dress (her cloud of bubbles is an effect, see bath_water.gd)
				elif towel and "Tops" in bm.resource_name:
					bm.albedo_texture = null
					bm.albedo_color = WRAP_COLOUR   # towelling wrap, solid: a colour no skin has, so it always reads as clothing
					bm.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
					bm.roughness = 1.0
				mi.set_surface_override_material(s, bm)
