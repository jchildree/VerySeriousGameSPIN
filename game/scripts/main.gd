extends Node3D
## MVP orchestrator. Spawns the start room, the player, the spin controller, and
## UI; streams the next room contiguously off each solved safe exit so the player
## falls through the floor-door into it. Day 3 promotes this to MazeGrid.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const DEATH_SCENE: PackedScene = preload("res://scenes/ui/death_screen.tscn")
const HUD_SCENE: PackedScene = preload("res://scenes/ui/hud.tscn")
const RoomScript = preload("res://scripts/world/room.gd")

const SPIN_AXIS := Vector3(1, 0, 0)

var _rooms: Dictionary = {}
var _rooms_node: Node3D
var _player: CharacterBody3D
var _checkpoint_room: RoomScript
var _checkpoint_grav: Vector3 = Vector3.DOWN


func _ready() -> void:
	GameState.reset_run(20260620)
	_build_environment()

	_rooms_node = Node3D.new()
	_rooms_node.name = "Rooms"
	add_child(_rooms_node)

	GameState.safe_exit_marked.connect(_on_safe_exit)
	GameState.room_entered.connect(_on_room_entered)

	var start := _spawn_room(Vector3i.ZERO, Vector3.DOWN)
	_checkpoint_room = start
	_checkpoint_grav = Vector3.DOWN

	_player = PLAYER_SCENE.instantiate()
	add_child(_player)
	_player.global_position = start.global_position + Vector3.UP * 1.0

	var spin := preload("res://scripts/flow/spin_controller.gd").new()
	add_child(spin)
	spin.bind_player(_player)

	var hud := HUD_SCENE.instantiate()
	add_child(hud)
	var death := DEATH_SCENE.instantiate()
	add_child(death)
	death.respawn_requested.connect(_respawn)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("debug_spin") and _player.current_room and not GameState.is_spinning:
		GameState.puzzle_solved.emit((_player.current_room as RoomScript).grid_coord)


func _spawn_room(coord: Vector3i, grav: Vector3) -> RoomScript:
	var r: RoomScript = RoomScript.new()
	r.grid_coord = coord
	r.gravity_direction = grav.normalized()
	r.spin_axis = SPIN_AXIS
	r.position = Vector3(coord) * GameConfig.ROOM_SIZE
	_rooms_node.add_child(r)
	_rooms[coord] = r
	return r


func _on_safe_exit(coord: Vector3i, floor_face: int) -> void:
	var n_dir: Vector3 = RoomScript.NORMALS[floor_face]
	var n_coord: Vector3i = coord + Vector3i(n_dir)
	var grav: Vector3 = _player.gravity_direction
	var neighbor: RoomScript
	if _rooms.has(n_coord):
		neighbor = _rooms[n_coord]
	else:
		neighbor = _spawn_room(n_coord, grav)
	neighbor.open_entry_face(_face_from_normal(-n_dir))


func _on_room_entered(coord: Vector3i) -> void:
	if _rooms.has(coord):
		_checkpoint_room = _rooms[coord]
		_checkpoint_grav = _checkpoint_room.gravity_direction
	GameConfig.save_checkpoint(coord, GameState.current_seed, _player.gravity_direction, GameState.solve_count)


func _respawn() -> void:
	var up: Vector3 = -_checkpoint_grav.normalized()
	_player.global_position = _checkpoint_room.global_position + up * 1.0
	_player.reset_motion()
	_player.global_transform.basis = Basis(Quaternion(Vector3.UP, up))
	_player.set_gravity_direction(_checkpoint_grav)
	_player.input_locked = false
	GameState.is_spinning = false
	GameState.current_room_coord = _checkpoint_room.grid_coord
	GameState.player_respawned.emit(_checkpoint_room.grid_coord)


func _face_from_normal(v: Vector3) -> int:
	for f in RoomScript.NORMALS.keys():
		if (RoomScript.NORMALS[f] as Vector3).is_equal_approx(v):
			return f
	return RoomScript.Face.NY


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.04, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.6)
	env.ambient_light_energy = 0.8
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	sun.light_energy = 1.0
	add_child(sun)
