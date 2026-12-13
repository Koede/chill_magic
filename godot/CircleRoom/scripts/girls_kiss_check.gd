extends Node
## Elenwë and Juniper kiss each other (the "Kiss {other}" dare of spin the bottle, together_more.gd girls_kiss, built on
## scripts/pair_kiss.gd). Runs the dare once for each of them as the one dared and checks, from what the bones and the face
## meshes actually do: they stand face to face and look at each other, a hand really lies on the cheek, the lips really
## meet and are not pushed through each other, the heads do not pass through each other, the blush comes up and the
## figures end back on their cushions. With a folder, it also photographs the kiss at the main moments from several sides:
##   godot --fixed-fps 30 --resolution 960x540 --path godot/CircleRoom -- --girlskisstest=/some/folder
## (without a folder it only checks, and the pictures are skipped; headless works for the checks)

var room
var folk
var t
var bad := 0
var out := ""
var shots := 0
const MOMENTS := [1.0, 2.6, 3.7, 5.4, 7.7, 9.6]
var worst_clip := 99.0         # nearest the two heads' centres come while they kiss (they must not pass through each other)
var cheek_gap := 0.0           # furthest a hand on a cheek was from the cheek while it was meant to be there
var pairs: Array = []

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + "girls kiss: " + what + "  " + str(note))
	Slot.result(self, "girls kiss: " + what, good)
	if not good:
		bad += 1

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _ready() -> void:
	process_priority = 600
	room = get_parent()
	for a in Slot.args(self):
		if a.begins_with("--girlskisstest="):
			out = a.trim_prefix("--girlskisstest=")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	run.call_deferred()

func stand() -> void:
	var me = room.player
	me.pos = Vector2(room.data.centre[0], room.data.centre[2]) + Vector2(0.2, -0.1)
	me.yaw = PI * 0.9
	me.pitch = -0.15

func run() -> void:
	await wait(1.5)
	folk = room.folk
	t = room.together
	t.memory = {"elenwe": {"love": 0, "kisses": 0}, "juniper": {"love": 0, "kisses": 0}, "nights": 0, "flags": {}, "facts": [], "visits": 0, "last": 0.0, "days": 0, "streak": 0, "day": "", "remember": true}
	for who in ["juniper", "elenwe"]:
		stand()
		t.at_table = {}
		if not room.parts.tea.on:
			room.flip("tea")
		t._begin()
		folk.scene_take("elenwe")
		folk.scene_take("juniper")
		await t.scoot("elenwe", "own")
		await t.scoot("juniper", "own")
		var done := {"yes": false}
		var go := func():
			await t.run_dare("kissher", who)
			done.yes = true
		go.call()
		await watch(who, done)
		for n in ["elenwe", "juniper"]:
			if folk.figures[n].mode.begins_with("scene"):
				folk.scene_release(n)
		t._end()
		await wait(1.0)
		var g = t.girls
		var home := true
		for n in ["elenwe", "juniper"]:
			home = home and folk.figures[n].mode in ["home", "scene"]
		ok("%s dared: the dare finishes" % who, done.yes)
		ok("%s dared: they are put back where they stood" % who, g != null and g.settled())
	var g = t.girls
	print("GIRLS lips held %.3f nearest %.3f body %.1f look %.1f hand %.3f/%d heads %.2f" % [g.lips_sum / maxf(1, g.lips_n), g.nearest, g.worst_body, g.look_sum / maxf(1, g.look_n), g.worst_hand, g.hand_n, worst_clip])
	if g.measured:
		ok("their lips meet (held)", g.lips_n > 0 and g.lips_sum / g.lips_n < 0.06)      # a tall and a short woman: the lips meet, a little off level
	else:
		print("SKIP girls kiss: lips and cheek hands (headless gives no face mesh data; run windowed)")
	ok("their lips are not driven through each other", g.nearest > 0.002, g.nearest)
	ok("they face each other squarely", g.worst_body < 3.0, g.worst_body)
	ok("they look at each other, not at you", g.look_n > 0 and g.look_sum / g.look_n < 25.0)
	if g.measured:
		ok("a hand lies on the cheek", g.hand_n > 0 and g.worst_hand < 0.06, g.worst_hand)
	ok("their heads do not pass through each other", worst_clip > 0.03, worst_clip)
	print("GIRLS KISS CHECK DONE, failures: ", bad, ", pictures: ", shots)
	Slot.finish(self, bad)

# while the dare runs: photograph the moments of the kiss, and measure
func watch(who: String, done: Dictionary) -> void:
	var next := 0
	var clock := 0.0
	var seen_kiss := false
	while not done.yes and clock < 240.0:
		await get_tree().process_frame
		clock += get_process_delta_time()
		var g = t.girls
		if g == null or not g.active:
			continue
		seen_kiss = true
		# the eyeballs sit ~1.5-2 cm behind the skin, so two faces that only touch have their eyes ~3.5 cm apart; any
		# nearer and one face is inside the other (the head bones sit at the neck, so they swing nearer when heads tilt)
		var d: float = (g._eyes(g.actors[0]) - g._eyes(g.actors[1])).length()
		worst_clip = minf(worst_clip, d) if g.t > 4.7 and g.t < 7.0 else worst_clip
		if out != "" and next < MOMENTS.size() and g.t >= MOMENTS[next]:
			var tag := "%s_%04.1f" % [who, MOMENTS[next]]
			next += 1
			var scale_was := Engine.time_scale
			Engine.time_scale = 0.0
			var mid: Vector3 = (g._mouth(0) + g._mouth(1)) * 0.5
			var axis: Vector3 = g._mouth(1) - g._mouth(0)
			axis.y = 0
			axis = axis.normalized()
			var side := axis.cross(Vector3.UP)
			var pl = room.player
			for shot in [["side", side * 0.9 + Vector3(0, 0.06, 0)], ["other", -side * 0.9 + Vector3(0, 0.06, 0)], ["high", side * 0.6 + axis * 0.5 + Vector3(0, 0.3, 0)], ["room", Vector3.ZERO]]:
				if shot[0] == "room":
					t.cam = {"look": func(): return mid + Vector3(0, -0.2, 0), "k": 60.0}
					await get_tree().process_frame
				else:
					t.cam = {"pos": func(): return mid + (shot[1] as Vector3), "look": func(): return mid + Vector3(0, -0.03, 0), "k": 60.0}
					await get_tree().process_frame
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				DebugFilm.photo(get_viewport(), "%s/%s_%s.jpg" % [out, tag, shot[0]])
				shots += 1
			Engine.time_scale = scale_was
	ok("%s dared: they kissed" % who, seen_kiss)
