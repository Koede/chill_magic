extends "res://scripts/hall_dress.gd"
## The Observatory at the top of the Star Tower (12 Dec 2026, the roof audit). The generated room (from the web page's
## towers/observatory.js) is finished in painted pictures with no relief or roughness: a wavy cartoon grain on the dome's
## lining, a flat copper paint on its ribs and slot leaves, painted planks underfoot, flat beige for the stone, flat
## colours for the iron and the orrery's brass, and its windows look out on a painted sky with painted headlands that
## keeps to the room's mood rather than the castle's clock.
##
## The pieces keep their places (the dome turns and opens, the telescope follows, the orrery and the nest move: their
## animation tracks name these nodes), so this gives each the castle's scanned PBR (fine_kit.gd: albedo, normal and
## roughness maps): hammered copper, planked lining (in each piece's own space, so it turns with the dome), old oak
## boards, dark wood, cast iron, dressed stone, aged brass, dyed velvet and linen for the cushions. The windows get real
## glass onto the rooftops' sky and sea (outside_view.gd) on the castle clock and weather, with daylight through them.
## The stove is rebuilt as the Kettle Landing's cast stove (stair_props.gd). --noobsdress shows the room as generated.

const OutsideView := preload("res://scripts/outside_view.gd")
const StairProps := preload("res://scripts/stair_props.gd")
const SEA_Y := -42.0

var view: OutsideView
var swapped := 0
var probe: ReflectionProbe

func setup(r: Node3D) -> void:
	room = r
	name = "ObservatoryDress"
	root = Node3D.new()
	root.name = "obs_dress"
	room.add_child(root)
	base_materials()
	glazing_materials()
	_materials()
	_stove()
	_nest()
	_outside()
	_probe()
	if Slot.has(room, "--obsdump"):
		print("OBSDRESS swapped %d surfaces" % swapped)

func _under(n: Node, top: Node) -> bool:
	while n != null:
		if n == top:
			return true
		n = n.get_parent()
	return false

var _culled := {}

func _tex(m: Material) -> String:
	if m is BaseMaterial3D and (m as BaseMaterial3D).albedo_texture != null:
		return (m as BaseMaterial3D).albedo_texture.resource_path.get_file()
	return ""

