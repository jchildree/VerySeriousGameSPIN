extends Node3D
class_name Room
## A cubic room. Every face is a Door (whole wall toggles solid/passable).
## Gravity is pushed to the player on entry; the SpinController rotates it on solve.

enum Face { PX, NX, PY, NY, PZ, NZ }
enum DoorState { LOCKED, SAFE, DEATH }

const NORMALS := {
	Face.PX: Vector3(1, 0, 0), Face.NX: Vector3(-1, 0, 0),
	Face.PY: Vector3(0, 1, 0), Face.NY: Vector3(0, -1, 0),
	Face.PZ: Vector3(0, 0, 1), Face.NZ: Vector3(0, 0, -1),
}

@export var grid_coord: Vector3i = Vector3i.ZERO
@export var gravity_direction: Vector3 = Vector3.DOWN
@export var spin_axis: Vector3 = Vector3(1, 0, 0)
@export var has_puzzle: bool = true

var size: float = GameConfig.ROOM_SIZE
var solved: bool = false

var _faces: Dictionary = {}
var _player_in_puzzle: bool = false
var _player: Node3D = null


func _ready() -> void:
	_build_shell()
	_build_gravity_zone()
	if has_puzzle:
		_build_pedestal()
	for face in NORMALS.keys():
		set_door(face, DoorState.LOCKED)


func _process(_delta: float) -> void:
	if has_puzzle and not solved and _player_in_puzzle and Input.is_action_just_pressed("interact"):
		_solve()


func _solve() -> void:
	solved = true
	GameState.puzzle_solved.emit(grid_coord)


func set_door(face: int, state: int) -> void:
	var f: Dictionary = _faces[face]
	f["state"] = state
	var body: StaticBody3D = f["body"]
	var col: CollisionShape3D = body.get_child(0)
	col.disabled = state != DoorState.LOCKED
	var mat: StandardMaterial3D = f["mat"]
	match state:
		DoorState.LOCKED:
			mat.albedo_color = Color(0.27, 0.27, 0.32)
			mat.emission_enabled = false
		DoorState.SAFE:
			mat.albedo_color = Color(0.1, 0.6, 0.25)
			mat.emission_enabled = true
			mat.emission = Color(0.1, 0.9, 0.3)
			mat.emission_energy_multiplier = 1.5
		DoorState.DEATH:
			mat.albedo_color = Color(0.6, 0.1, 0.1)
			mat.emission_enabled = true
			mat.emission = Color(0.9, 0.1, 0.1)
			mat.emission_energy_multiplier = 0.8


func resolve_safe_exit(grav: Vector3) -> void:
	var g := grav.normalized()
	var floor_face := _argmax_face(g)
	var ceil_face := _argmax_face(-g)
	for face in NORMALS.keys():
		if face == floor_face:
			set_door(face, DoorState.SAFE)
		elif face == ceil_face:
			set_door(face, DoorState.DEATH)
		else:
			set_door(face, DoorState.LOCKED)
	GameState.safe_exit_marked.emit(grid_coord, floor_face)


func open_entry_face(face: int) -> void:
	set_door(face, DoorState.SAFE)


func _argmax_face(dir: Vector3) -> int:
	var best := Face.NY
	var best_dot := -INF
	for face in NORMALS.keys():
		var d: float = (NORMALS[face] as Vector3).dot(dir)
		if d > best_dot:
			best_dot = d
			best = face
	return best


func _build_shell() -> void:
	var h := size * 0.5
	for face in NORMALS.keys():
		var n: Vector3 = NORMALS[face]
		var body := StaticBody3D.new()
		body.position = n * h
		var dim := _face_dim(n)
		var box := BoxShape3D.new()
		box.size = dim
		var col := CollisionShape3D.new()
		col.shape = box
		body.add_child(col)
		var mi := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = dim
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.27, 0.27, 0.32)
		mesh.material = mat
		mi.mesh = mesh
		body.add_child(mi)
		add_child(body)

		var area := Area3D.new()
		area.position = n * h
		var acol := CollisionShape3D.new()
		var abox := BoxShape3D.new()
		abox.size = dim
		acol.shape = abox
		area.add_child(acol)
		add_child(area)
		area.body_entered.connect(_on_face_body_entered.bind(face))

		_faces[face] = {"body": body, "area": area, "mat": mat, "state": DoorState.LOCKED}


func _face_dim(n: Vector3) -> Vector3:
	var thick := 0.2
	if absf(n.x) > 0.5:
		return Vector3(thick, size, size)
	if absf(n.y) > 0.5:
		return Vector3(size, thick, size)
	return Vector3(size, size, thick)


func _build_gravity_zone() -> void:
	var area := Area3D.new()
	area.name = "GravityArea"
	var box := BoxShape3D.new()
	box.size = Vector3.ONE * (size - 0.6)
	var col := CollisionShape3D.new()
	col.shape = box
	area.add_child(col)
	add_child(area)
	area.body_entered.connect(_on_gravity_body_entered)


func _build_pedestal() -> void:
	var h := size * 0.5
	var body := StaticBody3D.new()
	body.position = gravity_direction.normalized() * (h - 0.5)
	var box := BoxShape3D.new()
	box.size = Vector3(0.8, 0.8, 0.8)
	var col := CollisionShape3D.new()
	col.shape = box
	body.add_child(col)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.8, 0.8, 0.8)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.7, 0.2)
	mat.emission_enabled = true
	mat.emission = Color(0.9, 0.75, 0.2)
	mat.emission_energy_multiplier = 0.6
	mi.mesh = mesh
	body.add_child(mi)
	add_child(body)

	var trigger := Area3D.new()
	trigger.position = body.position
	var tbox := BoxShape3D.new()
	tbox.size = Vector3(2.4, 2.4, 2.4)
	var tcol := CollisionShape3D.new()
	tcol.shape = tbox
	trigger.add_child(tcol)
	add_child(trigger)
	trigger.body_entered.connect(func(b): if b is CharacterBody3D: _player_in_puzzle = true)
	trigger.body_exited.connect(func(b): if b is CharacterBody3D: _player_in_puzzle = false)


func _on_gravity_body_entered(body: Node3D) -> void:
	if body is CharacterBody3D and body.has_method("set_gravity_direction"):
		body.current_room = self
		GameState.current_room_coord = grid_coord
		if not GameState.is_spinning:
			body.set_gravity_direction(gravity_direction)
		GameState.room_entered.emit(grid_coord)


func _on_face_body_entered(body: Node3D, face: int) -> void:
	if not body is CharacterBody3D:
		return
	var state: int = _faces[face]["state"]
	if state == DoorState.DEATH:
		GameState.player_died.emit("wrong_door")
