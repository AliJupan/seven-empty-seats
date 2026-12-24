class_name Furniture
extends Resource
## Pieces of furniture as lists of corners, so that they join the one mesh of
## a house. Made by tools/bake_furniture.gd from KayKit Furniture Bits by Kay
## Lousberg (CC0), in calmer colors.

const SIZE := 0.7 # theirs are large
## What a corner belongs to
enum {WOOD, PALE_WOOD, FIRST_CLOTH, SECOND_CLOTH, WHITE, PLANT, POT, METAL}
const COLORS: Array[Color] = [Color(0.36, 0.25, 0.17), Color(0.5, 0.39, 0.27), Color.BLACK, Color.BLACK,
	Color(0.72, 0.7, 0.65), Color(0.27, 0.36, 0.2), Color(0.45, 0.27, 0.2), Color(0.25, 0.27, 0.29)]
const CLOTHS: Array[Array] = [ # one pair for each house
	[Color(0.3, 0.38, 0.46), Color(0.55, 0.46, 0.32)],
	[Color(0.33, 0.4, 0.31), Color(0.52, 0.34, 0.25)],
	[Color(0.44, 0.25, 0.25), Color(0.5, 0.47, 0.4)],
]

@export var corners := {} # piece -> PackedVector3Array
@export var normals := {}
@export var belongs := {} # piece -> PackedByteArray
@export var shades := {} # piece -> PackedByteArray, 128 is as it is

static var _all: Furniture
static var _tints := {} # piece and kind of house -> PackedColorArray


static func put(kit: MeshKit, piece: String, at: Vector3, turn := 0.0, look := 0, scale := Vector3.ONE * SIZE) -> void:
	if _all == null:
		_all = load("res://assets/furniture.res")
	var key := "%s %d" % [piece, look % CLOTHS.size()]
	if not _tints.has(key):
		var tint := PackedColorArray()
		for i: int in _all.belongs[piece].size():
			var what: int = _all.belongs[piece][i]
			var color: Color = CLOTHS[look % CLOTHS.size()][what - FIRST_CLOTH] if what in [FIRST_CLOTH, SECOND_CLOTH] else COLORS[what]
			var shade: float = _all.shades[piece][i] / 128.0
			tint.append(Color(color.r * shade, color.g * shade, color.b * shade))
		_tints[key] = tint
	kit.colored(_all.corners[piece], _all.normals[piece], _tints[key], Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(scale), at))
