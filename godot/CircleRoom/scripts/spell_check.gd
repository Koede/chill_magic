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
	var sig := Spells.sigils(self)
	ok("Luma is known from the first day", Spells.knows(self, "luma") and sig.has("luma"))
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
	var star := []
	for k in 6:
		var a := k * TAU * 2.0 / 5.0
		star.append(Vector2(640, 400) + Vector2(cos(a), sin(a)) * 160.0)
	var cases := {"a circle": circle, "a wavy zigzag": wavy, "a straight line": line, "a zigzag": zig, "a five-point star": star, "a tap": [Vector2(5, 5), Vector2(5, 6)]}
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
	await _lamp(room, cam, cast, cand)
	await _rain(room, cam, cast)
	await _open(room, cam, cast)
	# --- holding Q opens the cast mode and letting go closes it
	await frames(2)
	press(KEY_Q, true)
	await frames(2)
	ok("holding Q opens the cast mode", cast.active)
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
	var rhythm = room.get("rhythm")
	cam.global_position = lt.global_position + Vector3(2.0, -0.2, 2.0)
	cam.look_at(lt.global_position)
	var near: Dictionary = Luma.pick(room, cam)
	ok("an unlit lamp in front of you is the one that answers", not near.is_empty() and near.n == pick.n, near.get("n"))
	cast.set_active(true)
	ok("the cast mode opens in a room that is idle", cast.active)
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
	ok("the lamp comes up to just what it was", absf(lt.light_energy - base) < 0.15 * base, [lt.light_energy, base])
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
