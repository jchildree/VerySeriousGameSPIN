extends CanvasLayer

signal chosen(hard: bool)


func _ready() -> void:
	$Center/Box/Easy.pressed.connect(func(): _pick(false))
	$Center/Box/Hard.pressed.connect(func(): _pick(true))


func _pick(hard: bool) -> void:
	chosen.emit(hard)
	queue_free()
