extends SceneTree
## The parity checks (FWI-74 to FWI-87): each opens the room it needs, with no hook in the game's own scripts.
##   grid_run.py --headless --path <godot/CircleRoom> --script res://scripts/parity.gd -- --lines-test
## Every check extends scripts/check_base.gd (or a check that does), prints PASS, FAIL and SKIP lines and ends with
## "<AREA> CHECK DONE"; the exit code is 1 if anything failed.

## flag -> [the check, the scene it starts in ("" for one that opens its own)]
const CHECKS := {
	"--bathsteps-test": ["bath_steps_check", "res://scenes/bath.tscn"],
	"--load-test": ["load_check", ""],
	"--lines-test": ["lines_check", "res://main.tscn"],
	"--objects-test": ["objects_check", "res://main.tscn"],
	"--interact-test": ["interact_check", "res://main.tscn"],
	"--save-test": ["save_check", ""],
	"--anim-test": ["anim_check", ""],
	"--sit-test": ["sit_check", ""],
	"--passable-test": ["passable_check", ""],
}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var wanted := OS.get_cmdline_user_args()
	for flag in CHECKS:
		if flag in wanted:
			var scene: String = CHECKS[flag][1]
			var check: Node = load("res://scripts/%s.gd" % CHECKS[flag][0]).new()
			if scene == "":
				root.add_child(check)
				return
			change_scene_to_file(scene)
			for i in 600:
				await process_frame
				if current_scene != null and current_scene.is_node_ready() and current_scene.scene_file_path == scene:
					break
			current_scene.add_child(check)
			return
	print("FAIL no parity check named: one of ", ", ".join(CHECKS.keys()))
	print("PARITY CHECK DONE, failures: 1")
	quit(1)
