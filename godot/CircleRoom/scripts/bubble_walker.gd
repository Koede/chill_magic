extends "res://scripts/walker.gd"
## The circle room's walking with the blockout kitchen room added (-- --bubble): see bubble_kitchen.gd.

const B := preload("res://scripts/bubble_kitchen.gd")

func floor_at(p: Vector2) -> float:
	var y := B.floor_at(p)
	return super.floor_at(p) if is_nan(y) else y

func collide(p: Vector2) -> Vector2:
	if up or (hands != null and hands.nook.inside and p.x > 30.0):
		return super.collide(p)
	var o := B.flat2(B.mid())
	var c := B.flat2(B.C)
	var n := B.flat2(B.dir(B.TH))
	var s := B.flat2(B.across(B.TH))
	var lim := B.R2 - BODY - 0.02
	var wide := B.RAD * sin(deg_to_rad(B.HALF)) - BODY - 0.02
	var v := p - o
	var al := (p - c).dot(n)
	var la := (p - c).dot(s)
	if not (v.length() <= lim or (al > 1.75 and al < 2.6 and absf(la) <= wide)):
		var q := super.collide(p)
		if (p - c).length() > B.RAD - BODY - 0.02 and q.distance_to(p) > 0.0001:
			for other in [o + v.normalized() * lim, c + n * clampf(al, 1.75, 2.6) + s * clampf(la, -wide, wide)]:
				if other.distance_to(p) < q.distance_to(p):
					q = other
		p = q
	# the curbs and rails either side of the steps
	for side in [-1.0, 1.0]:
		var d := B.flat2(B.dir(B.TH + 180.0 + side * B.PHI))
		var on := o + d * clampf((p - o).dot(d), B.R2, 2.3)
		var away := p - on
		if away.length() < BODY and away.length() > 0.0001:
			p = on + away.normalized() * BODY
	# the tea table, and Juniper's cushion beside it
	for circle in [[o, 0.34], [B.flat2(B.frame(219, B.mid()) * Vector3(0.32, 0, 0.69)), 0.2]]:
		var w: Vector2 = p - circle[0]
		if w.length() < circle[1] + BODY and w.length() > 0.0001:
			p = circle[0] + w.normalized() * (circle[1] + BODY)
	return p
