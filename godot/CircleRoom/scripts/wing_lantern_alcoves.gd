extends "res://scripts/small_dress.gd"
## The Lantern Alcoves, with alcoves in it (29 Dec 2026). The passage says of itself "a little arched alcove at every corner:
## a lantern, a cushioned seat, a window", and the note in one: "Count the alcoves. If you get a different number coming
## back, do not worry. Everybody does." It had four slabs hanging on a panelled wall. Now each stands in its own arch of cut stone, on a
## seat that goes down to the floor; and there is a fifth, a narrow one with a candle and a wren, which is there when
## you walk east and is not when you walk back. It only ever comes or goes behind you.

const ALCOVES := [[7.0, "s"], [14.0, "n"], [31.0, "s"], [38.0, "n"]]
const ODD_X := 24.0
const HALF := 0.86        # half the opening
const PIER := 0.2
const DEEP := 0.46
const SPRING := 1.5
const APEX := 2.42
const TOP := 2.72

var odd: Node3D
var odd_light: OmniLight3D
var ends := []            # the ends of the passage you have reached, newest last ("w" or "e")
var told := false

func setup(r: Node3D) -> void:
	cfg = {"L": 44.0, "W": 2.4, "H": 3.0, "seed": 41}
	build_props_only(r)
	prop_materials()
	soften_lamps()
	stone = stone.duplicate()
	stone.albedo_color = Color("c9b699")
	for a in ALCOVES:
		_alcove(on_wall(a[1], a[0] if a[1] == "n" else cfg.L - a[0]), HALF, DEEP)
		block_rect(a[0], DEEP / 2.0 if a[1] == "n" else 2.4 - DEEP / 2.0, HALF * 2.0 + PIER * 2.0, DEEP - 0.2)
	flush()
	odd = own_node("the fifth alcove", _odd)
	odd_light = glow(Vector3(ODD_X, 1.12, 0.3), Color(1.0, 0.68, 0.36), 0.0, 2.6)
	_arrived.call_deferred()

## what it is when you walk in depends on the end you walk in by (the castle puts you there after this is set up)
func _arrived() -> void:
	_set_odd(not "pos" in room.player or room.player.pos.x < 22.0)

## the height of the arch's underside `u` from its middle: a low pointed arch
func _soffit(u: float, half: float) -> float:
	var t := clampf(absf(u) / half, 0.0, 1.0)
	return SPRING + (APEX - SPRING) * sqrt(maxf(0.0, 1.0 - pow(t, 1.7))) * (1.0 - 0.06 * t)

func _alcove(xf: Transform3D, half: float, deep: float) -> void:
	var courses := 5
	for s in [-1.0, 1.0]:      # the piers, in courses, with a base and an impost
		for k in courses:
			var y0 := 0.12 + (SPRING - 0.12 - 0.09) * k / courses
			var y1 := 0.12 + (SPRING - 0.12 - 0.09) * (k + 1) / courses
			ospan(stone, xf, Vector3(s * half, y0 + 0.002, 0.0), Vector3(s * (half + PIER), y1 - 0.002, deep), 0.012)
		ospan(stone, xf, Vector3(s * (half - 0.03), 0.0, 0.0), Vector3(s * (half + PIER + 0.03), 0.12, deep + 0.04), 0.014)
		ospan(stone, xf, Vector3(s * (half - 0.03), SPRING - 0.09, 0.0), Vector3(s * (half + PIER + 0.03), SPRING, deep + 0.04), 0.016)
	var n := 9      # the voussoirs, and over them the wall they carry, up to a string course
	for s in [-1.0, 1.0]:
		for k in n:
			var u0 := half * sin(PI / 2.0 * k / n)
			var u1 := half * sin(PI / 2.0 * (k + 1) / n)
			var a := Vector3(s * u0, _soffit(u0, half), 0.0)
			var b := Vector3(s * u1, _soffit(u1, half), 0.0)
			var along := (b - a).normalized()
			var out := Vector3(-along.y, along.x, 0.0) * (1.0 if s > 0.0 else -1.0)
			var mid := (a + b) / 2.0 + out * 0.075 + Vector3(0, 0, deep / 2.0 + 0.012)
			add(stone, block_mesh(Vector3((b - a).length() + 0.012, 0.15, deep + 0.024), 0.01), xf * Transform3D(Basis(along * s, out, Vector3(0, 0, 1)), mid))
			ospan(plaster, xf, Vector3(s * u0, minf(a.y, b.y) + 0.06, 0.0), Vector3(s * u1, TOP - 0.05, deep), 0.0)
		ospan(plaster, xf, Vector3(s * half, SPRING, 0.0), Vector3(s * (half + PIER), TOP - 0.05, deep), 0.0)
	add(stone, block_mesh(Vector3(0.15, 0.24, deep + 0.07), 0.014), xf * Transform3D(Basis.IDENTITY, Vector3(0.0, APEX + 0.1, (deep + 0.07) / 2.0)))      # the keystone
	ospan(stone, xf, Vector3(-half - PIER - 0.04, TOP - 0.07, 0.0), Vector3(half + PIER + 0.04, TOP, deep + 0.05), 0.014)
	# the seat, down to the floor
	ospan(stone, xf, Vector3(-half, 0.0, 0.0), Vector3(half, 0.4, deep - 0.05), 0.006)
	ospan(stone, xf, Vector3(-half, 0.36, 0.0), Vector3(half, 0.42, deep - 0.01), 0.012)

