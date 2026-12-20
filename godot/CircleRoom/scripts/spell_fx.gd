extends RefCounted
## What every spell shares: a bead of light that leaves your hand and crosses to where the spell lands.

const FLIGHT := 0.45          # seconds for the bead to cross

## where your hand is, a little in front and to the right of your eye
static func hand(cam: Camera3D) -> Vector3:
	return cam.global_position + (-cam.global_basis.z) * 0.5 + cam.global_basis.x * 0.18 - cam.global_basis.y * 0.2

## a bead of `col` from `a` to `b` along a lifted curve; `then` (may be empty) is called where it lands
static func bead(room: Node3D, a: Vector3, b: Vector3, col: Color, then: Callable) -> void:
	var bead := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.018
	m.height = 0.036
	m.radial_segments = 10
	m.rings = 5
	bead.mesh = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col.lerp(Color.WHITE, 0.45)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 4.0
	bead.material_override = mat
	bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(bead)
	bead.global_position = a
	var glow := OmniLight3D.new()
	glow.light_color = col
	glow.light_energy = 0.5
	glow.omni_range = 1.2
	glow.shadow_enabled = false
	bead.add_child(glow)
	var lift := Vector3(0, 0.18 + a.distance_to(b) * 0.08, 0)
	var tw := room.create_tween()
	tw.tween_method(func(t: float):
		if not is_instance_valid(bead):
			return
		bead.global_position = a.lerp(b, t) + lift * sin(t * PI)
		bead.scale = Vector3.ONE * (1.0 + 0.5 * sin(t * PI)), 0.0, 1.0, FLIGHT).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		if is_instance_valid(bead):
			bead.queue_free()
		if then.is_valid():
			then.call())
