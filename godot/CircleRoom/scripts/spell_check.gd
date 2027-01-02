extends "res://scripts/check_base.gd"
## Casting by tracing (spell_trace.gd, spells.gd, spell_cast.gd, spell_luma.gd): a rough flame is read as Luma, nothing
## else is, and the cast end to end lights an unlit lamp you face. Headless:
##   godot --headless --path . res://scenes/wings/candle-alcove.tscn -- --spelltest --room=candle-alcove

const Trace := preload("res://scripts/spell_trace.gd")
const Spells := preload("res://scripts/spells.gd")
const Luma := preload("res://scripts/spell_luma.gd")

var rng := RandomNumberGenerator.new()

func _sigil(id: String) -> Array:
	var pts := []
	for q in Spells.defs()[id].sigil:
		pts.append(Vector2(q[0], q[1]))
	return pts

func _flame() -> Array:
	return _sigil("luma")

## the flame as a hand might draw it: `size` pixels tall, turned, shifted, shaky by `shake` of its size
func _drawn(shape: Array, size: float, turn: float, shake: float, reverse := false, start := 0) -> Array:
	var p := Trace.resample(shape, 70)
	if shape.size() > 0 and (shape[0] as Vector2).distance_to(shape[shape.size() - 1]) < 0.02:      # a closed shape may be started anywhere
		p = p.slice(start) + p.slice(1, start + 1)
	if reverse:
		p.reverse()
	var out := []
	var mid := Vector2(0.5, 0.5)
	if shape.size() > 0:
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for q in shape:
			lo = lo.min(q)
			hi = hi.max(q)
		mid = (lo + hi) / 2.0
	for q in p:
		var v: Vector2 = ((q as Vector2) - mid) * size
		v = v.rotated(turn) + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * shake * size
		out.append(v + Vector2(640, 400))
	return out

