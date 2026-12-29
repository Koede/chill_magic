extends Node
## The castle's day and night in one room, on the castle clock (castle_time.gd). At dusk the candles and lamps light
## themselves one by one, nearest the way in first, with a small catch of flame; late at night they go out one by one,
## furthest first, and the one or two nearest the door stay burning low as a night light until dawn. The big fires burn
## down to embers. After midnight the people of the room have gone to bed (all but the night owls) and the room is quiet,
## until morning. The hours for each room are in data/rhythm.json.
##
## It works over whatever else sets the lights (a room's own hours and weather, flicker, a candle you snuff): each frame
## it takes what the light was last given and scales it. A light you light yourself while the castle has it out is yours
## until the castle's next change of mind. Used by wing.gd (every exported room) and castle_run.gd (the tower hallway).
## Check: godot --path . -- --room=entrance-hall --rhythmtest

const DATA := "res://data/rhythm.json"
const CATCH := 5.0          # how fast a flame takes (per second)
const SNUFF := 3.0          # and dies
const FLAME_REACH := 0.7    # metres from its light to a flame or lit glass that goes dark with it
const WindowSky := preload("res://scripts/window_sky.gd")
const WAKE_NEAR := 3.2       # metres: a lamp that is out for the night wakes as you come this near,
const WAKE_FAR := 5.8        # beginning from here, and sinks again behind you
const NIGHT_FILL := Color(0.80, 0.86, 1.0)      # what is left between the lamps at night leans to moonlight, so the lamps look warm
const HEAR := 9.0           # metres: further off, a candle lights or goes out unheard

var room: Node
var id := ""
var plan := {}
var says := {}
var candles := []           # {l: Light3D, at, out, keep, f, target, base, wrote, own, flames: [[mesh, was visible]], hid}
var hearths := []           # the same, for the big fires
var people_away := {}       # resident id -> their figure, while they are in bed
var quiet := false
var _by_day := Color.BLACK      # the ambient light's own colour, and what _bounce last made of it
var _wrote := Color.BLACK
var _own_e := 1.0            # and its strength: the room's, that slowly followed, and what _bounce last made of it
var _slow_e := -1.0
var _wrote_e := -1.0
var wakes := true           # (the check turns it off to count what the hour alone leaves burning)
var _phase := ""
var _last_sound := 0.0
var _t := 0.0
var _first := true

## room: the room's root; lights: every light the castle may tend; entry: where you come in (the order they light in)
func setup(r: Node, room_id: String, lights: Array, entry: Vector3) -> void:
	room = r
	id = room_id
	name = "Rhythm"
	process_priority = 200      # after the room, its hours and its flicker have set the lights this frame
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	plan = all.default.duplicate()
	if id in all.get("no_daylight", []):      # no window: noon is as dark as midnight in here, so the lamps burn by day too
		plan.day = 1.0
	plan.merge(all.rooms.get(id, {}), true)
	says = all.say
	var warm := []
	for l in lights:
		if l is Light3D and not l is DirectionalLight3D and _warm(l.light_color):
			warm.append(l)
	if warm.is_empty():
		return
	# the big fires, named in data/rhythm.json (by the node the light hangs on)
	var small := []
	for l in warm:
		if str(l.get_parent().name) in plan.get("hearths", []):
			hearths.append(_record(l))
		else:
			small.append(l)
	# nearest the way in first; the night lights named in the plan count as nearest of all
	var named: Array = plan.get("nightlights", [])
	var near := func(l: Light3D) -> float:
		return -1.0 if str(l.get_parent().name) in named else l.global_position.distance_to(entry)
	small.sort_custom(func(a, b): return near.call(a) < near.call(b))
	var n := small.size()
	var keep := mini(maxi(int(plan.keep), named.size()), n)
	var meshes := _small_meshes()
	for i in n:
		var rec := _record(small[i])
		rec.keep = i < keep
		rec.at = fposmod(float(plan.lit) + float(plan.span) * i / maxf(1.0, n), 24.0)
		# furthest first; the night lights dim last, as the span ends
		rec.out = fposmod(float(plan.out) + (float(plan.span) if rec.keep else float(plan.span) * (n - 1 - i) / maxf(1.0, n)), 24.0)
		rec.flames = _flames(small[i], meshes)
		if plan.has("falloff") and small[i] is OmniLight3D:      # pools of light round the lamps, not one even wash
			small[i].omni_attenuation = maxf(small[i].omni_attenuation, float(plan.falloff))
		candles.append(rec)
	var h := hour()
	for c in candles:
		c.target = _want(c, h)
		c.f = c.target
	for c in hearths:
		c.target = _want_hearth(h)
		c.f = c.target
	_phase = _part(h)
	if Slot.has(self, "--rhythmlog"):
		for c in candles:
			print("  %s %s flames %d" % [c.l.get_parent().name, c.l.global_position, c.flames.size()])
		for mi in meshes:
			if not candles.any(func(c): return c.flames.any(func(e): return e[0] == mi)):
				var at: Vector3 = mi.global_transform * mi.get_aabb().get_center()
				var best := 99.0
				for l in lights:
					if l is Light3D:
						best = minf(best, at.distance_to(l.global_position))
				print("  unclaimed %s at %s, nearest light %.2f m" % [mi.get_parent().name + "/" + mi.name, at, best])
		print("rhythm %s: %d candles (%d kept), %d hearths %s" % [id, candles.size(), keep, hearths.size(), hearths.map(func(c): return c.l.get_parent().name)])

