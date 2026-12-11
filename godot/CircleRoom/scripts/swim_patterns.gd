class_name SwimPatterns
extends RefCounted
## The patterns the tailor cuts (scripts/swim_tailor.gd). Each is a signed distance in metres in the pose the cloth is cut in
## (x across, y up, z back; her front is -z): positive is cloth, zero is the edge. Every length is measured from the body's
## own landmarks (its bones), scaled by L.k, so the same pattern fits Elenwe and the smaller Juniper.
## A pattern is a Dictionary: cut(p, arm), band(p) (0..1, where the cloth is thicker: an elastic band), rings.

static func _seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var pa := p - a
	var ba := b - a
	return (pa - ba * clampf(pa.dot(ba) / ba.dot(ba), 0.0, 1.0)).length()

static func _s(e0: float, e1: float, x: float) -> float:
	return smoothstep(e0, e1, x)

# the arms are not cloth: the body's own arm weights say where, with the collar and the nape left to the cloth
static func _arm_cut(L: Dictionary, p: Vector3, a: float) -> float:
	return (0.5 - a) * 0.06 + (1.0 if (p.y > L.upper and absf(p.x) < 0.104 * L.k) else 0.0)

## High-waisted briefs: the waistband to just above the navel, a gently high leg that follows the crease where the leg
## begins, and a full seat. (Design bible rows 38, 63: opaque, the seat always covered.)
static func brief(L: Dictionary) -> Dictionary:
	var k: float = L.k
	var wt: float = L.spine + 0.046 * k
	var leg: float = L.leg
	return {
		"cut": func(p: Vector3, a: float) -> float:
			var ax := absf(p.x)
			var bk := _s(-0.03, 0.05, p.z)
			var waist := wt - p.y
			var front := lerpf(leg - 0.112 * k, leg + 0.030 * k, _s(0.025, 0.10, ax)) + 0.020 * _s(0.10, 0.16, ax)
			var behind := lerpf(leg - 0.116 * k, leg - 0.030 * k, _s(0.04, 0.16, ax))
			var opening := p.y - lerpf(front, behind, bk)
			var c := minf(minf(waist, opening), p.y - (leg - 0.19 * k))
			return minf(c, _arm_cut(L, p, a)),
		"band": func(p: Vector3) -> float:
			return 1.0 - _s(0.020, 0.028, wt - p.y),
		"seams": 1,
	}

## A halter top: cups on a wide band, two straps that rise to a thin collar tied at the nape, a back band that widens.
static func halter(L: Dictionary) -> Dictionary:
	var k: float = L.k
	var ub: float = L.chest - 0.011 * k
	var apex: float = L.chest + 0.78 * (L.upper - L.chest)
	var nk: float = L.neck - 0.040 * k
	return {
		"cut": func(p: Vector3, a: float) -> float:
			var ax := absf(p.x)
			var bk := _s(-0.03, 0.05, p.z)
			var front_only := (0.46 - bk) * 0.05
			var band := minf(p.y - ub, lerpf(0.044, 0.078, bk) * k + ub - p.y)
			var dome := sqrt(maxf(0.0, 1.0 - pow((ax - 0.072 * k) / (0.080 * k), 2.0)))
			var top := apex + (0.004 + 0.044 * dome) * k - 0.024 * k * (1.0 - _s(0.0, 0.05 * k, ax))
			var cup := minf(minf(p.y - ub, top - p.y), minf(ax + 0.002, 0.142 * k - ax))
			cup = minf(cup, front_only)
			var from := Vector2(0.056 * k, apex + 0.040 * k)
			var to := Vector2(0.021 * k, nk)
			var strap := minf(0.0085 * k - _seg(Vector2(ax, p.y), from, to), front_only)
			var collar := minf(0.0062 - absf(p.y - nk), 0.058 * k - ax)
			var c := maxf(maxf(band, cup), maxf(strap, collar))
			return minf(c, _arm_cut(L, p, a)),
		"band": func(p: Vector3) -> float:
			return 1.0 - _s(0.034 * k, 0.044 * k, p.y - ub),
		"rings": [{"at": Vector3(0.0, apex - 0.034 * k, -0.1), "radius": 0.0095, "wire": 0.0016, "lift": 0.0040}],
	}

## A tank top: a full-coverage bralette with wide straps over the shoulders and a scooped neck; fuller than a halter.
static func tank(L: Dictionary) -> Dictionary:
	var k: float = L.k
	var ub: float = L.chest - 0.011 * k
	var apex: float = L.chest + 0.78 * (L.upper - L.chest)
	return {
		"cut": func(p: Vector3, a: float) -> float:
			var ax := absf(p.x)
			var bk := _s(-0.03, 0.05, p.z)
			var front_only := (0.46 - bk) * 0.05
			var band := minf(p.y - ub, lerpf(0.046, 0.082, bk) * k + ub - p.y)
			var top := apex + (0.030 + 0.032 * _s(0.0, 0.066 * k, ax) - 0.09 * _s(0.078 * k, 0.118 * k, ax)) * k
			var panel := minf(minf(p.y - ub, top - p.y), 0.138 * k - ax)
			panel = minf(panel, front_only)
			var strap := minf(0.0125 * k - absf(ax - 0.066 * k), minf(p.y - (ub + 0.03 * k), L.neck - p.y))
			var c := maxf(maxf(band, panel), strap)
			return minf(c, _arm_cut(L, p, a)),
		"band": func(p: Vector3) -> float:
			return 1.0 - _s(0.036 * k, 0.046 * k, p.y - ub),
	}

## Two patterns cut as one garment: cloth where either has it, the thicker band where either does.
static func two_piece(top: Callable, bottom: Callable) -> Callable:
	return func(L: Dictionary) -> Dictionary:
		var a: Dictionary = top.call(L)
		var b: Dictionary = bottom.call(L)
		var ca: Callable = a.cut
		var cb: Callable = b.cut
		var ba: Callable = a.band
		var bb: Callable = b.band
		var out := {
			"cut": func(p: Vector3, arm: float) -> float: return maxf(ca.call(p, arm), cb.call(p, arm)),
			"band": func(p: Vector3) -> float: return minf(ba.call(p), bb.call(p)),
		}
		if a.has("rings"):
			out["rings"] = a.rings
		return out
