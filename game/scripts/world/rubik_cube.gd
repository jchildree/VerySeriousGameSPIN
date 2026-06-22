extends Node3D
class_name RubikCube
## Inside-out Rubik's cube: logical state + visual cubies in one node.
## Coords are in lattice units (cubie centers at integer/half-integer steps,
## centered on origin). World position = coord * CELL. Orientation is an integer
## rotation Basis. A turn rotates every cubie whose coord component along the turn
## axis matches the picked slice. Solve detection and rendering both derive from
## the same (coord, orient), so they can never disagree.

const CellGrid = preload("res://scripts/world/cell_grid.gd")

signal moved()

const CELL: float = 2.8
const BODY_SHRINK: float = 0.96
const STICKER_THICK: float = 0.06
const STICKER_SCALE: float = 0.82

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
var _rotating: bool = false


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


func interior_half() -> float:
	return (lm - 0.5) * CELL


func outer_half() -> float:
	return (lm + 0.5) * CELL


func is_busy() -> bool:
	return _rotating


func is_solved() -> bool:
	for face in FACE_DIRS:
		var ref = null
		for cubie in _cubies:
			if not is_equal_approx(cubie.coord.dot(Vector3(face)), lm):
				continue
			var local: Vector3i = _axis_key((cubie.orient.inverse() * Vector3(face)))
			var col = cubie.stickers.get(local, null)
			if col == null:
				return false
			if ref == null:
				ref = col
			elif not (ref as Color).is_equal_approx(col):
				return false
	return true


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
	_sync_all()


func reset() -> void:
	build(n)


## Rotate the slice (coord component along axis == slice_value) a quarter turn.
## Awaitable: yields while the animation plays.
func turn(axis: Vector3, slice_value: float, sign: float, rider: Node3D = null) -> void:
	if _rotating:
		return
	var affected := _apply(axis, slice_value, sign)
	if affected.is_empty():
		return
	_rotating = true
	GameState.is_rotating = true
	var carry := false
	if rider != null:
		var rc: Vector3 = world_to_coord(rider.global_position)
		carry = CellGrid.in_slice(rc, axis, slice_value)
	await _animate(affected, axis, sign, rider if carry else null)
	_rotating = false
	GameState.is_rotating = false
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


func rotated_coord(coord: Vector3, axis: Vector3, slice_value: float, sign: float) -> Vector3:
	if not CellGrid.in_slice(coord, axis, slice_value):
		return coord
	return _snap_coord(Basis(axis.normalized(), sign * PI * 0.5) * coord)


func _animate(affected: Array, axis: Vector3, sign: float, rider: Node3D = null) -> void:
	var pivot := Node3D.new()
	add_child(pivot)
	var rider_coord := Vector3.ZERO
	if rider != null:
		rider_coord = world_to_coord(rider.global_position)
		rider.reparent(pivot, true)
	for cubie in affected:
		(cubie.node as Node3D).reparent(pivot, true)
	var dur: float = 0.05 if GameConfig.comfort_mode else GameConfig.SPIN_DURATION
	var t: float = 0.0
	while t < dur:
		t += get_process_delta_time()
		var a: float = clampf(t / dur, 0.0, 1.0)
		a = a * a * (3.0 - 2.0 * a)
		pivot.basis = Basis(axis.normalized(), sign * PI * 0.5 * a)
		await get_tree().process_frame
	for cubie in affected:
		(cubie.node as Node3D).reparent(self, true)
		cubie.node.transform = Transform3D(_snap_basis(cubie.orient), cubie.coord * CELL)
	if rider != null:
		rider.reparent(get_tree().current_scene, true)
		var landed := rotated_coord(rider_coord, axis, rider_coord.dot(axis), sign)
		rider.global_position = to_global(landed * CELL) + Vector3(0, -CELL * 0.5 + 1.0, 0)
		if rider.has_method("on_carried"):
			rider.on_carried()
	pivot.queue_free()


func _sync_all() -> void:
	for cubie in _cubies:
		cubie.node.transform = Transform3D(_snap_basis(cubie.orient), cubie.coord * CELL)


func _is_surface(coord: Vector3) -> bool:
	return is_equal_approx(absf(coord.x), lm) \
		or is_equal_approx(absf(coord.y), lm) \
		or is_equal_approx(absf(coord.z), lm)


func door_dirs(coord: Vector3) -> Array:
	var out: Array = []
	for face in FACE_DIRS:
		if not CellGrid.is_boundary_coord(coord, Vector3(face), lm):
			out.append(face)
	return out


