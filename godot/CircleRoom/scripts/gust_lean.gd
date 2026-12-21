extends Node
## The bow of the flames in a gust (spell_gust.gd): every candle and lamp dips and rises again over about a second. It runs
## after the room and the castle's rhythm have written their lights each frame (the same pattern as the weather's gusts in
## weather_room.gd): what it left last frame is given back first, unless the room has set the light afresh since.

const DIP := 0.55            # how much of its light a lamp keeps at the bottom of the bow
const BOW := 0.25
const RISE := 1.1

var lamps: Array = []
var left := {}               # light -> [what it had, what this left it at]
var t := 0.0

func _ready() -> void:
	process_priority = 300

func _process(dt: float) -> void:
	for l in left.keys():
		if is_instance_valid(l) and is_equal_approx(l.light_energy, left[l][1]):
			l.light_energy = left[l][0]
	left.clear()
	t += dt
	if t >= BOW + RISE:
		queue_free()
		return
	var k := lerpf(1.0, DIP, sin(t / BOW * PI / 2.0)) if t < BOW else lerpf(DIP, 1.0, sin((t - BOW) / RISE * PI / 2.0))
	for l in lamps:
		if is_instance_valid(l) and l.visible:
			var was: float = l.light_energy
			l.light_energy = was * k
			left[l] = [was, l.light_energy]

func _exit_tree() -> void:
	for l in left.keys():
		if is_instance_valid(l) and is_equal_approx(l.light_energy, left[l][1]):
			l.light_energy = left[l][0]
