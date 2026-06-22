extends Node3D
class_name Room
## One level: a fixed walkable grid (collision) + the Rubik colour skin. Solve
## the cube to open the +Z exit, then walk out to advance. The grid never moves.

signal exit_attempted()

const RubikScript = preload("res://scripts/world/rubik_cube.gd")
const RoomGridScript = preload("res://scripts/world/room_grid.gd")
const EXIT_DIR := Vector3(0, 0, 1)

var size: int = 3
var _cube
var _grid
var _solved: bool = false
var _exit_open: bool = false


func build(n: int, scramble_seed: int) -> void:
	add_to_group("room")
	size = n
	_solved = false
	_exit_open = false

	_grid = RoomGridScript.new()
	add_child(_grid)
	_grid.build(n)

	_cube = RubikScript.new()
	add_child(_cube)
	_cube.build(n)
	var moves: int = GameConfig.SCRAMBLE_MOVES_PER_N * n
	_cube.scramble(moves, scramble_seed)
	if _cube.is_solved():
		_cube.scramble(moves, scramble_seed + 1)
	_cube.moved.connect(_on_cube_moved)


func has_grid() -> bool:
	return _grid != null


func spawn_point() -> Vector3:
	var h: float = _grid.interior_half()
	var floor_y: float = -h + (size / 2) * _cube.CELL + RoomGridScript.SLAB_THICK * 0.5
	return Vector3(0, floor_y + 1.0, 0)


func current_cell(world_pos: Vector3) -> Vector3i:
	return Vector3i(
		clampi(int(round(world_pos.x / _cube.CELL + _cube.lm)), 0, size - 1),
		clampi(int(round(world_pos.y / _cube.CELL + _cube.lm)), 0, size - 1),
		clampi(int(round(world_pos.z / _cube.CELL + _cube.lm)), 0, size - 1))


func try_turn(cam_pos: Vector3, cam_fwd: Vector3, cam_right: Vector3, cam_up: Vector3, action: String) -> void:
	if _solved or _cube == null or GameState.is_rotating:
		return
	var coord: Vector3 = _cube.world_to_coord(cam_pos)
	var axis: Vector3
	var sign: float
	match action:
		"turn_left":
			axis = _snap_axis(cam_up)
			sign = 1.0
		"turn_right":
			axis = _snap_axis(cam_up)
			sign = -1.0
		"turn_up":
			axis = _snap_axis(cam_right)
			sign = -1.0
		"turn_down":
			axis = _snap_axis(cam_right)
			sign = 1.0
		_:
			return
	var clamped: float = clampf(coord.dot(axis), -_cube.lm, _cube.lm)
	_cube.turn(axis, clamped, sign)


func _on_cube_moved() -> void:
	GameState.register_move()
	if _solved:
		return
	if _cube.is_solved():
		_solved = true
		GameState.cube_solved.emit()
		_open_exit_after_pause()


func _open_exit_after_pause() -> void:
	await get_tree().create_timer(GameConfig.SOLVE_CONFIRM_PAUSE).timeout
	_open_exit()


func _open_exit() -> void:
	if _exit_open:
		return
	_exit_open = true
	var h: float = _grid.interior_half()
	_grid.open_exit()
	_cube.hide_boundary_skin(Vector3i(0, 0, 1))

	var frame := MeshInstance3D.new()
	var fmesh := TorusMesh.new()
	fmesh.inner_radius = h * 0.5
	fmesh.outer_radius = h * 0.65
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.2, 1.0, 0.4)
	fmat.emission_enabled = true
	fmat.emission = Color(0.2, 1.0, 0.4)
	fmat.emission_energy_multiplier = 2.0
	fmesh.material = fmat
	frame.mesh = fmesh
	frame.position = EXIT_DIR * (h - 0.2)
	frame.rotation_degrees = Vector3(90, 0, 0)
	add_child(frame)

	var area := Area3D.new()
	area.position = EXIT_DIR * (h + 0.6)
	var cshape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2 * h, 2 * h, 1.2)
	cshape.shape = box
	area.add_child(cshape)
	add_child(area)
	area.body_entered.connect(_on_exit_entered)


func _on_exit_entered(body: Node3D) -> void:
	if _exit_open and body.is_in_group("player"):
		exit_attempted.emit()


func _snap_axis(v: Vector3) -> Vector3:
	var av := v.abs()
	if av.x >= av.y and av.x >= av.z:
		return Vector3(signf(v.x), 0, 0)
	if av.y >= av.x and av.y >= av.z:
		return Vector3(0, signf(v.y), 0)
	return Vector3(0, 0, signf(v.z))
