class_name Hull
extends RefCounted
## A long round body along z, given by slices: [z, half its width, lowest,
## highest]. Angles go from the right (0) over the top (PI / 2).

var slices: Array
var square := 4.0 # 2 is round, more has corners


func _init(what: Array, corners := 4.0) -> void:
	slices = what
	square = corners


func point(z: float, angle: float, grow := 0.0) -> Vector3:
	var i := 0
	while i < slices.size() - 2 and z > slices[i + 1][0]:
		i += 1
	var share := clampf((z - slices[i][0]) / (slices[i + 1][0] - slices[i][0]), 0.0, 1.0)
	share = lerpf(share, smoothstep(0.0, 1.0, share), 0.5)
	var wide: float = lerpf(slices[i][1], slices[i + 1][1], share) + grow
	var low: float = lerpf(slices[i][2], slices[i + 1][2], share) - grow
	var high: float = lerpf(slices[i][3], slices[i + 1][3], share) + grow
	var x := cos(angle)
	var y := sin(angle)
	return Vector3(signf(x) * pow(absf(x), 2.0 / square) * wide, (low + high) / 2 + signf(y) * pow(absf(y), 2.0 / square) * (high - low) / 2, z)


## A part of the skin, between two z and two angles
func patch(kit: MeshKit, from: Vector2, to: Vector2, grow: float, paint: Material, along := 6, across := 6, inside: Material = null) -> void:
	var rows := Shapes.grid(func(u: float, v: float) -> Vector3: return point(lerpf(from.x, to.x, u), lerpf(from.y, to.y, v), grow), along, across)
	kit.skin(rows, paint)
	if inside:
		kit.skin(rows, inside, true)


func whole(kit: MeshKit, along: int, across: int, paint: Material) -> void:
	patch(kit, Vector2(slices[0][0], -PI / 2), Vector2(slices[-1][0], PI * 1.5), 0.0, paint, along, across)


func snow(kit: MeshKit, from: Vector2, to: Vector2, thick: float, seed_number: int) -> void:
	Shapes.snow(kit, func(u: float, v: float) -> Vector3: return point(lerpf(from.x, to.x, u), lerpf(from.y, to.y, v)), 12, 8, thick, seed_number)
