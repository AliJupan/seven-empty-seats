class_name Stairs
extends RefCounted
## The stairs along the back wall of a house with two floors, and the way up
## and down them. They are a real slope to walk on. The lowest steps are
## solid, and one can stand under the upper ones.

const WIDE := 1.0
const RUN := 3.9 # how far they go along the wall
const LANDING := 1.05 # floor between the top step and the side wall
const HOLE := 1.0 # the ceiling is open from this far along
const CLOSED := 2.35 # solid underneath until here
const STEPS := 16
const LOW := 0.05 # the two floors
const HIGH := Config.STOREY + 0.06

var foot := Vector3.ZERO # on the ground in front of the first step
var first := Vector3.ZERO # on the first step
var head := Vector3.ZERO # on the landing
var gate := Vector3.ZERO # where the landing meets the room
var _place := Transform3D() # +x leads up, +z away from the back wall


## `side` is 1 when they lead up towards +x of the house, or -1
func _init(house: Transform3D, wide: float, deep: float, side: float) -> void:
	_place = house * inside(wide, deep, side)
	foot = _place * Vector3(-0.5, LOW, WIDE / 2)
	first = _place * Vector3(0.45, LOW, WIDE / 2)
	head = _place * Vector3(RUN + LANDING / 2, HIGH, WIDE / 2)
	gate = _place * Vector3(RUN + LANDING / 2, HIGH, WIDE + 0.7)


## The corner of the first step at the back wall
static func inside(wide: float, deep: float, side: float) -> Transform3D:
	var start := side * (wide / 2 - Config.WALL - LANDING - RUN)
	return Transform3D(Basis(Vector3(side, 0, 0), Vector3.UP, Vector3(0, 0, 1)), Vector3(start, 0, -deep / 2 + Config.WALL))


static func height(along: float) -> float:
	return lerpf(LOW, HIGH, clampf(along / RUN, 0.0, 1.0))


## 0 on the ground floor, 1 on the stairs, 2 upstairs
func level(at: Vector3) -> int:
	var here := _place.affine_inverse() * at
	if here.x > 0 and here.x < RUN and here.z > -0.1 and here.z < WIDE + 0.15 and at.y > 0.15 and at.y > height(here.x) - 0.5 and at.y < HIGH - 0.1:
		return 1
	return 2 if at.y > 1.7 else 0


func on_landing(at: Vector3) -> bool:
	var here := _place.affine_inverse() * at
	return here.x > RUN - 0.15 and here.z < WIDE + 0.5


## Where to walk next in a straight line to get from one place in the house to
## another. `to_level` is the floor that place is on. INF means: over the
## ground, as everywhere else.
func next(at: Vector3, to: Vector3, to_level: int, starting: bool) -> Vector3:
	match level(at):
		0:
			return Vector3.INF if to_level == 0 or not starting else first
		1:
			return [foot, to, head][to_level]
	var here := _place.affine_inverse() * at
	if to_level == 2:
		if not on_landing(at) or on_landing(to):
			return to
		# First clear of the end of the rail, where one could get caught
		return _place * Vector3(RUN + LANDING / 2, HIGH, here.z) if here.x < RUN + 0.3 and here.z < WIDE + 0.1 else gate
	if here.x > RUN - 0.6 and here.z < WIDE * 0.75: # on the top step, or past the end of the rail
		return foot
	# To the landing at once if that way doesn't cut the end of the rail
	var share := maxf(0.0, here.z - WIDE) / maxf(0.1, here.z - WIDE / 2)
	if here.x < HOLE + 0.3 and here.z < WIDE + 0.4: # around the rail
		return _place * Vector3(HOLE, HIGH, WIDE + 0.7)
	return head if here.z < WIDE or lerpf(here.x, RUN + LANDING / 2, share) > RUN + 0.35 else gate


## Whether something put down here would be in the way
func needs(at: Vector3) -> bool:
	if level(at) == 1:
		return true
	return [foot, head].any(func(end: Vector3) -> bool: return absf(end.y - at.y) < 1.0 and end.distance_to(at) < 0.9)


