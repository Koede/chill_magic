extends "res://scripts/walker.gd"
## The circle room's walking with the blockout kitchen bubble added (-- --bubble): see bubble_kitchen.gd.
## You come and go only by the stair; either side of it, under the arch, the ledge has a rail.

const B := preload("res://scripts/bubble_kitchen.gd")

func floor_at(p: Vector2) -> float:
	var y := B.floor_at(p)
	return super.floor_at(p) if is_nan(y) else y

# up in the bubble, or on its stair
func in_bubble(q: Vector2) -> bool:
	var v := B.rel(q)
	if v.length() > B.R2 - BODY - 0.02:
		return false
	return absf(B.off_axis(v)) <= B.PHI or B.tower_r(q) >= B.SOFFIT + BODY

func _tower_ok(q: Vector2) -> bool:
	return super.collide(q).distance_to(q) < 0.0001

func collide(p: Vector2) -> Vector2:
	if up or (hands != null and hands.nook.inside and p.x > 30.0):
		return super.collide(p)
	var o := B.flat2(B.mid())
	var c := B.flat2(B.C)
	if not (in_bubble(p) or _tower_ok(p)):
		var v := p - o
		var lim := B.R2 - BODY - 0.02
		var tries := [super.collide(p), o + v.normalized() * minf(v.length(), lim), c + (p - c).normalized() * (B.SOFFIT + BODY + 0.001)]
		for s in [-1.0, 1.0]:      # onto the stair, at the same distance from the bubble's middle
			tries.append(o + B.flat2(B.dir(B.TH + 180.0 + s * B.PHI)) * minf(v.length(), lim))
		var best: Vector2 = tries[0]
		var near := INF
		for q in tries:
			if (in_bubble(q) or _tower_ok(q)) and q.distance_to(p) < near:
				best = q
				near = q.distance_to(p)
		p = best
	# the stair's sides: its rails, from the ledge down to the foot
	for side in [-1.0, 1.0]:
		var d := B.flat2(B.dir(B.TH + 180.0 + side * B.PHI))
		var along := clampf((p - o).dot(d), B.R_TOP, B.R_FOOT)
		var on := o + d * along
		var away := p - on
		# out under the bubble's own ceiling the stair's side is a single low step, and open
		if away.length() < BODY and away.length() > 0.0001 and B.tower_r(on) < B.SOFFIT + BODY:
			p = on + away.normalized() * BODY
	# the tea table, and Juniper's cushion beside it
	for circle in [[o, 0.36], [B.juniper_spot(), 0.2]]:
		var w: Vector2 = p - circle[0]
		if w.length() < circle[1] + BODY and w.length() > 0.0001:
			p = circle[0] + w.normalized() * (circle[1] + BODY)
	return p
