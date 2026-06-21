extends Node3D
## Rubik-cube maze orchestrator. One room is live at a time. Each room has a
## clued exit direction; aim the doorway there and walk through to advance. Any
## other direction restarts the run from room 0.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const DEATH_SCENE: PackedScene = preload("res://scenes/ui/death_screen.tscn")
const HUD_SCENE: PackedScene = preload("res://scenes/ui/hud.tscn")
const RoomScript = preload("res://scripts/world/room.gd")

const ORDER: Array[Vector3] = [
	Vector3(1, 0, 0),
	Vector3(0, 0, -1),
	Vector3(-1, 0, 0),
]
const SPAWN := Vector3(0, -2.8, 1.6)

var _rooms_node: Node3D
var _room: RoomScript
var _player: CharacterBody3D
var _flasher: CanvasLayer
var _transitioning: bool = false


func _ready() -> void:
	GameState.reset_run(20260620)
	_build_environment()

	_rooms_node = Node3D.new()
	_rooms_node.name = "Rooms"
	add_child(_rooms_node)

	_player = PLAYER_SCENE.instantiate()
	add_child(_player)

	var hud := HUD_SCENE.instantiate()
	add_child(hud)
	_flasher = DEATH_SCENE.instantiate()
	add_child(_flasher)

	_load_room()
	_player.teleport_to(SPAWN)


func _process(_delta: float) -> void:
	if _player and not _transitioning and _player.global_position.y < -16.0:
		_fail()
		return
	if _room == null or GameState.is_rotating or _transitioning:
		return
	if Input.is_action_just_pressed("rotate_yaw"):
		_room.on_button("yaw")
	elif Input.is_action_just_pressed("rotate_tumble"):
		_room.on_button("tumble")


func _load_room() -> void:
	for c in _rooms_node.get_children():
		c.queue_free()
	_room = RoomScript.new()
	_rooms_node.add_child(_room)
	_room.set_clue(ORDER[GameState.room_index])
	_room.exit_attempted.connect(_on_exit_attempted)
	GameState.room_loaded.emit(GameState.room_index, ORDER.size())


func _on_exit_attempted(world_dir: Vector3) -> void:
	if _transitioning:
		return
	if world_dir.is_equal_approx(ORDER[GameState.room_index]):
		_advance()
	else:
		_fail()


func _advance() -> void:
	_transitioning = true
	GameState.room_cleared.emit(GameState.room_index)
	GameState.room_index += 1
	if GameState.room_index >= ORDER.size():
		await _flasher.cover("YOU ESCAPED THE CUBE")
		GameState.run_won.emit()
		_transitioning = false
		return
	await _flasher.cover("")
	_load_room()
	_player.teleport_to(SPAWN)
	await _flasher.reveal()
	_transitioning = false


func _fail() -> void:
	_transitioning = true
	GameState.run_failed.emit()
	await _flasher.cover("WRONG ROOM -- RESTART")
	GameState.room_index = 0
	_load_room()
	_player.teleport_to(SPAWN)
	await _flasher.reveal()
	_transitioning = false


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.03, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.7, 0.75)
	env.ambient_light_energy = 1.0
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -40.0, 0.0)
	sun.light_energy = 0.8
	add_child(sun)
