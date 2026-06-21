extends Node
## The signature gravity-spin. Only thing that mutates gravity on a solve.
## Solve -> confirm pause -> rotate gravity + view ~90deg about the room's
## spin axis -> the wall under the player's feet is the new floor and its door
## opens. Roll-free: the whole player basis is rotated by the same world-space
## quarter turn as gravity, so up follows and roll never accumulates.

const RoomScript = preload("res://scripts/world/room.gd")

@export var player_path: NodePath

var _player: CharacterBody3D


func _ready() -> void:
	if player_path != NodePath():
		_player = get_node(player_path)
	GameState.puzzle_solved.connect(_on_puzzle_solved)


func bind_player(p: CharacterBody3D) -> void:
	_player = p


func _on_puzzle_solved(coord: Vector3i) -> void:
	if _player == null or GameState.is_spinning:
		return
	var room: RoomScript = _player.current_room
	if room == null or room.grid_coord != coord:
		return
	_run_spin(room)


func _run_spin(room: RoomScript) -> void:
	GameState.is_spinning = true
	GameState.solve_count += 1
	GameState.spin_started.emit()
	AudioDirector.play_spin()
	_player.input_locked = true

	await get_tree().create_timer(GameConfig.SOLVE_CONFIRM_PAUSE).timeout

	var axis: Vector3 = room.spin_axis.normalized()
	var old_grav: Vector3 = _player.gravity_direction.normalized()
	var new_grav: Vector3 = _quantize(old_grav.rotated(axis, -PI * 0.5))

	var rot := Quaternion(axis, -PI * 0.5)
	var start_q: Quaternion = _player.global_transform.basis.get_rotation_quaternion()
	var end_q: Quaternion = (rot * start_q).normalized()

	var dur: float = 0.05 if GameConfig.comfort_mode else GameConfig.SPIN_DURATION
	var t := 0.0
	while t < dur:
		t += get_process_delta_time()
		var a: float = clampf(t / dur, 0.0, 1.0)
		var smooth: float = a * a * (3.0 - 2.0 * a)
		var q: Quaternion = start_q.slerp(end_q, smooth)
		_player.global_transform.basis = Basis(q)
		_player.gravity_direction = old_grav.slerp(new_grav, smooth)
		_player.up_direction = -_player.gravity_direction.normalized()
		await get_tree().process_frame

	_player.global_transform.basis = Basis(end_q).orthonormalized()
	_player.set_gravity_direction(new_grav)
	room.resolve_safe_exit(new_grav)

	_player.input_locked = false
	GameState.is_spinning = false
	GameState.spin_finished.emit()


func _quantize(v: Vector3) -> Vector3:
	return Vector3(roundf(v.x), roundf(v.y), roundf(v.z)).normalized()
