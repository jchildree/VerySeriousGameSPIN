extends Node3D
class_name Room
## One level: a static collision shell the player walks inside, a visual Rubik
## cube whose inner walls surround the player, and an exit on +Z that opens when
## the cube is solved. Solve it, the front face opens, walk through to advance.

signal exit_attempted()

const RubikScript = preload("res://scripts/world/rubik_cube.gd")
const WALL_THICK: float = 0.4
const EXIT_DIR := Vector3(0, 0, 1)

var size: int = 3
var _cube
var _shell: StaticBody3D
var _front_shape: CollisionShape3D
var _solved: bool = false
var _exit_open: bool = false


func build(n: int, scramble_seed: int) -> void:
	add_to_group("room")
	size = n
	_solved = false
	_exit_open = false

	_cube = RubikScript.new()
	add_child(_cube)
	_cube.build(n)
	var moves: int = GameConfig.SCRAMBLE_MOVES_PER_N * n
	_cube.scramble(moves, scramble_seed)
	if _cube.is_solved():
		_cube.scramble(moves, scramble_seed + 1)
	_cube.moved.connect(_on_cube_moved)

	_build_shell(_cube.outer_half())


func spawn_point() -> Vector3:
	return Vector3(0, -_cube.CELL * 0.5 + 1.0, 0)


func try_turn(cam_pos: Vector3, cam_fwd: Vector3, cam_right: Vector3, cam_up: Vector3, action: String) -> void:
	if _solved or _cube == null or _cube.is_busy() or GameState.is_rotating:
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
	var player = get_tree().get_first_node_in_group("player")
	if player:
		player.frozen = true
	await _cube.turn(axis, clamped, sign, player)
	if player:
		player.frozen = false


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
	var h: float = _cube.outer_half()

	if _front_shape:
		_front_shape.disabled = true
	_open_front_cubies()

	var frame := MeshInstance3D.new()
	var fmesh := TorusMesh.new()
	fmesh.inner_radius = h * 0.55
	fmesh.outer_radius = h * 0.7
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
	box.size = Vector3(2.0, 2.0, 1.2)
	cshape.shape = box
	area.add_child(cshape)
	add_child(area)
	area.body_entered.connect(_on_exit_entered)


func _on_exit_entered(body: Node3D) -> void:
	if _exit_open and body.is_in_group("player"):
		exit_attempted.emit()


func _open_front_cubies() -> void:
	var edge: float = _cube.lm * _cube.CELL - 0.01
	for c in _cube.get_children():
		if c is Node3D and (c as Node3D).position.z > edge:
			(c as Node3D).visible = false
			_disable_collision(c)


func _disable_collision(node: Node) -> void:
	if node is CollisionObject3D:
		(node as CollisionObject3D).collision_layer = 0
		(node as CollisionObject3D).collision_mask = 0
	for ch in node.get_children():
		_disable_collision(ch)


func _build_shell(h: float) -> void:
	_shell = StaticBody3D.new()
	add_child(_shell)
	_add_wall(Vector3(0, -h - WALL_THICK * 0.5, 0), Vector3(2 * h, WALL_THICK, 2 * h))
	_add_wall(Vector3(0, h + WALL_THICK * 0.5, 0), Vector3(2 * h, WALL_THICK, 2 * h))
	_add_wall(Vector3(-h - WALL_THICK * 0.5, 0, 0), Vector3(WALL_THICK, 2 * h, 2 * h))
	_add_wall(Vector3(h + WALL_THICK * 0.5, 0, 0), Vector3(WALL_THICK, 2 * h, 2 * h))
	_add_wall(Vector3(0, 0, -h - WALL_THICK * 0.5), Vector3(2 * h, 2 * h, WALL_THICK))
	_front_shape = _add_wall(Vector3(0, 0, h + WALL_THICK * 0.5), Vector3(2 * h, 2 * h, WALL_THICK))


func _add_wall(pos: Vector3, dim: Vector3) -> CollisionShape3D:
	var cshape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = dim
	cshape.shape = box
	cshape.position = pos
	_shell.add_child(cshape)
	return cshape


func _snap_axis(v: Vector3) -> Vector3:
	var av := v.abs()
	if av.x >= av.y and av.x >= av.z:
		return Vector3(signf(v.x), 0, 0)
	if av.y >= av.x and av.y >= av.z:
		return Vector3(0, signf(v.y), 0)
	return Vector3(0, 0, signf(v.z))