func cubie_at_cell(idx: Vector3i):
	for cubie in _cubies:
		if CellGrid.coord_to_cell(cubie.coord, lm) == idx:
			return cubie
	return null


func has_door_world(cubie, world_dir: Vector3i) -> bool:
	if cubie == null:
		return false
	var local: Vector3i = _axis_key(cubie.orient.inverse() * Vector3(world_dir))
	return not cubie.stickers.has(local)


func passage_open(a_idx: Vector3i, b_idx: Vector3i) -> bool:
	var dir := Vector3i(b_idx - a_idx)
	var a = cubie_at_cell(a_idx)
	var b = cubie_at_cell(b_idx)
	return has_door_world(a, dir) and has_door_world(b, -dir)


func _make_cubie(coord: Vector3) -> Dictionary:
	var node := Node3D.new()
	node.transform = Transform3D(Basis(), coord * CELL)
	add_child(node)

	var body := StaticBody3D.new()
	node.add_child(body)

	var stickers: Dictionary = {}
	for face in FACE_DIRS:
		if CellGrid.is_boundary_coord(coord, Vector3(face), lm):
			var col: Color = WALL_COLORS[face]
			stickers[face] = col
			_add_solid_panel(body, face, col)
		else:
			_add_doorway_panel(body, face)

	return {"node": node, "coord": coord, "orient": Basis(), "stickers": stickers}


func _panel_axes(face: Vector3i) -> Array:
	if face.x != 0:
		return [Vector3(0, 1, 0), Vector3(0, 0, 1)]
	if face.y != 0:
		return [Vector3(1, 0, 0), Vector3(0, 0, 1)]
	return [Vector3(1, 0, 0), Vector3(0, 1, 0)]


func _add_solid_panel(body: StaticBody3D, face: Vector3i, col: Color) -> void:
	var fv := Vector3(face)
	var axes := _panel_axes(face)
	var e1: Vector3 = axes[0]
	var e2: Vector3 = axes[1]
	var size := fv.abs() * GameConfig.PANEL_THICK + e1 * CELL + e2 * CELL
	var pos := fv * (CELL * 0.5)

	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 0.2
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	body.add_child(mi)

	var cshape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cshape.shape = box
	cshape.position = pos
	body.add_child(cshape)


func _add_doorway_panel(body: StaticBody3D, face: Vector3i) -> void:
	var fv := Vector3(face)
	var axes := _panel_axes(face)
	var e1: Vector3 = axes[0]
	var e2: Vector3 = axes[1]
	var hole1: float = GameConfig.DOOR_WIDTH * 0.5
	var hole2: float = (GameConfig.DOOR_WIDTH if face.y != 0 else GameConfig.DOOR_HEIGHT) * 0.5
	var face_pos := fv * (CELL * 0.5)
	var border1: float = (CELL * 0.5) - hole1
	var border2: float = (CELL * 0.5) - hole2
	if border1 <= 0.01 or border2 <= 0.01:
		return

	_add_border(body, face_pos, e1 * (hole1 + border1 * 0.5), fv, e1, border1, e2, CELL)
	_add_border(body, face_pos, e1 * -(hole1 + border1 * 0.5), fv, e1, border1, e2, CELL)
	_add_border(body, face_pos, e2 * (hole2 + border2 * 0.5), fv, e1, GameConfig.DOOR_WIDTH, e2, border2)
	_add_border(body, face_pos, e2 * -(hole2 + border2 * 0.5), fv, e1, GameConfig.DOOR_WIDTH, e2, border2)


func _add_border(body: StaticBody3D, face_pos: Vector3, offset: Vector3, fv: Vector3, e1: Vector3, len1: float, e2: Vector3, len2: float) -> void:
	var size := fv.abs() * GameConfig.PANEL_THICK + e1 * len1 + e2 * len2
	var pos := face_pos + offset

	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.10, 0.10, 0.12)
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	body.add_child(mi)

	var cshape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cshape.shape = box
	cshape.position = pos
	body.add_child(cshape)


func _snap_coord(v: Vector3) -> Vector3:
	return Vector3(roundf(v.x * 2.0) / 2.0, roundf(v.y * 2.0) / 2.0, roundf(v.z * 2.0) / 2.0)


func _snap_basis(b: Basis) -> Basis:
	return Basis(_snap_vec(b.x), _snap_vec(b.y), _snap_vec(b.z))


func _snap_vec(v: Vector3) -> Vector3:
	return Vector3(roundf(v.x), roundf(v.y), roundf(v.z))


func _axis_key(v: Vector3) -> Vector3i:
	return Vector3i(int(roundf(v.x)), int(roundf(v.y)), int(roundf(v.z)))
