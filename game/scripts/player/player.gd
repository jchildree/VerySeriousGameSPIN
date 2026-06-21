extends CharacterBody3D
## First-person controller. Reads gravity from `gravity_direction` (set by the
## active room / SpinController later); it never decides gravity itself.

@onready var camera_holder: Node3D = $CameraHolder
@onready var camera: Camera3D = $CameraHolder/Camera3D

var gravity_direction: Vector3 = Vector3.DOWN
var current_room: Node = null
var input_locked: bool = false
var _pitch: float = 0.0
var _mouse_captured: bool = false


func _ready() -> void:
	up_direction = -gravity_direction.normalized()
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.3
	_capture_mouse(true)


func _capture_mouse(on: bool) -> void:
	_mouse_captured = on
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _mouse_captured and not input_locked:
		var sens: float = GameConfig.MOUSE_SENSITIVITY
		# Yaw about the CURRENT up axis so look stays correct after a gravity flip.
		global_rotate(up_direction, -event.screen_relative.x * sens)
		# Pitch on the holder only; body never rolls.
		_pitch = clampf(_pitch - event.screen_relative.y * sens, -1.55, 1.55)
		camera_holder.rotation = Vector3(_pitch, 0.0, 0.0)
	elif event.is_action_pressed("pause"):
		_capture_mouse(not _mouse_captured)


func _physics_process(delta: float) -> void:
	up_direction = -gravity_direction.normalized()
	velocity += gravity_direction.normalized() * GameConfig.GRAVITY_MAGNITUDE * delta

	var input := Vector2.ZERO if input_locked else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var fwd: Vector3 = -global_transform.basis.z
	var right: Vector3 = global_transform.basis.x
	var wish: Vector3 = right * input.x + fwd * (-input.y)
	# Keep wish on the floor plane so "forward" never drifts into the ground after a flip.
	wish -= up_direction * wish.dot(up_direction)
	if wish.length() > 0.001:
		wish = wish.normalized()

	var v_up: Vector3 = up_direction * velocity.dot(up_direction)
	var v_planar: Vector3 = velocity - v_up
	var target: Vector3 = wish * GameConfig.MOVE_SPEED
	var rate: float = GameConfig.ACCELERATION if wish.length() > 0.0 else GameConfig.FRICTION
	v_planar = v_planar.move_toward(target, rate * delta)
	velocity = v_planar + v_up

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity = velocity - up_direction * velocity.dot(up_direction) + up_direction * GameConfig.JUMP_VELOCITY

	move_and_slide()


func reset_motion() -> void:
	velocity = Vector3.ZERO


func set_gravity_direction(dir: Vector3) -> void:
	gravity_direction = dir.normalized()
	up_direction = -gravity_direction
