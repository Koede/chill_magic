extends Node
## The bow of the flames in a gust (spell_gust.gd): every candle and lamp dips and rises again over about a second. It runs
## after the room and the castle's rhythm have written their lights each frame (the same pattern as the weather's gusts in
## weather_room.gd): what it left last frame is given back first, unless the room has set the light afresh since. The
## giving back is done by a small node that runs before everything else: rhythm.gd takes any light it did not write itself
## as the room's new wish, so a bow it could see would sink in a little deeper every frame until the lamp was out.

const DIP := 0.55            # how much of its light a lamp keeps at the bottom of the bow
const BOW := 0.25
const RISE := 1.1

var lamps: Array = []
var dip := DIP               # a deeper, longer bow is the hush of moonlight (spell_moon.gd)
var bow := BOW
var hold := 0.0
var rise := RISE
var left := {}               # light -> [what it had, what this left it at]
var t := 0.0

func _ready() -> void:
	process_priority = 300
	var first := Back.new()
	first.process_priority = -300
	first.lean = self
	add_child(first)

class Back extends Node:
	var lean: Node
	func _process(_dt: float) -> void:
		lean.give_back()

func give_back() -> void:
	for l in left.keys():
		if is_instance_valid(l) and is_equal_approx(l.light_energy, left[l][1]):
			l.light_energy = left[l][0]
	left.clear()

func _process(dt: float) -> void:
	t += dt
	if t >= bow + hold + rise:
		queue_free()
		return
	var k := lerpf(1.0, dip, sin(t / bow * PI / 2.0)) if t < bow else lerpf(dip, 1.0, sin(maxf(0.0, t - bow - hold) / rise * PI / 2.0))
	for l in lamps:
		if is_instance_valid(l) and l.visible:
			var was: float = l.light_energy
			l.light_energy = was * k
			left[l] = [was, l.light_energy]
			l.set_meta("leaned", was)      # what it truly has, for a spell that answers to it meanwhile (spell_luma.gd)

func _exit_tree() -> void:
	for l in lamps:
		if is_instance_valid(l) and l.has_meta("leaned"):
			l.remove_meta("leaned")
	give_back()
