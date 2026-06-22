extends RefCounted
## Pure cell/grid math for the cube. Cell index is Vector3i in 0..n-1 per axis.
## Centered lattice coord (matches RubikCube.coord) = index - lm. World cell
## center = coord * CELL. No scene state lives here so it stays unit-testable.

const NONE := Vector3i(-1, -1, -1)

const FACE_DIRS: Array = [
	Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
	Vector3i(0, 1, 0), Vector3i(0, -1, 0),
	Vector3i(0, 0, 1), Vector3i(0, 0, -1),
]


static func cell_to_coord(idx: Vector3i, lm: float) -> Vector3:
	return Vector3(idx.x - lm, idx.y - lm, idx.z - lm)


static func coord_to_cell(coord: Vector3, lm: float) -> Vector3i:
	return Vector3i(
		int(round(coord.x + lm)),
		int(round(coord.y + lm)),
		int(round(coord.z + lm)))


static func neighbor(idx: Vector3i, dir: Vector3i, n: int) -> Vector3i:
	var nb := idx + dir
	if nb.x < 0 or nb.y < 0 or nb.z < 0 or nb.x >= n or nb.y >= n or nb.z >= n:
		return NONE
	return nb


static func is_boundary_coord(coord: Vector3, dir: Vector3, lm: float) -> bool:
	return is_equal_approx(coord.dot(dir), lm)


static func in_slice(coord: Vector3, axis: Vector3, slice_value: float) -> bool:
	return is_equal_approx(coord.dot(axis), slice_value)


static func can_ascend(idx: Vector3i, n: int) -> bool:
	return idx.y < n - 1


static func can_descend(idx: Vector3i) -> bool:
	return idx.y > 0
