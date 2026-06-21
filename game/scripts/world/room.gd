extends Node3D
class_name Room
## A Rubik's-cube room. The cube shell (CubeBody) rotates around the upright,
## stationary player via two buttons (yaw + tumble). Exactly one face carries a
## walkable doorway. Walk through it while it faces the clued direction to clear
## the room; any other direction fails the run.

signal exit_attempted(world_dir: Vector3)

const SIZE: float = 8.0
const HALF: float = SIZE * 0.5
const WALL: float = 0.2
const OPEN_HW: float = 1.3
const OPEN_HH: float = 1.6
const DOORWAY_LOCAL := Vector3(0, 0, 1)

const COLORS := {
	"px": Color(0.85, 0.1, 0.1), "nx": Color(1.0, 0.5, 0.05),
	"py": Color(0.95, 0.95, 0.95), "ny": Color(0.95, 0.82, 0.05),
	"pz": Color(0.1, 0.7, 0.25), "nz": Color(0.1, 0.3, 0.9),
}

var _cube: AnimatableBody3D
var _cube_basis: Basis = Basis()
var _clue_dir: Vector3 = Vector3(0, 0, 1)
var _clue_node: MeshInstance3D
var _rotating: bool = false


func _ready() -> void:
	_build_cube()
	_build_console()
	_build_clue()


func set_clue(world_dir: Vector3) -> void:
	_clue_dir = _quantize_axis(world_dir)
	if _clue_node:
		_clue_node.position = _clue_dir * (HALF - 0.25)
		_clue_node.look_at(global_position, Vector3.UP if absf(_clue_dir.y) < 0.9 else Vector3.FORWARD)


func doorway_world_dir() -> Vector3:
	return _quantize_axis(global_transform.basis * _cube_basis * DOORWAY_LOCAL)


func on_button(action: String) -> void:
	if action == "yaw":
		rotate_cube(Vector3.UP)
	elif action == "tumble":
		rotate_cube(Vector3.RIGHT)


func rotate_instant(world_axis: Vector3) -> void:
	_cube_basis = Basis(Quaternion(world_axis.normalized(), -PI * 0.5)) * _cube_basis
	_cube.transform.basis = _cube_basis.orthonormalized()


func rotate_cube(world_axis: Vector3) -> void:
	if _rotating or _cube == null or GameState.is_rotating:
		return
	var player := get_tree().get_first_node_in_group("player")
	_rotating = true
	GameState.is_rotating = true
	GameState.rotation_started.emit()
	if player:
		player.frozen = true
	_cube.collision_layer = 0

	var start_q: Quaternion = _cube_basis.get_rotation_quaternion()
	var goal_q: Quaternion = (Quaternion(world_axis.normalized(), -PI * 0.5) * start_q).normalized()
	var dur: float = 0.05 if GameConfig.comfort_mode else 0.35
	var t := 0.0
	while t < dur:
		t += get_process_delta_time()
		var a: float = clampf(t / dur, 0.0, 1.0)
		_cube.quaternion = start_q.slerp(goal_q, a * a * (3.0 - 2.0 * a))
		await get_tree().process_frame
	_cube_basis = Basis(goal_q)
	_cube.transform.basis = _cube_basis

	_cube.collision_layer = 1
	if player:
		player.frozen = false
	_rotating = false
	GameState.is_rotating = false
	GameState.rotation_finished.emit()


func _build_cube() -> void:
	_cube = AnimatableBody3D.new()
	_cube.name = "CubeBody"
	_cube.sync_to_physics = false
	add_child(_cube)

	_add_wall(Vector3(HALF, 0, 0), Vector3(WALL, SIZE, SIZE), COLORS["px"])
	_add_wall(Vector3(-HALF, 0, 0), Vector3(WALL, SIZE, SIZE), COLORS["nx"])
	_add_wall(Vector3(0, HALF, 0), Vector3(SIZE, WALL, SIZE), COLORS["py"])
	_add_wall(Vector3(0, -HALF, 0), Vector3(SIZE, WALL, SIZE), COLORS["ny"])
	_add_wall(Vector3(0, 0, -HALF), Vector3(SIZE, SIZE, WALL), COLORS["nz"])
	_build_doorway_wall()


func _add_wall(pos: Vector3, dim: Vector3, col: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dim
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	_cube.add_child(mi)
	var col_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = dim
	col_shape.shape = box
	col_shape.position = pos
	_cube.add_child(col_shape)


func _build_doorway_wall() -> void:
	var z := HALF
	var col := COLORS["pz"]
	var seg_w: float = HALF - OPEN_HW
	_add_wall(Vector3(-(HALF + OPEN_HW) * 0.5, 0, z), Vector3(seg_w, SIZE, WALL), col)
	_add_wall(Vector3((HALF + OPEN_HW) * 0.5, 0, z), Vector3(seg_w, SIZE, WALL), col)

	var trigger := Area3D.new()
	trigger.position = Vector3(0, 0, z - 0.4)
	var tcol := CollisionShape3D.new()
	var tbox := BoxShape3D.new()
	tbox.size = Vector3(OPEN_HW * 2.0, SIZE, 0.6)
	tcol.shape = tbox
	trigger.add_child(tcol)
	_cube.add_child(trigger)
	trigger.body_entered.connect(_on_doorway_entered)


func _on_doorway_entered(body: Node3D) -> void:
	if not body.is_in_group("player") or _rotating:
		return
	var dir := doorway_world_dir()
	if absf(dir.y) > 0.5:
		return
	exit_attempted.emit(dir)


func _build_console() -> void:
	var pillar := MeshInstance3D.new()
	var pmesh := BoxMesh.new()
	pmesh.size = Vector3(1.2, 1.2, 0.6)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.15, 0.15, 0.18)
	pmesh.material = pmat
	pillar.mesh = pmesh
	pillar.position = Vector3(0, -HALF + 0.7, 0)
	add_child(pillar)

	_add_button(Vector3(-0.32, -HALF + 1.45, 0), Color(0.1, 0.8, 0.9), "yaw")
	_add_button(Vector3(0.32, -HALF + 1.45, 0), Color(0.9, 0.2, 0.8), "tumble")


func _add_button(pos: Vector3, col: Color, action: String) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.add_to_group("button")
	body.set_meta("action", action)
	body.set_meta("room", self)
	var box := BoxShape3D.new()
	box.size = Vector3(0.4, 0.25, 0.4)
	var cshape := CollisionShape3D.new()
	cshape.shape = box
	body.add_child(cshape)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.4, 0.25, 0.4)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 0.5
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	body.add_child(mi)
	add_child(body)


func _build_clue() -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.7
	mesh.outer_radius = 1.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 1.0, 0.3)
	mat.emission_enabled = true
	mat.emission = Color(0.2, 1.0, 0.3)
	mat.emission_energy_multiplier = 1.5
	mesh.material = mat
	_clue_node = MeshInstance3D.new()
	_clue_node.mesh = mesh
	add_child(_clue_node)
	set_clue(_clue_dir)


func _quantize_axis(v: Vector3) -> Vector3:
	var av := v.abs()
	if av.x >= av.y and av.x >= av.z:
		return Vector3(signf(v.x), 0, 0)
	if av.y >= av.x and av.y >= av.z:
		return Vector3(0, signf(v.y), 0)
	return Vector3(0, 0, signf(v.z))
