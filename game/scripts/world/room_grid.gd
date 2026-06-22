extends Node3D
class_name RoomGrid
## Fixed walkable structure for the cube interior. Solid floor/ceiling slabs at
## every level so the player never falls; per-cell side walls with centered
## doorways between interior cells and solid walls on the outer boundary. Does
## not rotate. Vertical travel between levels is the player's deliberate move.

const CellGrid = preload("res://scripts/world/cell_grid.gd")
const CELL: float = 2.8
const WALL_THICK: float = 0.3
const SLAB_THICK: float = 0.3

var n: int = 3
var lm: float = 1.0
var _body: StaticBody3D
var _pz_wall: StaticBody3D


static func passable(a: Vector3i, b: Vector3i, n_size: int) -> bool:
	var d := b - a
	if absi(d.x) + absi(d.y) + absi(d.z) != 1:
		return false
	return b.x >= 0 and b.y >= 0 and b.z >= 0 and b.x < n_size and b.y < n_size and b.z < n_size


func build(size: int) -> void:
	n = maxi(size, 2)
	lm = (n - 1) / 2.0
	for c in get_children():
		c.queue_free()
	_body = StaticBody3D.new()
	add_child(_body)
	_pz_wall = StaticBody3D.new()
	add_child(_pz_wall)

	var h: float = (lm + 0.5) * CELL
	_build_slabs(h)
	_build_side_walls()


func interior_half() -> float:
	return (lm + 0.5) * CELL


func open_exit() -> void:
	for child in _pz_wall.get_children():
		if child is CollisionShape3D:
			(child as CollisionShape3D).disabled = true
		if child is MeshInstance3D:
			(child as MeshInstance3D).visible = false


func _build_slabs(h: float) -> void:
	for level in range(n + 1):
		var y: float = -h + level * CELL
		_add_box(_body, Vector3(0, y, 0), Vector3(2 * h, SLAB_THICK, 2 * h), Color(0.12, 0.12, 0.14))


func _build_side_walls() -> void:
	var axes := [Vector3i(1, 0, 0), Vector3i(0, 0, 1)]
	for i in n:
		for j in n:
			for k in n:
				var cell := Vector3i(i, j, k)
				for axis in axes:
					_build_face(cell, axis)
					if _min_edge(cell, axis):
						_build_face(cell, -axis)


func _min_edge(cell: Vector3i, axis: Vector3i) -> bool:
	if axis.x != 0:
		return cell.x == 0
	return cell.z == 0


func _build_face(cell: Vector3i, dir: Vector3i) -> void:
	var neighbor := cell + dir
	var interior: bool = passable(cell, neighbor, n)
	var center := _cell_center(cell) + Vector3(dir) * (CELL * 0.5)
	var target: StaticBody3D = _pz_wall if dir == Vector3i(0, 0, 1) and cell.z == n - 1 else _body
	if interior:
		_add_doorway(target, center, dir)
	else:
		_add_solid_wall(target, center, dir)


func _cell_center(cell: Vector3i) -> Vector3:
	return (Vector3(cell) - Vector3(lm, lm, lm)) * CELL


func _wall_size(dir: Vector3i, w1: float, h_up: float) -> Vector3:
	if dir.x != 0:
		return Vector3(WALL_THICK, h_up, w1)
	return Vector3(w1, h_up, WALL_THICK)


func _add_solid_wall(target: StaticBody3D, center: Vector3, dir: Vector3i) -> void:
	_add_box(target, center, _wall_size(dir, CELL, CELL), Color(0.16, 0.16, 0.2))


func _add_doorway(target: StaticBody3D, center: Vector3, dir: Vector3i) -> void:
	var door_w: float = GameConfig.DOOR_WIDTH
	var door_h: float = GameConfig.DOOR_HEIGHT
	var side: float = (CELL - door_w) * 0.5
	var top: float = CELL - door_h
	var lateral: Vector3 = Vector3(0, 0, 1) if dir.x != 0 else Vector3(1, 0, 0)
	if side > 0.01:
		_add_box(target, center + lateral * (door_w + side) * 0.5, _wall_size(dir, side, CELL), Color(0.16, 0.16, 0.2))
		_add_box(target, center - lateral * (door_w + side) * 0.5, _wall_size(dir, side, CELL), Color(0.16, 0.16, 0.2))
	if top > 0.01:
		_add_box(target, center + Vector3(0, (door_h + top) * 0.5, 0), _wall_size(dir, door_w, top), Color(0.16, 0.16, 0.2))


func _add_box(target: StaticBody3D, pos: Vector3, size: Vector3, col: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	target.add_child(mi)

	var cshape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cshape.shape = box
	cshape.position = pos
	target.add_child(cshape)
