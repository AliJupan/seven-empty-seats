class_name SupplyCrate
extends StaticBody3D
## What a plane has dropped: a crate under a parachute, with red smoke.

var spot: SearchSpot

static var _model: Mesh


func _init(number: int) -> void:
	collision_layer = 1
	spot = SearchSpot.new("supply", number)
	spot.position = Vector3(0, 0.7, 0)
	add_child(spot)
	if _model == null:
		_model = _shape()
	var hull := MeshInstance3D.new()
	hull.mesh = _model
	add_child(hull)
	MeshKit.solid(self, Vector3(0, 0.5, 0), Vector3(1.3, 1.0, 1.3))
	Landmarks._smoke(self, Vector3(0.9, 0.3, 0.6), Color(0.85, 0.12, 0.1, 0.95), Color(0.75, 0.3, 0.28, 0.0))


static func _shape() -> Mesh:
	var kit := MeshKit.new()
	var wood := Paints.photo("planks", Color(0.5, 0.38, 0.24))
	var strap := Paints.plain(Color(0.75, 0.42, 0.1), 0.6)
	kit.box(Vector3(0, 0.5, 0), Vector3(1.2, 1.0, 1.2), wood)
	for x: float in [-0.35, 0.35]:
		kit.box(Vector3(x, 0.5, 0), Vector3(0.1, 1.03, 1.24), strap)
		kit.box(Vector3(0, 0.5, x), Vector3(1.24, 1.03, 0.1), strap)
	Figure._tube(kit, Vector3(0.9, 0.02, 0.6), Vector3(0.9, 0.3, 0.6), 0.07, 0.07, Paints.plain(Color(0.8, 0.15, 0.1))) # what smokes
	# The parachute lies beside it.
	for i in 5:
		var turn := Basis(Vector3.UP, 0.4 + i * 0.5)
		Figure._ball(kit, Vector3(-1.5, 0.05, 0.5) + turn * Vector3(0.7, 0, 0), Vector3(1.6, 0.22, 1.0), SupplyPlane.cloth(i))
	return kit.build()


func is_empty_now() -> bool:
	return spot.searched and spot.holds.is_empty()
