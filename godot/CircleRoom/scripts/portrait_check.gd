extends "res://scripts/check_base.gd"
## --portraitlifetest in the Portrait Hall: the paintings breathe, murmur when you stop at one (once, then a rest), the
## hints leave in cozy mode, and one slips out of its frame and comes back.
## godot --headless --path . res://scenes/wings/portrait-hall.tscn -- --portraitlifetest

var dress: Node
var life: Node
var room: Node

func _ready() -> void:
	dress = get_parent()
	room = dress.room
	await wait(1.5)
	life = dress.life
	ok("the paintings are awake", life != null and life.frames.size() == 5, life.frames.size() if life != null else -1)
	if life == null:
		done("portrait life")
		return
	var talk: Dictionary = life.TALK
	var every := true
	for f in life.frames:
		every = every and talk.has(f.id) and not talk[f.id].murmurs.is_empty()
	ok("each has something to murmur", every)
	# stop at the astronomer
	var heard := []
	life.spoke.connect(func(id, t): heard.append([id, t]))
	life.frames[2].say_t = 0.0
	room.player.pos.x = life.frames[2].x
	await wait(0.6)
	ok("the astronomer murmurs when you stop at it", heard.size() == 1 and heard[0][0] == "astronomer", heard)
	ok("the line reaches the screen", room.toast_box.visible and room.toast.text.contains("["), room.toast.text)
	await wait(1.0)
	ok("and then rests", heard.size() == 1, heard.size())
	# breathing: the canvas is not perfectly still
	var c: MeshInstance3D = life.frames[2].canvas
	var a: Vector3 = c.scale
	await wait(1.0)
	ok("it breathes", not a.is_equal_approx(c.scale), [a, c.scale])
	# cozy mode leaves the hints out
	Settings.values["cozy_mode"] = true
	var cook: Dictionary = life.frames[1]
	var leaked := 0
	for i in 60:
		cook.say_t = 0.0
		if life._line(cook) in talk.cook.hints:
			leaked += 1
	ok("cozy mode: no hints", leaked == 0, leaked)
	Settings.values["cozy_mode"] = false
	var hinted := 0
	for i in 200:
		if life._line(cook) in talk.cook.hints:
			hinted += 1
	ok("otherwise the cook sometimes drops one", hinted > 0, hinted)
	# a visit
	room.player.pos.x = 15.0
	life._go_visiting()
	var gone: Array = life.frames.filter(func(f): return f.away > 0.0)
	ok("one slips out of its frame", gone.size() == 1 and not gone[0].canvas.visible and gone[0].id != "cat", gone.map(func(f): return f.id))
	gone[0].away = 0.1
	await wait(0.5)
	ok("and comes back", gone[0].canvas.visible and gone[0].away == 0.0)
	var all_back := true
	for f in life.frames:
		all_back = all_back and f.canvas.visible
	ok("every frame is full again", all_back)
	done("portrait life")
