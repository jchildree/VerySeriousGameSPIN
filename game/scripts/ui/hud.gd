extends CanvasLayer

@onready var _status: Label = $Status


func _ready() -> void:
	GameState.room_loaded.connect(_on_loaded)
	GameState.run_won.connect(func(): _status.text = "ESCAPED")


func _on_loaded(index: int, total: int) -> void:
	_status.text = "ROOM %d / %d   --   aim the doorway at the green ring   [Q] yaw  [F] tumble" % [index + 1, total]
