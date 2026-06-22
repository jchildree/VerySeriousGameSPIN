extends Node3D
class_name RubikCube
## Inside-out Rubik puzzle: logical state + a no-collision colored skin.
## Cubie state is (coord, orient, stickers); coord is centered lattice units,
## world center = coord * CELL. A turn permutes the logical state and re-renders
## the sticker skin. The puzzle never owns collision and never moves the player;
## the walkable structure lives in room_grid.gd.

const CellGrid = preload("res://scripts/world/cell_grid.gd")

signal moved()

const CELL: float = 2.8
const STICKER_INSET: float = 0.06
const STICKER_SCALE: float = 0.9

const FACE_DIRS: Array = [
	Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
	Vector3i(0, 1, 0), Vector3i(0, -1, 0),
	Vector3i(0, 0, 1), Vector3i(0, 0, -1),
]

const WALL_COLORS: Dictionary = {
	Vector3i(1, 0, 0): Color(0.85, 0.1, 0.1),
	Vector3i(-1, 0, 0): Color(1.0, 0.5, 0.05),
	Vector3i(0, 1, 0): Color(0.95, 0.95, 0.95),
	Vector3i(0, -1, 0): Color(0.95, 0.82, 0.05),
	Vector3i(0, 0, 1): Color(0.1, 0.7, 0.25),
	Vector3i(0, 0, -1): Color(0.1, 0.3, 0.9),
}

var n: int = 3
var lm: float = 1.0
var _cubies: Array = []
var _skin: Node3D


func build(size: int) -> void:
	n = maxi(size, 2)
	lm = (n - 1) / 2.0
	for c in get_children():
		c.queue_free()
	_cubies.clear()
	for i in n:
		for j in n:
			for k in n:
				var coord := Vector3(i, j, k) - Vector3(lm, lm, lm)
				_cubies.append(_make_cubie(coord))
	_skin = Node3D.new()
	add_child(_skin)
	_sync_skin()


func outer_half() -> float:
	return (lm + 0.5) * CELL


func is_busy() -> bool:
	return false


func is_solved() -> bool:
	for face in FACE_DIRS:
		var ref = null
		for cubie in _cubies:
			if not is_equal_approx(cubie.coord.dot(Vector3(face)), lm):
				continue
			var local: Vector3i = _axis_key(cubie.orient.inverse() * Vector3(face))
			var col = cubie.stickers.get(local, null)
			if col == null:
				return false
			if ref == null:
				ref = col
			elif not (ref as Color).is_equal_approx(col):
				return false
	return true


func sticker_count() -> int:
	if _skin == null:
		return 0
	return _skin.get_child_count()


func hide_boundary_skin(world_face: Vector3i) -> void:
	if _skin == null:
		return
	var fv := Vector3(world_face)
	var threshold: float = lm * CELL - 0.01
	for tile in _skin.get_children():
		if (tile as Node3D).position.dot(fv) > threshold:
			(tile as Node3D).visible = false


func world_to_coord(world_pos: Vector3) -> Vector3:
	var local: Vector3 = to_local(world_pos)
	return _snap_coord(local / CELL)


func scramble(move_count: int, seed_value: int = -1) -> void:
	var rng := RandomNumberGenerator.new()
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	var axes := [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]
	for i in move_count:
		var axis: Vector3 = axes[rng.randi_range(0, 2)]
		var slice: float = rng.randi_range(0, n - 1) - lm
		var sign: float = 1.0 if rng.randf() < 0.5 else -1.0
		_apply(axis, slice, sign)
	_sync_skin()


func reset() -> void:
	build(n)


func turn(axis: Vector3, slice_value: float, sign: float) -> void:
	var affected := _apply(axis, slice_value, sign)
	if affected.is_empty():
		return
	_sync_skin()
	moved.emit()


func _apply(axis: Vector3, slice_value: float, sign: float) -> Array:
	var rot := Basis(axis.normalized(), sign * PI * 0.5)
	var affected: Array = []
	for cubie in _cubies:
		if is_equal_approx(cubie.coord.dot(axis), slice_value):
			affected.append(cubie)
	for cubie in affected:
		cubie.coord = _snap_coord(rot * cubie.coord)
		cubie.orient = _snap_basis((rot * cubie.orient).orthonormalized())
	return affected


func _make_cubie(coord: Vector3) -> Dictionary:
	var stickers: Dictionary = {}
	for face in FACE_DIRS:
		if CellGrid.is_boundary_coord(coord, Vector3(face), lm):
			stickers[face] = WALL_COLORS[face]
	return {"coord": coord, "orient": Basis(), "stickers": stickers}


func _sync_skin() -> void:
	for t in _skin.get_children():
		t.queue_free()
	for cubie in _cubies:
		for original_face in cubie.stickers:
			var world_face: Vector3i = _axis_key(cubie.orient * Vector3(original_face))
			if CellGrid.is_boundary_coord(cubie.coord, Vector3(world_face), lm):
				_add_sticker(cubie.coord, world_face, cubie.stickers[original_face])


func _add_sticker(coord: Vector3, world_face: Vector3i, col: Color) -> void:
	var fv := Vector3(world_face)
	var s: float = CELL * STICKER_SCALE
	var mesh := BoxMesh.new()
	mesh.size = Vector3(
		STICKER_INSET if world_face.x != 0 else s,
		STICKER_INSET if world_face.y != 0 else s,
		STICKER_INSET if world_face.z != 0 else s)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 0.3
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = coord * CELL + fv * (CELL * 0.5 - STICKER_INSET)
	_skin.add_child(mi)


func _snap_coord(v: Vector3) -> Vector3:
	return Vector3(roundf(v.x * 2.0) / 2.0, roundf(v.y * 2.0) / 2.0, roundf(v.z * 2.0) / 2.0)


func _snap_basis(b: Basis) -> Basis:
	return Basis(_snap_vec(b.x), _snap_vec(b.y), _snap_vec(b.z))


func _snap_vec(v: Vector3) -> Vector3:
	return Vector3(roundf(v.x), roundf(v.y), roundf(v.z))


func _axis_key(v: Vector3) -> Vector3i:
	return Vector3i(int(roundf(v.x)), int(roundf(v.y)), int(roundf(v.z)))
