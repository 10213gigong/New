extends Node3D
class_name ApexChaseCamera

var target: Node3D
var spring_arm: SpringArm3D
var camera: Camera3D
var shake_trauma: float = 0.0
var shake_time: float = 0.0
var base_fov: float = 72.0

func _ready() -> void:
	spring_arm = SpringArm3D.new()
	spring_arm.name = "CameraSpringArm"
	spring_arm.spring_length = 8.8
	spring_arm.margin = 0.25
	spring_arm.position = Vector3(0.0, 2.8, 0.0)
	spring_arm.collision_mask = 1
	var sphere := SphereShape3D.new()
	sphere.radius = 0.38
	spring_arm.shape = sphere
	add_child(spring_arm)

	camera = Camera3D.new()
	camera.name = "RaceCamera"
	camera.current = true
	camera.fov = base_fov
	camera.near = 0.08
	camera.far = 1800.0
	spring_arm.add_child(camera)

func set_target(value: Node3D) -> void:
	target = value
	if spring_arm != null and target is CollisionObject3D:
		spring_arm.add_excluded_object(target.get_rid())

func add_trauma(amount: float) -> void:
	shake_trauma = clampf(shake_trauma + amount, 0.0, 1.0)

func _process(delta: float) -> void:
	if target == null or camera == null:
		return
	var desired := target.global_position + Vector3(0.0, 2.2, 0.0)
	global_position = global_position.lerp(desired, 1.0 - exp(-delta * 5.2))
	var look_target := target.global_position + (-target.global_transform.basis.z * 10.0) + Vector3(0.0, 1.1, 0.0)
	look_at(look_target, Vector3.UP)
	var car_speed := 0.0
	if target.has_method("get_speed_kmh"):
		car_speed = float(target.call("get_speed_kmh"))
	camera.fov = lerpf(camera.fov, base_fov + clampf(car_speed / 260.0, 0.0, 1.0) * 9.0, 1.0 - exp(-delta * 2.8))
	shake_trauma = maxf(0.0, shake_trauma - delta * 1.8)
	shake_time += delta * 25.0
	var shake := shake_trauma * shake_trauma
	camera.position = Vector3(sin(shake_time * 1.13), cos(shake_time * 1.71), 0.0) * shake * 0.11
