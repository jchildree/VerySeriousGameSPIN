extends Node
## Run-state event bus. Routing only; rooms, player, and UI subscribe here.

signal room_loaded(index: int, total: int)
signal room_cleared(index: int)
signal run_failed()
signal run_won()
signal rotation_started()
signal rotation_finished()

var current_seed: int = 0
var room_index: int = 0
var is_rotating: bool = false


func reset_run(run_seed: int) -> void:
	current_seed = run_seed
	room_index = 0
	is_rotating = false
