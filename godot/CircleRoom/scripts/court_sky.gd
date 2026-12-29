extends Node3D
## A courtyard under the castle's one sky (court-kit.js; taken out of the garden's script on 29 Dec 2026 so every court has
## it): the hour and the weather put together from the recordings, and the rain that falls round you. The garden's own
## script extends this; every other court gets one of its own from wing.gd. Before it, a court always opened at golden hour,
## and took the whole castle's clock there with it.

const HEAVY := {"rain_drizzle": 0.34, "rain_steady": 0.7, "rain_storm": 1.0}

var room: Node3D
var rain := CPUParticles3D.new()

func setup(r: Node3D) -> void:
	room = r
	make_rain()

func make_rain() -> void:
	rain.emitting = false
	rain.amount = 1800
	rain.lifetime = 0.8
	rain.local_coords = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(11, 0.2, 11)
	rain.direction = Vector3(-0.08, -1, 0)
	rain.spread = 1.0
	rain.gravity = Vector3.ZERO
	rain.initial_velocity_min = 11.0
	rain.initial_velocity_max = 14.0
	rain.particle_flag_align_y = true
	var streak := QuadMesh.new()
	streak.size = Vector2(0.008, 0.38)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.74, 0.8, 0.9, 0.32)
	streak.material = m
	rain.mesh = streak
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)

## The hour and the weather are chosen apart (court-kit.js targetFor). The recordings have every hour in clear weather and
## every weather at golden hour; this puts the two together with the web page's own sums.
const LAMP := {"time_dawn": 0.55, "time_day": 0.0, "time_golden": 0.3, "time_night": 1.0, "time_moon": 1.0}
var hour := "time_golden"
var weather := "rain_off"

func recorded(id: String) -> Dictionary:
	for m in room.data.moods:
		if m.id == id:
			return m
	return {}

static func _dull(c: Array, t: float) -> Array:
	var lum: float = (c[0] + c[1] + c[2]) / 3.0
	return [lerpf(c[0], 0.40 * lum * 1.6 + 0.02, t), lerpf(c[1], 0.42 * lum * 1.6 + 0.02, t), lerpf(c[2], 0.46 * lum * 1.6 + 0.03, t)]

func both(m: Dictionary) -> Dictionary:
	return _misty(_both(m))

## In the rain the courtyard goes quiet and misty: the fog thickens and the mist shader shows, more the harder it rains
## (nobody is out in it either: residents.gd, RainyDay). Dry weather and the recorded fog day are left as they are.
func _misty(o: Dictionary) -> Dictionary:
	var r: float = HEAVY.get(weather, 0.0)
	if r <= 0.0 or not o.has("env") or not o.env.has("fog"):
		return o
	var out: Dictionary = o.duplicate(true)
	out.env.fog.density *= 1.0 + 1.6 * r
	if out.env.has("sky") and out.env.sky.has("uMist"):
		out.env.sky.uMist = maxf(float(out.env.sky.uMist), 0.3 + 0.35 * r)
	return out

func _both(m: Dictionary) -> Dictionary:
	if str(m.id).begins_with("time_"):
		hour = m.id
	else:
		weather = m.id
	var p := recorded(hour)
	var clear := recorded("time_golden")
	var wet := recorded(weather)
	if weather == "rain_off" or p.is_empty() or wet.is_empty():
		return _named(p, m) if not p.is_empty() else m
	if hour == "time_golden":
		return _named(wet, m)
	var r: float = HEAVY.get(weather, 0.0)
	var mist := 1.0 if weather == "rain_fog" else 0.0
	if weather == "rain_snow":      # snow (scripts/weather_room.gd): a low white sky, no rain falling
		r = 0.5
		mist = 0.35
	var w := maxf(r * 0.8, mist * 0.55)
	var o: Dictionary = p.duplicate(true)
	var sun: Dictionary = o.lights.n1
	var moon: Dictionary = o.lights.n3
	var sky: Dictionary = o.env.sky
	var moon_i: float = moon.intensity
	sun.intensity *= (1.0 - 0.82 * r) * (1.0 - 0.75 * mist)
	moon.intensity *= 1.0 - 0.55 * r
	o.env.exposure *= 1.0 - 0.2 * r
	o.env.fog.color = _dull(o.env.fog.color, w * 0.5)
	o.env.fog.density *= 1.0 + 1.4 * r + 7.0 * mist
	# the clouds' lit side keeps the sun's and the moon's share of it, and follows the dulled horizon for the rest
	var horizon: Array = _dull(sky.uHor, w * 0.85)
	for j in 3:
		sky.uCloudLit[j] += (horizon[j] - sky.uHor[j]) * 0.75 + moon.color[j] * (moon.intensity - moon_i) * 0.12
	sky.uHor = horizon
	var top: Array = _dull(sky.uTop, w)
	var lit: float = 1.0 if sun.intensity > 0.05 else 0.5
	sky.uTop = top
	sky.uCloudDark = [(top[0] * 0.8 + 0.02) * lit, (top[1] * 0.8 + 0.02) * lit, (top[2] * 0.8 + 0.03) * lit]
	sky.uStars *= (1.0 - r) * (1.0 - mist)
	sky.uCloud = clampf(sky.uCloud + r * 0.9, 0.0, 1.0)
	sky.uMoon *= 1.0 - 0.85 * r - 0.8 * mist
	sky.uMist = mist
	var lamp := clampf(LAMP.get(hour, 0.3) + r * 0.22 + mist * 0.15, 0.0, 1.0)
	for n in o.lights:
		var l: Dictionary = o.lights[n]
		if l.type == "hemisphere":
			l.color = _dull(l.color, w * 0.6)
			l.intensity *= (1.0 - 0.3 * r) * (1.0 + 0.1 * mist)
		elif l.type == "point":
			var was: float = LAMP.get(hour, 0.3)
			l.intensity = l.intensity * lamp / was if was > 0.0 else clear.lights[n].intensity * lamp / 0.3
	# whatever the weather itself changes: wet stone, the mist's specks, the rain's
	for n in wet.looks:
		if JSON.stringify(wet.looks[n]) != JSON.stringify(clear.looks.get(n, {})):
			o.looks[n] = wet.looks[n]
	return _named(o, m)

## looks and lights of one, name and words of the other; the rain's sound is the weather's
func _named(o: Dictionary, m: Dictionary) -> Dictionary:
	var out := o.duplicate()
	out.id = weather if weather != "rain_off" else hour
	out.label = m.label
	out.toast = m.toast
	return out

func mood(id: String) -> void:
	var heavy: float = HEAVY.get(id, 0.0)
	rain.emitting = heavy > 0.0
	rain.visible = heavy > 0.0
	if heavy > 0.0:
		rain.amount = int(2600 * heavy)

func _process(_dt: float) -> void:
	rain.global_position = room.player.global_position + Vector3(0, 5.5, 0)
