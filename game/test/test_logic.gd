extends Node
## Headless logic gate (autoloads required, so run as a scene):
##   Godot --headless --path game res://test/test_scene.tscn
## Verifies spin quantization and gravity -> safe-face resolution.

const RoomScript = preload("res://scripts/world/room.gd")

var _failures: int = 0


func _ready() -> void:
	_test_quantize_closes()
	_test_quarter_turn_axis_aligned()
	_test_safe_face_resolution()
	if _failures == 0:
		print("ALL LOGIC TESTS PASSED")
	else:
		print("LOGIC TESTS FAILED: %d" % _failures)
	get_tree().quit(_failures)


func _check(label: String, cond: bool) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)


func _quantize(v: Vector3) -> Vector3:
	return Vector3(roundf(v.x), roundf(v.y), roundf(v.z)).normalized()


func _test_quantize_closes() -> void:
	var axis := Vector3(1, 0, 0)
	var g := Vector3.DOWN
	for i in range(4):
		g = _quantize(g.rotated(axis, -PI * 0.5))
	_check("4 quarter-turns return to DOWN", g.is_equal_approx(Vector3.DOWN))


func _test_quarter_turn_axis_aligned() -> void:
	var axis := Vector3(1, 0, 0)
	var g := _quantize(Vector3.DOWN.rotated(axis, -PI * 0.5))
	var manhattan := absf(g.x) + absf(g.y) + absf(g.z)
	_check("one quarter-turn is axis-aligned (manhattan == 1)", is_equal_approx(manhattan, 1.0))


func _test_safe_face_resolution() -> void:
	var room: RoomScript = RoomScript.new()
	room.gravity_direction = Vector3.DOWN
	room.has_puzzle = false
	add_child(room)
	room.resolve_safe_exit(Vector3.DOWN)
	var faces: Dictionary = room.get("_faces")
	_check("gravity DOWN -> floor NY is SAFE", faces[RoomScript.Face.NY]["state"] == RoomScript.DoorState.SAFE)
	_check("gravity DOWN -> ceiling PY is DEATH", faces[RoomScript.Face.PY]["state"] == RoomScript.DoorState.DEATH)
	_check("side PX is LOCKED", faces[RoomScript.Face.PX]["state"] == RoomScript.DoorState.LOCKED)
	room.free()
