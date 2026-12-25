class_name Cloth
extends Resource
## One piece of what the survivor consists of: the skin, hair or something to
## wear. Made by tools/bake_survivor.gd. Each patch knows which other pieces
## hide it, so that nothing beneath pokes through what is worn over it.

@export var corners: Array # as an ArrayMesh takes them, without the triangles
@export var hidden_by: Array[PackedStringArray] = [] # of each patch
@export var patches: Array[PackedInt32Array] = [] # its triangles


## The mesh as it shows when these are worn as well
func mesh(others: Array) -> ArrayMesh:
	var index := PackedInt32Array()
	for i in patches.size():
		if not Array(hidden_by[i]).any(func(id: String) -> bool: return id in others):
			index.append_array(patches[i])
	var out := ArrayMesh.new()
	if index.is_empty():
		return out
	var arrays := corners.duplicate()
	arrays[Mesh.ARRAY_INDEX] = index
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## Only what makes a difference to this piece
func hiders(others: Array) -> Array:
	return others.filter(func(id: String) -> bool: return hidden_by.any(func(by: PackedStringArray) -> bool: return id in by))