func hour() -> float:
	return float(CastleTime.at(self).hour)

static func _warm(c: Color) -> bool:
	return c.r >= 0.85 and c.b <= c.r * 0.9 and c.g >= c.b      # (0.9 takes in a milk-glass lamp's near white, #fff3e2)

static func _strength(l: Light3D) -> float:
	return l.light_energy * (l.omni_range if l is OmniLight3D else (l.spot_range if l is SpotLight3D else 1.0))

func _record(l: Light3D) -> Dictionary:
	return {"wk": 0.0, "l": l, "at": 0.0, "out": 0.0, "keep": false, "f": 1.0, "target": 1.0, "base": l.light_energy, "wrote": l.light_energy,
		"own": false, "flames": [], "hid": false, "hand": l.get_meta("hand", -1)}

## the small glowing things of the room: flames, their glow cards, a lantern's lit glass
func _small_meshes() -> Array:
	var out := []
	for mi in room.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_inside_tree():
			continue
		var size: float = mi.get_aabb().size.length() * mi.global_basis.get_scale().length() / sqrt(3.0)
		if size > 0.45 and not mi.has_meta("flames"):
			continue
		if mi.has_meta("soft") or _glows(mi):
			out.append(mi)
	return out

static func _glows(mi: MeshInstance3D) -> bool:
	var mats := []
	if mi.material_override != null:
		mats.append(mi.material_override)
	for i in mi.mesh.get_surface_count():
		mats.append(mi.get_active_material(i))
	for m in mats:
		if m is BaseMaterial3D and m.emission_enabled and m.emission_energy_multiplier > 0.2:
			return true
		if m is ShaderMaterial and m.shader != null and (m.shader.resource_path.contains("flame") or m.shader.code.contains("flame")):
			return true
	return false

func _flames(l: Light3D, meshes: Array) -> Array:
	var out := []
	for mi in meshes:
		if (mi.global_transform * mi.get_aabb().get_center()).distance_to(l.global_position) < FLAME_REACH:
			out.append([mi, mi.visible])
	return out

# ---------------------------------------------------------------- what the hour asks for

func _want(c: Dictionary, h: float) -> float:
	if CastleTime.within(h, c.at, c.out):
		return 1.0
	if c.keep and CastleTime.within(h, c.out, float(plan.dawn)):
		return float(plan.night)
	# from out to dawn: dark; from dawn to the next dusk: what daylight leaves of them
	return 0.0 if CastleTime.within(h, c.out, float(plan.dawn)) else float(plan.day)

func _want_hearth(h: float) -> float:
	return float(plan.embers) if CastleTime.within(h, float(plan.out), float(plan.morning)) else 1.0

func _part(h: float) -> String:
	if CastleTime.within(h, float(plan.quiet), float(plan.morning)):
		return "quiet"
	if CastleTime.within(h, float(plan.out), float(plan.quiet)):
		return "going_out"
	if CastleTime.within(h, float(plan.lit), float(plan.out)):
		return "lighting"
	return "day"

# ---------------------------------------------------------------- each frame

func _process(dt: float) -> void:
	if room == null:
		return
	_t += dt
	var h := hour()
	var cam := get_viewport().get_camera_3d()
	var dark := wakes and CastleTime.within(h, float(plan.out), float(plan.dawn)) and cam != null
	for c in candles:
		if is_instance_valid(c.l):      # lanterns that light ahead of you and dim behind, once the castle has gone to bed
			var near := 0.0
			if dark:
				var d: Vector3 = c.l.global_position - cam.global_position
				near = (1.0 - smoothstep(WAKE_NEAR, WAKE_FAR, Vector2(d.x, d.z).length())) if absf(d.y) < 4.5 else 0.0
			c.wk = move_toward(float(c.wk), near, dt * (1.5 if near > c.wk else 0.45))
		_tend(c, _want(c, h), dt, cam)
	for c in hearths:
		_tend(c, _want_hearth(h), dt, null)
	var part := _part(h)
	if part != _phase or _first:
		if not _first:
			for c in candles:      # what you lit yourself is the castle's again
				c.own = false
		_changed(part, _first)
		_phase = part
		_first = false
	_bed(part == "quiet")
	_bounce(h, dt)

