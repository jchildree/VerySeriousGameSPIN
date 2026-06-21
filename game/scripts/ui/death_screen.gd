extends CanvasLayer
## Fade to black on death, show retry, emit a respawn request. The maze owner
## handles the actual reposition (it knows the checkpoint).

signal respawn_requested()

@onready var _fade: ColorRect = $Fade
@onready var _label: Label = $Center/Label

var _dead: bool = false


func _ready() -> void:
	GameState.player_died.connect(_on_died)
	_fade.modulate.a = 0.0
	_label.visible = false


func _on_died(cause: String) -> void:
	if _dead:
		return
	_dead = true
	AudioDirector.play_death()
	_label.text = "YOU DIED\n( %s )\npress R" % cause
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 1.0, 0.6)
	tw.tween_callback(func(): _label.visible = true)


func _unhandled_input(event: InputEvent) -> void:
	if _dead and event.is_action_pressed("restart"):
		_respawn()


func _respawn() -> void:
	_dead = false
	_label.visible = false
	respawn_requested.emit()
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 0.0, 0.4)
