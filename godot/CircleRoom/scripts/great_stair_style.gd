extends RefCounted
## How each band of the Great Stair is dressed (milestone 3, FWI-325: the fifteen styles). A band is one landing and the flight
## up from it: band N runs from landing N's floor up to landing N+1's. scripts/great_stair.gd calls these; the styles thread
## owns this file and fills it in. This first version keeps the castle's own stone and oak everywhere, so the stair stands
## before the styles do.
##
## band: {id, name, style, y0, y1, u0, u1, landing_arc, centre, r_well, r_stair_out, wall_r_in, wall_r_out, doors, windows,
##        root (the band's Node3D), parts: {tread, riser, soffit, string, rail, wall, floor, ceiling} (their MeshInstance3Ds)}

const Castle := preload("res://scripts/castle.gd")
const Dress := preload("res://scripts/entrance_dress.gd")
static var _plaster: Material = null

## add the band's own look to its root (props, hangings, trims). Called once, after the stonework is built.
static func dress(_stair: Node3D, _band: Dictionary) -> void:
	pass

## the material of one part of a band: tread, riser, soffit, string, rail, wall, floor, ceiling
static func mat(_band: Dictionary, part: String) -> Material:
	match part:
		"rail":
			return Castle.mat("oak")
		"wall", "ceiling":      # the hall's own trowelled plaster, carried on up the shaft
			if _plaster == null:
				_plaster = Dress.plaster_mat()
			return _plaster
		_:
			return Castle.mat("stone")

## the footstep sound on this band: [file (as wing.gd's STEPS), variants]
static func step_sound(_band: Dictionary, _pos: Vector2) -> Array:
	return ["foley/footstep_stone_%d", 5]

## how fast you walk here, as a share of your usual pace
static func walk_scale(_band: Dictionary) -> float:
	return 1.0

## a lift or sway to the eye here (metres), e.g. a floor that breathes
static func eye_offset(_band: Dictionary, _pos: Vector2) -> Vector3:
	return Vector3.ZERO
