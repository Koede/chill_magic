extends "res://scripts/check_base.gd"
## --windowlighttest, from a wing with windows: the daylight and moonlight through them (window_light.gd) follow the
## castle clock: white and strong by noon, golden at dusk, a cold blue moon at night, dimmer in rain, and an hour that
## jumps eases in rather than snapping.
##   godot --headless --path . res://scenes/wings/<room>.tscn -- --windowlighttest

const RainyDay := preload("res://scripts/rainy_day.gd")

var room: Node
var wl: Node

func _ready() -> void:
	room = get_parent()
	await frames(10)
	wl = room.get_node_or_null("WindowLight")
	ok("the room's windows let the hour in", wl != null and wl.lights.size() > 0, [room.id, wl.lights.size() if wl else 0])
	if wl == null or wl.lights.is_empty():
		done("WINDOWLIGHT")
		return
	var c: Dictionary = CastleTime.at(self)
	c.run = false
	var top: Light3D = wl.lights[0].l
	await _at(13.0)
	var noon := top.light_energy
	ok("at noon the window is bright and white", noon > 1.0 and top.light_color.b > 0.8 and (top.shadow_enabled or wl.lights[0].pane != null), [noon, top.light_color])
	await _at(2.0)
	var night := top.light_energy
	ok("at night there is moonlight, cold and blue", night > 0.15 and night < noon * 0.5 and top.light_color.b > top.light_color.r + 0.2, [night, top.light_color])
	await _at(18.4)
	ok("at the golden hour the light is warm", top.light_color.r > top.light_color.b + 0.05 and top.light_energy > 0.5, [top.light_energy, top.light_color])
	# dusk to night runs down smoothly: never up, never a jump
	var last := 9.0
	var worst := 0.0
	var rises := 0
	var h := 17.0
	while h < 22.0:
		c.hour = h
		wl._step(10.0)
		var e: float = top.light_energy
		if e > last + 0.001:
			rises += 1
		worst = maxf(worst, last - e if last < 9.0 else 0.0)
		last = e
		h += 0.1
	ok("dusk fades in steadily (no rises, no jumps)", rises == 0 and worst < 0.14 * wl.SUN, [rises, worst])
	# a jump of the clock eases in over a second or two
	c.hour = 13.0
	wl._step(10.0)
	c.hour = 2.0
	wl._step(0.1)
	var just := top.light_energy
	wl._step(3.0)
	ok("a change of hour eases in", just > night + 0.3 and absf(top.light_energy - night) < 0.1, [just, top.light_energy, night])
	# rain dims it
	await _at(13.0)
	RainyDay.set_raining(true)
	wl._step(10.0)
	var wet := top.light_energy
	RainyDay.set_raining(false)
	ok("rain dims the daylight", wet < noon * 0.6, [wet, noon])
	c.run = true
	done("WINDOWLIGHT")

func _at(h: float) -> void:
	CastleTime.at(self).hour = h
	wl._step(10.0)
	await frames(2)
