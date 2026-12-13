extends "res://scripts/check_base.gd"
## The walk-in closet, played (Forest, 11 Dec 2026: real clothes, a hatch that leads somewhere, a mirror that draws less):
##   godot --headless --fixed-fps 30 --path . -- --closettest
## The garments are real cloth (closed bodies with textures, no flat boards left showing); the mirror's picture is drawn
## only while it is in your view, about twelve times a second up close and once a second from across the room; E at the
## hatch takes you up into the Attic Loft, and the loft's hatch brings you back down into the closet.

const B := preload("res://scripts/bubble_kitchen.gd")
const Castle := preload("res://scripts/castle.gd")

var room
var me

func face(from: Vector3, at: Vector3) -> void:
	me.up = false
	me.floor_y = 0.0
	me.pos = Vector2(from.x, from.z)
	me.position = Vector3(from.x, me.EYE, from.z)
	var d: Vector3 = at - me.position
	me.yaw = atan2(-d.x, -d.z)
	me.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await frames(4)

## [pictures drawn, game seconds, frames] over `secs` of game time (checks may run the clock faster than the frames)
func draws_over(secs: float) -> Array:
	var c0: int = room.player.hands.cozy.glass_drawn
	var t := 0.0
	var f := 0
	while t < secs:
		await get_tree().process_frame
		t += get_process_delta_time()
		f += 1
	return [room.player.hands.cozy.glass_drawn - c0, t, f]

