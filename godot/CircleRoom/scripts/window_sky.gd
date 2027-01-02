extends RefCounted
## What the sky in a window (shaders/wing_window.gdshader) looks like at an hour of the castle's clock (11 Dec 2026).
## The shader knew a night sky and a golden one; rooms without moods of their own showed the night all day, and the
## East Hall showed the golden sky from morning to evening. Now: dark until first light, a short golden dawn, a blue
## day with white cloud, a golden hour that runs into dusk, then night again.

## {"day": 0..1 broad daylight, "gold": 0..1 the low sun's glow, "warm": the room's lamplight caught in the rain beads}
static func at(h: float, raining := false) -> Dictionary:
	h = fposmod(h, 24.0)
	var day := smoothstep(6.0, 8.2, h) * (1.0 - smoothstep(17.2, 19.6, h))
	var gold := maxf(_bell(h, 6.9, 1.3), _bell(h, 18.5, 1.5))
	if raining:      # cloud hides the low sun
		gold *= 0.4
	return {"day": day, "gold": gold, "warm": 0.55 * (1.0 - day)}

static func _bell(h: float, c: float, w: float) -> float:
	var x := clampf(1.0 - absf(h - c) / w, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

static func apply(m: ShaderMaterial, h: float, raining := false) -> void:
	var s := at(h, raining)
	m.set_shader_parameter("uDay", s.day)
	m.set_shader_parameter("uGold", s.gold)
	m.set_shader_parameter("uWarm", s.warm)
	m.set_shader_parameter("uLight", light(s.day, s.gold))

## the outdoors against the room: a photograph of a lit room has its windows glaring by day and nearly black by night
static func light(day: float, gold: float) -> float:
	return lerpf(lerpf(0.2, 1.15, gold), 1.7, day)
