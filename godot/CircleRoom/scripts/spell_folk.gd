extends RefCounted
## What the castle's people do when you cast near them (data/spell_reactions.json): a soft glow of the spell's colour round
## them and a line. It is always playful and harmless. The first two casts at someone in a day delight them; from the
## third they are mildly annoyed (an eye-roll, a "please, dear"), never hurt, and it is all forgiven the next day.

const Fx := preload("res://scripts/spell_fx.gd")
const Spells := preload("res://scripts/spells.gd")
const DATA := "res://data/spell_reactions.json"
const REACH := 4.5
const CONE := 0.8             # radians either side of where you look (about 45 degrees)

static var _data := {}
static var tally := {}        # resident id -> {day, n}: casts at them today (this run of the game)

static func data() -> Dictionary:
	if _data.is_empty():
		var m = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		_data = m if m is Dictionary else {}
	return _data

static func _day(room: Node) -> int:
	var clock = room.get_tree().root.get_node_or_null("CastleTime")
	return int(clock.at(room).get("day", 0)) if clock != null else 0

## the resident nearest the middle of your view, if one is near: {id, node, name}
static func pick(room: Node3D, cam: Camera3D) -> Dictionary:
	var folk = room.get_node_or_null("Residents")
	if folk == null or folk.people.is_empty():
		return {}
	var from := cam.global_position
	var fwd := -cam.global_basis.z
	var best := {}
	var best_score := INF
	for id in folk.people:
		var p: Node3D = folk.people[id]
		if not is_instance_valid(p) or not p.is_visible_in_tree():
			continue
		var to := p.global_position + Vector3(0, 1.2, 0) - from
		var d := to.length()
		if d > REACH or d < 0.3:
			continue
		var ang := fwd.angle_to(to / d)
		if ang > CONE:
			continue
		var score := ang * 3.0 + d * 0.2
		if score < best_score:
			best_score = score
			best = {"id": str(id), "node": p, "name": _name(folk, str(id))}
	return best

static func _name(folk, id: String) -> String:
	for rec in folk.all:
		if str(rec.get("id", "")) == id and rec.get("name") != null:
			return str(rec.name).get_slice(" ", 0)
	return id.capitalize()

## how this cast is taken: "delight" or "annoyed", counting it
static func mood(room: Node, id: String) -> String:
	var day := _day(room)
	var t: Dictionary = tally.get(id, {"day": day, "n": 0})
	if int(t.day) != day:
		t = {"day": day, "n": 0}
	t.n += 1
	tally[id] = t
	return "delight" if int(t.n) <= int(data().get("limit", 2)) else "annoyed"

static func line(kind: String, id: String) -> String:
	var all: Dictionary = data()[kind]
	var list: Array = all.get(id, all.default)
	return str(list[randi() % list.size()])

static func react(room: Node3D, cam: Camera3D, spell: String) -> void:
	var who := pick(room, cam)
	if who.is_empty():
		return
	var kind := mood(room, who.id)
	var col := Spells.colour(spell)
	var p: Node3D = who.node
	room.get_tree().create_timer(0.8).timeout.connect(func():
		if not is_instance_valid(p) or not is_instance_valid(room):
			return
		var glow := OmniLight3D.new()
		glow.light_color = col
		glow.light_energy = 0.0
		glow.omni_range = 2.2
		glow.shadow_enabled = false
		room.add_child(glow)
		glow.global_position = p.global_position + Vector3(0, 1.3, 0)
		var tw := room.create_tween()
		tw.tween_property(glow, "light_energy", 0.7 if kind == "delight" else 0.25, 0.3)
		tw.tween_property(glow, "light_energy", 0.0, 1.4)
		tw.tween_callback(glow.queue_free)
		if kind == "delight":
			# two threads wind up round them from the knees and part over their head, shedding sparks
			var from := p.global_position
			for k in 2:
				Fx.Ribbon.run(room, func(s: float) -> Vector3:
					var w := s * 7.0 + k * PI
					var r := 0.42 * (1.0 - 0.35 * s / 1.1)
					return from + Vector3(cos(w) * r, 0.4 + 1.35 * s / 1.1, sin(w) * r), 1.1, col, 0.014, 0.5)
			Fx.burst(room, from + Vector3(0, 1.3, 0), col, 26, 1.6, 0.35, 0.25, 0.06)
			Fx.ring(room, from + Vector3(0, 0.04, 0), col, 0.7, 0.9, true, 1, 0.6)
		else:      # a few dull sparks that only fall
			Fx.burst(room, p.global_position + Vector3(0, 1.7, 0), col.lerp(Color(0.4, 0.4, 0.5), 0.6), 9, 0.9, 0.12, 0.2, -0.9)
		room.speak_line(who.name, line(kind, who.id)))
