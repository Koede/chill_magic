class_name Folk
extends RefCounted
## Joins a head glb and a body glb onto one skeleton (what web/shared/folk/folk.js does), scales to a height, optional ghost alpha.
## Files come from scripts/godot/extract_folk.py. Returns a Node3D whose child "Skel" is the Skeleton3D, or null if the files are missing.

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
					bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					bm.albedo_color.a = ghost
				if towel and "Bubble" in bm.resource_name:
					bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					bm.albedo_color.a = 0.0   # Wynn in the bath: no pearl-bubble dress (her cloud of bubbles is an effect, see bath_water.gd)
				elif towel and "Tops" in bm.resource_name:
					bm.albedo_texture = null
					bm.albedo_color = Color(0.945, 0.91, 0.84, bm.albedo_color.a)   # plain towelling wrap
					bm.roughness = 1.0
				mi.set_surface_override_material(s, bm)
