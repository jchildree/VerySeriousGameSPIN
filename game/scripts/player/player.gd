extends CharacterBody3D
## First-person controller. Gravity is fixed world-down; the player never
## tumbles -- the room rotates around them. Frozen while a rotation plays.

const CellGrid = preload("res://scripts/world/cell_grid.gd")
const RubikCube = preload("res://scripts/world/rubik_cube.gd")

@onready var camera_holder: Node3D = $CameraHolder
@onready var camera: Camera3D = $CameraHolder/Camera3D

var input_locked: bool = false
var frozen: bool = false
var _moving_vertically: bool = false
var _pitch: float = 0.0
var _mouse_captured: bool = false


func _ready() -> void:
	add_to_group("player")
	up_direction = Vector3.UP
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.3
	_capture_mouse(true)


func _capture_mouse(on: bool) -> void:
	_mouse_captured = on
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _mouse_captured and not input_locked:
		var sens: float = GameConfig.MOUSE_SENSITIVITY
		global_rotate(Vector3.UP, -event.screen_relative.x * sens)
		_pitch = clampf(_pitch - event.screen_relative.y * sens, -1.55, 1.55)
		camera_holder.rotation = Vector3(_pitch, 0.0, 0.0)
	elif event.is_action_pressed("pause"):
		_capture_mouse(not _mouse_captured)
	elif not input_locked and not GameState.is_rotating:
		for action in ["turn_left", "turn_right", "turn_up", "turn_down"]:
			if event.is_action_pressed(action):
				_try_turn(action)
				break


func _physics_process(delta: float) -> void:
	if frozen:
		velocity = Vector3.ZERO
		return

	velocity += Vector3.DOWN * GameConfig.GRAVITY_MAGNITUDE * delta

	var input := Vector2.ZERO if input_locked else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var fwd: Vector3 = -global_transform.basis.z
	var right: Vector3 = global_transform.basis.x
	var wish: Vector3 = right * input.x + fwd * (-input.y)
	wish.y = 0.0
	if wish.length() > 0.001:
		wish = wish.normalized()

	var v_y: float = velocity.y
	var v_planar := Vector3(velocity.x, 0.0, velocity.z)
	var target: Vector3 = wish * GameConfig.MOVE_SPEED
	var rate: float = GameConfig.ACCELERATION if wish.length() > 0.0 else GameConfig.FRICTION
	v_planar = v_planar.move_toward(target, rate * delta)
	velocity = Vector3(v_planar.x, v_y, v_planar.z)

	if not input_locked and not _moving_vertically:
		if Input.is_action_just_pressed("jump"):
			_try_vertical(1)
		elif Input.is_action_just_pressed("descend"):
			_try_vertical(-1)

	move_and_slide()


func _try_turn(action: String) -> void:
	var room = get_tree().get_first_node_in_group("room")
	if room == null:
		return
	var cb: Basis = camera.global_transform.basis
	room.try_turn(camera.global_position, -cb.z, cb.x, cb.y, action)


func teleport_to(pos: Vector3) -> void:
	velocity = Vector3.ZERO
	global_position = pos
	frozen = false
	input_locked = false


func _try_vertical(dir: int) -> void:
	var room = get_tree().get_first_node_in_group("room")
	if room == null:
		return
	var cell: Vector3i = room.current_cell(global_position)
	var n: int = room.size
	if dir > 0 and not CellGrid.can_ascend(cell, n):
		return
	if dir < 0 and not CellGrid.can_descend(cell):
		return
	_do_vertical_move(dir)


func _do_vertical_move(dir: int) -> void:
	_moving_vertically = true
	frozen = true
	var saved_mask := collision_mask
	collision_mask = 0
	var target: float = global_position.y + dir * RubikCube.CELL
	var tw := create_tween()
	tw.tween_property(self, "global_position:y", target, GameConfig.VERTICAL_MOVE_TIME)
	await tw.finished
	collision_mask = saved_mask
	velocity = Vector3.ZERO
	frozen = false
	_moving_vertically = false
