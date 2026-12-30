extends RigidBody3D
class_name ApexArcadeCar

const WiperController = preload("res://scripts/wiper_controller.gd")
const WindshieldRainShader = preload("res://shaders/windshield_rain.gdshader")

var body_visual: Node3D
var wheel_nodes: Array[MeshInstance3D] = []
var suspension_rays: Array[RayCast3D] = []
var windshield_material: ShaderMaterial
var drift_smoke: GPUParticles3D
var wiper_controller: Node3D
var steer_input: float = 0.0
var speed_kmh: float = 0.0
var nitro_amount: float = 100.0
var nitro_active: bool = false
var drift_active: bool = false
var collision_impulse: float = 0.0
var surface_grip: float = 1.0
var paint_color: Color = Color("#39cce8")

func _ready() -> void:
	mass = 1180.0
	gravity_scale = 1.0
	linear_damp = 0.12
	angular_damp = 2.8
	can_sleep = false
	continuous_cd = true
	_build_collision()
	_build_suspension()
	_build_visuals()
	_build_drift_smoke()

func _build_collision() -> void:
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.95, 0.68, 4.35)
	collision.shape = shape
	collision.position.y = 0.72
	add_child(collision)

func _build_suspension() -> void:
	for z in [-1.38, 1.38]:
		for x in [-0.82, 0.82]:
			var ray := RayCast3D.new()
			ray.position = Vector3(x, 0.44, z)
			ray.target_position = Vector3(0.0, -0.88, 0.0)
			ray.collision_mask = 1
			ray.enabled = true
			add_child(ray)
			suspension_rays.append(ray)

func _build_drift_smoke() -> void:
	drift_smoke = GPUParticles3D.new()
	drift_smoke.name = "RearTireSmoke"
	drift_smoke.amount = 90
	drift_smoke.lifetime = 0.9
	drift_smoke.local_coords = true
	drift_smoke.emitting = false
	drift_smoke.position = Vector3(0.0, 0.25, 1.45)
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3(0.0, 0.7, 1.0)
	process.spread = 32.0
	process.initial_velocity_min = 0.7
	process.initial_velocity_max = 2.4
	process.gravity = Vector3(0.0, 1.1, 0.0)
	process.scale_min = 0.12
	process.scale_max = 0.48
	drift_smoke.process_material = process
	var puff := SphereMesh.new()
	puff.radius = 0.22
	puff.height = 0.44
	var smoke_material := StandardMaterial3D.new()
	smoke_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke_material.albedo_color = Color(0.65, 0.72, 0.78, 0.26)
	smoke_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material = smoke_material
	drift_smoke.draw_pass_1 = puff
	add_child(drift_smoke)

func _material(color: Color, metallic: float = 0.15, roughness: float = 0.35) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func _box(parent: Node3D, size: Vector3, position: Vector3, material: Material, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.position = position
	mesh_instance.rotation = rotation
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)
	return mesh_instance


func _cylinder(parent: Node3D, radius: float, height: float, position: Vector3, material: Material, sides: int = 20) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	part.mesh = mesh
	part.position = position
	part.material_override = material
	parent.add_child(part)
	return part