## each painted picture (and each flat colour) the room is finished in, and the scanned material that takes its place
func _materials() -> void:
	var copper := Kit.pbr("copper_hammered", Color("d8a07a"), 0.7, 0.8, 0.85, 0.4)
	var lining := Kit.pbr("old_wood_floor", Color("d0b898"), 1.2, 0.9, 0.0, 0.8)
	var floor_ := world(Kit.pbr("old_wood_floor", Color("c4ac94"), 1.6, 0.9, 0.0, 0.82))
	var dark := Kit.pbr("dark_wood", Color("c0a090"), 0.7, 0.9, 0.0, 0.62)
	var cast := Kit.pbr("cast_iron", Color("a8a4a0"), 0.5, 0.9, 0.55, 0.55)
	var tube_brass := Kit.pbr("brass_aged", Color("d8b070"), 0.4, 0.6, 0.85, 0.32)
	var inlay := world(Kit.pbr("brass_aged", Color("d8b070"), 0.3, 0.4, 0.8, 0.38))
	var bronze := Kit.pbr("brass_aged", Color("c8a060"), 0.3, 0.5, 0.8, 0.36)
	var curb := Kit.pbr("dressed_stone", Color("8c8478"), 0.9, 0.9, 0.0, 0.88)
	var by_tex := {"18a4038f88f275c9.jpg": lining, "35ed805e6da32fb8.jpg": copper, "2fa73676cdf04e42.jpg": floor_,
		"502cf2858abd41e7.jpg": dark, "c973f5f56cc5e98d.jpg": cast, "a55c3b314c61febb.jpg": inlay, "8fa5766f0c60a336.jpg": curb}
	# the nest's cushions: each picture's own colour as a dye on velvet or linen
	var dyes := {"6e0e6b6616687fb7.jpg": [velvet, Color("4f6a34")], "889022393a6c82ef.jpg": [velvet, Color("8a3a44")],
		"d47255b6b50cdc22.jpg": [linen, Color("2c3448")], "7735aeed5857ba80.jpg": [linen, Color("e2d6bc")], "a89e3a8c59b13a52.jpg": [velvet, Color("b8909c")]}
	for k in dyes:
		by_tex[k] = undyed(dyes[k][0], dyes[k][1])
	# flat colours: the door's voussoirs and the stair's steps (stone), the iron fittings, the orrery's rings (brass)
	var by_col := {}
	for c in ["8d8671", "aaa28c", "7d776a", "9a937f", "b8b09a"]:
		by_col[c] = Kit.pbr("dressed_stone", Color(c).lightened(0.25), 0.8, 0.9, 0.0, 0.9)
	for c in ["2a2d30", "3a3e42"]:
		by_col[c] = cast
	for c in ["ddcb98", "d8c490"]:
		by_col[c] = bronze
	# the armchair, the window stools and the chair's cushion: velvet in their own colours
	for c in ["7a2a30", "5a2f3a", "c89a3c"]:
		by_col[c] = undyed(velvet, Color(c))
	var named: Dictionary = room.data.named
	var tube: Node = room.nodes.get(named.get("tube", ""))
	var scope: Node = room.nodes.get(named.get("scope", ""))
	var shells := []
	var all := []
	walk_all(room, all)
	for n in all:
		if not n is MeshInstance3D or _under(n, root):
			continue
		var mi: MeshInstance3D = n
		if mi.mesh == null:
			continue
		var on_scope := _under(mi, tube) or _under(mi, scope)
		for s in mi.mesh.get_surface_count():
			var m: Material = mi.get_active_material(s)
			if not m is BaseMaterial3D or (m as BaseMaterial3D).emission_enabled:
				continue
			var key := _tex(m)
			var to: Material = null
			if key != "":
				to = by_tex.get(key)
				if key == "35ed805e6da32fb8.jpg" and on_scope:
					to = tube_brass      # the telescope is brass, not the dome's copper
				elif key in ["c973f5f56cc5e98d.jpg"] and on_scope:
					to = cast
			else:
				to = by_col.get((m as BaseMaterial3D).albedo_color.to_html(false))
			if to == null:
				continue
			# keep the painted material's sidedness: the dome's lining panels are single quads seen from inside
			var cull := (m as BaseMaterial3D).cull_mode
			if to == copper and cull == BaseMaterial3D.CULL_DISABLED:
				# the dome's shell was one double-sided copper skin: copper outside, a boarded lining inside
				shells.append(mi)
				cull = BaseMaterial3D.CULL_BACK
			if cull != (to as BaseMaterial3D).cull_mode:
				var ck := [to, cull]
				if not _culled.has(ck):
					var d: BaseMaterial3D = (to as BaseMaterial3D).duplicate()
					d.cull_mode = cull
					_culled[ck] = d
				to = _culled[ck]
			if mi.material_override != null:
				mi.material_override = to
			else:
				mi.set_surface_override_material(s, to)
			swapped += 1
	var inside: BaseMaterial3D = lining.duplicate()
	inside.cull_mode = BaseMaterial3D.CULL_FRONT
	for sh: MeshInstance3D in shells:
		if sh.has_node("lining"):
			continue
		var l := MeshInstance3D.new()
		l.name = "lining"
		l.mesh = sh.mesh
		l.material_override = inside
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sh.add_child(l)

## the nest in the middle was a pink disc under twelve smooth lumps: a round wool rug, bound at its edge, and floor
## cushions stuffed and sewn (velvet and linen in the old pictures' colours), the back ring leaning on the front one
func _nest() -> void:
	var rug_n: Node3D = room.nodes.get("n280")
	if rug_n == null:
		return
	var keep_root := root
	var at := Node3D.new()
	at.name = "nest"
	root.add_child(at)
	root = at
	var rug := undyed(Kit.pbr("wool_rug", Color.WHITE, 0.5, 1.0, 0.0, 1.0), Color("6e2c34"))
	var band := undyed(Kit.pbr("wool_rug", Color.WHITE, 0.3, 1.0, 0.0, 1.0), Color("c8a868"))
	var bb: AABB = rug_n.global_transform * (rug_n as MeshInstance3D).mesh.get_aabb()
	var c := bb.get_center()
	var r := bb.size.x * 0.5
	var disc := CylinderMesh.new()
	disc.top_radius = r - 0.06
	disc.bottom_radius = r - 0.06
	disc.height = 0.016
	disc.radial_segments = 72
	disc.rings = 1
	add(rug, disc, Transform3D(Basis.IDENTITY, Vector3(c.x, 0.008, c.z)))
	var hem := TorusMesh.new()
	hem.inner_radius = r - 0.08
	hem.outer_radius = r
	hem.rings = 96
	hem.ring_segments = 8
	add(band, hem, Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.45, 1.0)), Vector3(c.x, 0.012, c.z)))
	(rug_n as Node3D).visible = false
	# the cushions are moved by "Spread the cushions into a nest" (its tracks name these nodes), so each keeps its node
	# and its place, and only its lump of a mesh becomes a stuffed, sewn cushion of the same size
	for i in range(281, 293):
		var n: MeshInstance3D = room.nodes.get("n%d" % i)
		if n == null or n.mesh == null:
			continue
		var m: Material = n.get_active_material(0)      # already the dyed velvet or linen (see _materials)
		var bb2 := n.mesh.get_aabb()
		var sz := bb2.size
		n.mesh = _moved(cushion_mesh(sz.x, sz.z, sz.y * 0.9, 0.3), bb2.get_center())
		n.material_override = m
	flush()
	root = keep_root

