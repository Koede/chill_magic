extends Node
## A whole wing room, looked over for a person to judge: one of nine passes of the 3 x 3 room sweep (as sweep_check.gd
## for the circle room).
##   xvfb-run godot --path . res://scenes/wings/<room>.tscn -- --wingsweeptest --room=<room> --pass=<0..8> [--out=<folder>] [--photos=0]
## On every floor of the room the reachable cells are split 3 x 3; each pass stands once in each ninth (nudged
## differently per pass), photographs eight ways round (starting at a different angle per pass), up and down in three
## of them, then lets the room run sped up for 20 game seconds. Pass p takes the room's mood p mod (moods + 1), the
## last being the room as it opens. Nothing passes or fails: shots.json says where each picture was taken.

var room
var me
var out := "res://shots/sweep"
var pass_ := 0
var log_ := []
var n := 0

func wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout

func frames(k: int) -> void:
	for i in k:
		await get_tree().process_frame

func arg(name_: String) -> String:
	for a in Slot.args(self):
		if a.begins_with(name_):
			return a.trim_prefix(name_)
	return ""

func shot(tag: String) -> void:
	var t0 := Time.get_ticks_usec()
	await frames(3)
	var ms := (Time.get_ticks_usec() - t0) / 3000.0
	var img := get_viewport().get_texture().get_image()
	n += 1
	var file := "%03d_%s.png" % [n, tag]
	img.save_png(out + "/" + file)
	log_.append({"file": file, "level": me.level, "x": snappedf(me.pos.x, 0.01), "z": snappedf(me.pos.y, 0.01), "yaw": snappedf(rad_to_deg(me.yaw), 1),
		"pitch": snappedf(rad_to_deg(me.pitch), 1), "prompt": room.hint.text if room.hint.visible else "", "frame_ms": snappedf(ms, 0.1)})

func stand(lv: int, p: Vector2, yaw: float, pitch: float) -> void:
	me.level = lv
	me.pos = p
	me.floor_y = me.height(p)
	me.yaw = yaw
	me.pitch = pitch
	await frames(4)

func _ready() -> void:
	room = get_parent()
	me = room.player
	pass_ = int(arg("--pass=")) if arg("--pass=") != "" else 0
	if arg("--out=") != "":
		out = arg("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	await wait(2.0)
	var moods: Array = room.data.moods
	var m := pass_ % (moods.size() + 1)
	var mood_name := "as it opens"
	if m < moods.size():
		room.set_mood(m, true)
		mood_name = str(moods[m].id)
	await wait(0.5)
	var g: Dictionary = room.data.grid
	var info := {"room": room.id, "pass": pass_, "mood": mood_name, "levels": []}
	var rng := RandomNumberGenerator.new()
	rng.seed = 2000 + pass_
	var turn := pass_ * 5.0
	var spots := []        # [level, point]
	for lv in g.levels.size():
		var pts: Array[Vector2] = []
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for j in int(g.nz):
			for i in int(g.nx):
				if g.levels[lv].cells[j * int(g.nx) + i] == "1":
					var p := Vector2(g.x0 + i * g.cell, g.z0 + j * g.cell)
					pts.append(p)
					lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
					hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
		info.levels.append({"level": lv, "y": g.levels[lv].y, "lo": [lo.x, lo.y], "hi": [hi.x, hi.y], "cells": pts.size()})
		if pts.is_empty():
			continue
		var size := (hi - lo) / 3.0
		var mine := []
		for cz in 3:
			for cx in 3:
				var want: Vector2 = lo + Vector2((cx + rng.randf_range(0.25, 0.75)) * size.x, (cz + rng.randf_range(0.25, 0.75)) * size.y)
				var best := Vector2(INF, INF)
				for p in pts:
					if p.distance_to(want) < best.distance_to(want):
						best = p
				if mine.all(func(q): return q.distance_to(best) > 0.5):
					mine.append(best)
		for p in mine:
			spots.append([lv, p])
	print("WING SWEEP %s pass %d: %s, %d spots" % [room.id, pass_, JSON.stringify(info), spots.size()])
	for s in spots.size():
		var lv: int = spots[s][0]
		var p: Vector2 = spots[s][1]
		for k in 8:
			await stand(lv, p, deg_to_rad(turn + k * 45.0), 0.0)
			await shot("L%d_n%02d_y%03d" % [lv, s, int(turn + k * 45)])
		if s % 3 == pass_ % 3:
			await stand(lv, p, deg_to_rad(turn), deg_to_rad(75.0))
			await shot("L%d_n%02d_up" % [lv, s])
			await stand(lv, p, deg_to_rad(turn), deg_to_rad(-70.0))
			await shot("L%d_n%02d_down" % [lv, s])
	# the room left to run: whatever moves on its own
	if not spots.is_empty():
		await stand(spots[0][0], spots[0][1], deg_to_rad(turn + 180.0), 0.0)
		for k in 10:
			await shot("watch%02d" % k)
			await wait(2.0)
	var file := FileAccess.open(out + "/shots.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"info": info, "shots": log_}, "  "))
	file.close()
	print("WING SWEEP DONE %s pass %d: %d pictures" % [room.id, pass_, n])
	Slot.finish(self, 0)
