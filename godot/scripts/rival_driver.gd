extends CharacterBody3D
## Lightweight kinematic rival car following the closed circuit centerline.

const TRACK_RADIUS_X := 132.0
const TRACK_RADIUS_Z := 178.0

var track_angle := 0.0
var lane_offset := 0.0
var cruise_speed := 34.0
var paint_color := Color("#f05c65")
var body_visual: Node3D

func configure(start_angle: float, offset: float, speed: float, color: Color) -> void:
	track_angle = start_angle
	lane_offset = offset
	cruise_speed = speed
	paint_color = color
	_build_vehicle()

func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	floor_snap_length = 0.0
	collision_layer = 1
	collision_mask = 1
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.95, 1.25, 4.3)
	collision.shape = shape
	collision.position.y = 0.68
	add_child(collision)

func _material(color: Color, metallic: float = 0.35, roughness: float = 0.32) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func _box(parent: Node3D, size: Vector3, position: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.position = position
	part.material_override = material
	parent.add_child(part)

func _build_vehicle() -> void:
	body_visual = Node3D.new()
	body_visual.name = "RivalCarVisual"
	add_child(body_visual)
	var paint := _material(paint_color, 0.72, 0.25)
	var glass := _material(Color("#162d3d"), 0.6, 0.16)
	var dark := _material(Color("#111820"), 0.2, 0.55)
	var rim := _material(Color("#a9b7c4"), 0.9, 0.2)
	var lamp := _material(Color("#e8f7ff"), 0.1, 0.15)
	lamp.emission_enabled = true
	lamp.emission = Color("#b9eaff")
	lamp.emission_energy_multiplier = 1.4
	_box(body_visual, Vector3(1.92, 0.56, 4.25), Vector3(0.0, 0.72, 0.0), paint)
	_box(body_visual, Vector3(1.48, 0.65, 1.82), Vector3(0.0, 1.28, 0.18), glass)
	_box(body_visual, Vector3(2.0, 0.12, 0.32), Vector3(0.0, 0.42, -2.05), dark)
	_box(body_visual, Vector3(2.05, 0.16, 0.28), Vector3(0.0, 1.5, 1.72), dark)
	for side in [-1.0, 1.0]:
		_box(body_visual, Vector3(0.1, 0.16, 0.38), Vector3(side * 0.78, 0.83, -2.12), lamp)
		_box(body_visual, Vector3(0.3, 0.12, 0.08), Vector3(side * 0.72, 0.78, 2.14), _material(Color("#ff304b"), 0.1, 0.2))
		for z in [-1.38, 1.38]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.43
			wheel_mesh.bottom_radius = 0.43
			wheel_mesh.height = 0.28
			wheel.mesh = wheel_mesh
			wheel.rotation.x = PI * 0.5
			wheel.position = Vector3(side * 1.02, 0.43, z)
			wheel.material_override = dark
			body_visual.add_child(wheel)
			var hub := MeshInstance3D.new()
			var hub_mesh := CylinderMesh.new()
			hub_mesh.top_radius = 0.21
			hub_mesh.bottom_radius = 0.21
			hub_mesh.height = 0.3
			hub.mesh = hub_mesh
			hub.material_override = rim
			wheel.add_child(hub)

func _physics_process(delta: float) -> void:
	var derivative := Vector3(TRACK_RADIUS_X * cos(track_angle), 0.0, -TRACK_RADIUS_Z * sin(track_angle))
	var tangent := derivative.normalized()
	var angular_rate := cruise_speed / maxf(1.0, derivative.length())
	track_angle = fposmod(track_angle + angular_rate * delta, TAU)
	var radial := Vector3(sin(track_angle) / TRACK_RADIUS_X, 0.0, cos(track_angle) / TRACK_RADIUS_Z).normalized()
	var center := Vector3(TRACK_RADIUS_X * sin(track_angle), 0.0, TRACK_RADIUS_Z * cos(track_angle))
	var target_position := center + radial * lane_offset
	global_position = target_position + Vector3.UP * 0.05
	velocity = tangent * cruise_speed
	rotation.y = atan2(-tangent.x, -tangent.z)
