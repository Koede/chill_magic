extends "res://scripts/wing_tree_court.gd"
## The Orchard Court's apple trees (26 Dec 2026). They were green balls on black posts. Now: four old apple trees, each
## leaning and forking its own way, leaves and red and gold fruit, a few windfalls in the grass, and strings of little
## lamps swung from crown to crown over the long table. `--noyew` shows the old trees.

const TREES := [Vector2(3.5, 3.0), Vector2(10.5, 3.2), Vector2(3.0, 9.0), Vector2(11.0, 9.0)]
const LEAF_CARDS := """shader_type spatial;
render_mode cull_disabled;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += sin(TIME * 1.1 + w.x * 2.0 + w.z * 1.7) * 0.012;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.7;
	BACKLIGHT = COLOR.rgb * 0.7;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}"""

var bulbs: StandardMaterial3D

func setup(r: Node3D) -> void:
	if Slot.has(self, "--noyew"):
		return
	room = r
	rng.seed = 409
	for pat in ["canopy*", "trunk*", "leaves*", "apple*"]:
		for n in r.find_children(pat, "MeshInstance3D", true, false):
			(n as MeshInstance3D).visible = false
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is SphereMesh and (mi.mesh as SphereMesh).radius > 0.4:
			for t in TREES:
				if Vector2(mi.global_position.x, mi.global_position.z).distance_to(t) < 1.6 and mi.global_position.y > 1.5:
					mi.visible = false
	var bark := _shaded(BARK)
	var crowns: Array[Vector3] = []
	var fruit: Array[Transform3D] = []
	var gold: Array[Transform3D] = []
	for i in TREES.size():
		var foot := Vector3(TREES[i].x, 0.0, TREES[i].y)
		var lean := Vector3(rng.randf_range(-0.35, 0.35), 0.0, rng.randf_range(-0.35, 0.35))
		var fork := foot + lean + Vector3(0, 1.45, 0)
		var pts := PackedVector3Array()
		for k in 9:
			var t := k / 8.0
			pts.append(foot.lerp(fork, t) + Vector3(sin(t * 5.0 + i) * 0.11, 0.0, cos(t * 4.0 + i * 2.0) * 0.09) * sin(t * PI))
		_limb(pts, 0.27, 0.16, bark)
		crowns.append(fork + Vector3(0, 1.3, 0))
		for s in 5:
			var a := TAU * s / 5.0 + i + rng.randf_range(-0.3, 0.3)
			var reach := rng.randf_range(0.9, 1.45)
			var rise := rng.randf_range(0.8, 1.7)
			var limb := PackedVector3Array()
			for k in 8:
				var t := k / 7.0
				limb.append(fork + Vector3(cos(a + t * 0.7) * reach * t, rise * sin(t * PI * 0.62), sin(a + t * 0.7) * reach * t))
			_limb(limb, 0.11, 0.015, bark, 6)
			for k in range(3, 8):
				for j in 62:
					var d := Vector3(rng.randfn(), rng.randfn() * 0.7, rng.randfn()) * 0.3
					sprays.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-1.0, 1.0), rng.randf() * TAU, rng.randf_range(-1.0, 1.0))).scaled(Vector3.ONE * rng.randf_range(1.1, 1.8)), limb[k] + d))
				for j in 2:
					var at := Transform3D(Basis(), limb[k] + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.35, 0.0), rng.randf_range(-0.3, 0.3)))
					(gold if i % 2 == 1 else fruit).append(at)
		for j in 7:      # windfalls
			var a := rng.randf() * TAU
			(gold if i % 2 == 1 else fruit).append(Transform3D(Basis(), foot + Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(0.4, 1.1) + Vector3(0, 0.05, 0)))
	var leaf := SurfaceTool.new()
	leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	leaf.set_normal(Vector3.UP)
	for v in [Vector3(-0.08, 0, 0), Vector3(0, 0.012, 0.045), Vector3(0.08, 0, 0), Vector3(-0.08, 0, 0), Vector3(0.08, 0, 0), Vector3(0, 0.012, -0.045)]:
		leaf.add_vertex(v)
	var cols: Array = []
	for i in 23:
		cols.append(Color("3f6a2c").lerp(Color("9db04a"), pow(rng.randf(), 1.6)).srgb_to_linear())
	_multi(leaf.commit(), _shaded(LEAF_CARDS), sprays, cols)
	_fruit(fruit, Color("c8332a"))
	_fruit(gold, Color("e0a32e"))
	bulbs = StandardMaterial3D.new()
	bulbs.albedo_color = Color("ffd796")
	bulbs.emission_enabled = true
	bulbs.emission = Color("ffa640")
	glass = bulbs
	var bulb := SphereMesh.new()
	bulb.radius = 0.022
	bulb.height = 0.056
	var cord := StandardMaterial3D.new()
	cord.albedo_color = Color("241f1a")
	var lit: Array[Transform3D] = []
	for run in [[0, 1], [2, 3], [0, 3]]:
		var a: Vector3 = crowns[run[0]]
		var b: Vector3 = crowns[run[1]]
		var sag: float = 0.7 if run[0] + run[1] != 3 else 0.55 + 0.15 * run[0]
		var line := PackedVector3Array()
		for k in 25:
			var t := k / 24.0
			line.append(a.lerp(b, t) + Vector3(0, -sag * sin(t * PI), 0))
			if k > 1 and k < 23 and k % 2 == 0:
				lit.append(Transform3D(Basis(), line[k] + Vector3(0, -0.06, 0)))
		_limb(line, 0.007, 0.007, cord, 4)
		lamps.append(_light(a.lerp(b, 0.5) + Vector3(0, -sag - 0.2, 0), 4.5))
	_multi(bulb, bulbs, lit, [])

func _fruit(at: Array[Transform3D], c: Color) -> void:
	var s := SphereMesh.new()
	s.radius = 0.055
	s.height = 0.1
	s.radial_segments = 10
	s.rings = 5
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.35
	_multi(s, m, at, [])
