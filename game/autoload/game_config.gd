extends Node
## Central tunables, input-map registration, and checkpoint persistence.
## Every feel-affecting number lives here so tuning is one file.

const MOUSE_SENSITIVITY: float = 0.0025
const MOVE_SPEED: float = 5.0
const ACCELERATION: float = 40.0
const FRICTION: float = 50.0
const JUMP_VELOCITY: float = 5.0
const GRAVITY_MAGNITUDE: float = 14.0

const SPIN_DURATION: float = 0.4
const SOLVE_CONFIRM_PAUSE: float = 1.0
const CHUNK_RADIUS: int = 1
const ROOM_SIZE: float = 8.0

const CHECKPOINT_PATH: String = "user://checkpoint.cfg"

const FIRST_SIZE: int = 3
const LAST_SIZE: int = 6
const SCRAMBLE_MOVES_PER_N: int = 8
const DOOR_WIDTH: float = 1.8
const DOOR_HEIGHT: float = 2.1
const PANEL_THICK: float = 0.12
const CLIMB_VELOCITY: float = 10.0
const VERTICAL_MOVE_TIME: float = 0.22

var comfort_mode: bool = false
var clue_hidden: bool = false


func _ready() -> void:
	_setup_input()


func _setup_input() -> void:
	_bind("move_forward", [KEY_W])
	_bind("move_back", [KEY_S])
	_bind("move_left", [KEY_A])
	_bind("move_right", [KEY_D])
	_bind("jump", [KEY_SPACE])
	_bind("descend", [KEY_C])
	_bind("turn_left", [KEY_LEFT])
	_bind("turn_right", [KEY_RIGHT])
	_bind("turn_up", [KEY_UP])
	_bind("turn_down", [KEY_DOWN])
	_bind("pause", [KEY_ESCAPE])
	_bind("restart", [KEY_R])


func _bind(action: String, physical_keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in physical_keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func save_checkpoint(coord: Vector3i, run_seed: int, gravity_dir: Vector3, solves: int) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("run", "seed", run_seed)
	cfg.set_value("run", "coord_x", coord.x)
	cfg.set_value("run", "coord_y", coord.y)
	cfg.set_value("run", "coord_z", coord.z)
	cfg.set_value("run", "solve_count", solves)
	cfg.set_value("run", "gravity_x", gravity_dir.x)
	cfg.set_value("run", "gravity_y", gravity_dir.y)
	cfg.set_value("run", "gravity_z", gravity_dir.z)
	cfg.save(CHECKPOINT_PATH)


func has_checkpoint() -> bool:
	return FileAccess.file_exists(CHECKPOINT_PATH)


func load_checkpoint() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(CHECKPOINT_PATH) != OK:
		return {}
	return {
		"seed": int(cfg.get_value("run", "seed", 0)),
		"coord": Vector3i(
			int(cfg.get_value("run", "coord_x", 0)),
			int(cfg.get_value("run", "coord_y", 0)),
			int(cfg.get_value("run", "coord_z", 0))),
		"solve_count": int(cfg.get_value("run", "solve_count", 0)),
		"gravity": Vector3(
			cfg.get_value("run", "gravity_x", 0.0),
			cfg.get_value("run", "gravity_y", -1.0),
			cfg.get_value("run", "gravity_z", 0.0)),
	}
