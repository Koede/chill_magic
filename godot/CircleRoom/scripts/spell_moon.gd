extends RefCounted
## Moonlight (Luna, still): the room goes silver for a while, a cool soft light from nowhere in particular and a few
## slow motes in it, as if the moon were at the window. It fades on its own. It does not turn the day to night; it is
## only a mood, and it can be drawn again to renew it.

const Fx := preload("res://scripts/spell_fx.gd")
const HOLD := 12.0
const CARD := Vector2(1.8, 2.9)      # metres of air the moon and its light are drawn on

static func cast(room: Node3D, cam: Camera3D) -> Dictionary:
	var col := Color(0.75, 0.85, 1.0)
	var ahead := -cam.global_basis.z
	ahead = Vector3(ahead.x, 0, ahead.z).normalized()
	var at := Fx.reach(cam, cam.global_position + ahead * 2.4 + Vector3(0, 0.3, 0), 0.45)
	Fx.bead(room, Fx.hand(cam), at, col, func():
		if not is_instance_valid(room):
			return
		var old = room.get_node_or_null("Moonlight")
		if old != null:
			old.free()
		# the lamps hush, so the silver can be seen; they come back as it goes
		var was_hush = room.get_node_or_null("MoonHush")
		if was_hush != null:
			was_hush.free()
		var hush := preload("res://scripts/gust_lean.gd").new()
		hush.name = "MoonHush"
		hush.dip = 0.3
		hush.bow = 1.6
		hush.hold = HOLD
		hush.rise = 3.0
		for lamp in room.lights.values():
			if lamp is OmniLight3D and is_instance_valid(lamp) and lamp.visible and lamp.omni_range < 9.0:
				hush.lamps.append(lamp)
		room.add_child(hush)
		var root := Node3D.new()
		root.name = "Moonlight"
		room.add_child(root)
		root.global_position = at
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = 0.0
		l.omni_range = 8.0
		l.omni_attenuation = 0.8
		l.shadow_enabled = false
		root.add_child(l)
		# silver dust sinking through the shafts
		var dust := Fx.motes(Color(0.7, 0.82, 1.0), 60, 5.0, 1.1)
		dust.scale_amount_max = 0.7
		dust.initial_velocity_max = 0.06
		dust.gravity = Vector3(0, -0.035, 0)
		dust.position.y = -0.6
		root.add_child(dust)
		var card := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = CARD
		card.mesh = q
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var look := ShaderMaterial.new()
		look.shader = preload("res://shaders/magic_moon.gdshader")
		look.set_shader_parameter("tint", col)
		look.set_shader_parameter("card", CARD)
		look.set_shader_parameter("power", 0.0)
		card.material_override = look
		card.position.y = -(CARD.y - CARD.x) * 0.5      # the moon itself hangs where the light is
		root.add_child(card)
		var tw := room.create_tween()
		tw.tween_property(l, "light_energy", 1.6, 1.2).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(look, "shader_parameter/power", 1.0, 1.6).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(HOLD)
		tw.tween_callback(func(): dust.emitting = false)
		tw.tween_property(l, "light_energy", 0.0, 3.0).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(look, "shader_parameter/power", 0.0, 2.6).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(root.queue_free)
		room.say("The room goes silver, as if the moon were at the window.", 4.0), 0.6)
	preload("res://scripts/journal.gd").add(room, str(room.data.id), "spell:moonlight", str(preload("res://scripts/spells.gd").defs().moonlight.journal), "magic")
	return {"hit": at, "found": true}
