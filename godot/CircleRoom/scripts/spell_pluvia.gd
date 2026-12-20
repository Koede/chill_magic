extends RefCounted
## Pluvia, come: the rain answers. If the castle's sky is dry, it begins to rain; if it is raining, it eases off. It is the
## castle's one sky (weather.gd), so it holds through every door; a room with a window or a pane shows it at once and the
## others have it when you next look out.

const Weather := preload("res://scripts/weather.gd")
const Fx := preload("res://scripts/spell_fx.gd")
const WET := ["drizzle", "rain", "storm"]

static func cast(room: Node3D, cam: Camera3D) -> Dictionary:
	var now := Weather.kind(room)
	var rain := not now in WET
	var hand := Fx.hand(cam)
	var up := cam.global_position + Vector3(0, 1.6, 0) + (-cam.global_basis.z) * 0.6
	Fx.bead(room, hand, up, Color(0.5, 0.75, 1.0), func():
		if not is_instance_valid(room):
			return
		Weather.set_kind(room, "rain" if rain else "clear")
		room.say("Somewhere above the castle, the rain begins." if rain else "The rain thins, and the sky lets go of it.", 3.0))
	var Journal = preload("res://scripts/journal.gd")
	Journal.add(room, str(room.data.id), "spell:pluvia", str(preload("res://scripts/spells.gd").defs().pluvia.journal), "magic")
	return {"hit": up, "found": true, "rain": rain}
