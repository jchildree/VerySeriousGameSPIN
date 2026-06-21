extends CanvasLayer

@onready var _status: Label = $Status


func _ready() -> void:
	GameState.spin_started.connect(func(): _flash("SOLVED -- HOLD ON"))
	GameState.safe_exit_marked.connect(func(_c, _f): _flash("SAFE DOOR: under your feet"))
	GameState.player_respawned.connect(func(_c): _flash(""))


func _flash(text: String) -> void:
	_status.text = text