## a copy of mesh m standing at `at` instead of round its own middle
func _moved(m: ArrayMesh, at: Vector3) -> ArrayMesh:
	var out := ArrayMesh.new()
	for k in m.get_surface_count():
		var arr := m.surface_get_arrays(k)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for j in v.size():
			v[j] += at
		arr[Mesh.ARRAY_VERTEX] = v
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out

## the stove by the armchair was a grey lathe under a copper-painted pipe: the Kettle Landing's cast stove, its kettle
## and its pipe, stood where it was (the pipe goes up to the dome's curb instead of into a wall)
func _stove() -> void:
	var at := Vector3.INF
	var all := []
	walk_all(room, all)
	var parts := []
	for n in all:
		if not n is MeshInstance3D or (n as MeshInstance3D).mesh == null:
			continue
		var mi: MeshInstance3D = n
		var b: AABB = mi.global_transform * mi.mesh.get_aabb()
		if _tex(mi.get_active_material(0)) == "c973f5f56cc5e98d.jpg" and absf(b.size.y - 0.9) < 0.05 and absf(b.size.x - 0.78) < 0.05:
			at = Vector3(b.get_center().x, 0.0, b.get_center().z)
			for c in mi.get_parent().get_children():
				parts.append(c)
	if at == Vector3.INF:
		return
	for p in parts:
		if p is GeometryInstance3D or p is Light3D:
			(p as Node3D).visible = false
	var g := Node3D.new()
	g.name = "obs_stove"
	g.position = at
	g.rotation.y = atan2(-at.x, -at.z)      # its back (-z) to the tower's wall, its door to the room
	root.add_child(g)
	var keep_root := root
	StairProps.stove(self, g, 4.5 - Vector2(at.x, at.z).length() - 0.04)
	root = g
	flush()
	root = keep_root

## the glass in the windows clear onto the real sky and sea; daylight in through the south window and the west one
func _outside() -> void:
	var all := []
	walk_all(room, all)
	for n in all:
		if not n is MeshInstance3D or (n as MeshInstance3D).mesh == null or _under(n, root):
			continue
		var mi: MeshInstance3D = n
		var m: Material = mi.get_active_material(0)
		if m is BaseMaterial3D and (m as BaseMaterial3D).albedo_texture == null and (m as BaseMaterial3D).albedo_color.to_html(false) == "cfe0f0":
			mi.material_override = pane_glass
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view = OutsideView.new()
	root.add_child(view)
	view.setup(room, SEA_Y)
	view.add_sun(Vector3(0.0, 4.2, 8.5), Vector3(0.0, 0.0, 1.5), 22.0)
	view.add_sun(Vector3(-8.5, 4.4, 0.0), Vector3(-2.0, 0.0, 0.0), 18.0)

## the copper, brass and glass reflect the room (box-projected, taken once and again as the clock turns)
func _probe() -> void:
	probe = ReflectionProbe.new()
	probe.name = "obs_probe"
	probe.position = Vector3(0.0, 2.2, 0.0)
	probe.size = Vector3(9.6, 6.4, 9.6)
	probe.origin_offset = Vector3(0, -0.6, 0)
	probe.box_projection = true
	probe.max_distance = 400.0
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	root.add_child(probe)

var _pt := 0.0
func _process(dt: float) -> void:
	_pt += dt
	if _pt > 6.0 and probe != null:
		_pt = 0.0
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
