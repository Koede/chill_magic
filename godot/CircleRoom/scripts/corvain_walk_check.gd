extends "res://scripts/check_base.gd"
## The walk castle gate, forest path, Corvain courtyard, and the people and small things in Corvain, headless:
##   godot --headless --path . res://scenes/corvain_walk_check.tscn
## (the forest's own end of the walk, the arch and the arrival back up, is in forest_check.gd: scenes/forest.tscn -- --foresttest)
## Checks what the map says (doors both ways, nothing else leads to Corvain), then opens Corvain and looks at who is there.

const Castle := preload("res://scripts/castle.gd")

func _ready() -> void:
	_go()

func _go() -> void:
	await frames(2)
	# --- the doors
	ok("castle gate leads into the forest", Castle.door("founders-court/gate").get("to", "") == "forest/gate")
	ok("the forest's gate leads back to the castle", Castle.door("forest/gate").get("to", "") == "founders-court/gate")
	ok("the forest's far arch leads into Corvain", Castle.door("forest/corvain").get("to", "") == "corvain/gate")
	ok("Corvain's gate leads up the forest path", Castle.door("corvain/gate").get("to", "") == "forest/corvain")
	var into := []
	for id in Castle.layout().rooms:
		for k in Castle.room(id).get("doors", {}):
			if str(Castle.room(id).doors[k].get("to", "")).begins_with("corvain/"):
				into.append(id + "/" + k)
	ok("the forest is the only way in", into == ["forest/corvain"], into)
	ok("the sea terrace has no village gate any more", not Castle.room("sea-terrace").get("doors", {}).has("village"))
	ok("both ends are live rooms with scenes", Castle.room("forest").get("live", false) and Castle.room("corvain").get("live", false)
		and ResourceLoader.exists(Castle.room("forest").scene) and ResourceLoader.exists(Castle.room("corvain").scene))
	# --- Corvain, opened
	var cam := Camera3D.new()
	var wing: Node3D = load(Castle.room("corvain").scene).instantiate()
	add_child(wing)
	wing.add_child(cam)
	cam.global_position = Vector3(50, 24, 20)      # up at the gate: far from everyone
	cam.current = true
	await frames(20)
	var folk: Node = wing.get("folk") if wing.get("extra") == null else wing.extra.folk
	ok("the room builds its people", folk != null)
	if folk == null:
		done("corvain walk")
		return
	var crowd = folk.crowd
	var live: int = crowd.villagers.size()
	ok("15 to 25 villagers on their rounds", live >= 15 and live <= 25, live)
	ok("the twelve speakers of the six talks are there, named villager_<id>", folk.speakers.size() == 12 and folk.speakers.keys().all(func(k): return wing.find_child("villager_" + k, true, false) != null), folk.speakers.keys())
	ok("all together under the live cap (frame rate)", live + folk.speakers.size() <= crowd.MAX_LIVE, live + folk.speakers.size())
	var talks_ok := true
	for t in folk.Life.talks():
		for w in t.who:
			var v: Node3D = folk.speakers[w[0]]
			var m := wing.find_child("socket_" + str(t.socket), true, false) as Node3D
			if m == null or v.position.distance_to(m.position) > 1.2:
				talks_ok = false
	ok("each talk's speakers stand at its socket", talks_ok)
	ok("the crowd has sockets to browse, sit, chat and go home to", ["browse", "sit", "chat", "home"].all(func(k): return folk.sock.get(k, []).size() >= 4), folk.sock.keys())
	# nobody in the courtyard's view cone, at any hour; each is where its schedule says
	var in_cone := 0
	var seen_hours := {}
	for h in [6, 9, 12, 15, 18, 21, 3]:
		CastleTime.hour_changed.emit(h)
		for v in crowd.villagers:
			if v.visible and folk.in_cone(v.position):
				in_cone += 1
			seen_hours[h] = int(seen_hours.get(h, 0)) + (1 if v.visible else 0)
	ok("nobody stands in the courtyard view cone, at any hour", in_cone == 0, in_cone)
	ok("the day has people out and the dead of night has fewer", int(seen_hours[12]) > int(seen_hours[3]), seen_hours)
	var jumped := true
	for v in crowd.villagers:
		var idle = crowd.idle_of(v)
		if not idle.queue.is_empty():
			jumped = false      # nothing is left walking across a level in the dark: moves far from the camera are jumps
	ok("far moves are jumps, not walks through houses", jumped)
	# --- the interactables: every thing registered, one reachable with a prompt and used
	var hands = folk.hands
	var cv := 0
	for t in hands.list:
		if str(t.id).begins_with("cv_") and not str(t.id).begins_with("cv_join_"):
			cv += 1
	ok("the 18 interactables are registered with the wing's hands", cv == 18, cv)
	ok("the 6 talks can be stepped into", hands.list.filter(func(t): return str(t.id).begins_with("cv_join_")).size() == 6)
	var tried := 0
	for t in hands.list:
		if str(t.id).begins_with("cv_") and not str(t.id).begins_with("cv_join_"):
			var p: Vector3 = t.pos.call()
			if p == Vector3.INF:
				continue
			var eye := p + Vector3(0, 0.0, 1.2)
			var i: int = hands.pick(eye, (p - eye).normalized())
			if i >= 0 and hands.list[i].id == t.id:
				tried += 1
	ok("most of them can be faced and offered (the rest wait for their hour or rain)", tried >= 8, tried)
	var vil: Dictionary = {}
	for t in hands.list:
		if str(t.id).begins_with("vil_"):
			vil = t
			break
	ok("a villager can be listened to", not vil.is_empty() and str(vil.label.call()).begins_with("listen to"))
	wing.queue_free()
	await frames(2)
	done("corvain walk")