## The light that comes from nowhere in particular (the environment's ambient) stands in for daylight thrown round a
## room, so it goes with the daylight: whole by day, down to the plan's "bounce" once it is dark outside, and a little
## lower still when the candles are out. Without this a white room was as bright at midnight as at noon. Only rooms whose
## windows follow the castle's clock: one in a mood that names its hour, and one below ground, keep what they have.
func _bounce(h: float, dt: float) -> void:
	var env = room.get("env")
	if env == null or not room.get("sky_from_clock") or room.windows.is_empty() or float(plan.bounce) >= 1.0:
		return
	if absf(env.ambient_light_energy - _wrote_e) > 0.0001:      # the room's own, or its style's this frame (scripts/styles)
		_own_e = env.ambient_light_energy
		_slow_e = _own_e if _slow_e < 0.0 else lerpf(_slow_e, _own_e, 1.0 - exp(-dt / 6.0))
	var sky := WindowSky.at(h)
	var light := maxf(sky.day, 0.7 * sky.gold)
	var pulse := clampf(_own_e / maxf(_slow_e, 0.01), 0.8, 1.4)      # a style's own swell (the clockwork's at the hour) shows at night too
	var least := minf(float(plan.bounce) * lerpf(0.7, 1.0, _burn()) * pulse, _own_e)
	_wrote_e = lerpf(least, _own_e, light)
	env.ambient_light_energy = _wrote_e
	if _by_day == Color.BLACK or not env.ambient_light_color.is_equal_approx(_wrote):      # the room's own colour, set afresh
		_by_day = env.ambient_light_color
	_wrote = _by_day * NIGHT_FILL.lerp(Color.WHITE, light)
	env.ambient_light_color = _wrote

# how much of the castle's candlelight is burning here, 0 to 1 (1 with none to tend)
func _burn() -> float:
	if candles.is_empty():
		return 1.0
	var sum := 0.0
	for c in candles:
		sum += maxf(float(c.f), float(plan.wake) * float(c.wk))
	return sum / candles.size()

func _tend(c: Dictionary, want: float, dt: float, cam: Camera3D) -> void:
	var l: Light3D = c.l
	if not is_instance_valid(l):
		return
	var now := l.light_energy
	if absf(now - float(c.wrote)) > 0.0001:      # the room set it afresh (its hour, a flicker, your match)
		c.base = now
	var hand: int = l.get_meta("hand", -1)
	if hand != int(c.hand):
		c.hand = hand
		# you lit it while the castle had it out: yours, until the castle changes its mind (put out by you, it is simply out)
		c.own = now > 0.001 and want < 0.5
	if (want >= 0.5) != (float(c.target) >= 0.5):
		c.own = false
		if cam != null and float(c.base) > 0.001 and cam.global_position.distance_to(l.global_position) < HEAR and _t - _last_sound > 0.35 and not _first:
			_last_sound = _t
			_sound(l, want >= 0.5)
	c.target = want
	if c.own:
		c.f = 1.0
	else:
		var k := CATCH if want > c.f else SNUFF
		c.f = move_toward(float(c.f), want, dt * k)
	var burns := maxf(float(c.f), float(plan.wake) * float(c.wk))
	c.wrote = float(c.base) * burns * float(plan.lamps)
	l.light_energy = c.wrote
	var dark: bool = burns < 0.05 and not c.own
	if dark != c.hid:
		c.hid = dark
		for e in c.flames:
			if not is_instance_valid(e[0]):      # merged away or freed with its room
				continue
			var mi: MeshInstance3D = e[0]
			if dark:
				e[1] = mi.visible
				mi.visible = false
			else:
				mi.visible = e[1]

func _sound(l: Light3D, lit: bool) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://audio/wings/fire/fire_ignite_whoosh.ogg" if lit else "res://audio/wings/candle/candle_blow_out.ogg")
	p.volume_db = -24.0 if lit else -18.0
	p.unit_size = 2.0
	p.bus = &"Ambience" if AudioServer.get_bus_index(&"Ambience") >= 0 else &"Master"
	l.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

func _changed(part: String, arriving: bool) -> void:
	var line := ""
	if arriving:
		if part == "quiet":
			var burning := candles.any(func(c): return c.target > 0.01)
			line = says.quiet if burning or candles.is_empty() else says.quiet_dark
	elif part in ["lighting", "going_out"] and candles.size() > 0 and not (part == "lighting" and float(plan.day) > 0.5):
		line = says[part]
	elif part == "day" and _phase == "quiet":
		line = says.morning
	elif part == "quiet":
		line = says.quiet
	if line != "" and room.has_method("say"):
		room.say(line, 4.5)

# ---------------------------------------------------------------- the people go to bed

func _bed(night: bool) -> void:
	var folk = room.get_node_or_null("Residents")
	if folk == null or not folk.get("people") is Dictionary:
		return
	var people: Dictionary = folk.people
	if night:
		for rid in people.keys():
			if str(rid) in plan.awake:
				continue
			var who: Node3D = people[rid]
			people.erase(rid)
			people_away[rid] = who
			who.visible = false
			who.process_mode = Node.PROCESS_MODE_DISABLED
	elif not people_away.is_empty():
		for rid in people_away:
			if is_instance_valid(people_away[rid]):
				var who: Node3D = people_away[rid]
				who.visible = true
				who.process_mode = Node.PROCESS_MODE_INHERIT
				people[rid] = who
		people_away.clear()

## for checks and pictures: how many candles are burning brighter than `above` of their strength
func burning(above := 0.5) -> int:
	return candles.filter(func(c): return float(c.f) > above).size()
