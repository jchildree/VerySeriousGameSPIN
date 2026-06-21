extends Node
## Run-state event bus. Routing only; rooms, player, and UI subscribe here.

signal room_loaded(index: int, total: int)
signal room_cleared(index: int)
signal run_failed()
signal run_won()
signal rotation_started()
signal rotation_finished()
signal move_made(count: int)
signal cube_solved()

var current_seed: int = 0
var room_index: int = 0
var is_rotating: bool = false
var current_size: int = 3
var move_count: int = 0
var level_start_msec: int = 0


func reset_run(run_seed: int) -> void:
	current_seed = run_seed
	room_index = 0
	is_rotating = false


func begin_level(size: int) -> void:
	current_size = size
	move_count = 0
	level_start_msec = Time.get_ticks_msec()


func register_move() -> void:
	move_count += 1
	move_made.emit(move_count)


func elapsed_seconds() -> float:
	return float(Time.get_ticks_msec() - level_start_msec) / 1000.0
