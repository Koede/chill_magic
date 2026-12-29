extends RefCounted
## Things the tower kitchen's alcoves were missing (29 December 2026, FWI-256): the wash stand under the basin and the jug
## (they came up from the closet without it and hung in the air), a dish under its candle, iron that reads as iron on the
## stove, and the open shelves in warm cream paint. Built by bubble_kitchen.gd; -- --nofittings leaves them out.

const Kit := preload("res://scripts/fine_kit.gd")
const TOP := 0.796        # the stand's top above the kitchen's floor: the basin's and the jug's feet

## t: the wash alcove's frame at floor height (x across, z out from the kitchen's middle). The basin stands at (0, 2.62),
## the jug at (-0.16, 2.72), the candle at (0.17, 2.5); the brass rail with its towel is at z 2.43, just before the apron.
static func wash_stand(parent: Node3D, t: Transform3D) -> Node3D:
	var g := Node3D.new()
	g.name = "WashStand"
	parent.add_child(g)
	g.global_transform = t
	var oak := Kit.pbr("dark_wood", Color(0.98, 0.84, 0.72), 0.5, 0.8, 0.0, 0.55)
	var marble := Kit.pbr("marble_01", Color(0.95, 0.93, 0.88), 0.9, 0.4, 0.0, 0.35)
	var brass := Kit.pbr("brass_aged", Color(1, 0.92, 0.75), 0.3, 0.5, 0.55, 0.38)
	var u0 := -0.335
	var u1 := 0.3
	var z0 := 2.465
	var z1 := 2.845
	var um := (u0 + u1) / 2.0
	var zm := (z0 + z1) / 2.0
	Kit.put(g, Kit.block(Vector3(u1 - u0, 0.026, z1 - z0), 0.008), marble, Vector3(um, TOP - 0.013, zm), "top")
	Kit.put(g, Kit.block(Vector3(u1 - u0, 0.13, 0.018), 0.006), marble, Vector3(um, TOP + 0.065, z1 - 0.009), "splash")
	var leg := Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.017, 0.0), Vector2(0.022, 0.03), Vector2(0.014, 0.06), Vector2(0.018, 0.13), Vector2(0.018, 0.19),
		Vector2(0.012, 0.21), Vector2(0.023, 0.26), Vector2(0.021, 0.36), Vector2(0.013, 0.5), Vector2(0.021, 0.54), Vector2(0.013, 0.565), Vector2(0.022, 0.6), Vector2(0.022, 0.67), Vector2(0.0, 0.67)]), 12)
	for u in [u0 + 0.035, u1 - 0.035]:
		for z in [z0 + 0.035, z1 - 0.035]:
			Kit.put(g, leg, oak, Vector3(u, 0.0, z), "leg")
			Kit.put(g, Kit.block(Vector3(0.046, 0.115, 0.046), 0.004), oak, Vector3(u, 0.704, z), "post")
		Kit.put(g, Kit.block(Vector3(0.018, 0.1, z1 - z0 - 0.09), 0.003), oak, Vector3(u, 0.706, zm), "side")
	Kit.put(g, Kit.block(Vector3(u1 - u0 - 0.09, 0.1, 0.018), 0.003), oak, Vector3(um, 0.706, z0 + 0.035), "apron")
	Kit.put(g, Kit.block(Vector3(u1 - u0 - 0.09, 0.1, 0.018), 0.003), oak, Vector3(um, 0.706, z1 - 0.035), "back")
	Kit.put(g, Kit.block(Vector3(u1 - u0 - 0.03, 0.018, z1 - z0 - 0.03), 0.004), oak, Vector3(um, 0.165, zm), "shelf")
	# the towel rail's two brass arms, from the apron to the rail
	for u in [-0.24, 0.2]:
		Kit.put(g, Kit.block(Vector3(0.012, 0.014, 0.06), 0.003), brass, Vector3(u, 0.679, 2.452), "arm")
	# below: an enamelled pail with a blue rim, and three folded towels
	var enamel := Kit.flat(Color("efe9da"), 0.3)
	var blue := Kit.flat(Color("3c5a86"), 0.35)
	var pail := Vector3(-0.17, 0.174, zm)
	Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.105, 0.19), Vector2(0.101, 0.19), Vector2(0.072, 0.012), Vector2(0.0, 0.012)]), 24), enamel, pail, "pail")
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.099
	hoop.outer_radius = 0.111
	hoop.rings = 24
	hoop.ring_segments = 8
	Kit.put(g, hoop, blue, pail + Vector3(0, 0.19, 0), "pail rim")
	for k in 3:
		var cloth := Kit.pbr("rough_linen", [Color("d8cbb0"), Color("a8b49a"), Color("c79a8c")][k], 0.4, 0.8, 0.0, 1.0)
		Kit.put(g, Kit.block(Vector3(0.2 - k * 0.012, 0.042, 0.25 - k * 0.012), 0.018), cloth, Vector3(0.13, 0.196 + k * 0.043, zm), "towel", 0.03 * (k - 1))
	# the candle's dish and stub (its wax was left hanging), and a cake of soap behind it
	var dish := Vector3(0.178, TOP, 2.512)
	Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.042, 0.0), Vector2(0.056, 0.012), Vector2(0.052, 0.013), Vector2(0.039, 0.004), Vector2(0.0, 0.004)]), 20), brass, dish, "candle dish")
	Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.023, 0.0), Vector2(0.021, 0.03), Vector2(0.02, 0.052), Vector2(0.014, 0.05), Vector2(0.0, 0.047)]), 16), Kit.flat(Color("f3e6c8"), 0.6), dish + Vector3(0, 0.004, 0), "candle stub")
	Kit.put(g, Kit.block(Vector3(0.075, 0.024, 0.05), 0.01), Kit.flat(Color("b9cf9f"), 0.5), Vector3(0.225, TOP + 0.013, 2.73), "soap", 0.35)
	return g

## the stove's iron was made for a world with a sky to reflect: under a roof it went black, door, drum and all
static func iron(stove: Node3D) -> int:
	var n := 0
	var made := {}
	for mi: MeshInstance3D in stove.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if not m is BaseMaterial3D or m.metallic < 0.4 or m.metallic > 0.75 or m.emission_enabled or m.albedo_color.r < 0.9 or m.albedo_color.r - m.albedo_color.b > 0.15:      # (not the copper and brass on it)
				continue
			if not made.has(m):
				made[m] = Kit.pbr("cast_iron", Color(0.72, 0.7, 0.69), 0.4, 1.0, 0.1, 0.62)
			if mi.material_override != null:
				mi.material_override = made[m]
			else:
				mi.set_surface_override_material(i, made[m])
			n += 1
	return n
