extends Node
## Spin the bottle's room, staged as the web room stages it (bottleTick() in web/bedroom/playable.html): the tray with
## the teapot, cups and their steam hops over to the spare cushion, the two cushions between your places slide out of
## the circle, and the bottle that stands at the table's edge is laid down in the middle. All of it goes back after.

const SECS := 1.2
# in the tea table's own frame: the tray's resting place on the spare cushion (150 degrees, as on the web)
const TRAY_TO := Vector3(-0.6409, 0.158, 0.37)
const CUSHION_OUT := 1.2             # metres from the middle of the table the two spare-side cushions move out to
const LYING_Y := 0.412

var room
var game
var bottle: Node3D                   # the bottle you spin (scripts/together_more.gd makes it)
var table: Node3D
var tray: Node3D
var standing: Node3D                 # the room model's own bottle, upright at the table's edge
var cushions := []                   # [node, home, out]
var tray_home := Vector3()
var wisps := []                      # [steam particles, home]
var clear := 0.0                     # 0 the tea things in their places, 1 moved out of the way
var lay := 0.0                       # 0 the bottle standing, 1 lying in the middle
var clear_to := 0.0
var lay_to := 0.0

func setup(g, r, b: Node3D) -> void:
	game = g
	room = r
	bottle = b
	var moves: Array = room.parts.tea.moves
	table = moves[0].n
	tray = moves[1].n
	standing = moves[2].n
	tray_home = moves[1].b.p if moves[1].b.p is Vector3 else Vector3(moves[1].b.p[0], moves[1].b.p[1], moves[1].b.p[2])
	var middle := Vector3(table.position.x, 0, table.position.z)
	# the model's cushions 6 and 7 are the ones at 118 and 250 degrees, between your places round the table
	for i in [6, 7]:
		var at: Array = moves[i].b.p
		var home := Vector3(at[0], at[1], at[2])
		var away := Vector3(home.x - middle.x, 0, home.z - middle.z).normalized() * CUSHION_OUT
		cushions.append([moves[i].n, home, Vector3(middle.x + away.x, home.y, middle.z + away.z)])
	for c in room.get_children():
		if c.get_script() != null and c.get_script().resource_path.ends_with("steam.gd"):
			for p in c.tea:
				wisps.append([p, p.global_position])

# the table is made ready: tea things away first, then the bottle goes down
func make_room() -> void:
	if clear <= 0.0:
		for w in wisps:
			w[1] = w[0].global_position
	clear_to = 1.0
	await _until(func(): return clear >= 1.0)
	lay_to = 1.0
	await _until(func(): return lay >= 1.0)

func put_back() -> void:
	lay_to = 0.0
	await _until(func(): return lay <= 0.0)
	clear_to = 0.0
	await _until(func(): return clear <= 0.0)

func _until(done: Callable) -> void:
	while not done.call():
		await get_tree().process_frame

func _process(dt: float) -> void:
	if room == null or (clear == clear_to and lay == lay_to):
		return
	var pace: float = 1000.0 if game.leaving else dt * game.quick      # leaving, it all goes straight back
	clear = move_toward(clear, clear_to, pace / SECS)
	lay = move_toward(lay, lay_to, pace / (SECS * 0.6))
	var s := smoothstep(0.0, 1.0, clear)
	var was := tray.global_position
	tray.position = tray_home.lerp(TRAY_TO, s) + Vector3.UP * 0.2 * sin(PI * s)
	var carried: Vector3 = tray.global_position - (table.global_transform * tray_home)
	for w in wisps:
		w[0].global_position = w[1] + carried
	for c in cushions:
		c[0].position = (c[1] as Vector3).lerp(c[2], s) + Vector3.UP * 0.12 * sin(PI * s)
	var k := smoothstep(0.0, 1.0, lay)
	var down := Vector3(table.global_position.x, game.TABLE.y + LYING_Y - 0.42, table.global_position.z)
	standing.visible = lay <= 0.0
	bottle.visible = lay > 0.0
	bottle.global_position = standing.global_position.lerp(down, k) + Vector3.UP * 0.06 * sin(PI * k)
	(bottle.get_child(0) as Node3D).rotation.z = -PI / 2 * k
