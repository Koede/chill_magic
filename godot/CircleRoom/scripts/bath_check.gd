extends Node
## Self-check for the bath's own body, the mirror wipe and the pipe: godot --headless --path . scenes/bath.tscn -- --bath-test
## (no renderer headless, so this checks state and bone positions, not how it looks).

var bad := 0
@onready var b: Node3D = get_parent()

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	if not good:
		bad += 1

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _ready() -> void:
	await wait(1.5)
	ok("body model loaded", b.body.ready_ok)
	ok("body hidden while walking", not b.body.visible)
	# --- the mirror wipe
	var c0: float = b.mirror.cleared_amount()
	b.mirror.start_wipe()
	await wait(1.9)
	ok("wipe holds the camera and shows your body", b.mirror.wiping and b.body.visible and b.use.locked, [b.mirror.wiping, b.body.visible])
	var skel: Skeleton3D = b.body.skel
	var hand: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_R_Hand")).origin
	var glass: Vector3 = b.mirror.world_at(0.5, 0.55)
	ok("your hand is at the glass", hand.distance_to(glass) < 0.6, hand.distance_to(glass))
	await wait(3.6)
	ok("the wipe clears fog", b.mirror.cleared_amount() > c0 + 0.02, [c0, b.mirror.cleared_amount()])
	ok("wipe lets go", not b.mirror.wiping and not b.use.locked and not b.body.visible)
	# --- your body in the tub
	b.wash.enter()
	await wait(8.0)
	ok("in the tub", b.wash.on and b.floor_y < -0.3, b.floor_y)
	ok("your body shows in the tub", b.body.visible and b.body.pose == "tub")
	var hip: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Hips")).origin
	var knee: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_L_LowerLeg")).origin
	var fwd: Vector3 = -b.cam.global_transform.basis.z
	fwd.y = 0.0
	ok("knees are in front of the hips", (knee - hip).dot(fwd.normalized()) > 0.2, (knee - hip).dot(fwd.normalized()))
	ok("hips behind the eye and below it", hip.y < b.cam.global_position.y - 0.3, [hip.y, b.cam.global_position.y])
	b.wash.leave()
	await wait(5.0)
	# --- the pipe, from the settee
	b.pos = Vector2(3.2, 5.95)
	b.floor_y = 0.0
	b.eye = 1.24
	b.yaw = PI
	b.wash.on = true
	b.wash.step = 3
	b.use.seat = b.use.RSEATS[0]
	var pr = b.wash._prompt()
	ok("the wash offers the pipe after tea", pr != null and pr[0] == "ask for your pipe", pr)
	b.pipe.start()
	await wait(1.2)
	ok("pipe starts on the pick step", b.pipe.on and b.pipe.step == "pick" and b.use.locked, b.pipe.step)
	ok("your body is hidden while you smoke", not b.body.visible)
	b.pipe._press_e()            # take the first plant
	b.pipe.sel = 4
	b.pipe._show_sel()
	b.pipe._close_grinder()
	ok("grinder step", b.pipe.step == "grind" and b.pipe.herbs.size() == 1, [b.pipe.step, b.pipe.herbs])
	b.pipe.e_held = true
	await wait(3.2)
	b.pipe.e_held = false
	ok("ground, now filling", b.pipe.step == "fill", b.pipe.step)
	for i in 5:
		b.pipe._press_e()
	ok("packed, now the match", b.pipe.step == "match", b.pipe.step)
	b.pipe._press_e()
	b.pipe._press_e()
	ok("match struck", b.pipe.step == "light" and b.pipe.lit, b.pipe.step)
	b.pipe.e_held = true
	await wait(2.2)
	b.pipe.e_held = false
	ok("lit, now smoking", b.pipe.step == "smoke", b.pipe.step)
	b.pipe._press_e()
	await wait(2.0)
	b.pipe.e_held = false
	b.pipe._release_e()
	ok("a deep breath is a draw", b.pipe.draws == 1, b.pipe.draws)
	await wait(0.5)
	ok("smoke shapes appear", b.pipe.smoke_root.get_child_count() > 10, b.pipe.smoke_root.get_child_count())
	b.pipe._offer("elenwe")
	await wait(8.0)
	ok("Elenwë takes a turn and gives it back", b.pipe.guest == "" and b.pipe.draws == 2, [b.pipe.guest, b.pipe.draws])
	b.pipe._put_away()
	ok("pipe put away, camera free", not b.pipe.on and not b.use.locked and not b.wash.busy)
	print("BATH CHECK DONE, failures: ", bad)
	get_tree().quit(1 if bad else 0)
