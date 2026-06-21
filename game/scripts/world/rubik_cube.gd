extends Node3D
class_name RubikCube
## Inside-out Rubik's cube: logical state + visual cubies in one node.
## Coords are in lattice units (cubie centers at integer/half-integer steps,
## centered on origin). World position = coord * CELL. Orientation is an integer
## rotation Basis. A turn rotates every cubie whose coord component along the turn
## axis matches the picked slice. Solve detection and rendering both derive from
## the same (coord, orient), so they can never disagree.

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
				if not _is_surface(coord):
					continue
				_cubies.append(_make_cubie(coord))


func interior_half() -> float:
	return (lm - 0.5) * CELL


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


## Convert a world-space ray to the (face, cubie-coord) it points at, or {} if
## it leaves the cube. Used by the crosshair to pick a slice.
func pick(world_from: Vector3, world_dir: Vector3) -> Dictionary:
	var from: Vector3 = to_local(world_from)
	var dir: Vector3 = (to_local(world_from + world_dir) - from).normalized()
	var h: float = interior_half()
	var axes := [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]
	var best_t: float = INF
	var best: Dictionary = {}
	for a in axes:
		for s in [1.0, -1.0]:
			var denom: float = dir.dot(a)
			if absf(denom) < 1e-5:
				continue
			var t: float = (s * h - from.dot(a)) / denom
			if t <= 0.0 or t >= best_t:
				continue
			var p: Vector3 = from + dir * t
			var ok := true
			for b in axes:
				if b == a:
					continue
				if absf(p.dot(b)) > h + 0.01:
					ok = false
					break
			if not ok:
				continue
			best_t = t
			var face := Vector3i(int(a.x * s), int(a.y * s), int(a.z * s))
			var coord := Vector3.ZERO
			for b in axes:
				if b == a:
					coord += a * (s * lm)
				else:
					coord += b * clampf(roundf(p.dot(b) / CELL), -lm, lm)
			best = {"face": face, "coord": coord}
	return best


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
func turn(axis: Vector3, slice_value: float, sign: float) -> void:
	if _rotating:
		return
	var affected := _apply(axis, slice_value, sign)
	if affected.is_empty():
		return
	_rotating = true
	GameState.is_rotating = true
	await _animate(affected, axis, sign)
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


func _animate(affected: Array, axis: Vector3, sign: float) -> void:
	var pivot := Node3D.new()
	add_child(pivot)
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
	pivot.queue_free()


func _sync_all() -> void:
	for cubie in _cubies:
		cubie.node.transform = Transform3D(_snap_basis(cubie.orient), cubie.coord * CELL)


func _is_surface(coord: Vector3) -> bool:
	return is_equal_approx(absf(coord.x), lm) \
		or is_equal_approx(absf(coord.y), lm) \
		or is_equal_approx(absf(coord.z), lm)


func _make_cubie(coord: Vector3) -> Dictionary:
	var node := Node3D.new()
	node.transform = Transform3D(Basis(), coord * CELL)
	add_child(node)

	var body := MeshInstance3D.new()
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3.ONE * CELL * BODY_SHRINK
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.05, 0.05, 0.06)
	bmesh.material = bmat
	body.mesh = bmesh
	node.add_child(body)

	var stickers: Dictionary = {}
	for face in FACE_DIRS:
		if not is_equal_approx(coord.dot(Vector3(face)), lm):
			continue
		var col: Color = WALL_COLORS[face]
		stickers[face] = col
		node.add_child(_make_sticker(face, col))

	return {"node": node, "coord": coord, "orient": Basis(), "stickers": stickers}


## Sticker for wall direction face: a thin colored tile on the cubie's inward
## (-face) side so the player at the center sees it.
func _make_sticker(face: Vector3i, col: Color) -> MeshInstance3D:
	var fv := Vector3(face)
	var mesh := BoxMesh.new()
	var s: float = CELL * STICKER_SCALE
	mesh.size = Vector3(
		STICKER_THICK if face.x != 0 else s,
		STICKER_THICK if face.y != 0 else s,
		STICKER_THICK if face.z != 0 else s)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 0.25
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = -fv * (CELL * 0.5)
	return mi


func _snap_coord(v: Vector3) -> Vector3:
	return Vector3(roundf(v.x * 2.0) / 2.0, roundf(v.y * 2.0) / 2.0, roundf(v.z * 2.0) / 2.0)


func _snap_basis(b: Basis) -> Basis:
	return Basis(_snap_vec(b.x), _snap_vec(b.y), _snap_vec(b.z))


func _snap_vec(v: Vector3) -> Vector3:
	return Vector3(roundf(v.x), roundf(v.y), roundf(v.z))


func _axis_key(v: Vector3) -> Vector3i:
	return Vector3i(int(roundf(v.x)), int(roundf(v.y)), int(roundf(v.z)))