func _ready() -> void:
	await frames(2)
	rng.seed = 7
	Spells.file = "user://spell_check_none.json"      # no save of its own: the first day
	Spells.reset()
	ok("only Luma is known on the first day", Spells.knows(self, "luma") and Spells.known.size() == 1, Spells.known)
	await _sources(get_parent())
	for id in Spells.defs():
		Spells.learn(self, id)
	var sig := Spells.sigils(self)
	ok("every spell is known once taught", sig.size() == Spells.defs().size(), sig.keys())
	ok("a spell nobody has taught is not learned", not Spells.learn(self, "nothing"))
	# --- forgiving
	var worst := 0.0
	var fails := []
	for t in 40:
		var turn := rng.randf_range(-0.3, 0.3)      # about 17 degrees either way
		var size := rng.randf_range(120.0, 520.0)
		var got := Trace.best(_drawn(_flame(), size, turn, 0.04, t % 3 == 1, rng.randi() % 60), sig)
		if got.id != "luma":
			fails.append([t, snappedf(got.d, 0.001)])
		else:
			worst = maxf(worst, got.d)
	ok("a rough flame, any size, a little askew, either way round, from any start, always casts Luma", fails.is_empty(), fails.slice(0, 4))
	print("  worst accepted distance %.3f (limit %.2f)" % [worst, Trace.LIMIT])
	var ex := Trace.best(_drawn(_flame(), 300.0, 0.0, 0.0), sig)
	ok("the sigil exactly is a near-perfect match", ex.id == "luma" and ex.d < 0.03, ex.d)
	var shaky := Trace.best(_drawn(_flame(), 300.0, 0.15, 0.07), sig)
	ok("a very shaky flame still casts", shaky.id == "luma", shaky.d)
	# --- each sigil is itself, and never another
	for id in sig:
		var wrong := []
		var worst_own := 0.0
		for t in 30:
			var got := Trace.best(_drawn(_sigil(id), rng.randf_range(140.0, 480.0), rng.randf_range(-0.3, 0.3), 0.04, t % 3 == 1, rng.randi() % 60), sig)
			if got.id != id:
				wrong.append([t, got.id, snappedf(got.d, 0.001)])
			else:
				worst_own = maxf(worst_own, got.d)
		ok("%s drawn roughly always casts %s, never another spell" % [id, id], wrong.is_empty(), wrong.slice(0, 4))
		print("  %s worst accepted %.3f" % [id, worst_own])
	# --- what is not a flame
	var circle := []
	for i in 60:
		circle.append(Vector2(640, 400) + Vector2(cos(i * TAU / 59.0), sin(i * TAU / 59.0)) * 150.0)
	var line := []
	for i in 40:
		line.append(Vector2(300 + i * 10.0, 400 + rng.randf_range(-3, 3)))
	var zig := []
	for i in 40:
		zig.append(Vector2(300 + i * 8.0, 400 + (60.0 if (i / 5) % 2 == 0 else -60.0)))
	var wavy := []
	for i in 50:
		wavy.append(Vector2(300 + i * 9.0, 400 + 40.0 * sin(i * 0.5) * (1.0 + 0.04 * i)))
	var box := []
	for q in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(0, 0)]:
		for i in 8:
			box.append(Vector2(500, 300) + q * 220.0 + Vector2(i, i) * 0.5)
	var cases := {"a circle": circle, "a wavy zigzag": wavy, "a straight line": line, "a zigzag": zig, "a box": box, "a tap": [Vector2(5, 5), Vector2(5, 6)]}
	var best_miss := INF
	for k in cases:
		var got := Trace.best(cases[k], sig)
		best_miss = minf(best_miss, got.d)
		print("  %s: nearest %.3f" % [k, got.d])
		ok("%s is not Luma" % k, got.id == "", got.d)
	print("  nearest rejected distance %.3f (limit %.2f)" % [best_miss, Trace.LIMIT])
	# --- end to end in this room
	var room = get_parent()
	var cam = room.player
	var cast = room.get_node_or_null("SpellCast")
	ok("the room's eye carries the spell layer", cast != null)
	if cast == null:
		done("SPELL")
		return
	await frames(3)
	var cand: Array = Luma.candidates(room)
	ok("the room has lamps to light", not cand.is_empty(), cand.size())
	var held := room.get_child_count()
	await _lamp(room, cam, cast, cand)
	await _rain(room, cam, cast)
	await _open(room, cam, cast)
	await _gust(room, cam, cast)
	await _lift(room, cam, cast)
	await _moon_star(room, cam, cast)
	await _folk(room, cam)
	await _clears(room, held)
	# --- holding Q opens the cast mode and letting go closes it
	await frames(2)
	press(KEY_Q, true)
	await frames(2)
	ok("holding Q opens the cast mode", cast.active, [room.panel.visible, cam.held, cam.seat.keys(), cam.ride.keys()])
	press(KEY_Q, false)
	await frames(2)
	ok("letting go closes it", not cast.active)
	# a stroke that is not a sigil fizzles and casts nothing
	cast.set_active(true)
	var fizz := [0]
	cast.fizzled.connect(func(): fizz[0] += 1)
	cast.begin(Vector2(300, 300))
	for i in range(1, 30):
		cast.extend(Vector2(300 + i * 12.0, 300 + (50.0 if (i / 4) % 2 == 0 else -50.0)))
	cast._end_stroke(true)
	ok("a stroke that is no sigil fizzles", fizz[0] == 1)
	cast.set_active(false)
	done("SPELL")

func _lamp(room: Node3D, cam: Camera3D, cast: Node, cand: Array) -> void:
	var pick: Dictionary = {}
	for c in cand:
		if c.n == "n_lamp0":
			pick = c
	if pick.is_empty():
		pick = cand[0]
	var lt: Light3D = pick.light
	var base: float = float(lt.get_meta("energy", lt.light_energy))      # what the room set it to, as it burns
	lt.light_energy = 0.0      # out, as the castle leaves it at night (the room's own figure stays in its meta)
	lt.visible = false
	var rhythm = room.get_node_or_null("Rhythm")
	cam.global_position = lt.global_position + Vector3(2.0, -0.2, 2.0)
	cam.look_at(lt.global_position)
	var near: Dictionary = Luma.pick(room, cam)
	ok("an unlit lamp in front of you is the one that answers", not near.is_empty() and near.n == pick.n, near.get("n"))
	cast.set_active(true)
	ok("the cast mode opens in a room that is idle", cast.active, [room.panel.visible, cam.held, cam.seat.keys(), cam.ride.keys()])
	var fine := _drawn(_flame(), 300.0, 0.1, 0.03)
	cast.begin(fine[0])
	for q in fine:
		cast.extend(q)
	var said := [""]
	cast.cast.connect(func(id): said[0] = id)
	cast._end_stroke(true)
	ok("drawing the flame casts Luma", said[0] == "luma", cast.last)
	await wait(2.0)
	ok("and the lamp catches", lt.visible and lt.light_energy > 0.02, lt.light_energy)
	var dim: float = float(rhythm.plan.lamps) if rhythm != null else 1.0      # the castle burns its lamps lower at some hours
	ok("the lamp comes up to just what it was", absf(lt.light_energy - base * dim) < 0.15 * base, [lt.light_energy, base, dim])
	cast.set_active(false)

