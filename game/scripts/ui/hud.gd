extends CanvasLayer

@onready var _status: Label = $Status

var _solved: bool = false
var _won: bool = false


func _ready() -> void:
	GameState.room_loaded.connect(_on_loaded)
	GameState.move_made.connect(func(_c): _refresh())
	GameState.cube_solved.connect(func(): _solved = true; _refresh())
	GameState.run_won.connect(func(): _won = true; _refresh())


func _process(_delta: float) -> void:
	if not _won:
		_refresh()


func _on_loaded(_index: int, _total: int) -> void:
	_solved = false
	_refresh()


func _refresh() -> void:
	if _won:
		_status.text = "YOU SOLVED EVERY CUBE"
		return
	var n: int = GameState.current_size
	var line := "%dx%d   Moves: %d   Time: %.0fs" % [n, n, GameState.move_count, GameState.elapsed_seconds()]
	if _solved:
		line += "   SOLVED -- walk through the exit"
	else:
		line += "   [arrows] turn  [R] reset"
	_status.text = line
