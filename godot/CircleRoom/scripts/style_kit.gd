extends Node3D
## What one building style adds to a room (FWI-325). scripts/styles/<slug>.gd extends this: shape() builds the style's
## bones in the room (and may take floor), start() sets up its light, sound and the one thing you do differently there,
## tick() runs it. This base does nothing but hold the tools, so a style with no kit of its own still gets its painted
## surfaces, light, sound bed, echo and footsteps from style.gd.
##
## A room's own space: x east, z south, y up, metres. A generated room runs from o (its north-west floor corner) to
## o + (W, 0, D), its ceiling at H; walls are named n (z = o.z), s, w (x = o.x), e. W, D and o are the room's real inner
## walls (read from its n_wall_* / n_floor meshes; wall_face(side) gives one face). A web room (hero) is its own shape:
## there W, D and o are only its walk grid's bounds, so ask for its floor (open()) and what is near you.
##
## When it is called:
##   the kit is made before the room's lamps, so light(c) colours them from the start; after shape() the core asks
##   light() again for every lamp of the room's data (no need to call room.set_light yourself)
##   shape()   the model, the polish and the walk grid are there; you, the doors' things and rhythm.gd are not yet
##   start()   you, the doors, the sound and the hour are there; rhythm.gd starts right after
##   tick(dt)  every frame, after you have walked and before rhythm.gd tends the lamps
##
## What the core does for every kit, so a kit need not:
##   your eye   st.eye_offset is the kit's own part (write it every frame you change it); styles.json play.eye is added on
##              top by style.gd, eased. The room check (wing_check.gd) aims again once your eye has settled.
##   the floor  clear(), block_rect() and block_round() keep away from the doors, the ways in, where you start and every
##              thing you use, also a web room's things, which have no "pos" (they are where their meshes are: things())
##   doors      doors() gives every door an "at", also a door of the room's own model (from its thing) and, failing
##              that, a way in (from where you arrive: "guess"); each knows its "wall" ("" in a web room)
##   walls      wall_runs() leaves out doors and everything of the model against the wall (windows, maps, pictures,
##              shelves: wall_boxes()); a thin lining (wainscot) is listed in wall_boxes() but does not break a run
##   skirting   the boards are cut at every door's surround
##
## Lamps, sound and the hint card:
##   lamp(at, c, energy, far, lantern := true)  a lamp of the kit's own. lantern = true hands it to the castle's day and
##       night (rhythm.gd: lit at dusk one by one, out late, and OUT ALL DAY, as every warm lamp the castle tends); a
##       lamp that must shine by day (a window's daylight, a cold glow) is lantern = false: the castle leaves it alone.
##       (rhythm.gd tends only warm lamps, r >= 0.85, b <= 0.8 r, g >= b: a cool lamp is never put out, lantern or not.
##       The same test is made on the room's OWN lamps as your light() colours them: a light() that pulls them off
##       amber (cloud-soft) leaves them burning day and night; one that keeps them warm lets the castle light them at
##       dusk and put them out by day, as in a room with no style.)
##   scale_lamp(l, k)  k times a lamp's own energy, as its new level: the room's hours (set_light) and rhythm.gd's
##       dimming both keep working over it. Call it again with another k at any time (1 = as it was).
##   duck_beds(db, secs := 0.5)  the room's sound beds dip by db (negative), easing over secs; duck_beds(0.0) to restore.
##   prompt("C   sit down")  a key prompt on the room's hint card for this frame (call it every frame you want it shown;
##       key, three spaces, words, as the room's own "E   ..." prompts). It gives way to the room's own prompt, a seat, a
##       page; cozy mode drops the key. say(text) is the small card for a line said once.
##
## Surfaces: paint(grain, tint, rough, more) takes any style_surface.gdshader uniform in more, among them
##   lift (emission = tint * lift, 0 by default: keeps a dark wall off black at night), inlay_rough (0.3) and inlay_metal
##   (0.7) for the "starmap" and "polished" grains' inlay.

const Castle := preload("res://scripts/castle.gd")
const Style := preload("res://scripts/style.gd")

var st: Node3D                 # the room's style (style.gd): st.slug, st.s (styles.json entry), st.mat(part)
var room: Node3D:              # the room (wing.gd): room.id, room.data, room.nodes, room.lights, room.player, room.air
	get:
		return st.room
