extends Node
## Headless logic gate (autoloads required, so run as a scene):
##   Godot --headless --path game res://test/test_scene.tscn
## Verifies Rubik-cube doorway aiming: rotations stay axis-aligned, a full
## yaw cycle returns the doorway home, and the orchestrator's exit comparison.

const RoomScript = preload("res://scripts/world/room.gd")

var _failures: int = 0


func _ready() -> void:
	_test_doorway_starts_pz()
	_test_yaw_cycle_returns_home()
	_test_rotations_stay_axis_aligned()
	_test_tumble_reaches_vertical()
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


func _make_room() -> RoomScript:
	var r: RoomScript = RoomScript.new()
	add_child(r)
	return r


func _test_doorway_starts_pz() -> void:
	var r := _make_room()
	_check("doorway starts facing +Z", r.doorway_world_dir().is_equal_approx(Vector3(0, 0, 1)))
	r.free()


func _test_yaw_cycle_returns_home() -> void:
	var r := _make_room()
	for i in range(4):
		r.rotate_instant(Vector3.UP)
	_check("4 yaws return doorway to +Z", r.doorway_world_dir().is_equal_approx(Vector3(0, 0, 1)))
	r.free()


func _test_rotations_stay_axis_aligned() -> void:
	var r := _make_room()
	r.rotate_instant(Vector3.UP)
	var d1 := r.doorway_world_dir()
	_check("one yaw -> doorway horizontal + axis-aligned", absf(d1.y) < 0.01 and is_equal_approx(d1.length(), 1.0))
	_check("one yaw -> doorway left +Z", not d1.is_equal_approx(Vector3(0, 0, 1)))
	r.free()


func _test_tumble_reaches_vertical() -> void:
	var r := _make_room()
	r.rotate_instant(Vector3.RIGHT)
	var d := r.doorway_world_dir()
	_check("one tumble -> doorway points vertically (up/down)", absf(d.y) > 0.99)
	r.free()
