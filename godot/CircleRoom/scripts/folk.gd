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
			sk.add_child(mi)
			mi.skeleton = NodePath("..")
			mi.owner = null
	head.queue_free()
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
static func wear_swimsuit(root: Node3D, shorts := false, colour := Color(0.357, 0.541, 0.447), wrap := false) -> bool:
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
			elif "Tops" in m.resource_name:
				dress.append([mi, s])
	if body == null or body.skin == null:
		push_warning("swimsuit: no body mesh; she keeps her dress")
		return false
	var skel: Skeleton3D = body.get_node(body.skeleton)
	var arm_bind := {}
	var leg_bind := {}
	var limb := RegEx.create_from_string("UpperArm|LowerArm|Hand|Thumb|Index|Middle|Ring|Little")
	var legs := RegEx.create_from_string("UpperLeg|LowerLeg|Foot|Toe")
	for i in body.skin.get_bind_count():
		var n := String(body.skin.get_bind_name(i))
		if n == "":
			n = skel.get_bone_name(body.skin.get_bind_bone(i))
		arm_bind[i] = limb.search(n) != null
		leg_bind[i] = legs.search(n) != null
	var a := body.mesh.surface_get_arrays(surface)
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / verts.size()
	var custom := PackedFloat32Array()
	custom.resize(verts.size() * 4)
	# how much of each vertex moves with her thighs: the swimsuit's leg openings follow the crease where her legs
	# join, not a height, so the bottoms never reach down onto her thighs when she sits or kneels
	var thigh := PackedFloat32Array()
	thigh.resize(verts.size() * 4)
	for v in verts.size():
		var arm := 0.0
		var leg := 0.0
		for k in per:
			if arm_bind.get(bones[v * per + k], false):
				arm += weights[v * per + k]
			if leg_bind.get(bones[v * per + k], false):
				leg += weights[v * per + k]
		thigh[v * 4] = leg
		custom[v * 4] = verts[v].x
		custom[v * 4 + 1] = verts[v].y
		custom[v * 4 + 2] = verts[v].z
		custom[v * 4 + 3] = arm
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_INDEX]:
		out[k] = a[k]
	out[Mesh.ARRAY_CUSTOM0] = custom
	out[Mesh.ARRAY_CUSTOM1] = thigh
	var flags := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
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
	var suit := MeshInstance3D.new()
	suit.name = "Wrap" if wrap else ("Shorts" if shorts else "Swimsuit")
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
	var gone := StandardMaterial3D.new()
	gone.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gone.albedo_color = Color(1, 1, 1, 0)
	for d in dress:
		var mi: MeshInstance3D = d[0]
		mi.set_surface_override_material(d[1], gone)
	return true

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