var s: Dictionary:
	get:
		return st.s
var W: float:
	get:
		return st.size.x
var H: float:
	get:
		return st.size.y
var D: float:
	get:
		return st.size.z
var o: Vector3:
	get:
		return st.origin
var hero: bool:
	get:
		return st.hero
var court: bool:
	get:
		return st.court

# ------------------------------------------------------------------ what a style's kit fills in

func shape() -> void:      ## geometry and surfaces: you are not in the room yet, and the floor may still be taken
	pass

func start() -> void:      ## the doors, lamps, sound and you are here
	pass

func tick(_dt: float) -> void:      ## every frame
	pass

func footstep(_pos: Vector2) -> bool:      ## true if this step's sound was made here
	return false

func light(c: Color) -> Color:      ## a lamp's colour in this style
	return c * st.tint

## one band of the great stair in this style (FWI-319; great_stair_style.gd): its parts' surfaces, and what stands on it
func dress_band(_band: Dictionary) -> void:
	pass

# ------------------------------------------------------------------ surfaces

## the style's own surface for "wall", "floor", "ceil", "trim" or "frame"
func mat(part: String) -> ShaderMaterial:
	return st.mat(part)

## a new painted surface: grain is a name from Style.GRAINS; more sets style_surface.gdshader uniforms
## (tint2, accent, glow, scale, moss, wet, bump, stain, flip, metal ...)
func paint(grain: String, tint: Color, rough := 0.85, more := {}) -> ShaderMaterial:
	return Style.surface({"grain": grain, "rgb": [tint.r, tint.g, tint.b], "rough": rough}, more)

