class_name SupplyCrate
extends StaticBody3D
## What a plane has dropped: a crate under a parachute, with red smoke.

var spot: SearchSpot


func _init(number: int) -> void:
	collision_layer = 1
	spot = SearchSpot.new("supply", number)
	spot.position = Vector3(0, 0.7, 0)
	add_child(spot)
	Shapes.put(self, "supplies", Transform3D(), PlaneShape.fallen)
	for i in 2:
		var turn := Basis(Vector3.UP, i * PI / 2)
		Shapes.words(self, "Supplies", Transform3D(turn, Vector3(0, 0.58, 0) + turn * Vector3(0, 0, 0.618)), 0.0017)
	MeshKit.solid(self, Vector3(0, 0.5, 0), Vector3(1.3, 1.0, 1.3))
	Landmarks._smoke(self, Vector3(0.9, 0.3, 0.6), Color(0.85, 0.12, 0.1, 0.95), Color(0.75, 0.3, 0.28, 0.0))


func is_empty_now() -> bool:
	return spot.searched and spot.holds.is_empty()
