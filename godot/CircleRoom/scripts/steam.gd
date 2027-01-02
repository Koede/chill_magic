extends Node3D
## Steam off the kettle, the teapot and the cups, using the web room's numbers (web/bedroom/playable.html, "steam").
## Positions are in data/circle_steam.json (scripts/godot/export_anim.py).

var room
var tea := []

func setup(r) -> void:
	room = r
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/circle_steam.json"))
	for w in data.wisps:
		var p := _wisp(w)
		if w.k == "tea":
			tea.append(p)

func _wisp(w: Dictionary) -> GPUParticles3D:
	var life: float = 1.0 / float(w.rate)
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = rad_to_deg(atan(float(w.wide) / float(w.rise)))
	pm.initial_velocity_min = float(w.rise) / life * 0.85
	pm.initial_velocity_max = float(w.rise) / life * 1.15
	pm.gravity = Vector3.ZERO
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.angular_velocity_min = -20.0
	pm.angular_velocity_max = 20.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.03
	pm.turbulence_influence_min = 0.02
	pm.turbulence_influence_max = 0.05
	# each wisp widens from 0.3 to 1.8 of its size and fades in and out
	var grow := Curve.new()
	grow.max_value = 2.0
	grow.add_point(Vector2(0.0, 0.3))
	grow.add_point(Vector2(1.0, 1.8))
	var gt := CurveTexture.new()
	gt.curve = grow
	pm.scale_curve = gt
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.0))
	ramp.set_color(1, Color(1, 1, 1, 0.0))
	ramp.add_point(0.3, Color(1, 1, 1, 1.0))
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	var q := QuadMesh.new()
	q.size = Vector2.ONE * float(w.size) * 1.5
	q.material = Soft.puff(Color(0.9, 0.92, 0.95, 0.6), 0.9, 0.05, 0.03)
	var p := GPUParticles3D.new()
	p.process_material = pm
	p.draw_pass_1 = q
	p.amount = int(w.n) * 2
	p.lifetime = life
	p.preprocess = life
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(w.pos[0], w.pos[1], w.pos[2])
	add_child(p)
	return p

func _process(_dt: float) -> void:
	if room == null or not room.parts.has("tea"):
		return
	var on: bool = room.parts.tea.t > 0.9
	for p in tea:
		p.emitting = on
