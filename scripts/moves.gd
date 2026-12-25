class_name Moves
extends Resource
## How people move: for each move the turns of all parts of the body, 60
## times a second. Made by tools/bake_moves.gd from the Universal Animation
## Library by Quaternius (CC0).

const RATE := 60.0
## The parts, in the order of the turns
enum {CHEST, HEAD, ARM_L, ARM_R, FOREARM_L, FOREARM_R, HAND_R, THIGH_L, THIGH_R, SHIN_L, SHIN_R, FOOT_L, FOOT_R, PARTS}

@export var turns := {} # move -> Array of a Quaternion for each part, frame after frame
@export var hips := {} # move -> PackedVector3Array, away from where they are when standing
@export var strides := {} # move -> meters it goes forward each time

static var _all: Moves


static func all() -> Moves:
	if _all == null:
		_all = load("res://assets/moves.res")
		for move: String in _all.turns: # the file doesn't remember what is in the lists
			var typed: Array[Quaternion] = []
			typed.assign(_all.turns[move])
			_all.turns[move] = typed
		Blows.add_to(_all)
	return _all


func frames(move: String) -> int:
	return hips[move].size()


func seconds(move: String) -> float:
	return frames(move) / RATE
