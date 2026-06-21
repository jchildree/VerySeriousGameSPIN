extends Node
## Gameplay event bus + run state. Routing only: never moves the player or
## rotates gravity. SpinController, MazeGrid, doors, and UI subscribe here.

signal puzzle_solved(coord: Vector3i)
signal safe_exit_marked(coord: Vector3i, face: int)
signal spin_started()
signal spin_finished()
signal player_died(cause: String)
signal player_respawned(coord: Vector3i)
signal room_entered(coord: Vector3i)

var current_room_coord: Vector3i = Vector3i.ZERO
var current_seed: int = 0
var is_spinning: bool = false
var solve_count: int = 0


func reset_run(run_seed: int) -> void:
	current_seed = run_seed
	current_room_coord = Vector3i.ZERO
	is_spinning = false
	solve_count = 0
