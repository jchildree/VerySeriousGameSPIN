extends Node
## Headless logic gate (run as a scene):
##   Godot --headless --path game res://test/test_scene.tscn
## Verifies the Rubik model: solved-state detection, that a turn unsolves, and
## that any move sequence undone in reverse returns to solved (3x3 and 4x4).

const RubikScript = preload("res://scripts/world/rubik_cube.gd")
const RoomScript = preload("res://scripts/world/room.gd")
const CellGrid = preload("res://scripts/world/cell_grid.gd")
const RoomGrid = preload("res://scripts/world/room_grid.gd")

const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)

var _failures: int = 0


func _ready() -> void:
	_test_fresh_is_solved()
	_test_single_turn_unsolves()
	_test_turn_then_inverse()
	_test_sequence_then_reverse()
	_test_even_cube_inner_slice()
	_test_room_builds_and_opens()
	_test_cell_grid_roundtrip()
	_test_cell_grid_bounds_and_boundary()
	_test_cell_grid_slice_membership()
	_test_outer_half_and_spawn()
	_test_world_to_coord()
	_test_vertical_gates()
	_test_skin_sticker_count()
	_test_grid_passable()
	_test_grid_fully_reachable()
	_test_grid_builds()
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


func _make(size: int):
	var c = RubikScript.new()
	add_child(c)
	c.build(size)
	return c


func _test_fresh_is_solved() -> void:
	var c = _make(3)
	_check("fresh 3x3 is solved", c.is_solved())
	c.free()


func _test_single_turn_unsolves() -> void:
	var c = _make(3)
	c._apply(X, 1.0, 1.0)
	_check("one face turn unsolves 3x3", not c.is_solved())
	c.free()


func _test_turn_then_inverse() -> void:
	var c = _make(3)
	c._apply(X, 1.0, 1.0)
	c._apply(X, 1.0, -1.0)
	_check("turn + inverse returns to solved", c.is_solved())
	c.free()


func _test_sequence_then_reverse() -> void:
	var c = _make(3)
	var moves := [[X, 1.0, 1.0], [Y, 1.0, 1.0], [Z, 0.0, 1.0], [Y, -1.0, -1.0]]
	for m in moves:
		c._apply(m[0], m[1], m[2])
	_check("scramble unsolves 3x3", not c.is_solved())
	for i in range(moves.size() - 1, -1, -1):
		var m: Array = moves[i]
		c._apply(m[0], m[1], -m[2])
	_check("reverse-inverse returns to solved", c.is_solved())
	c.free()


func _test_even_cube_inner_slice() -> void:
	var c = _make(4)
	_check("fresh 4x4 is solved", c.is_solved())
	c._apply(X, 0.5, 1.0)
	_check("inner-slice turn unsolves 4x4", not c.is_solved())
	c._apply(X, 0.5, -1.0)
	_check("4x4 inner-slice inverse returns to solved", c.is_solved())
	c.free()


func _test_room_builds_and_opens() -> void:
	var r = RoomScript.new()
	add_child(r)
	r.build(3, 0)
	_check("room builds a spawn above the floor", r.spawn_point().y > -10.0 and r.spawn_point().y < 10.0)
	r._open_exit()
	_check("room exit opens without error", r._exit_open)
	r.free()


func _test_cell_grid_roundtrip() -> void:
	var n := 3
	var lm := 1.0
	for idx in [Vector3i(0, 0, 0), Vector3i(1, 1, 1), Vector3i(2, 0, 2)]:
		var coord: Vector3 = CellGrid.cell_to_coord(idx, lm)
		var back: Vector3i = CellGrid.coord_to_cell(coord, lm)
		_check("cell %s round-trips" % str(idx), back == idx)