func _stroke(cast: Node, id: String) -> void:
	var fine := _drawn(_sigil(id), 300.0, 0.08, 0.03)
	cast.begin(fine[0])
	for q in fine:
		cast.extend(q)
	cast._end_stroke(true)

func _rain(room: Node3D, cam: Camera3D, cast: Node) -> void:
	var W := preload("res://scripts/weather.gd")
	W.set_kind(room, "clear")
	cast.set_active(true)
	_stroke(cast, "pluvia")
	ok("the waves are read as Pluvia", cast.last.id == "pluvia", cast.last)
	await wait(1.2)
	ok("Pluvia, come: the sky begins to rain", W.kind(room) in ["drizzle", "rain", "storm"], W.kind(room))
	_stroke(cast, "pluvia")
	await wait(1.2)
	ok("and cast again, the rain lets go", W.kind(room) == "clear", W.kind(room))
	cast.set_active(false)

func _open(room: Node3D, cam: Camera3D, cast: Node) -> void:
	var Aperi := preload("res://scripts/spell_aperi.gd")
	var thing := -1
	for i in room.data.ix.size():
		if Aperi._opens(room, i):
			thing = i
	if thing < 0:
		skip("Aperi, quietly opens a drawer or hatch", "no such thing in this room (run it in dining-hall)")
		return
	var at: Vector3 = room.to_global(room.v3(room.data.ix[thing].pos))
	cam.global_position = at + Vector3(1.4, 0.1, 0.0)
	cam.look_at(at)
	ok("the thing in front of you that opens is the one that answers", Aperi.pick(room, cam) >= 0)
	var want := Aperi.pick(room, cam)
	var before: int = room.cursor[want]
	cast.set_active(true)
	_stroke(cast, "aperi")
	ok("the arch is read as Aperi", cast.last.id == "aperi", cast.last)
	await wait(1.5)
	ok("Aperi, quietly: it opens", room.cursor[want] > before, [want, room.data.ix[want].label])
	cast.set_active(false)
	if room.panel.visible:
		room.close_page()      # the chest opened on a page, as it does for your own hand

## what teaches what: using each named thing in this room teaches its spell (by night for the rare two)
func _sources(room: Node3D) -> void:
	var W := preload("res://scripts/weather.gd")
	var S := preload("res://scripts/spell_sources.gd")
	var any := false
	for s in S.sources():
		if s.room != room.data.id:
			continue
		any = true
		var i := -1
		for k in room.data.ix.size():
			if str(room.data.ix[k].label) == s.label:
				i = k
		ok("%s is in %s" % [s.label, s.room], i >= 0)
		if i < 0:
			continue
		if s.get("when", "") == "night":
			W.set_hour(room, 12.0)
			ok("%s teaches nothing by day" % s.label, S.teaches(room, i).is_empty())
			W.set_hour(room, 23.0)
		ok("%s: not yet known" % s.spell, not Spells.knows(room, s.spell))
		room.use(i)
		ok("%s teaches %s" % [s.label, s.spell], Spells.knows(room, s.spell))
		await wait(1.6)      # a page opens a moment after the thing is used
		if room.panel.visible:
			room.close_page()
	if not any:
		skip("a thing here that teaches a spell", "none in this room (run it in lecture-hall, library, spell-gallery, weather-bellows, moonwell-pavilion, observatory)")
	var cam = room.player
	var guard := 0
	while not cam.ride.is_empty() and guard < 40:      # a page or a pool may move your eyes: wait for it to let go
		await wait(0.25)
		guard += 1
	if not cam.seat.is_empty():
		cam.stand()
	await frames(2)

func _gust(room: Node3D, cam: Camera3D, cast: Node) -> void:
	var lamp: Light3D
	for l in room.lights.values():
		if l is OmniLight3D and l.visible and l.omni_range < 9.0 and l.light_energy > 0.2:
			lamp = l
	if lamp == null:
		skip("Gust bows the flames", "no lit lamp here")
		return
	var before := 0.0
	for k in 20:
		before += lamp.light_energy
		await get_tree().process_frame
	before /= 20.0
	cast.set_active(true)
	_stroke(cast, "gust")
	ok("the spiral is read as Gust", cast.last.id == "gust", cast.last)
	var low := INF
	for k in 90:      # a second and a half of frames
		await get_tree().process_frame
		low = minf(low, lamp.light_energy)
	ok("the flames bow", low < 0.8 * before, [low, before])
	await wait(2.0)
	var after := 0.0
	for k in 20:
		after += lamp.light_energy
		await get_tree().process_frame
	after /= 20.0
	ok("and stand up again", absf(after - before) < 0.2 * before, [after, before])
	cast.set_active(false)