## something that shines by itself (a crystal, a rune, a seam): unshaded, so it never goes black
func glowing(c: Color, energy := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if energy >= 1.0 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	return m

## a plain smooth material (metal 0..1)
func plain(c: Color, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = 0.4
	return m

## the room's accent colour (Color.WHITE if the style has none)
func accent() -> Color:
	return Style.col(s.accent) if s.accent != null else Color.WHITE

## accents drawn in a surface (runes, seams, inlay) glow, and more within r metres of you
func wake(m: ShaderMaterial, glow: float, near := 1.0, r := 3.0) -> void:
	st.wake(m, glow, near, r)

## the shell's meshes of a part ("wall", "floor", "ceil", "trim", "frame"); empty in a web room
func shell(part: String) -> Array:
	return st.shell(part)

## a named piece of the room's model (room.nodes), or null
func piece(name_: String) -> Node3D:
	return room.nodes.get(name_)

# ------------------------------------------------------------------ building

func _done(i: MeshInstance3D, name_: String, solid: bool) -> MeshInstance3D:
	if name_ != "":
		i.name = name_
	if not solid:
		i.set_meta("sight_skip", true)      # your eye may pass it (wing_walk's sight): dressing overhead, soft things
	return i

## a box from one corner to the other. solid: your eye is kept out of it.
func box(from: Vector3, to: Vector3, m: Material, name_ := "", solid := true) -> MeshInstance3D:
	return _done(Castle.box(self, from, to, m), name_, solid)

## a rounded-edge box (cushions, soft things)
func soft_box(from: Vector3, to: Vector3, r: float, m: Material, name_ := "", solid := false) -> MeshInstance3D:
	return _done(Castle.soft_box(self, from, to, r, m), name_, solid)

## a round bar from a to b
func rod(a: Vector3, b: Vector3, r: float, m: Material, sides := 16, name_ := "", solid := false) -> MeshInstance3D:
	return _done(Castle.rod(self, a, b, r, m, sides), name_, solid)

## a square timber (or stone) from a to b, wide across and high: a beam, a brace, a post at any lean
func beam(a: Vector3, b: Vector3, wide: float, high: float, m: Material, name_ := "", solid := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(wide, high, a.distance_to(b))
	var i := Castle.part(self, mesh, m, (a + b) * 0.5)
	var d := (b - a).normalized()
	i.basis = Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.99 else Vector3.RIGHT)
	return _done(i, name_, solid)

## turned on a lathe: profile is the outline from the bottom up, each point Vector2(radius, height) or [radius, height]
func lathe(profile: Array, at: Vector3, m: Material, sides := 28, name_ := "", solid := true) -> MeshInstance3D:
	return _done(Castle.part(self, Castle.lathe(lathe_points(profile), sides), m, at), name_, solid)

## a profile as Castle.lathe() takes it: [r, y] pairs (or Vector2s) as Vector2s
static func lathe_points(profile: Array) -> Array:
	var out := []
	for p in profile:
		out.append(p if p is Vector2 else Vector2(float(p[0]), float(p[1])))
	return out

## any mesh you made (SphereMesh, TorusMesh, an ArrayMesh from SurfaceTool ...)
func mesh(mesh_: Mesh, at: Vector3, m: Material, name_ := "", solid := false) -> MeshInstance3D:
	return _done(Castle.part(self, mesh_, m, at), name_, solid)

## a frame round an opening in this style's arch, w wide and h high: standing on the floor at `at`, turned yaw degrees
## about y (0 = across x, facing +z). slug_ "" = this room's style.
func arch(at: Vector3, yaw: float, w: float, h: float, m: Material, thick := 0.22, deep := 0.4, slug_ := "") -> MeshInstance3D:
	var i := Castle.part(self, Style.arch_mesh(st.slug if slug_ == "" else slug_, w, h, thick, deep), m, at)
	i.rotation_degrees.y = yaw
	return _done(i, "arch", false)

## a lamp of the style's own (not one of the room's). lantern: the castle tends it with the room's own (rhythm.gd: lit
## at dusk, out late, and out by day if it is warm); false: it is the kit's alone and stays as the kit sets it
func lamp(at: Vector3, c: Color, energy: float, far: float, lantern := true, shadow := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = c
	l.light_energy = energy
	l.omni_range = far
	l.omni_attenuation = 1.4
	l.shadow_enabled = shadow
	l.light_specular = 0.4
	if lantern:
		l.set_meta("lantern", true)
	add_child(l)
	return l

## join many still pieces into few draws once they are all made (by material, shadow and 8 m cell); call at the end of
## shape(). solid: null keeps each piece's own (pieces your eye may pass, "sight_skip", are welded apart from the solid
## ones and stay so), true or false makes every welded mesh solid or not. The pieces are freed (those with children of
## their own are only hidden), so keep no reference to them. Returns the welded meshes (or the pieces, if too few to weld).
func weld(pieces: Array, solid = null) -> Array:
	var list := pieces.filter(func(p): return p is MeshInstance3D and is_instance_valid(p) and p.mesh != null)
	if list.size() <= 6:
		if solid != null:
			for p in list:
				if solid:
					p.remove_meta("sight_skip")
				else:
					p.set_meta("sight_skip", true)
		return list
	var out := []
	for soft in [false, true]:
		var part_ := list.filter(func(p): return p.has_meta("sight_skip") == soft)
		if part_.is_empty():
			continue
		for i in Castle.merge(self, part_, 8.0):
			if (soft if solid == null else not solid):
				i.set_meta("sight_skip", true)
			out.append(i)
	for p in list:
		if p.get_child_count() == 0:
			p.queue_free()
	return out

# ------------------------------------------------------------------ the floor

## may you stand at (x, z)? (the room's walk grid, ground level)
func open(x: float, z: float) -> bool:
	var g: Dictionary = room.data.grid
	var i := roundi((x - g.x0) / g.cell)
	var j := roundi((z - g.z0) / g.cell)
	if i < 0 or j < 0 or i >= g.nx or j >= g.nz:
		return false
	return g.levels[0].cells[j * int(g.nx) + i] == "1"

func _take(inside: Callable, x0: float, z0: float, x1: float, z1: float) -> void:
	var g: Dictionary = room.data.grid
	var arr: PackedByteArray = str(g.levels[0].cells).to_utf8_buffer()
	var c: float = g.cell
	for j in range(maxi(0, int((z0 - g.z0) / c)), mini(int(g.nz), int((z1 - g.z0) / c) + 2)):
		for i in range(maxi(0, int((x0 - g.x0) / c)), mini(int(g.nx), int((x1 - g.x0) / c) + 2)):
			if arr[j * int(g.nx) + i] == 49 and inside.call(Vector2(g.x0 + i * c, g.z0 + j * c)):
				arr[j * int(g.nx) + i] = 48
	g.levels[0].cells = arr.get_string_from_utf8()

## take a rectangle of floor (centre x, z; w by d) so nobody walks through what stands there. Only in shape().
## It is refused (false) if it would cover a door, the way in or where you start: check with clear() first.
func block_rect(x: float, z: float, w: float, d: float, margin := 0.2) -> bool:
	if not clear(Vector2(x, z), maxf(w, d) * 0.5 + 0.5):
		return false
	_take(func(p: Vector2): return absf(p.x - x) <= w * 0.5 + margin and absf(p.y - z) <= d * 0.5 + margin,
		x - w * 0.5 - margin, z - d * 0.5 - margin, x + w * 0.5 + margin, z + d * 0.5 + margin)
	return true

func block_round(x: float, z: float, r: float, margin := 0.2) -> bool:
	if not clear(Vector2(x, z), r + 0.5):
		return false
	_take(func(p: Vector2): return p.distance_to(Vector2(x, z)) <= r + margin, x - r - margin, z - r - margin, x + r + margin, z + r + margin)
	return true

## the room's doors and ways in, made once: [{at: Vector2 (the door on its wall), facing (degrees, as castle.json
## "build": 0 on the north wall facing +z, 180 south, 90 west, -90 east), wall ("n", "s", "w", "e" or ""), arrive:
## Vector2 (where you stand coming in), wide, high, to (the room it leads to), kind ("door", "arch", "magic"), built
## (castle.json builds it), guess (true: no door to go by, "at" is the wall by where you arrive)}]. Every door has "at"
## unless the room says nothing of where it is. The list is the kit's own copy.
func doors() -> Array:
	return st.doors().duplicate(true)

## the things you can use here: [{i (its number in room.data.ix), at: Vector2, y, label, out (it takes you to
## another room)}]. A web room's things have no "pos": they are where their meshes are. Gathered once.
func things() -> Array:
	return st.things()

## is p at least r metres from every door, arrival spot, the place you start and every thing you can use? (Gathered
## once a room, so it is cheap to ask thousands of times.)
func clear(p: Vector2, r: float) -> bool:
	return st.clear(p, r)

## how far p is from the nearest thing you can use (99 if none): fade a duck or a dip out near one, so your eye does not
## move while you aim at it
func thing_near(p: Vector2) -> float:
	var best := 99.0
	for t in st.things():
		best = minf(best, p.distance_to(t.at))
	return best

## a wall's inner face: z for "n" and "s", x for "w" and "e" (on_wall() and wall_runs() measure from these)
func wall_face(side: String) -> float:
	return st.wall_face(side)

## which wall p (x, z) is on, within tol metres of its face ("" if none, or in a web room)
func wall_of(p: Vector2, tol := 0.4) -> String:
	return st.wall_of(p, tol)

## what of the room's own model stands against a wall (windows, maps, pictures, shelves, panelling): [{wall, box: AABB
## (room space), from, to (along the wall, as wall_runs), low, high (y), deep (how far it stands into the room), lining
## (thin and along most of the wall: wainscot, a rail), name, node}]. Empty in a web room.
func wall_boxes() -> Array:
	return st.wall_boxes()

## the stretches of a wall ("n", "s", "w", "e") with no door, window or anything else of the model against it (but a
## lining), as [from, to] along the wall in metres from its west or north end; each at least `least` long. Only what
## reaches between y0 and y1 counts (say 2.2 .. 9 for a run over the furniture). For putting ribs, posts and stones
## where they block nothing.
func wall_runs(wall: String, least := 0.8, y0 := -1.0, y1 := 99.0) -> Array:
	var length := W if wall in ["n", "s"] else D
	var gaps := []
	for d in st.doors():
		if not d.has("at") or d.has("guess"):
			continue
		var on: String = d.wall
		if on == "":      # (a web room's door, as the kit base always placed one)
			if absf(d.at.y - o.z) < 0.3:
				on = "n"
			elif absf(d.at.y - (o.z + D)) < 0.3:
				on = "s"
			elif absf(d.at.x - o.x) < 0.3:
				on = "w"
			elif absf(d.at.x - (o.x + W)) < 0.3:
				on = "e"
		if on == wall:
			var u: float = (d.at.x - o.x) if wall in ["n", "s"] else (d.at.y - o.z)
			gaps.append([u - d.wide * 0.5 - 0.35, u + d.wide * 0.5 + 0.35])
	for h in st.wall_boxes():
		if h.wall == wall and not h.lining and h.high > y0 and h.low < y1:
			gaps.append([h.from - 0.2, h.to + 0.2])
	gaps.sort_custom(func(a, b): return a[0] < b[0])
	var out := []
	var u0 := 0.0
	for g in gaps:
		if g[0] - u0 >= least:
			out.append([u0, g[0]])
		u0 = maxf(u0, g[1])
	if length - u0 >= least:
		out.append([u0, length])
	return out

## a point on a wall's inner face: u metres along it (from its west or north end), y up, `off` metres into the room
func on_wall(wall: String, u: float, y: float, off := 0.0) -> Vector3:
	match wall:
		"n":
			return o + Vector3(u, y, off)
		"s":
			return o + Vector3(u, y, D - off)
		"w":
			return o + Vector3(off, y, u)
	return o + Vector3(W - off, y, u)

# ------------------------------------------------------------------ you, the hour, things to do

## where your eye is, and where you stand (x, z); Vector3.ZERO before you are in the room
func eye() -> Vector3:
	return room.player.global_position if room.player != null else Vector3.ZERO

func here() -> Vector2:
	return room.player.pos if room.player != null else Vector2.ZERO

## are you walking this frame (not sat, not riding a stair)?
func moving() -> bool:
	var p = room.player
	return p != null and p.seat.is_empty() and p.ride.is_empty() and (Slot.down(self, KEY_W) or Slot.down(self, KEY_S) \
		or Slot.down(self, KEY_A) or Slot.down(self, KEY_D) or Slot.down(self, KEY_UP) or Slot.down(self, KEY_DOWN))

## the castle's hour, 0..24 (75 seconds to the hour)
func hour() -> float:
	return load("res://scripts/weather.gd").hour(room)

## 0 by day .. 1 in the dead of night
func night() -> float:
	var h := hour()
	return clampf(maxf(smoothstep(18.0, 21.0, h), 1.0 - smoothstep(5.0, 7.5, h)), 0.0, 1.0)

## "clear", "drizzle", "rain", "storm", "fog" or "snow"
func weather() -> String:
	return load("res://scripts/weather.gd").kind(room)

## something you can touch: looking at `node` from within reach shows "E  <label>" and E runs act. label is a Callable
## returning the words ("" hides it) or a String.
func touch(id: String, node: Node3D, label, act: Callable, off := Vector3.ZERO) -> void:
	var disc: Node = room.get_node_or_null("Discoveries")
	if disc == null:
		return
	disc._entry("style_" + id, node, off, label if label is Callable else (func(): return label), act)

## a line said to you in the room's own way (the small card)
func say(text: String, seconds := 5.0) -> void:
	room.say(text, seconds)

## a key prompt on the room's hint card for this frame ("C   sit down": key, three spaces, words); call it every frame
## it should show. The room's own prompt (what you look at, a seat) comes first.
func prompt(text: String) -> void:
	st.prompt(text)

## k times a lamp's own energy (1 = as it was), kept through the room's hours and the castle's day (rhythm.gd)
func scale_lamp(l: Light3D, k: float) -> void:
	st.scale_lamp(l, k)

## the room's sound beds dip by db (negative; 0 puts them back), easing there over secs
func duck_beds(db: float, secs := 0.5) -> void:
	st.duck_beds(db, secs)

## a sound made here: a note or a one-shot from style_sound.gd (or any AudioStream). at = a place, or null for everywhere.
func play(stream: AudioStream, db := -12.0, pitch := 1.0, at = null) -> void:
	if stream == null:
		return
	var p: Node = AudioStreamPlayer3D.new() if at is Vector3 else AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = pitch
	p.bus = &"Effects"
	add_child(p)
	if at is Vector3:
		p.position = at
		p.max_distance = 30.0
		p.unit_size = 4.0
	p.finished.connect(p.queue_free)
	p.play()

## a made sound by name: "bell", "glass", "stone", "chime", "creak", "tick", "pluck", "drip", "whoosh" at a pitch in Hz
func note(kind: String, hz := 440.0) -> AudioStream:
	return load("res://scripts/style_sound.gd").note(kind, hz)

## a deterministic random number 0..1 for this room and a key (the same every visit)
func rnd(key) -> float:
	return float(hash(str(room.id) + str(key)) % 10007) / 10007.0
