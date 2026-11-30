extends Node
## Self-check for the bath's own body and the mirror wipe: godot --headless --path . scenes/bath.tscn -- --bath-test
## The pipe has its own check (pipe_check.gd).
## (no renderer headless, so this checks state and bone positions, not how it looks).

var bad := 0
@onready var b: Node3D = get_parent()

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	Slot.result(self, what, good)
	if not good:
		bad += 1

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _ready() -> void:
	await wait(1.5)
	ok("body model loaded", b.body.ready_ok)
	ok("your body wears a solid linen wrap", b.body.root.find_child("Wrap", true, false) != null)
	ok("body hidden while walking", not b.body.visible)
	# --- the mirror wipe
	var c0: float = b.mirror.cleared_amount()
	b.mirror.start_wipe()
	await wait(1.9)
	ok("wipe holds the camera and shows your body", b.mirror.wiping and b.body.visible and b.use.locked, [b.mirror.wiping, b.body.visible])
	var skel: Skeleton3D = b.body.skel
	var hand: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_R_Hand")).origin
	var at: Vector3 = b.cam.global_transform.affine_inverse() * hand
	ok("your hand wipes at the edge of the view", at.x > 0.15 and at.y < -0.1 and at.z < -0.2, at)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		ok("the reflection is a picture, not one flat colour", b.mirror.reflection_spread() > 0.04, b.mirror.reflection_spread())
	await wait(3.6)
	ok("the wipe clears fog", b.mirror.cleared_amount() > c0 + 0.02, [c0, b.mirror.cleared_amount()])
	ok("wipe lets go", not b.mirror.wiping and not b.use.locked and not b.body.visible)
	# --- your body in the tub (the recorded wash brings its own, so this is for the plainer wash)
	if not (b.wash is BathTake):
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
	print("BATH CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)
