extends Node3D
class_name ApexSkidMarkSystem

var car: Node3D
var mark_mesh: MeshInstance3D
var segments: Array[PackedVector3Array] = []
var previous_left: Vector3
var previous_right: Vector3
var has_previous: bool = false
var rebuild_counter: int = 0
const MAX_SEGMENTS: int = 1500

func configure(player_car: Node3D) -> void:
	car = player_car
	mark_mesh = MeshInstance3D.new()
	mark_mesh.name = "PersistentTireMarks"
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.035, 0.045, 0.055, 0.58)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 1.0
	mark_mesh.material_override = material
	add_child(mark_mesh)

func _physics_process(_delta: float) -> void:
	if car == null:
		return
	var is_drifting := bool(car.get("drift_active"))
	var speed := float(car.get("speed_kmh"))
	if not is_drifting or speed < 65.0:
		has_previous = false
		return

	var basis := car.global_transform.basis
	var left_world := car.global_transform * Vector3(-0.78, 0.035, 1.12)
	var right_world := car.global_transform * Vector3(0.78, 0.035, 1.12)
	var left := to_local(left_world)
	var right := to_local(right_world)
	var half_width := basis.x.normalized() * 0.075

	if has_previous:
		_add_tire_quad(previous_left, left, half_width)
		_add_tire_quad(previous_right, right, half_width)
		rebuild_counter += 1
		if rebuild_counter >= 3:
			rebuild_counter = 0
			_rebuild_mesh()

	previous_left = left
	previous_right = right
	has_previous = true

func _add_tire_quad(previous: Vector3, current: Vector3, half_width: Vector3) -> void:
	var quad := PackedVector3Array()
	quad.append(previous - half_width)
	quad.append(previous + half_width)
	quad.append(current + half_width)
	quad.append(previous - half_width)
	quad.append(current + half_width)
	quad.append(current - half_width)
	segments.append(quad)
	if segments.size() > MAX_SEGMENTS:
		segments.pop_front()

func _rebuild_mesh() -> void:
	var vertices := PackedVector3Array()
	for segment in segments:
		vertices.append_array(segment)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	if not vertices.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mark_mesh.mesh = mesh