func _sphere(parent: Node3D, scale: Vector3, position: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	part.mesh = mesh
	part.scale = scale
	part.position = position
	part.material_override = material
	parent.add_child(part)
	return part

func _build_visuals() -> void:
	body_visual = Node3D.new()
	body_visual.name = "BodyVisual"
	add_child(body_visual)

	var paint := _material(paint_color, 0.72, 0.24)
	var dark := _material(Color("#111923"), 0.25, 0.52)
	var glass := _material(Color(0.10, 0.24, 0.34, 0.78), 0.55, 0.12)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var trim := _material(Color("#d9e6ef"), 0.82, 0.22)
	var lamp := _material(Color("#eaf7ff"), 0.1, 0.15)
	var tail := _material(Color("#ff304c"), 0.1, 0.2)
	var carbon := _material(Color("#080e15"), 0.38, 0.3)
	var accent := _material(Color("#d9f7ff"), 0.68, 0.2)
	var brake_disc := _material(Color("#687987"), 0.82, 0.3)
	var vent_dark := _material(Color("#101820"), 0.25, 0.58)
	# Sculpted aero volumes, hood creases, vents and splitter.
	_box(body_visual, Vector3(1.92, 0.55, 4.2), Vector3(0, 0.72, 0), paint)
	_sphere(body_visual, Vector3(0.94, 0.22, 0.78), Vector3(0, 0.91, -1.72), paint)
	_sphere(body_visual, Vector3(0.94, 0.20, 0.68), Vector3(0, 0.91, 1.72), paint)
	_box(body_visual, Vector3(1.52, 0.68, 1.82), Vector3(0, 1.27, 0.25), paint)
	for side in [-1.0, 1.0]:
		_box(body_visual, Vector3(0.035, 0.018, 1.05), Vector3(side * 0.57, 1.006, -1.35), accent)
		_box(body_visual, Vector3(0.42, 0.035, 0.28), Vector3(side * 0.43, 1.005, -0.95), vent_dark)
		_box(body_visual, Vector3(0.12, 0.22, 2.65), Vector3(side * 0.91, 0.48, 0.05), carbon)
		_box(body_visual, Vector3(0.12, 0.08, 0.58), Vector3(side * 0.98, 0.82, -0.15), paint)
		_sphere(body_visual, Vector3(0.16, 0.10, 0.24), Vector3(side * 1.03, 1.08, -0.48), paint)
	_box(body_visual, Vector3(2.08, 0.10, 0.48), Vector3(0, 0.42, -2.13), carbon)
	_box(body_visual, Vector3(1.55, 0.10, 0.38), Vector3(0, 0.42, 2.13), carbon)
	# Rear diffuser and raised GT wing.
	for side in [-0.55, 0.0, 0.55]:
		_box(body_visual, Vector3(0.055, 0.18, 0.62), Vector3(side, 0.38, 1.94), carbon)
	for side in [-0.62, 0.62]:
		_box(body_visual, Vector3(0.09, 0.42, 0.10), Vector3(side, 1.55, 1.58), carbon)
	_box(body_visual, Vector3(2.05, 0.10, 0.42), Vector3(0, 1.77, 1.58), carbon)
	_box(body_visual, Vector3(1.82, 0.045, 0.08), Vector3(0, 1.83, 1.58), accent)
	var windshield := _box(body_visual, Vector3(1.42, 0.56, 0.055), Vector3(0, 1.30, -0.70), glass, Vector3(deg_to_rad(-18), 0, 0))
	windshield_material = ShaderMaterial.new()
	windshield_material.shader = WindshieldRainShader
	windshield_material.set_shader_parameter("rain_amount", 0.0)
	windshield.material_override = windshield_material
	_box(body_visual, Vector3(1.42, 0.50, 0.055), Vector3(0, 1.29, 1.15), glass, Vector3(deg_to_rad(18), 0, 0))
	_box(body_visual, Vector3(1.98, 0.12, 0.30), Vector3(0, 1.68, 1.30), dark)
	_box(body_visual, Vector3(1.72, 0.10, 0.16), Vector3(0, 1.02, -2.08), trim)
	for side in [-1.0, 1.0]:
		_box(body_visual, Vector3(0.09, 0.15, 0.38), Vector3(side * 0.82, 0.78, -2.12), lamp)
		_box(body_visual, Vector3(0.34, 0.12, 0.08), Vector3(side * 0.68, 0.78, 2.12), tail)
		_box(body_visual, Vector3(0.08, 0.20, 0.34), Vector3(side * 0.98, 0.72, 0), dark)

	var wheel_material := _material(Color("#090d13"), 0.0, 0.88)
	var rim_material := _material(Color("#9baab9"), 0.88, 0.2)
	for z in [-1.38, 1.38]:
		for x in [-1.02, 1.02]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.43
			cylinder.bottom_radius = 0.43
			cylinder.height = 0.28
			wheel.mesh = cylinder
			wheel.material_override = wheel_material
			wheel.position = Vector3(x, 0.43, z)
			wheel.rotation.x = PI * 0.5
			body_visual.add_child(wheel)
			wheel_nodes.append(wheel)
			var rim := MeshInstance3D.new()
			var rim_mesh := CylinderMesh.new()
			rim_mesh.top_radius = 0.23
			rim_mesh.bottom_radius = 0.23
			rim_mesh.height = 0.295
			rim.mesh = rim_mesh
			rim.material_override = rim_material
			rim.position = Vector3.ZERO
			rim.rotation = Vector3.ZERO
			wheel.add_child(rim)
			_cylinder(wheel, 0.29, 0.07, Vector3.ZERO, brake_disc, 24)
			_cylinder(wheel, 0.105, 0.31, Vector3.ZERO, accent, 16)
			for spoke_index in range(5):
				var spoke := _box(wheel, Vector3(0.045, 0.025, 0.34), Vector3.ZERO, rim_material)
				spoke.rotation.y = TAU * float(spoke_index) / 5.0

	# Mirror housings, door shut lines and side markers.
	for side in [-1.0, 1.0]:
		_box(body_visual, Vector3(0.24, 0.12, 0.34), Vector3(side * 0.91, 1.35, -0.55), carbon)
		_box(body_visual, Vector3(0.018, 0.28, 1.22), Vector3(side * 0.965, 0.91, 0.35), dark)
		_box(body_visual, Vector3(0.035, 0.07, 0.32), Vector3(side * 0.985, 0.78, 0.85), accent)
		_box(body_visual, Vector3(0.05, 0.12, 0.48), Vector3(side * 0.82, 0.99, 1.28), carbon)

	wiper_controller = Node3D.new()
	wiper_controller.name = "WindshieldWipers"
	wiper_controller.set_script(WiperController)
	body_visual.add_child(wiper_controller)
	wiper_controller.call("build", _material(Color("#151b23"), 0.65, 0.32))

func _physics_process(delta: float) -> void:
	var forward := -global_transform.basis.z
	var right := global_transform.basis.x
	var forward_speed := linear_velocity.dot(forward)
	var throttle := Input.get_action_strength("accelerate")
	var brake_input := Input.get_action_strength("brake")
	steer_input = Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	var pad := Input.get_connected_joypads()
	if not pad.is_empty():
		var pad_id: int = pad[0]
		steer_input = Input.get_joy_axis(pad_id, JOY_AXIS_LEFT_X)
		throttle = maxf(throttle, clampf((Input.get_joy_axis(pad_id, JOY_AXIS_TRIGGER_RIGHT) + 1.0) * 0.5, 0.0, 1.0))
		brake_input = maxf(brake_input, clampf((Input.get_joy_axis(pad_id, JOY_AXIS_TRIGGER_LEFT) + 1.0) * 0.5, 0.0, 1.0))
	var speed_ratio := clampf(absf(forward_speed) / 68.0, 0.0, 1.0)
	drift_active = Input.is_action_pressed("drift") and speed_ratio > 0.18 and absf(steer_input) > 0.12
	nitro_active = Input.is_action_pressed("nitro") and nitro_amount > 0.1 and forward_speed > 8.0

	var engine_force := 15800.0
	if nitro_active:
		engine_force *= 1.72
		nitro_amount = maxf(0.0, nitro_amount - 34.0 * delta)
	else:
		nitro_amount = minf(100.0, nitro_amount + 4.8 * delta)
	apply_central_force(forward * throttle * engine_force)

	if brake_input > 0.0:
		apply_central_force(-forward * signf(forward_speed) * brake_input * 23500.0)
	elif throttle < 0.05 and absf(forward_speed) > 0.8:
		apply_central_force(-forward * signf(forward_speed) * 850.0)

	for ray in suspension_rays:
		if ray.is_colliding():
			var contact_point := ray.get_collision_point()
			var normal := ray.get_collision_normal()
			var suspension_length := ray.global_position.distance_to(contact_point)
			var compression := clampf(0.64 - suspension_length, 0.0, 0.64)
			var offset := contact_point - global_position
			var point_velocity := linear_velocity + angular_velocity.cross(offset)
			var spring_force := clampf(compression * 25000.0 - point_velocity.dot(normal) * 2300.0, 0.0, 30000.0)
			apply_force(normal * spring_force, offset)

	var lateral_speed := linear_velocity.dot(right)
	var lateral_grip := (850.0 if drift_active else 4300.0) * surface_grip
	apply_central_force(-right * lateral_speed * lateral_grip)
	apply_central_force(-global_transform.basis.y * forward_speed * forward_speed * 1.15)

	var steering_authority := lerpf(0.12, 1.0, speed_ratio)
	var yaw_direction := -1.0 if forward_speed >= 0.0 else 1.0
	apply_torque(Vector3.UP * steer_input * steering_authority * 5600.0 * yaw_direction)

	if forward_speed > 72.0:
		apply_central_force(-forward * (forward_speed - 72.0) * 1900.0)
	speed_kmh = linear_velocity.length() * 3.6
	collision_impulse = maxf(0.0, collision_impulse - delta * 2.6)

func _process(delta: float) -> void:
	if body_visual == null:
		return
	var speed_ratio := clampf(speed_kmh / 245.0, 0.0, 1.0)
	var target_roll := -steer_input * speed_ratio * (0.08 if drift_active else 0.035)
	var target_pitch := -0.035 if Input.is_action_pressed("accelerate") else (0.055 if Input.is_action_pressed("brake") else 0.0)
	body_visual.rotation.z = lerpf(body_visual.rotation.z, target_roll, 1.0 - exp(-delta * 5.5))
	body_visual.rotation.x = lerpf(body_visual.rotation.x, target_pitch, 1.0 - exp(-delta * 4.0))
	if drift_smoke != null:
		drift_smoke.emitting = drift_active and speed_kmh > 55.0
		drift_smoke.amount_ratio = 0.8 if drift_active else 0.0
	var wheel_spin := speed_kmh * delta * 0.018
	for index in range(wheel_nodes.size()):
		var wheel := wheel_nodes[index]
		if index < suspension_rays.size() and suspension_rays[index].is_colliding():
			var spring_length := suspension_rays[index].global_position.distance_to(suspension_rays[index].get_collision_point())
			var compression := clampf(0.64 - spring_length, 0.0, 0.22)
			wheel.position.y = lerpf(wheel.position.y, 0.43 + compression, 1.0 - exp(-delta * 12.0))
		else:
			wheel.position.y = lerpf(wheel.position.y, 0.43, 1.0 - exp(-delta * 8.0))
		wheel.rotate_x(wheel_spin)
		if index < 2:
			wheel.rotation.y = steer_input * 0.28
	if wiper_controller != null:
		wiper_controller.call("set_speed", 1.0 + speed_ratio * 0.45)

func set_surface_grip(value: float) -> void:
	surface_grip = clampf(value, 0.35, 1.15)

func set_windshield_rain(amount: float) -> void:
	if windshield_material != null:
		windshield_material.set_shader_parameter("rain_amount", clampf(amount, 0.0, 1.0))

func set_wipers_enabled(enabled: bool) -> void:
	if wiper_controller != null:
		wiper_controller.call("set_enabled", enabled)

func cycle_wiper_color(direction: int) -> String:
	if wiper_controller == null:
		return "N/A"
	return str(wiper_controller.call("cycle_color", direction))

func get_speed_kmh() -> int:
	return roundi(speed_kmh)
