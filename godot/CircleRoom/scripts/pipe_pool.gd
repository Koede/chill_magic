class_name PipePool
extends MultiMeshInstance3D
## A pool of drifting billboards (Pool() in web/shared/pipe-ritual.js): each one eases toward a target while it is
## part of a smoke shape, or drifts, slows and rises once it is let go.

var count := 0
var live := 0
var next := 0
var gen: PackedInt32Array
var pos: PackedVector3Array
var vel: PackedVector3Array
var target: PackedVector3Array
var pinned: PackedByteArray
var age: PackedFloat32Array
var ttl: PackedFloat32Array
var a0: PackedFloat32Array
var s0: PackedFloat32Array
var s1: PackedFloat32Array
var drag: PackedFloat32Array
var rise: PackedFloat32Array
var twinkle: PackedFloat32Array
var colour: PackedColorArray

func setup(n: int, shader: String) -> void:
	count = n
	for a in [gen, pinned]:
		a.resize(n)
	gen.resize(n)
	pinned.resize(n)
	pos.resize(n)
	vel.resize(n)
	target.resize(n)
	for k in ["age", "ttl", "a0", "s0", "s1", "drag", "rise", "twinkle"]:
		var arr := PackedFloat32Array()
		arr.resize(n)
		set(k, arr)
	colour.resize(n)
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	q.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = q
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-4, -2, -4), Vector3(14, 8, 16))

func spawn(q: Dictionary) -> int:
	var i := next
	next = (next + 1) % count
	gen[i] += 1
	pos[i] = q.p
	vel[i] = q.get("v", Vector3.ZERO)
	colour[i] = q.color
	age[i] = 0.0
	ttl[i] = q.get("ttl", 4.0)
	a0[i] = q.get("alpha", 0.2)
	s0[i] = q.get("size", 0.05)
	s1[i] = q.get("grow", s0[i])
	drag[i] = q.get("drag", 1.4)
	rise[i] = q.get("rise", 0.0)
	twinkle[i] = q.get("twinkle", 0.0)
	pinned[i] = 1 if q.get("target", false) else 0
	if pinned[i] == 1:
		target[i] = q.p
	return i

func release(i: int, fade: float) -> void:
	pinned[i] = 0
	ttl[i] = minf(ttl[i], age[i] + fade)

func clear() -> void:
	for i in count:
		ttl[i] = 0.0
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	live = 0

func step(dt: float, time: float, slow: float) -> void:
	live = 0
	var sdt := dt * slow
	for i in count:
		if ttl[i] <= 0.0:
			continue
		age[i] += dt
		if age[i] >= ttl[i]:
			ttl[i] = 0.0
			pinned[i] = 0
			multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			continue
		live += 1
		if pinned[i] == 1:
			var v := (vel[i] + (target[i] - pos[i]) * 14.0 * dt) * exp(-5.0 * dt)
			vel[i] = v
			pos[i] += v * dt
		else:
			var v := vel[i] * exp(-drag[i] * dt)
			vel[i] = v
			pos[i] += (v + Vector3(sin(time * 0.7 + i * 1.3) * 0.02, rise[i], cos(time * 0.6 + i * 2.1) * 0.02)) * sdt
		var k := age[i] / ttl[i]
		var size := lerpf(s0[i], s1[i], minf(1.0, age[i] / (ttl[i] * 0.6)))
		var alpha := a0[i] * minf(1.0, age[i] / 0.35) * minf(1.0, (1.0 - k) / 0.4)
		if twinkle[i] > 0.0:
			alpha *= 0.55 + 0.45 * sin(time * twinkle[i] + i)
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), pos[i]))
		var c := colour[i]
		c.a = alpha
		multimesh.set_instance_color(i, c)