func _test_cell_grid_bounds_and_boundary() -> void:
	var n := 3
	var lm := 1.0
	_check("neighbor inside is valid", CellGrid.neighbor(Vector3i(1, 1, 1), Vector3i(1, 0, 0), n) == Vector3i(2, 1, 1))
	_check("neighbor past edge is invalid", CellGrid.neighbor(Vector3i(2, 1, 1), Vector3i(1, 0, 0), n) == CellGrid.NONE)
	_check("center coord +X is interior (has door)", not CellGrid.is_boundary_coord(Vector3(0, 0, 0), Vector3(1, 0, 0), lm))
	_check("+X face of +X cell is boundary (solid)", CellGrid.is_boundary_coord(Vector3(1, 0, 0), Vector3(1, 0, 0), lm))


func _test_cell_grid_slice_membership() -> void:
	var lm := 1.0
	_check("coord on slice x=1 is in slice", CellGrid.in_slice(Vector3(1, 0, -1), Vector3(1, 0, 0), 1.0))
	_check("coord off slice x=1 is not in slice", not CellGrid.in_slice(Vector3(0, 0, -1), Vector3(1, 0, 0), 1.0))


func _test_outer_half_and_spawn() -> void:
	var c = _make(3)
	_check("outer_half is full-cube extent", is_equal_approx(c.outer_half(), 1.5 * c.CELL))
	c.free()
	var r = RoomScript.new()
	add_child(r)
	r.build(3, 0)
	var sp: Vector3 = r.spawn_point()
	_check("spawn is near cube center", absf(sp.x) < 1.0 and absf(sp.z) < 1.0)
	_check("room exposes a grid", r.has_grid())
	r.free()


func _test_world_to_coord() -> void:
	var c = _make(3)
	var coord: Vector3 = c.world_to_coord(Vector3(2.8, 0.0, -2.8))
	_check("world_to_coord maps to (1,0,-1)", coord.is_equal_approx(Vector3(1, 0, -1)))
	c.free()


func _test_skin_sticker_count() -> void:
	for size in [3, 4]:
		var c = _make(size)
		_check("%dx%d skin has 6*N^2 stickers" % [size, size], c.sticker_count() == 6 * size * size)
		c.free()


func _test_vertical_gates() -> void:
	var n := 3
	_check("can ascend from bottom row", CellGrid.can_ascend(Vector3i(1, 0, 1), n))
	_check("cannot ascend from top row", not CellGrid.can_ascend(Vector3i(1, 2, 1), n))
	_check("can descend from top row", CellGrid.can_descend(Vector3i(1, 2, 1)))
	_check("cannot descend from bottom row", not CellGrid.can_descend(Vector3i(1, 0, 1)))


func _test_grid_passable() -> void:
	var n := 3
	_check("interior horizontal neighbor passable", RoomGrid.passable(Vector3i(1, 1, 1), Vector3i(2, 1, 1), n))
	_check("interior vertical neighbor passable", RoomGrid.passable(Vector3i(1, 0, 1), Vector3i(1, 1, 1), n))
	_check("outside-cube neighbor not passable", not RoomGrid.passable(Vector3i(2, 1, 1), Vector3i(3, 1, 1), n))
	_check("non-adjacent not passable", not RoomGrid.passable(Vector3i(0, 0, 0), Vector3i(2, 0, 0), n))


func _test_grid_fully_reachable() -> void:
	for n in [3, 4]:
		_check("grid %d reaches all cells" % n, _grid_reachable_count(n) == n * n * n)


func _grid_reachable_count(n: int) -> int:
	var start := Vector3i(n / 2, n / 2, n / 2)
	var seen := {}
	var stack := [start]
	seen[start] = true
	while not stack.is_empty():
		var cur: Vector3i = stack.pop_back()
		for face in CellGrid.FACE_DIRS:
			var nb: Vector3i = cur + face
			if seen.has(nb) or not RoomGrid.passable(cur, nb, n):
				continue
			seen[nb] = true
			stack.append(nb)
	return seen.size()


func _test_grid_builds() -> void:
	var g = RoomGrid.new()
	add_child(g)
	g.build(3)
	_check("grid build produces collision children", g.get_child_count() > 0)
	g.free()
