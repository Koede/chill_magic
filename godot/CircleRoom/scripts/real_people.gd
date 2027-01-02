extends RefCounted
## The photoreal residents (scripts/godot/make_person.py): what a glb cannot say about their materials. Light goes a little way
## into skin, hair shines along its strands, eyes are wet. A resident without these materials is left alone.

static func finish(who: Node3D) -> void:
	for n in who.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for s in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
			var m := mi.mesh.surface_get_material(s) as StandardMaterial3D
			if m == null or m.has_meta("real"):
				continue
			match m.resource_name:
				"Face_SKIN":
					m.subsurf_scatter_enabled = true
					m.subsurf_scatter_skin_mode = true
					m.subsurf_scatter_strength = 0.3
				"Hair_HAIR":
					m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
					m.anisotropy_enabled = true
					m.anisotropy = -0.6
					m.backlight_enabled = true
					m.backlight = Color(0.16, 0.15, 0.14)
				"Eye_EYE":
					m.clearcoat_enabled = true
					m.clearcoat_roughness = 0.03
				_:
					continue
			m.set_meta("real", true)
