extends RefCounted
## Builds a castle resident (FWI-257 stand-in) from the two bodies the repo has, so the castle is not empty:
##   look.base "woman": the Maren VRoid head and body (model/folk/maren-*.glb), her dress and hair re-coloured, scaled to a height and build.
##   look.base "man"  : the neutral player body (model/folk/player-body.glb), dressed in simple tubes laid along its own bones
##                      (coat, sleeves, trousers), with hair, beard, hat and apron pieces.
## Colours are in data/residents.json ("look"), written by scripts/godot/export_residents.py. Everything is rounded, nothing is a box.
## These are stand-ins: a figure from a real VRoid pass replaces one by dropping model/folk/<id>.glb (residents.gd prefers it).

const ARM_DROP := 74.0

static func build(look: Dictionary) -> Node3D:
	if look.get("base", "woman") == "woman":
		return _woman(look)
	return _man(look)

static func _col(look: Dictionary, k: String, d: Color) -> Color:
	return Color.html(look[k]) if look.has(k) and look[k] is String else d

static func _skeleton(n: Node) -> Skeleton3D:
	for s in n.find_children("*", "Skeleton3D", true, false):
		return s
	return null

static func _bounds(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var b: AABB = mi.mesh.get_aabb()
		if first:
			box = b
			first = false
		else:
			box = box.merge(b)
	return box

static func _lower_arms(sk: Skeleton3D) -> void:
	for pair in [["J_Bip_L_UpperArm", ARM_DROP], ["J_Bip_R_UpperArm", -ARM_DROP]]:
		var i := sk.find_bone(pair[0])
		if i >= 0:
			sk.set_bone_pose_rotation(i, Quaternion(Vector3(0, 0, 1), deg_to_rad(pair[1])))

static func _tint(root: Node, needle: String, c: Color) -> void:
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var src = mi.mesh.surface_get_material(s)
			if src is BaseMaterial3D and str(src.resource_name).contains(needle):
				var mat: BaseMaterial3D = (src as BaseMaterial3D).duplicate()
				mat.albedo_color = c
				mi.set_surface_override_material(s, mat)

static func _woman(look: Dictionary) -> Node3D:
	var fig: Node3D = Folk.load_folk("maren", float(look.get("height", 1.66)))
	if fig == null:
		return null
	var body: Node3D = fig.get_child(0)
	var g := float(look.get("girth", 1.0))
	body.scale = Vector3(body.scale.x * g, body.scale.y, body.scale.z * g)
	_tint(fig, "HAIR_01", _col(look, "hair", Color(0.3, 0.2, 0.15)))
	_tint(fig, "HairBack", _col(look, "hair", Color(0.3, 0.2, 0.15)))
	_tint(fig, "FaceBrow", _col(look, "hair", Color(0.3, 0.2, 0.15)).darkened(0.2))
	if look.has("clothes"):
		_tint(fig, "CLOTH", _col(look, "clothes", Color.WHITE))
	if look.has("skin"):
		_tint(fig, "SKIN", _col(look, "skin", Color.WHITE))
	var sk := _skeleton(fig)
	if sk != null:
		_lower_arms(sk)
		_extras(sk, look, body.scale.y)
	return fig

static func _man(look: Dictionary) -> Node3D:
	var path := "res://model/folk/player-body.glb"
	if not ResourceLoader.exists(path):
		return null
	var body: Node3D = load(path).instantiate()
	var fig := Node3D.new()
	fig.add_child(body)
	var box := _bounds(body)
	var k := float(look.get("height", 1.75)) / maxf(box.size.y, 0.1)
	var g := float(look.get("girth", 1.0))
	body.scale = Vector3(k * g, k, k * g)
	if look.has("skin"):
		_tint(fig, "SKIN", _col(look, "skin", Color.WHITE))
	var sk := _skeleton(fig)
	if sk == null:
		return fig
	_lower_arms(sk)
	var s := body.scale.y
	var coat := _col(look, "clothes", Color(0.3, 0.3, 0.35))
	var trou := _col(look, "trousers", coat.darkened(0.25))
	var hem := float(look.get("coat_len", 0.0))        # 0 = jacket to the hips, 1 = to the knees
	# trunk and arms as tubes along the bones; the sleeves are a little wider than the arms so the body never shows through
	var rt := 0.145 / s
	# the trunk is a cylinder, wider at the shoulders than the waist, with rounded shoulders: not a bullet
	var hp := _bp(sk, "J_Bip_C_Hips")
	var up := _bp(sk, "J_Bip_C_UpperChest")
	var wide := Basis.IDENTITY.scaled(Vector3(1.32, 1.0, 0.86))      # a chest is wider than it is deep
	var tr := CylinderMesh.new()
	tr.top_radius = rt * 1.06
	tr.bottom_radius = rt * 0.96
	tr.height = up.y - hp.y + 0.3
	tr.radial_segments = 20
	_attach(sk, "J_Bip_C_Spine", tr, coat, Transform3D(wide, Vector3(hp.x, (hp.y + up.y) * 0.5 + 0.03, hp.z)))
	# a rounded hem and a rounded yoke, so the coat is not a tin can with torn edges; trousers rise over the pelvis
	var hem_y := (hp.y + up.y) * 0.5 + 0.03 - tr.height * 0.5
	_attach(sk, "J_Bip_C_Spine", _sphere(rt * 0.96, 0.3), coat, Transform3D(wide, Vector3(hp.x, hem_y, hp.z)))
	_attach(sk, "J_Bip_C_Spine", _sphere(rt * 1.04, 0.5), coat, Transform3D(wide, Vector3(hp.x, up.y + 0.17, hp.z)))
	_attach(sk, "J_Bip_C_Hips", _sphere(0.125 / s, 0.8), trou, Transform3D(Basis.IDENTITY.scaled(Vector3(1.2, 1.0, 0.8)), Vector3(hp.x, hp.y - 0.1, hp.z + 0.01)))
	for side in ["L", "R"]:
		_attach(sk, "J_Bip_%s_UpperArm" % side, _sphere(0.066 / s), coat, Transform3D(Basis.IDENTITY, _bp(sk, "J_Bip_%s_UpperArm" % side)))
	_tube(sk, "J_Bip_L_UpperArm", "J_Bip_L_LowerArm", coat, 0.0, 0.058 / s * 1.0, 0.0, 0.0)
	_tube(sk, "J_Bip_L_LowerArm", "J_Bip_L_Hand", coat, 0.0, 0.05 / s, 0.0, 0.0)
	_tube(sk, "J_Bip_R_UpperArm", "J_Bip_R_LowerArm", coat, 0.0, 0.058 / s, 0.0, 0.0)
	_tube(sk, "J_Bip_R_LowerArm", "J_Bip_R_Hand", coat, 0.0, 0.05 / s, 0.0, 0.0)
	for side in ["L", "R"]:
		_tube(sk, "J_Bip_%s_UpperLeg" % side, "J_Bip_%s_LowerLeg" % side, trou if hem < 0.5 else coat, 0.0, 0.108 / s, 0.0, 0.0)
		_tube(sk, "J_Bip_%s_LowerLeg" % side, "J_Bip_%s_Foot" % side, trou if hem < 0.5 else coat, 0.0, 0.078 / s, 0.0, 0.0)
		var kn := _bp(sk, "J_Bip_%s_LowerLeg" % side)      # a round knee, so the join does not show skin
		_attach(sk, "J_Bip_%s_LowerLeg" % side, _sphere(0.1 / s), trou if hem < 0.5 else coat, Transform3D(Basis.IDENTITY, kn + Vector3(0, 0, 0.005)))
	for side in ["L", "R"]:      # shoes: a rounded toe-cap and a heel, so nobody stands barefoot in a greenhouse
		var ft := _bp(sk, "J_Bip_%s_Foot" % side)
		var toe := _bp(sk, "J_Bip_%s_ToeBase" % side)
		var shoe := Color(0.2, 0.14, 0.1)
		var base_y := minf(ft.y, toe.y) if toe != Vector3.ZERO else ft.y
		var cap := CapsuleMesh.new()
		cap.radius = 0.062 / s
		cap.height = 0.27 / s
		cap.radial_segments = 14
		cap.rings = 4
		_attach(sk, "J_Bip_%s_Foot" % side, cap, shoe, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90)), Vector3(ft.x, base_y + 0.012, ft.z - 0.05 / s)))
	if hem > 0.0:       # a long coat or robe: a flared skirt from the waist down
		_skirt(sk, coat, hem)
	_extras(sk, look, s)
	return fig

