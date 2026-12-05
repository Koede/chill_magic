extends Node
## Every wing room: surfaces that will draw flat black: a very dark albedo, or fully metal (metal with little around it
## to reflect draws black). Prints the biggest per room (FWI-223's cause, found again).
##   godot --headless --path . res://scenes/wings/<room>.tscn -- --wingdarktest --room=<room>

func _ready() -> void:
	var room = get_parent()
	await get_tree().create_timer(3.0).timeout
	var rows := []
	for n in room.nodes:
		var node = room.nodes[n]
		if not node is MeshInstance3D or node.mesh == null or not node.is_visible_in_tree():
			continue
		for i in node.mesh.get_surface_count():
			var m = node.get_surface_override_material(i)
			if m == null:
				m = node.mesh.surface_get_material(i)
			if not m is BaseMaterial3D:
				continue
			var b := m as BaseMaterial3D
			if b.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or b.emission_enabled or b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			var c := b.albedo_color
			if b.albedo_texture != null:
				var img := b.albedo_texture.get_image()
				if img != null:
					if img.is_compressed():
						img.decompress()
					img.resize(1, 1, Image.INTERPOLATE_LANCZOS)
					c = c * img.get_pixel(0, 0)
			var lum := c.r * 0.3 + c.g * 0.6 + c.b * 0.1
			var area := 0.0
			var s: Vector3 = node.mesh.get_aabb().size * node.global_transform.basis.get_scale()
			area = maxf(s.x * s.y, maxf(s.y * s.z, s.x * s.z))
			var why := ""
			if lum < 0.035 and b.metallic < 0.5:
				why = "dark %.3f" % lum
			elif b.metallic > 0.9 and b.metallic_texture == null:
				why = "all metal %.2f" % b.metallic
			elif b.metallic > 0.9 and lum < 0.2:
				why = "metal texture, dark %.2f" % lum
			if why != "" and area > 0.04:
				rows.append([area, "%s %s [%s] %s at (%.1f, %.1f, %.1f) %.2f m2" % [n, m.resource_name, why, node.name, node.global_position.x, node.global_position.y, node.global_position.z, area]])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	for r in rows.slice(0, 14):
		print("DARK %s: %s" % [room.id, r[1]])
	print("DARK DONE %s: %d surfaces" % [room.id, rows.size()])
	get_tree().quit()
