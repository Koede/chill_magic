extends Node
## Daylight and moonlight through a room's windows (castle clock, castle_time.gd). One soft spotlight outside each
## window, pointing in: warm gold at dawn and in the golden hour, white by day, a cold blue moon by night, so a room
## is never dark just because it is night. The light follows the same hour and weather the glass shows (WindowSky), and
## eases toward it so a change of hour or of weather never snaps. At most SHADOWED windows per room throw shadows (the
## mullion-free ones would light the floor under the wall); the rest are dimmer and stay narrow.
## Used by wing.gd (_hall_windows). Check: godot --path . -- --room=<id> --windowlighttest

const WindowSky := preload("res://scripts/window_sky.gd")
const RainyDay := preload("res://scripts/rainy_day.gd")

const SHADOWED := 3
const SUN := 2.6              # light energy at noon
const MOON := 0.7             # and at full night, clear sky
const EASE := 2.5             # per second

var room: Node
var lights := []              # {l: SpotLight3D, k: 0..1 how much of the full energy this window gets, pane: its light goes out with it, or null}
var sun := 0.0                # what the hour asks for now (before easing), for the checks
var moon := 0.0

## list: {at: window centre (room-local), dir: unit vector into the room (room-local), w, h, pane: only for a pane with a solid wall behind it}
func setup(r: Node, list: Array) -> void:
	room = r
	name = "WindowLight"
	list = list.duplicate()
	list.sort_custom(func(a, b): return a.w * a.h > b.w * b.h)
	for i in list.size():
		var e: Dictionary = list[i]
		var s := SpotLight3D.new()
		s.name = "window_light"
		room.add_child(s)
		s.position = e.at - e.dir * 0.9
		s.look_at(room.to_global(e.at + e.dir * 2.6 + Vector3.DOWN * 1.9), Vector3.UP)
		s.spot_range = 9.0
		s.spot_angle = clampf(rad_to_deg(atan2(maxf(e.w, e.h) * 0.5 + 0.5, 1.0)) * 1.4, 22.0, 42.0)
		s.spot_attenuation = 0.7
		s.shadow_enabled = i < SHADOWED and not e.has("pane")
		s.shadow_blur = 1.2
		s.light_energy = 0.0
		s.visible = false
		s.light_specular = 0.2
		lights.append({"l": s, "k": 1.0 if i < SHADOWED and not e.has("pane") else 0.45, "pane": e.get("pane")})
	set_process(not lights.is_empty())
	_step(10.0)      # a room opens at the right light

func _process(dt: float) -> void:
	_step(dt)

func _hour() -> float:
	return float(CastleTime.at(room).get("hour", 12.0))

## what daylight and moonlight the hour asks for: {sun, moon, colour}
static func asks(h: float, raining: bool) -> Dictionary:
	var s: Dictionary = WindowSky.at(h, raining)
	var day: float = s.day
	var gold: float = s.gold
	var sun_ := clampf(day + gold * 0.6, 0.0, 1.0) * (0.45 if raining else 1.0)
	# moon: whatever the sun leaves, strongest in the small hours; cloud hides it
	var dark := (1.0 - clampf(day + gold, 0.0, 1.0))
	var moon_ := dark * (0.45 if raining else 1.0)
	var col := Color(1.0, 0.86, 0.68).lerp(Color(0.92, 0.95, 1.0), clampf(day * 1.4 - 0.2, 0.0, 1.0))
	col = col.lerp(Color(0.55, 0.68, 1.0), dark)
	return {"sun": sun_, "moon": moon_, "energy": SUN * sun_ + MOON * moon_, "colour": col}

func _step(dt: float) -> void:
	var w := asks(_hour(), RainyDay.raining())
	sun = w.sun
	moon = w.moon
	var a := clampf(1.0 - exp(-EASE * dt), 0.0, 1.0)
	for e in lights:
		var l: SpotLight3D = e.l
		l.light_energy = lerpf(l.light_energy, w.energy * e.k, a)
		l.light_color = l.light_color.lerp(w.colour, a)
		l.visible = l.light_energy > 0.01 and (e.pane == null or (is_instance_valid(e.pane) and e.pane.is_visible_in_tree()))
