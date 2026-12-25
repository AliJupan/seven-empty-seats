class_name Shapes
## Shapes that boxes can't make: poles, cloth, snow that lies on things, and
## hulls such as that of a helicopter.

static var _rod: CylinderMesh
static var _thin: CylinderMesh
static var _spike: CylinderMesh


static var _done := {} # name -> mesh


## Something large that stands in the wild. It is worked out once, and that
## can happen in a step of its own before it is needed.
static func ready(name: String, make: Callable) -> Mesh:
	if not _done.has(name):
		var kit := MeshKit.new()
		make.call(kit)
		_done[name] = kit.build()
	return _done[name]


static func put(body: Node3D, name: String, place: Transform3D, make: Callable) -> void:
	var node := MeshInstance3D.new()
	node.mesh = ready(name, make)
	node.transform = place
	body.add_child(node)


static func _between(from: Vector3, to: Vector3, wide: float) -> Transform3D:
	var way := to - from
	var turn := Basis(Quaternion(Vector3.UP, way.normalized())) if way.normalized().y > -0.999 else Basis(Vector3.RIGHT, PI)
	return Transform3D(turn * Basis.from_scale(Vector3(wide, way.length(), wide)), (from + to) / 2)


## A round pole from one point to another. Short ones make wheels and discs.
static func pole(kit: MeshKit, from: Vector3, to: Vector3, radius: float, paint: Material) -> void:
	if _rod == null:
		_rod = CylinderMesh.new()
		_rod.top_radius = 1.0
		_rod.bottom_radius = 1.0
		_rod.height = 1.0
		_rod.radial_segments = 14
		_rod.rings = 1
		_thin = _rod.duplicate()
		_thin.radial_segments = 7
	kit.add(_thin if radius < 0.04 else _rod, _between(from, to, radius), paint)


## Icicles below an edge
static func icicles(kit: MeshKit, from: Vector3, to: Vector3, many: int, seed_number: int) -> void:
	if _spike == null:
		_spike = CylinderMesh.new()
		_spike.top_radius = 1.0
		_spike.bottom_radius = 0.05
		_spike.height = 1.0
		_spike.radial_segments = 6
		_spike.rings = 1
	for i in many:
		var share := (i + 0.5 + 0.45 * sin(i * 7.3 + seed_number)) / many
		var long := 0.12 + 0.13 * absf(sin(i * 3.7 + seed_number * 1.9))
		kit.add(_spike, Transform3D(Basis.from_scale(Vector3(0.018, long, 0.018)), from.lerp(to, share) + Vector3.DOWN * long / 2), Paints.plain(Color(0.68, 0.77, 0.84), 0.12))


## Seen from both sides
static func sheet(kit: MeshKit, rows: Array[PackedVector3Array], paint: Material, inside: Material = null) -> void:
	kit.skin(rows, paint)
	kit.skin(rows, inside if inside else paint, true)


## Points of a surface. at: from two shares between 0 and 1 to a point
static func grid(at: Callable, along: int, across: int) -> Array[PackedVector3Array]:
	var rows: Array[PackedVector3Array] = []
	for i in along + 1:
		var row := PackedVector3Array()
		for k in across + 1:
			row.append(at.call(float(i) / along, float(k) / across))
		rows.append(row)
	return rows


## Snow on a surface, thin at its uneven edges
static func snow(kit: MeshKit, at: Callable, along: int, across: int, thick: float, seed_number: int, turned := false) -> void:
	var rows: Array[PackedVector3Array] = []
	for i in along + 1:
		var u := float(i) / along
		var from := 0.05 + 0.03 * sin(u * 17.0 + seed_number) + 0.02 * sin(u * 41.0 + seed_number * 2.3)
		var to := 0.95 + 0.03 * sin(u * 15.0 + seed_number * 3.1) + 0.02 * sin(u * 37.0 + seed_number)
		var ends := sqrt(minf(1.0, minf(u, 1.0 - u) * along / 1.6))
		var row := PackedVector3Array()
		for k in across + 1:
			var share := float(k) / across
			var full := ends * pow(maxf(sin(share * PI), 0.0), 0.5)
			var lumps := 0.78 + 0.22 * sin(u * 21.0 + seed_number) * sin(share * 7.0 + seed_number)
			row.append((at.call(u, lerpf(from, to, share)) as Vector3) + Vector3.UP * (full * lumps * thick - 0.012))
		rows.append(row)
	kit.skin(rows, Paints.snow(), turned)


## A flat plate, cut along an outline in y and z that turns from z to y
static func plate(kit: MeshKit, outline: PackedVector2Array, middle: float, thick: float, paint: Material) -> void:
	for side: float in [-1.0, 1.0]:
		var face: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
		for i in outline.size() / 2: # as a strip between both halves of the outline
			var near := outline[i]
			var far := outline[outline.size() - 1 - i]
			face[0].append(Vector3(middle + side * thick / 2, near.y, near.x))
			face[1].append(Vector3(middle + side * thick / 2, far.y, far.x))
		kit.skin(face, paint, side < 0)
	for i in outline.size():
		var from := outline[i]
		var to := outline[(i + 1) % outline.size()]
		var way := to - from
		kit.box(Vector3(middle, (from.y + to.y) / 2, (from.x + to.x) / 2), Vector3(thick, 0.02, way.length()), paint, Basis(Vector3.RIGHT, -atan2(way.y, way.x)))


## Painted on a sign
static func words(body: Node3D, what: String, place: Transform3D, size: float) -> void:
	var label := Label3D.new()
	label.text = what
	label.font_size = 96
	label.pixel_size = size
	label.outline_size = 0
	label.shaded = true
	label.modulate = Color(0.08, 0.06, 0.05)
	label.transform = place
	label.visibility_range_end = 60.0
	body.add_child(label)
