extends Node
## A lamp that gives no light throws no shadows either (29 Dec 2026). The engine draws the room again for every lamp whose
## shadows are on, six times over for a hanging one, whether it is lit or not: by day three unlit lamps were most of what a
## room of the castle cost to draw. This watches the lamps of the scene it is put in and puts their shadows out and back
## with their light. Nothing you can see changes. `--darklamps=0` leaves them be.

const Slot := preload("res://scripts/slot.gd")

var room: Node
var least := 0.004         # below this a lamp counts as out
var lamps := []
var wait := 1.0
var scans := 0

static func watch(r: Node, least_ := 0.004) -> void:
	if Slot.has(r, "--darklamps=0"):
		return
	var n: Node = load("res://scripts/dark_lamps.gd").new()
	n.name = "DarkLamps"
	n.room = r
	n.least = least_
	r.add_child(n)

func _process(dt: float) -> void:
	wait -= dt
	if wait > 0.0:
		return
	wait = 0.2
	if scans in [0, 20, 60]:      # as the room stands, and twice more for what is added late
		lamps = room.find_children("*", "OmniLight3D", true, false) + room.find_children("*", "SpotLight3D", true, false)
	scans += 1
	for l in lamps:
		if not is_instance_valid(l):
			continue
		var out: bool = l.light_energy < least
		if out and l.shadow_enabled:
			l.shadow_enabled = false
			l.set_meta("dark", true)
		elif not out and l.has_meta("dark"):
			l.shadow_enabled = true
			l.remove_meta("dark")