## Steps, the slope one walks on, rails, and the floor above with its hole
static func build(body: StaticBody3D, kit: MeshKit, wide: float, deep: float, side: float) -> void:
	var place := inside(wide, deep, side)
	var wood := Paints.photo("planks", Color(0.37, 0.27, 0.19))
	var tread := Paints.photo("planks", Color(0.46, 0.35, 0.25))
	var long := RUN / STEPS
	for i in STEPS:
		var x := (i + 0.5) * long
		var top := height((i + 1) * long)
		if x < CLOSED:
			kit.box(place * Vector3(x, top / 2, WIDE / 2), Vector3(long, top, WIDE - 0.04), wood)
		else:
			kit.box(place * Vector3(x, top - 0.13, WIDE / 2), Vector3(long + 0.02, 0.26, WIDE - 0.04), wood)
		kit.box(place * Vector3(x - 0.02, top - 0.015, WIDE / 2), Vector3(long + 0.05, 0.05, WIDE), tread)
	var angle := atan2(HIGH - LOW, RUN)
	var length := Vector2(RUN, HIGH - LOW).length()
	var lean := Basis(Vector3(0, 0, 1), side * angle)
	var up := lean * Vector3.UP
	var middle := place * Vector3(RUN / 2, (LOW + HIGH) / 2, WIDE / 2)
	_slope(body, middle - up * 0.08, Vector3(length, 0.16, WIDE), lean)
	for part: Array in [[0.5, 1.1], [1.1, 1.7], [1.7, CLOSED]]:
		var high := height(part[0]) - 0.02
		MeshKit.solid(body, place * Vector3((part[0] + part[1]) / 2, high / 2, WIDE / 2), Vector3(part[1] - part[0], high, WIDE))
	# The rail beside them
	var from := 0.75
	var along := lean * Vector3(side, 0, 0)
	var rail := place * Vector3((from + RUN) / 2, height((from + RUN) / 2), WIDE)
	var rail_long := length * (RUN - from) / RUN
	_slope(body, rail + Vector3.UP * 0.45 - along * 0.2, Vector3(rail_long - 0.4, 0.7, 0.05), lean) # its corner must not stick out at the top
	kit.box(rail + Vector3.UP * 0.9, Vector3(rail_long, 0.07, 0.07), wood, lean)
	for i in 7:
		var at := rail + along * rail_long * (i / 6.0 - 0.5) * 0.98
		kit.box(at + Vector3.UP * 0.45, Vector3(0.05, 0.9, 0.05), wood)
	# The floor above: in front of the hole, before it and behind it
	var x0 := -wide / 2 + 0.05
	var x1 := wide / 2 - 0.05
	var z0 := -deep / 2 + 0.05
	var edge := (place * Vector3(0, 0, WIDE)).z
	var hole_a := (place * Vector3(HOLE, 0, 0)).x
	var hole_b := (place * Vector3(RUN, 0, 0)).x
	for part: Array in [[x0, x1, edge, deep / 2 - 0.05], [x0, minf(hole_a, hole_b), z0, edge], [maxf(hole_a, hole_b), x1, z0, edge]]:
		var at := Vector3((part[0] + part[1]) / 2, Config.STOREY, (part[2] + part[3]) / 2)
		var size := Vector3(part[1] - part[0], 0.12, part[3] - part[2])
		kit.box(at, size, Paints.plain(Color(0.62, 0.6, 0.56)))
		kit.box(at + Vector3.UP * 0.055, Vector3(size.x, 0.03, size.z), Paints.photo("planks", Color(0.42, 0.33, 0.25)))
		MeshKit.solid(body, at, size)
	# A rail around the hole
	for part: Array in [[Vector3((HOLE + RUN) / 2, 0, WIDE), Vector3(RUN - HOLE, 0, 0)], [Vector3(HOLE, 0, WIDE / 2), Vector3(0, 0, WIDE)]]:
		var size: Vector3 = part[1]
		var at: Vector3 = place * (part[0] + Vector3.UP * HIGH)
		MeshKit.solid(body, at + Vector3.UP * 0.5, size + Vector3(0.06, 1.0, 0.06))
		kit.box(at + Vector3.UP * 0.95, size + Vector3(0.08, 0.07, 0.08), wood)
		var posts := roundi(size.length() / 0.5)
		for i in posts + 1:
			kit.box(at + Vector3(size.x, 0, size.z) * (float(i) / posts - 0.5) + Vector3.UP * 0.47, Vector3(0.05, 0.95, 0.05), wood)


## A leaning shape. The grid of ways doesn't count it as a wall.
static func _slope(body: StaticBody3D, middle: Vector3, size: Vector3, lean: Basis) -> void:
	MeshKit.solid(body, middle, size, lean)
	body.get_child(-1).set_meta("slope", true)
