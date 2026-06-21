extends CanvasLayer
## Fade-to-black transition used for room swaps, restarts, and the win screen.
## cover() and reveal() are awaitable so the orchestrator can sequence them.

@onready var _fade: ColorRect = $Fade
@onready var _label: Label = $Center/Label


func _ready() -> void:
	_fade.modulate.a = 0.0
	_label.visible = false


func cover(text: String) -> void:
	_label.text = text
	_label.visible = text != ""
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 1.0, 0.4)
	await tw.finished


func reveal() -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 0.0, 0.4)
	await tw.finished
	_label.visible = false