## the world position of a bone in skeleton space
static func _bp(sk: Skeleton3D, bone: String) -> Vector3:
	var i := sk.find_bone(bone)
	return sk.get_bone_global_pose(i).origin if i >= 0 else Vector3.ZERO

static func _mat(c: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

## puts a mesh on a bone so that it moves with it; `xf` is the mesh's transform in skeleton space (as the pose is now)
static func _attach(sk: Skeleton3D, bone: String, mesh: Mesh, c: Color, xf: Transform3D) -> void:
	var i := sk.find_bone(bone)
	if i < 0:
		return
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone
	sk.add_child(ba)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c)
	mi.transform = sk.get_bone_global_pose(i).affine_inverse() * xf
	ba.add_child(mi)

## a capsule from bone a to bone b (skeleton space), radius r (already in skeleton units), grown by `grow` along its length at each end
static func _tube(sk: Skeleton3D, a: String, b: String, c: Color, grow: float, r: float, _x: float, _y: float) -> void:
	var pa := _bp(sk, a)
	var pb := _bp(sk, b)
	var d := pb - pa
	var len := d.length()
	if len < 0.001:
		return
	var cap := CapsuleMesh.new()
	cap.radius = r
	cap.height = len + r * 2.0
	cap.radial_segments = 16
	cap.rings = 4
	var up := d.normalized()
	var ax := Vector3.RIGHT if absf(up.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var z := up.cross(ax).normalized()
	var x := up.cross(z).normalized()
	var xf := Transform3D(Basis(x, up, z), (pa + pb) * 0.5)
	_attach(sk, a, cap, c, xf)

static func _skirt(sk: Skeleton3D, c: Color, hem: float) -> void:
	var hips := _bp(sk, "J_Bip_C_Hips")
	var knee := (_bp(sk, "J_Bip_L_LowerLeg") + _bp(sk, "J_Bip_R_LowerLeg")) * 0.5
	var foot := (_bp(sk, "J_Bip_L_Foot") + _bp(sk, "J_Bip_R_Foot")) * 0.5
	var bottom := knee.y + (foot.y - knee.y) * clampf(hem - 0.6, 0.0, 1.0) if hem > 0.6 else knee.y
	var h := hips.y + 0.04 - bottom
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.17
	cyl.bottom_radius = 0.17 + 0.10 * hem
	cyl.height = h
	cyl.radial_segments = 20
	cyl.cap_top = false
	cyl.cap_bottom = false
	_attach(sk, "J_Bip_C_Hips", cyl, c, Transform3D(Basis.IDENTITY, Vector3(hips.x, bottom + h * 0.5, hips.z)))

static func _sphere(r: float, sy := 1.0) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0 * sy
	m.radial_segments = 20
	m.rings = 10
	return m

## hair, beard, hat, apron, scarf, glasses: all small rounded pieces on the head and chest bones
static func _extras(sk: Skeleton3D, look: Dictionary, s: float) -> void:
	var head := _bp(sk, "J_Bip_C_Head")
	var neck := _bp(sk, "J_Bip_C_Neck")
	var chest := _bp(sk, "J_Bip_C_UpperChest")
	var man: bool = look.get("base", "woman") == "man"
	var hr := 0.105 / s * (1.0 if man else 1.0)
	var fwd := Vector3(0, 0, -1)                       # VRM bone space faces -Z
	var hc0 := head + Vector3(0, hr * 1.0, 0)                  # the middle of the head: the head bone is at its base
	if man:
		var hair := _col(look, "hair", Color(0.25, 0.18, 0.12))
		var style: String = look.get("hairstyle", "short")
		# the player body has no head (it is your own, seen from inside): a rounded one with a jaw and ears goes on
		var sc := _col(look, "skin", Color(0.96, 0.82, 0.72))
		_attach(sk, "J_Bip_C_Head", _sphere(hr * 0.93, 1.14), sc, Transform3D(Basis.IDENTITY, hc0))
		_attach(sk, "J_Bip_C_Head", _sphere(hr * 0.62, 1.0), sc, Transform3D(Basis.IDENTITY, hc0 + Vector3(0, -hr * 0.62, -hr * 0.22)))
		for sx2 in [-1, 1]:
			_attach(sk, "J_Bip_C_Head", _sphere(hr * 0.2, 1.3), sc.darkened(0.04), Transform3D(Basis.IDENTITY, hc0 + Vector3(sx2 * hr * 0.92, -hr * 0.05, hr * 0.05)))
		# eyes, brows, nose: so no one is a blank mannequin
		for sx in [-1, 1]:
			_attach(sk, "J_Bip_C_Head", _sphere(hr * 0.085), Color(0.08, 0.06, 0.06), Transform3D(Basis.IDENTITY, hc0 + Vector3(sx * hr * 0.36, hr * 0.12, -hr * 1.0)))
			var br := CapsuleMesh.new()
			br.radius = hr * 0.045
			br.height = hr * 0.5
			_attach(sk, "J_Bip_C_Head", br, hair.darkened(0.15), Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(90 - sx * 9)), hc0 + Vector3(sx * hr * 0.36, hr * 0.38, -hr * 0.98)))
		_attach(sk, "J_Bip_C_Head", _sphere(hr * 0.14, 1.2), sc.darkened(0.05), Transform3D(Basis.IDENTITY, hc0 + Vector3(0, -hr * 0.1, -hr * 1.08)))
		if style != "bald":
			_attach(sk, "J_Bip_C_Head", _sphere(hr * 1.02, 0.78), hair, Transform3D(Basis.IDENTITY, hc0 + Vector3(0, hr * 0.52, hr * 0.42)))
		if style == "long" or style == "wispy":
			_attach(sk, "J_Bip_C_Head", _sphere(hr * 1.0, 1.4), hair, Transform3D(Basis.IDENTITY, hc0 + Vector3(0, -hr * 0.2, hr * 0.55)))
		if look.has("beard"):
			var bc := _col(look, "beard", hair)
			_attach(sk, "J_Bip_C_Head", _sphere(hr * 0.78, 1.05), bc, Transform3D(Basis.IDENTITY, hc0 + Vector3(0, -hr * 0.82, -hr * 0.42)))
	if look.has("hat"):
		var hc := _col(look, "hat", Color(0.35, 0.25, 0.15))
		var kind: String = look.get("hatstyle", "cap")
		var crown := CylinderMesh.new()
		crown.top_radius = hr * (1.0 if kind != "wide" else 0.8)
		crown.bottom_radius = hr * 1.1
		crown.height = hr * (0.75 if kind != "wide" else 0.9)
		crown.radial_segments = 20
		_attach(sk, "J_Bip_C_Head", crown, hc, Transform3D(Basis.IDENTITY, hc0 + Vector3(0, hr * 0.95, hr * 0.1)))
		if kind == "wide":
			var brim := CylinderMesh.new()
			brim.top_radius = hr * 2.0
			brim.bottom_radius = hr * 2.0
			brim.height = 0.012 / s
			brim.radial_segments = 24
			_attach(sk, "J_Bip_C_Head", brim, hc, Transform3D(Basis.IDENTITY, hc0 + Vector3(0, hr * 0.62, hr * 0.1)))
	if look.has("glasses"):
		for sx in [-1, 1]:
			var ring := TorusMesh.new()
			ring.inner_radius = hr * 0.27
			ring.outer_radius = hr * 0.31
			ring.rings = 16
			ring.ring_segments = 8
			var xf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90)), hc0 + Vector3(sx * hr * 0.36, hr * 0.12, -hr * 1.06))
			_attach(sk, "J_Bip_C_Head", ring, Color(0.18, 0.14, 0.1), xf)
	if look.has("scarf"):
		var tor := TorusMesh.new()
		tor.inner_radius = 0.045 / s
		tor.outer_radius = 0.085 / s
		tor.rings = 20
		tor.ring_segments = 10
		_attach(sk, "J_Bip_C_Neck", tor, _col(look, "scarf", Color.WHITE), Transform3D(Basis.IDENTITY, neck + Vector3(0, 0.045, 0.0)))
	if look.has("apron"):
		var ap := CylinderMesh.new()
		ap.top_radius = 0.14 / s * 1.12
		ap.bottom_radius = 0.17 / s * 1.08
		ap.height = 0.42 / s
		ap.radial_segments = 18
		ap.cap_top = false
		ap.cap_bottom = false
		var hips := _bp(sk, "J_Bip_C_Hips")
		_attach(sk, "J_Bip_C_Hips", ap, _col(look, "apron", Color(0.7, 0.6, 0.45)), Transform3D(Basis.IDENTITY, hips + Vector3(0, -0.075 / s, 0)))
	if look.has("pocket_col"):
		pass