func _ready() -> void:
	room = get_parent()
	me = room.player
	await wait(3.0)
	for i in 60:
		if not me.occupied():
			break
		await wait(0.5)
	var k := B.frame(90, B.C)
	# ---- the clothes
	var cloth := 0
	var textured := 0
	for mi in room.find_children("garment *", "MeshInstance3D", true, false):
		cloth += 1
		var m = mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(0)
		if m != null and m.albedo_texture != null and m.normal_texture != null:
			textured += 1
	ok("the closet's garments are real cloth: nine of them", cloth == 9, cloth)
	ok("every garment is textured (albedo and normal maps)", textured == cloth and cloth > 0, textured)
	var inv := k.affine_inverse()
	var boards := []
	for n in ["n2145", "n2146", "n2151", "n2156", "n2162", "n2165", "n253", "n258"]:
		var node = room.nodes.get(n)
		if node != null and node.is_visible_in_tree():
			boards.append(n)
	ok("none of the model's flat clothes still shows", boards.is_empty(), boards)
	# ---- the mirror: drawn only while seen
	var glass: Vector3 = room.player.hands.cozy.glass.global_position
	await face(k * Vector3(0.0, 0.0, 2.95), k * Vector3(-0.8, 1.3, 2.95))      # in front of it, looking away at the rail
	await frames(10)
	var away: Array = await draws_over(2.0)
	ok("the mirror is not drawn while you look away from it", away[0] == 0, away)
	await face(k * Vector3(0.0, 0.0, 2.95), glass)
	var near: Array = await draws_over(3.0)
	var most: int = mini(near[2], ceili(near[1] / 0.08) + 1)
	ok("up close it is drawn at most about twelve times a second, not every frame", near[0] <= most and near[0] >= mini(near[2], int(near[1] * 12.5)) / 2 and (near[2] / near[1] < 14.0 or near[0] < near[2]), [near, most])
	var across: Vector3 = B.C + (k.basis * Vector3(0, 0, 1)) * -0.2
	await face(Vector3(across.x, 0, across.z) + (glass - across).normalized() * 0.0, glass)
	var far: Array = await draws_over(4.0)
	ok("from across the room about once a second", far[0] >= 2 and far[0] <= 5, far)
	# ---- the clothes sway: still until you pass, swinging when you walk by the rail, and settling again
	var closet = null
	for c in room.player.hands.get_children():
		if c.get_script() != null and str(c.get_script().resource_path).ends_with("closet_dress.gd"):
			closet = c
	ok("the closet's clothes are hung to swing (nine on hooks)", closet != null and closet.swing.size() == 9, closet.swing.size() if closet != null else -1)
	if closet != null:
		await face(k * Vector3(0.0, 0.0, 2.3), k * Vector3(-0.6, 1.0, 3.4))
		await wait(1.0)
		ok("they hang still while nobody is near", closet.swing_now() < 0.001, closet.swing_now())
		# walk down the closet past the rail, 0.5 m from it, at a walking pace (the way a body moves: frame by frame)
		var top := 0.0
		for i in 40:
			var pz: float = 2.3 + i * 0.03
			var pw: Vector3 = k * Vector3(-0.1, 0.0, pz)
			me.pos = Vector2(pw.x, pw.z)
			me.position = Vector3(pw.x, me.EYE, pw.z)
			await get_tree().process_frame
			top = maxf(top, closet.swing_now())
		ok("walking past the rail sets the clothes swinging", top > 0.04, top)
		ok("but not wildly", top < 0.5, top)
		await wait(1.0)
		var later: float = closet.swing_now()
		await wait(12.0)
		ok("the swing dies away", closet.swing_now() < 0.35 * maxf(later, 0.05) and closet.swing_now() < 0.05, [top, later, closet.swing_now()])
		# standing in the doorway: nothing moves
		await wait(5.0)
		ok("and is still again", closet.swing_now() < 0.02, closet.swing_now())
		var cloak: Node3D = closet.swing[closet.swing.size() - 1].node
		closet.push(k * Vector3(0.7, 1.5, 2.35), Vector3(-1, 0, 0), 0.6)
		await wait(0.6)
		ok("the cloak on its peg swings too, and keeps hanging from the peg", closet.swing_now() > 0.02 and cloak.position.distance_to(Vector3(0.7, 1.53, 2.35)) < 0.001, [closet.swing_now(), cloak.position])
		# the sconce by the door lights the cloak: the cloak lies inside its range, with nothing of the room's shadow to block it
		ok("a lit sconce above the pegs", closet.sconce != null and closet.sconce.light_energy > 0.2 and closet.sconce.is_visible_in_tree(), closet.sconce.light_energy if closet.sconce != null else -1)
		var cd: float = closet.sconce.global_position.distance_to(cloak.global_position + Vector3(0, -0.3, 0))
		ok("and the cloak is within its light", cd < closet.sconce.omni_range * 0.6, cd)
	# ---- the hatch, up: E in front of it takes you into the Attic Loft
	var hatch: Vector3 = k * Vector3(0.2, 1.25, 3.85)
	await face(k * Vector3(0.2, 0.0, 3.25), hatch)
	await frames(6)
	ok("standing at the hatch, it is offered", me.target == "attic_hatch", [me.target, me.words(me.target) if me.target != "" else ""])
	var tree := get_tree()
	reparent.call_deferred(tree.root)      # this check leaves with the room: to the root first, to follow you up
	await tree.process_frame
	await tap(KEY_E)
	var attic: String = Castle.room("attic").scene
	var until := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < until and not (tree.current_scene != null and tree.current_scene.scene_file_path == attic and tree.current_scene.is_node_ready()):
		await tree.process_frame
	ok("E at the hatch takes you up into the Attic Loft", tree.current_scene != null and tree.current_scene.scene_file_path == attic, tree.current_scene)
	if tree.current_scene == null or tree.current_scene.scene_file_path != attic:
		done("CLOSET")
		return
	await wait(2.0)
	var r = tree.current_scene
	var a: Array = Castle.door("attic/hatch").arrive
	ok("you come up at the loft's hatch", Vector2(r.player.pos).distance_to(Vector2(a[0], a[1])) < 0.6, [r.player.pos, a])
	# ---- and down again: the loft's hatch door brings you into the closet
	var b: Array = Castle.door("attic/hatch").build
	r.player.pos = Vector2(float(b[0]), float(b[2]) - 1.0)
	r.player.yaw = PI      # facing the south wall and its hatch, looking down at it (it is a low one)
	r.player.pitch = -0.55
	r.player._place()
	await frames(8)
	var i_h := -1
	for i in r.data.ix.size():
		if str(r.data.ix[i].label) == "lift the hatch over your closet" or str(r.data.ix[i].label).contains("hatch to your room"):
			i_h = i
	print("attic hatch: thing %d, picked %d, you at %s yaw %.2f, usable %s, in sight %s" % [i_h, Castle.pick(r, r.player), r.player.position, r.player.yaw,
		r.player.usable(i_h) if i_h >= 0 else false, r.player.in_sight(i_h) if i_h >= 0 else false])
	ok("facing the loft's hatch, it is offered", i_h >= 0 and Castle.pick(r, r.player) == i_h, i_h)
	await tap(KEY_E)
	until = Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < until and not (tree.current_scene != null and tree.current_scene.scene_file_path == "res://main.tscn" and tree.current_scene.is_node_ready()):
		await tree.process_frame
	ok("the loft's hatch brings you down to your room", tree.current_scene != null and tree.current_scene.scene_file_path == "res://main.tscn", tree.current_scene)
	if tree.current_scene != null and tree.current_scene.scene_file_path == "res://main.tscn":
		await wait(3.0)
		var p: Vector2 = tree.current_scene.player.pos
		var want: Vector3 = k * Vector3(0.2, 0.0, 3.05)
		ok("you land in the closet, in front of the bench", p.distance_to(Vector2(want.x, want.z)) < 0.35, [p, want])
	done("CLOSET")