func _lift(room: Node3D, cam: Camera3D, cast: Node) -> void:
	var Lift := preload("res://scripts/spell_lift.gd")
	var cs := Lift.candidates(room)
	if cs.is_empty():
		skip("Lift, small raises a small thing", "nothing small and off the floor in this room")
		return
	var c: Dictionary = cs[0]
	var m: MeshInstance3D = c.node
	var home := m.position.y
	cam.global_position = c.at + Vector3(1.2, 0.0, 0.0)
	cam.look_at(c.at)
	var chosen := Lift.pick(room, cam)
	ok("a small thing in front of you is the one that answers", not chosen.is_empty())
	if chosen.is_empty():
		return
	m = chosen.node      # (the nearest to the middle of the view, which may sit beside the one aimed at)
	home = m.position.y
	cast.set_active(true)
	_stroke(cast, "lift")
	ok("the arrow is read as Lift", cast.last.id == "lift", cast.last)
	await wait(1.7)
	ok("it rises", m.position.y > home + 0.12, [m.position.y, home])
	await wait(5.5)
	ok("and is set down where it was", absf(m.position.y - home) < 0.005, [m.position.y, home])
	cast.set_active(false)

func _moon_star(room: Node3D, cam: Camera3D, cast: Node) -> void:
	cast.set_active(true)
	_stroke(cast, "moonlight")
	ok("the crescent is read as Moonlight", cast.last.id == "moonlight", cast.last)
	await wait(2.2)
	var moon := room.get_node_or_null("Moonlight")
	ok("the room goes silver", moon != null and moon.get_child(0).light_energy > 0.5)
	_stroke(cast, "wishstar")
	ok("the pentagram is read as Wish-star", cast.last.id == "wishstar", cast.last)
	await wait(2.2)
	ok("a star crosses and is gone (no error, the light still there)", room.get_node_or_null("Moonlight") != null)
	cast.set_active(false)

## every piece of every effect takes itself away: once the moonlight is let go, the room holds no more than it did
func _clears(room: Node3D, held: int) -> void:
	for n in ["Moonlight", "MoonHush"]:
		if room.get_node_or_null(n) != null:
			room.get_node(n).free()
	await wait(4.0)
	var extra := room.get_child_count() - held - (1 if room.get_node_or_null("TraceLight") != null else 0)
	var left := []
	for k in range(maxi(0, room.get_child_count() - 6), room.get_child_count()):
		left.append(room.get_child(k).name)
	ok("the effects clear themselves away", extra <= 0, [extra, left])

## the folk: delight twice, then a mild annoyance, forgiven the next day
func _folk(room: Node3D, cam: Camera3D) -> void:
	var F := preload("res://scripts/spell_folk.gd")
	F.tally = {}
	var seen := []
	for k in 4:
		seen.append(F.mood(room, "pip"))
	ok("two casts delight, then it is a little much", seen == ["delight", "delight", "annoyed", "annoyed"], seen)
	F.tally["pip"].day = -5
	ok("a new day forgives it", F.mood(room, "pip") == "delight")
	ok("every person has lines, and so does the default", F.line("delight", "elenwe") != "" and F.line("annoyed", "someone_new") != "")
	# and with someone actually here: they glow and say something, in their own name
	var folk = room.get_node_or_null("Residents")
	if folk == null or folk.people.is_empty():
		skip("a resident reacts to a spell", "no one in this room right now")
		return
	var id = folk.people.keys()[0]
	var p: Node3D = folk.people[id]
	cam.global_position = p.global_position + Vector3(1.6, 1.4, 0.0)
	cam.look_at(p.global_position + Vector3(0, 1.2, 0))
	F.tally = {}
	var near := F.pick(room, cam)
	ok("someone in front of you is who answers", not near.is_empty() and near.id == str(id), near.get("id"))
	room.toast_box.visible = false
	F.react(room, cam, "luma")
	await wait(1.2)
	ok("they answer with a line", room.toast_box.visible and room.toast.text.contains(near.name), room.toast.text)
