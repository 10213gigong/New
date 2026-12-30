extends Node3D
class_name ApexWeatherController

enum Weather { CLEAR, RAIN, FOG, SNOW }

var environment: Environment
var camera: Camera3D
var car: Node3D
var road_material: StandardMaterial3D
var base_road_color: Color = Color("#303943")
var rain_particles: GPUParticles3D
var snow_particles: GPUParticles3D
var spray_particles: GPUParticles3D
var current_weather: int = Weather.CLEAR
var weather_name: String = "CLEAR"
var wipers_auto: bool = true

func configure(world_environment: WorldEnvironment, follow_camera: Camera3D, player_car: Node3D, circuit_material: StandardMaterial3D) -> void:
	environment = world_environment.environment
	camera = follow_camera
	car = player_car
	road_material = circuit_material
	base_road_color = circuit_material.albedo_color
	_build_emitters()
	set_weather(Weather.CLEAR)

func _build_emitters() -> void:
	rain_particles = _make_particles("Rain", 1500, 1.15, Vector3(0.0, -1.0, 0.0), 31.0, 7.0, Color(0.72, 0.84, 1.0, 0.62), Vector3(25.0, 18.0, 28.0))
	snow_particles = _make_particles("Snow", 650, 5.0, Vector3(-0.08, -1.0, 0.0), 2.3, 26.0, Color(0.95, 0.98, 1.0, 0.9), Vector3(23.0, 12.0, 24.0))
	spray_particles = _make_particles("TireWaterSpray", 220, 0.7, Vector3(0.0, 0.25, 1.0), 6.0, 24.0, Color(0.78, 0.9, 1.0, 0.45), Vector3(2.5, 1.0, 1.8))
	spray_particles.position = Vector3(0.0, 0.3, 2.0)
	spray_particles.amount_ratio = 0.0

func _make_particles(node_name: String, count: int, lifetime: float, direction: Vector3, velocity: float, spread_angle: float, color: Color, box_size: Vector3) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.name = node_name
	particles.amount = count
	particles.lifetime = lifetime
	particles.emitting = false
	particles.visibility_aabb = AABB(Vector3(-40, -30, -40), Vector3(80, 60, 80))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = box_size
	process.direction = direction
	process.spread = spread_angle
	process.initial_velocity_min = velocity * 0.65
	process.initial_velocity_max = velocity * 1.35
	process.gravity = Vector3(0.0, -9.8, 0.0) if node_name == "Snow" else Vector3(0.0, -2.0, 0.0)
	process.scale_min = 0.65
	process.scale_max = 1.35
	particles.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2(0.025, 0.42) if node_name == "Rain" else Vector2(0.08, 0.08)
	var draw_material := StandardMaterial3D.new()
	draw_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	draw_material.albedo_color = color
	draw_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	draw_material.no_depth_test = true
	quad.material = draw_material
	particles.draw_pass_1 = quad
	add_child(particles)
	return particles

func set_weather(value: int) -> String:
	current_weather = clampi(value, Weather.CLEAR, Weather.SNOW)
	if rain_particles == null:
		return "CLEAR"
	rain_particles.emitting = current_weather == Weather.RAIN
	snow_particles.emitting = current_weather == Weather.SNOW
	spray_particles.emitting = current_weather == Weather.RAIN
	match current_weather:
		Weather.CLEAR:
			weather_name = "CLEAR"
			environment.fog_density = 0.0015
			environment.adjustment_saturation = 1.0
			environment.adjustment_brightness = 1.0
			environment.fog_light_color = Color("#9fc7e8")
			environment.ambient_light_energy = 0.8
			road_material.albedo_color = base_road_color
			road_material.roughness = 0.92
			road_material.metallic = 0.0
			car.call("set_windshield_rain", 0.0)
			car.call("set_surface_grip", 1.0)
			car.call("set_wipers_enabled", false)
		Weather.RAIN:
			weather_name = "RAIN"
			environment.fog_density = 0.012
			environment.adjustment_saturation = 0.82
			environment.adjustment_brightness = 0.92
			environment.fog_light_color = Color("#607b98")
			environment.ambient_light_energy = 0.58
			road_material.albedo_color = base_road_color.darkened(0.28)
			road_material.roughness = 0.16
			road_material.metallic = 0.22
			car.call("set_windshield_rain", 1.0)
			car.call("set_surface_grip", 0.78)
			car.call("set_wipers_enabled", wipers_auto)
		Weather.FOG:
			weather_name = "FOG"
			environment.fog_density = 0.035
			environment.adjustment_saturation = 0.72
			environment.adjustment_brightness = 0.88
			environment.fog_light_color = Color("#a9b8c4")
			environment.ambient_light_energy = 0.62
			road_material.albedo_color = base_road_color.lightened(0.08)
			road_material.roughness = 0.86
			road_material.metallic = 0.0
			car.call("set_windshield_rain", 0.0)
			car.call("set_surface_grip", 0.94)
			car.call("set_wipers_enabled", false)
		Weather.SNOW:
			weather_name = "SNOW"
			environment.fog_density = 0.018
			environment.adjustment_saturation = 0.76
			environment.adjustment_brightness = 1.06
			environment.fog_light_color = Color("#d3e0eb")
			environment.ambient_light_energy = 0.92
			road_material.albedo_color = Color("#aab8c4")
			road_material.roughness = 0.96
			road_material.metallic = 0.0
			car.call("set_windshield_rain", 0.0)
			car.call("set_surface_grip", 0.58)
			car.call("set_wipers_enabled", false)
	return weather_name

func update_base_road_color(color: Color) -> void:
	base_road_color = color
	set_weather(current_weather)

func toggle_wipers() -> bool:
	wipers_auto = not wipers_auto
	car.call("set_wipers_enabled", wipers_auto and current_weather == Weather.RAIN)
	return wipers_auto

func _process(_delta: float) -> void:
	if camera != null:
		rain_particles.global_position = camera.global_position + Vector3(0.0, 13.0, -3.0)
		snow_particles.global_position = camera.global_position + Vector3(0.0, 12.0, -3.0)
	if car != null:
		var speed_ratio := 0.0
		if car.has_method("get_speed_kmh"):
			speed_ratio = clampf(float(car.call("get_speed_kmh")) / 220.0, 0.0, 1.0)
		spray_particles.amount_ratio = speed_ratio if current_weather == Weather.RAIN else 0.0
		spray_particles.global_position = car.global_position + car.global_transform.basis.z * 2.0 + Vector3(0.0, 0.28, 0.0)
		spray_particles.global_rotation = car.global_rotation