## the one that is not always there
func _odd() -> void:
	var xf := on_wall("n", ODD_X)
	_alcove(xf, 0.42, 0.26)
	ospan(stone, xf, Vector3(-0.42, 0.42, 0.0), Vector3(0.42, 0.98, 0.2), 0.01)      # a shelf at the height of a hand
	ospan(stone, xf, Vector3(-0.42, 0.98, 0.0), Vector3(0.42, 1.03, 0.24), 0.012)
	var wax := StandardMaterial3D.new()
	wax.albedo_color = Color("efe4cc")
	wax.emission_enabled = true
	wax.emission = Color("ffb469")
	wax.emission_energy_multiplier = 0.25
	for c in [[-0.2, 0.13, 0.022], [-0.13, 0.08, 0.018], [0.24, 0.1, 0.02]]:
		oturn(wax, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(c[2] * 1.5, 0.0), Vector2(c[2], 0.012), Vector2(c[2], c[1]), Vector2(c[2] * 0.6, c[1] - 0.006), Vector2(0.0, c[1] - 0.008)]), Vector3(c[0], 1.03, 0.13), 12)
	model("wooden_lantern", xf * Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.05, 1.03, 0.12)).scaled_local(Vector3.ONE * 0.6))

func _set_odd(on: bool) -> void:
	odd.visible = on
	odd_light.visible = on

func _process(delta: float) -> void:
	super(delta)
	if odd == null or not "pos" in room.player:
		return
	var x: float = room.player.pos.x
	var at := "w" if x < 3.5 else ("e" if x > 40.5 else "")
	if at != "" and (ends.is_empty() or ends[-1] != at):
		ends.append(at)
		if ends.size() >= 3 and at == ends[-3] and not told:      # there and back: you have counted twice
			told = true
			room.say("You make it %s. You made it %s on the way there." % (["four", "five"] if at == "w" else ["five", "four"]), 6.0)
	if at != "":
		var want := at == "w"      # five going east, four coming back
		var cam := room.get_viewport().get_camera_3d()
		if want != odd.visible and cam != null and (-cam.global_basis.z).dot(odd_light.global_position - cam.global_position) < 0.0:
			_set_odd(want)
	odd_light.light_energy = 0.55 + 0.05 * sin(t * 7.3) + 0.03 * sin(t * 12.1)

func check(c) -> void:
	var p: Vector2 = room.player.pos
	var yaw: float = room.player.yaw
	for s in [[2.6, PI / 2.0, true], [41.5, -PI / 2.0, false], [2.6, PI / 2.0, true]]:      # at each end, looking at the end wall
		room.player.pos = Vector2(s[0], 1.2)
		room.player.yaw = s[1]
		await c.wait(0.5)
		c.ok("at the %s end there %s a fifth alcove" % ["west" if s[2] else "east", "is" if s[2] else "is not"], odd.visible == s[2], -room.get_viewport().get_camera_3d().global_basis.z)
	c.ok("and you notice, once you have counted there and back", told)
	room.player.pos = p
	room.player.yaw = yaw
