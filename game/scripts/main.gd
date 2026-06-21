extends Node3D
## Run orchestrator. The run is a progression of cube sizes (3x3, 4x4, ...).
## One room is live at a time: solve its cube, the front face opens, walk through
## to advance. Falling out the open exit before the next room loads fails the run.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const DEATH_SCENE: PackedScene = preload("res://scenes/ui/death_screen.tscn")
const HUD_SCENE: PackedScene = preload("res://scenes/ui/hud.tscn")
const MENU_SCENE: PackedScene = preload("res://scenes/ui/menu.tscn")
const RoomScript = preload("res://scripts/world/room.gd")
const LevelPlanScript = preload("res://scripts/world/maze_plan.gd")

var _rooms_node: Node3D
var _room
var _player: CharacterBody3D
var _flasher: CanvasLayer
var _plan: Array = []
var _transitioning: bool = false
var _running: bool = false


func _ready() -> void:
	_build_environment()

	_rooms_node = Node3D.new()
	_rooms_node.name = "Rooms"
	add_child(_rooms_node)

	_player = PLAYER_SCENE.instantiate()
	add_child(_player)
	_player.input_locked = true

	var hud := HUD_SCENE.instantiate()
	add_child(hud)
	_flasher = DEATH_SCENE.instantiate()
	add_child(_flasher)

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var menu := MENU_SCENE.instantiate()
	add_child(menu)
	menu.chosen.connect(_start_run)


func _start_run(hard: bool) -> void:
	GameConfig.comfort_mode = not hard
	GameState.reset_run(int(Time.get_unix_time_from_system()))
	_plan = LevelPlanScript.generate(GameState.current_seed, GameConfig.FIRST_SIZE, GameConfig.LAST_SIZE)
	_running = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_load_room()
	_player.teleport_to(_room.spawn_point())


func _process(_delta: float) -> void:
	if not _running:
		return
	if _player and not _transitioning and _player.global_position.y < -40.0:
		_fail()
		return
	if not _transitioning and Input.is_action_just_pressed("restart") and not GameState.is_rotating:
		_reset_room()


func _load_room() -> void:
	for c in _rooms_node.get_children():
		c.queue_free()
	var size: int = _plan[GameState.room_index]
	_room = RoomScript.new()
	_rooms_node.add_child(_room)
	_room.build(size, GameState.current_seed + GameState.room_index)
	GameState.begin_level(size)
	_room.exit_attempted.connect(_on_exit_attempted)
	GameState.room_loaded.emit(GameState.room_index, _plan.size())


func _reset_room() -> void:
	_load_room()
	_player.teleport_to(_room.spawn_point())


func _on_exit_attempted() -> void:
	if not _transitioning:
		_advance()


func _advance() -> void:
	_transitioning = true
	GameState.room_cleared.emit(GameState.room_index)
	GameState.room_index += 1
	if GameState.room_index >= _plan.size():
		await _flasher.cover("YOU SOLVED THE CUBE")
		GameState.run_won.emit()
		_transitioning = false
		return
	await _flasher.cover("")
	_load_room()
	_player.teleport_to(_room.spawn_point())
	await _flasher.reveal()
	_transitioning = false


func _fail() -> void:
	_transitioning = true
	GameState.run_failed.emit()
	await _flasher.cover("YOU FELL OUT -- RESTART")
	GameState.room_index = 0
	_load_room()
	_player.teleport_to(_room.spawn_point())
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
