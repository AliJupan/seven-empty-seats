class_name Breakable
extends StaticBody3D
## Something that can be taken apart with blows: a rock, a car, a table, a
## crate or a market stall. What it is worth is in Config.GATHER.

const NAMES := {"rock": "Break the rock", "vein": "Break the iron out", "car": "Strip the car", "table": "Take the table apart", "crate": "Break the crate", "stall": "Take the stall apart"}

var kind := ""
var left := 0.0 # blows
var iron := false # in a rock
var half := Vector3.ONE # of its size, to tell how close one is
var place: TownBuilder
var kit := MeshKit.new()
var _model: MeshInstance3D


func _init(what: String, size: Vector3) -> void:
	kind = what
	half = size / 2
	left = Config.GATHER[kind].blows
	add_to_group("breakables")


## When all of its shapes are in the kit
func finish() -> void:
	_model = kit.place_in(self)
	kit = null


## The same in every game with this world, to know it again
func key() -> String:
	return "%s %d %d" % [kind, roundi(global_position.x * 10), roundi(global_position.z * 10)]


## Meters from its side
func gap_to(at: Vector3) -> float:
	var here := global_transform.affine_inverse() * at
	return Vector2(maxf(0.0, absf(here.x) - half.x), maxf(0.0, absf(here.z) - half.z)).length()


func gives() -> Dictionary:
	var out: Dictionary = Config.GATHER[kind].gives.duplicate()
	if iron:
		out.iron = 1
	if kind == "car": # some parts are still good, always the same ones
		var dice := RandomNumberGenerator.new()
		dice.seed = hash(key())
		if dice.randf() < Config.WRECK_WHEEL:
			out.wheel = 1
		if dice.randf() < Config.WRECK_BATTERY:
			out.battery = 1
	return out


## A car stays where it is, without its wheels and doors.
func strip() -> void:
	remove_from_group("breakables")
	_model.free()
	kit = MeshKit.new()
	TownBuilder.car_shape(kit, Color(0.3, 0.27, 0.25), true)
	finish()
