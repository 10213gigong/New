extends Node3D

const ArcadeCar = preload("res://scripts/arcade_car.gd")
const ChaseCamera = preload("res://scripts/chase_camera.gd")
const WeatherController = preload("res://scripts/weather_controller.gd")
const SkidMarkSystem = preload("res://scripts/skid_mark_system.gd")
const EchoLineSystem = preload("res://scripts/echo_line.gd")
const RaceProgressSystem = preload("res://scripts/race_progress.gd")
const RivalDriver = preload("res://scripts/rival_driver.gd")
const SpeedLinesShader = preload("res://shaders/speed_lines.gdshader")

const TRACK_THEMES: Array[Dictionary] = [
	{"name": "SUNSET COAST", "sky_top": Color("#173a5a"), "sky_horizon": Color("#f0a77d"), "ground": Color("#6d978a"), "road": Color("#303943"), "sun": Color("#ffe0b0"), "light": Color("#ffe0c0")},
	{"name": "NEON METRO", "sky_top": Color("#07152d"), "sky_horizon": Color("#573c78"), "ground": Color("#26394c"), "road": Color("#252d3c"), "sun": Color("#a8dfff"), "light": Color("#a8cfff")},
	{"name": "ALPINE PASS", "sky_top": Color("#244b68"), "sky_horizon": Color("#c5d7e4"), "ground": Color("#587c70"), "road": Color("#46525b"), "sun": Color("#f5f2dc"), "light": Color("#e5efff")}
]

var world_environment: WorldEnvironment
var sky_material: ProceduralSkyMaterial
var sun: DirectionalLight3D
var ground_material: StandardMaterial3D
var road_material: StandardMaterial3D
var weather_controller: Node
var car: RigidBody3D
var camera_rig: Node3D
var skid_system: Node3D
var echo_system: Node3D
var echo_label: Label
var race_progress: Node3D
var race_label: Label
var weather_display: String = "CLEAR"
var hud_label: Label
var speed_lines_material: ShaderMaterial
var track_index: int = 0
var night_mode: bool = false
var wiper_color_name: String = "Graphite"

func _ready() -> void:
	_setup_input_map()
	_build_environment()
	_build_track()
	_build_car()
	_build_race_progress()
	_build_rivals()
	_build_echo_line()
	_build_skid_marks()
	_build_camera()
	_build_weather()
	_build_hud()
	_apply_track_theme()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _setup_input_map() -> void:
	var actions := {
		"accelerate": [KEY_W, KEY_UP],
		"brake": [KEY_S, KEY_DOWN],
		"steer_left": [KEY_A, KEY_LEFT],
		"steer_right": [KEY_D, KEY_RIGHT],
		"nitro": [KEY_SHIFT, KEY_SPACE],
		"drift": [KEY_X]
	}
	for action in actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode in actions[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			if not InputMap.action_has_event(action, event):
				InputMap.action_add_event(action, event)

func _build_environment() -> void:
	world_environment = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_material = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#173a5a")
	sky_material.sky_horizon_color = Color("#f0a77d")
	sky_material.ground_bottom_color = Color("#263c4b")
	sky_material.ground_horizon_color = Color("#82939a")
	sky.sky_material = sky_material
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_strength = 0.75
	env.glow_bloom = 0.08
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.1
	env.fog_enabled = true
	env.fog_density = 0.0015
	env.fog_light_color = Color("#9fc7e8")
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.0
	env.adjustment_brightness = 1.0
	world_environment.environment = env
	add_child(world_environment)

	sun = DirectionalLight3D.new()
	sun.name = "KeySun"
	sun.rotation_degrees = Vector3(-38.0, -28.0, 0.0)
	sun.light_color = Color("#ffe0c0")
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 150.0
	add_child(sun)

func _make_material(color: Color, roughness: float = 0.85, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

func _build_track() -> void:
	# Closed coastal circuit: a continuous elliptical loop with a wide racing surface.
	ground_material = _make_material(Color("#557b70"))
	road_material = _make_material(Color("#303943"), 0.9)
	var ground := MeshInstance3D.new()
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(1000.0, 1000.0)
	ground.mesh = ground_mesh
	ground.position = Vector3(0.0, -0.22, 0.0)
	ground.material_override = ground_material
	add_child(ground)
	var ground_body := StaticBody3D.new()
	var ground_collision := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(1000.0, 0.3, 1000.0)
	ground_collision.shape = ground_shape
	ground_collision.position.y = -0.32
	ground_body.add_child(ground_collision)
	add_child(ground_body)

	const SEGMENTS := 320
	const RADIUS_X := 132.0
	const RADIUS_Z := 178.0
	const HALF_WIDTH := 11.5
	var centers := PackedVector3Array()
	for i in range(SEGMENTS):
		var angle := TAU * float(i) / float(SEGMENTS)
		centers.append(Vector3(RADIUS_X * sin(angle), 0.0, RADIUS_Z * cos(angle)))

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in range(SEGMENTS):
		var previous: Vector3 = centers[(i - 1 + SEGMENTS) % SEGMENTS]
		var following: Vector3 = centers[(i + 1) % SEGMENTS]
		var tangent := (following - previous).normalized()
		var side := tangent.cross(Vector3.UP).normalized()
		vertices.append(centers[i] - side * HALF_WIDTH)
		vertices.append(centers[i] + side * HALF_WIDTH)
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
		uvs.append(Vector2(0.0, float(i) / 8.0))
		uvs.append(Vector2(1.0, float(i) / 8.0))
		var next_i := (i + 1) % SEGMENTS
		var base := i * 2
		var next_base := next_i * 2
		indices.append_array(PackedInt32Array([base, base + 1, next_base, base + 1, next_base + 1, next_base]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var road_mesh := ArrayMesh.new()
	road_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var road_instance := MeshInstance3D.new()
	road_instance.name = "ClosedCoastalCircuit"
	road_instance.mesh = road_mesh
	road_instance.material_override = road_material
	add_child(road_instance)

	var road_body := StaticBody3D.new()
	road_body.name = "CircuitCollision"
	var road_collision := CollisionShape3D.new()
	road_collision.shape = road_mesh.create_trimesh_shape()
	road_body.add_child(road_collision)
	add_child(road_body)

	var white := _make_material(Color("#e8edf2"), 0.7)
	var red := _make_material(Color("#e84d60"), 0.72)
	var barrier := _make_material(Color("#aebbc7"), 0.5, 0.35)
	var dark_barrier := _make_material(Color("#263442"), 0.55, 0.3)
	var cyan := _make_material(Color("#65dfff"), 0.2, 0.15)
	cyan.emission_enabled = true
	cyan.emission = Color("#24bfff")
	cyan.emission_energy_multiplier = 1.5

	for i in range(SEGMENTS):
		var center: Vector3 = centers[i]
		var previous: Vector3 = centers[(i - 1 + SEGMENTS) % SEGMENTS]
		var following: Vector3 = centers[(i + 1) % SEGMENTS]
		var tangent := (following - previous).normalized()
		var side := tangent.cross(Vector3.UP).normalized()
		# Alternating kerbs follow the actual curved edge, not a straight approximation.
		for edge in [-1.0, 1.0]:
			var curb := MeshInstance3D.new()
			var curb_mesh := BoxMesh.new()
			curb_mesh.size = Vector3(2.5, 0.18, 0.85)
			curb.mesh = curb_mesh
			curb.position = center + side * edge * (HALF_WIDTH + 0.75) + Vector3.UP * 0.06
			curb.rotation.y = atan2(tangent.x, tangent.z)
			curb.material_override = red if (i / 4) % 2 == 0 else white
			add_child(curb)
			if i % 2 == 0:
				var rail_post := MeshInstance3D.new()
				var post_mesh := BoxMesh.new()
				post_mesh.size = Vector3(0.42, 1.25, 0.42)
				rail_post.mesh = post_mesh
				rail_post.position = center + side * edge * (HALF_WIDTH + 3.1) + Vector3.UP * 0.62
				rail_post.material_override = barrier
				add_child(rail_post)
		if i % 8 == 0:
			var dash := MeshInstance3D.new()
			var dash_mesh := BoxMesh.new()
			dash_mesh.size = Vector3(0.18, 0.035, 3.2)
			dash.mesh = dash_mesh
			dash.position = center + Vector3.UP * 0.035
			dash.rotation.y = atan2(tangent.x, tangent.z)
			dash.material_override = white
			add_child(dash)
		if i % 20 == 0:
			_add_circuit_scenery(center, side, i, dark_barrier, cyan)

	# Start/finish gantry and pit-side markers.
	var start_center := centers[0]
	var gantry_material := _make_material(Color("#172b3e"), 0.45, 0.55)
	_add_box(Vector3(29.0, 0.7, 0.8), start_center + Vector3.UP * 7.2, gantry_material)
	_add_box(Vector3(0.8, 7.0, 0.8), start_center + Vector3(-15.0, 3.5, 0.0), gantry_material)
	_add_box(Vector3(0.8, 7.0, 0.8), start_center + Vector3(15.0, 3.5, 0.0), gantry_material)
	_add_box(Vector3(18.0, 0.12, 0.18), start_center + Vector3(0.0, 6.55, -0.52), cyan)
	_build_pit_complex(start_center, gantry_material, dark_barrier, cyan)
	_build_road_tunnel(dark_barrier, cyan)

func _add_circuit_scenery(center: Vector3, side: Vector3, seed_value: int, structure_material: Material, accent_material: Material) -> void:
	var outer := center + side * 1.0 * 30.0
	var palette := [Color("#274c45"), Color("#315a50"), Color("#3c6258"), Color("#526c64")]
	var tree_mat := _make_material(palette[(seed_value / 20) % palette.size()], 0.95)
	var trunk_mat := _make_material(Color("#574635"), 0.9)
	for offset in [-13.0, 13.0]:
		var tree_position: Vector3 = outer + side * float(offset)
		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.22
		trunk_mesh.bottom_radius = 0.34
		trunk_mesh.height = 3.2
		trunk.mesh = trunk_mesh
		trunk.position = tree_position + Vector3.UP * 1.6
		trunk.material_override = trunk_mat
		add_child(trunk)
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = 2.1
		crown_mesh.height = 4.2
		crown.mesh = crown_mesh
		crown.position = tree_position + Vector3.UP * 4.0
		crown.material_override = tree_mat
		add_child(crown)
	# Tall circuit floodlights with emissive fixtures add scale and night-race readability.
	var pole_position := outer + side * 8.0
	var pole_material := _make_material(Color("#263442"), 0.48, 0.5)
	_add_box(Vector3(0.28, 8.5, 0.28), pole_position + Vector3.UP * 4.25, pole_material)
	_add_box(Vector3(3.2, 0.22, 0.22), pole_position + Vector3(0.0, 8.35, -1.25), pole_material)
	var floodlight_material := _make_material(Color("#b9eaff"), 0.18, 0.15)
	floodlight_material.emission_enabled = true
	floodlight_material.emission = Color("#8edcff")
	floodlight_material.emission_energy_multiplier = 2.2
	_add_box(Vector3(0.82, 0.16, 0.42), pole_position + Vector3(0.0, 8.18, -2.15), floodlight_material)
	if seed_value % 80 == 0:
		var scenery_tangent := side.cross(Vector3.UP).normalized()
		_add_grandstand(outer + side * 48.0, scenery_tangent, structure_material, accent_material)
	if seed_value % 40 == 0:
		var tower_position := outer + side * 24.0
		_add_box(Vector3(2.0, 10.0, 2.0), tower_position + Vector3.UP * 5.0, structure_material)
		_add_box(Vector3(8.0, 1.0, 2.0), tower_position + Vector3.UP * 10.0, structure_material)
		_add_box(Vector3(5.5, 0.35, 0.3), tower_position + Vector3.UP * 9.8 + Vector3(0.0, 0.0, -1.1), accent_material)



func _build_pit_complex(start_center: Vector3, structure_material: Material, dark_material: Material, accent_material: Material) -> void:
	var pit := Node3D.new()
	pit.name = "PitAndPaddockComplex"
	pit.position = start_center + Vector3(0.0, 0.0, 24.0)
	add_child(pit)
	var concrete := _make_material(Color("#8795a0"), 0.88)
	var glass := _make_material(Color("#183247"), 0.22, 0.42)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var garage := _make_material(Color("#344553"), 0.72, 0.24)
	# Main two-storey pit building and continuous upper glass viewing level.
	_add_box(Vector3(48.0, 7.0, 12.0), pit.position + Vector3(0.0, 3.5, 0.0), concrete)
	_add_box(Vector3(46.0, 2.2, 11.5), pit.position + Vector3(0.0, 8.1, 0.0), structure_material)
	_add_box(Vector3(44.0, 1.45, 0.18), pit.position + Vector3(0.0, 5.45, -6.08), glass)
	_add_box(Vector3(50.0, 0.45, 14.0), pit.position + Vector3(0.0, 9.45, 0.0), dark_material)
	_add_box(Vector3(50.0, 0.28, 1.2), pit.position + Vector3(0.0, 7.1, -6.35), accent_material)
	# Six individual garage portals, lintels and illuminated bay identifiers.
	for bay in range(6):
		var x := -19.0 + float(bay) * 7.6
		_add_box(Vector3(6.7, 3.5, 0.18), pit.position + Vector3(x, 1.85, -6.12), garage)
		_add_box(Vector3(6.1, 0.16, 0.2), pit.position + Vector3(x, 3.72, -6.25), accent_material)
		_add_box(Vector3(0.12, 3.7, 0.22), pit.position + Vector3(x - 3.35, 1.85, -6.2), dark_material)
		_add_box(Vector3(0.12, 3.7, 0.22), pit.position + Vector3(x + 3.35, 1.85, -6.2), dark_material)
	# Pit apron markings and service-lane edge.
	for bay in range(7):
		var x := -22.0 + float(bay) * 7.3
		_add_box(Vector3(0.16, 0.035, 10.0), pit.position + Vector3(x, 0.03, -10.0), accent_material)
	_add_box(Vector3(52.0, 0.16, 0.22), pit.position + Vector3(0.0, 0.08, -15.0), accent_material)
	# Rooftop HVAC blocks make the silhouette less monolithic.
	for unit in range(4):
		var x := -16.0 + float(unit) * 10.5
		_add_box(Vector3(3.2, 0.9, 2.5), pit.position + Vector3(x, 10.15, 1.0), garage)

func _build_road_tunnel(structure_material: Material, accent_material: Material) -> void:
	var tunnel := Node3D.new()
	tunnel.name = "CoastalRoadTunnel"
	tunnel.position = Vector3(132.0, 0.0, 0.0)
	add_child(tunnel)
	var concrete := _make_material(Color("#596977"), 0.86, 0.12)
	var inner := _make_material(Color("#1c2935"), 0.92)
	var light_material := _make_material(Color("#c7edff"), 0.18, 0.12)
	light_material.emission_enabled = true
	light_material.emission = Color("#8ddcff")
	light_material.emission_energy_multiplier = 2.8
	# Tunnel axis follows the circuit tangent; the road passes through its centre.
	_add_box(Vector3(1.4, 8.8, 28.0), Vector3(14.0, 4.4, 0.0) + tunnel.position, concrete)
	_add_box(Vector3(1.4, 8.8, 28.0), Vector3(-14.0, 4.4, 0.0) + tunnel.position, concrete)
	_add_box(Vector3(29.0, 1.5, 28.0), Vector3(0.0, 8.8, 0.0) + tunnel.position, concrete)
	_add_box(Vector3(26.0, 0.12, 25.0), Vector3(0.0, 8.0, 0.0) + tunnel.position, inner)
	for end_z in [-14.5, 14.5]:
		_add_box(Vector3(30.0, 0.7, 0.8), tunnel.position + Vector3(0.0, 8.95, end_z), structure_material)
		for side in [-1.0, 1.0]:
			_add_box(Vector3(0.8, 8.8, 0.8), tunnel.position + Vector3(side * 14.2, 4.4, end_z), structure_material)
	for light_index in range(7):
		var z := -11.0 + float(light_index) * 3.65
		_add_box(Vector3(3.8, 0.12, 0.7), tunnel.position + Vector3(0.0, 7.88, z), light_material)
	# Reflective lane-side markers and portal warning panels.
	for side in [-1.0, 1.0]:
		for marker in range(5):
			var z := -10.0 + float(marker) * 5.0
			_add_box(Vector3(0.12, 0.55, 0.9), tunnel.position + Vector3(side * 13.15, 1.15, z), accent_material)

func _add_grandstand(position: Vector3, tangent: Vector3, structure_material: Material, accent_material: Material) -> void:
	var stand := Node3D.new()
	stand.name = "CircuitGrandstand"
	stand.position = position
	stand.rotation.y = atan2(tangent.x, tangent.z)
	add_child(stand)
	for row in range(5):
		var tier := MeshInstance3D.new()
		var tier_mesh := BoxMesh.new()
		tier_mesh.size = Vector3(18.0, 0.48, 2.2)
		tier.mesh = tier_mesh
		tier.position = Vector3(0.0, 0.65 + float(row) * 0.52, float(row) * 1.65)
		tier.material_override = structure_material
		stand.add_child(tier)
		for seat_index in range(12):
			var seat := MeshInstance3D.new()
			var seat_mesh := BoxMesh.new()
			seat_mesh.size = Vector3(0.72, 0.28, 0.48)
			seat.mesh = seat_mesh
			seat.position = Vector3(-8.0 + float(seat_index) * 1.45, 1.02 + float(row) * 0.52, float(row) * 1.65 - 0.22)
			seat.material_override = accent_material if seat_index % 3 == 0 else structure_material
			stand.add_child(seat)
	_add_box(Vector3(20.0, 0.5, 0.6), position + Vector3.UP * 4.0 + Vector3(0.0, 0.0, -3.0), accent_material)

func _add_box(size: Vector3, position: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = position
	instance.material_override = material
	add_child(instance)

func _add_roadside_prop(position: Vector3, seed_value: int, side: float) -> void:
	var pole_material := _make_material(Color("#303d4c"), 0.5, 0.45)
	var light_material := _make_material(Color("#9feaff"), 0.18, 0.1)
	light_material.emission_enabled = true
	light_material.emission = Color("#65cfff")
	light_material.emission_energy_multiplier = 1.2
	_add_box(Vector3(0.18, 5.0, 0.18), position + Vector3(0.0, 2.5, 0.0), pole_material)
	_add_box(Vector3(1.8, 0.14, 0.16), position + Vector3(-side * 0.8, 4.8, 0.0), pole_material)
	_add_box(Vector3(0.62, 0.12, 0.3), position + Vector3(-side * 1.25, 4.7, 0.0), light_material)
	if seed_value % 36 == 0:
		var trunk_material := _make_material(Color("#574635"))
		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.18
		trunk_mesh.bottom_radius = 0.3
		trunk_mesh.height = 2.4
		trunk.mesh = trunk_mesh
		trunk.position = position + Vector3(side * 3.0, 1.2, 0.0)
		trunk.material_override = trunk_material
		add_child(trunk)
		var foliage := MeshInstance3D.new()
		var foliage_mesh := SphereMesh.new()
		foliage_mesh.radius = 1.25
		foliage_mesh.height = 2.5
		foliage.mesh = foliage_mesh
		foliage.position = trunk.position + Vector3(0.0, 1.65, 0.0)
		foliage.material_override = _make_material(Color("#245244"))
		add_child(foliage)

func _build_car() -> void:
	car = RigidBody3D.new()
	car.name = "PlayerCar"
	car.set_script(ArcadeCar)
	car.position = Vector3(0.0, 0.28, 178.0)
	car.rotation.y = -PI * 0.5
	car.contact_monitor = true
	car.max_contacts_reported = 8
	car.collision_layer = 1
	car.collision_mask = 3
	car.add_to_group("player_vehicle")
	car.body_entered.connect(_on_car_body_entered)
	add_child(car)

func _on_car_body_entered(_body: Node) -> void:
	if camera_rig != null:
		camera_rig.call("add_trauma", 0.32)

func _build_race_progress() -> void:
	race_progress = Node3D.new()
	race_progress.name = "RaceProgress"
	race_progress.set_script(RaceProgressSystem)
	add_child(race_progress)
	race_progress.call("configure", car)

func _build_rivals() -> void:
	var rival_specs: Array[Dictionary] = [
		{"angle": 0.72, "lane": -3.2, "speed": 35.0, "color": Color("#f05c65")},
		{"angle": 2.55, "lane": 2.8, "speed": 38.0, "color": Color("#f4b942")},
		{"angle": 4.45, "lane": -2.4, "speed": 41.0, "color": Color("#8b83f6")}
	]
	for index in range(rival_specs.size()):
		var spec: Dictionary = rival_specs[index]
		var rival := CharacterBody3D.new()
		rival.name = "RivalDriver_%02d" % (index + 1)
		rival.set_script(RivalDriver)
		rival.call("configure", float(spec["angle"]), float(spec["lane"]), float(spec["speed"]), spec["color"], car)
		add_child(rival)

func _build_echo_line() -> void:
	echo_system = Node3D.new()
	echo_system.name = "EchoLineSystem"
	echo_system.set_script(EchoLineSystem)
	add_child(echo_system)
	echo_system.call("configure", car)
	race_progress.connect("lap_recorded", Callable(echo_system, "record_completed_lap"))
	race_progress.connect("new_lap_started", Callable(echo_system, "begin_new_lap"))

func _build_skid_marks() -> void:
	skid_system = Node3D.new()
	skid_system.name = "SkidMarkSystem"
	skid_system.set_script(SkidMarkSystem)
	add_child(skid_system)
	skid_system.call("configure", car)

func _build_camera() -> void:
	camera_rig = Node3D.new()
	camera_rig.name = "ChaseCameraRig"
	camera_rig.set_script(ChaseCamera)
	add_child(camera_rig)
	camera_rig.call("set_target", car)

func _build_weather() -> void:
	weather_controller = Node3D.new()
	weather_controller.name = "WeatherSystem"
	weather_controller.set_script(WeatherController)
	add_child(weather_controller)
	weather_controller.call("configure", world_environment, camera_rig.get_node("CameraSpringArm/RaceCamera"), car, road_material)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "RaceHUD"
	add_child(layer)
	var speed_overlay := ColorRect.new()
	speed_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	speed_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speed_lines_material = ShaderMaterial.new()
	speed_lines_material.shader = SpeedLinesShader
	speed_lines_material.set_shader_parameter("intensity", 0.0)
	speed_overlay.material = speed_lines_material
	layer.add_child(speed_overlay)
	var panel := PanelContainer.new()
	panel.position = Vector2(22.0, 20.0)
	panel.custom_minimum_size = Vector2(390.0, 138.0)
	layer.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)
	hud_label = Label.new()
	hud_label.add_theme_font_size_override("font_size", 17)
	hud_label.add_theme_color_override("font_color", Color("#eaf6ff"))
	hud_label.text = "APEX RUSH  /  3D TECH DEMO\nWASD / ARROWS · SHIFT NITRO · X DRIFT\n1 CLEAR · 2 RAIN · 3 FOG · 4 SNOW\nT TRACK THEME · N DAY/NIGHT · V WIPERS"
	margin.add_child(hud_label)
	var footer := Label.new()
	footer.position = Vector2(22.0, 170.0)
	footer.add_theme_font_size_override("font_size", 13)
	footer.add_theme_color_override("font_color", Color("#b8d4e8"))
	footer.text = "FOV PUNCH · CAMERA LAG · BODY ROLL/PITCH · 3 RIVAL AI DRIVERS"
	layer.add_child(footer)
	echo_label = Label.new()
	echo_label.position = Vector2(22.0, 205.0)
	echo_label.add_theme_font_size_override("font_size", 15)
	echo_label.add_theme_color_override("font_color", Color("#7ce8ff"))
	echo_label.text = "ECHO RECORDING LINE"
	layer.add_child(echo_label)
	race_label = Label.new()
	race_label.position = Vector2(22.0, 238.0)
	race_label.add_theme_font_size_override("font_size", 15)
	race_label.add_theme_color_override("font_color", Color("#ffffff"))
	race_label.text = "LAP 01  /  WAITING FOR CHECKPOINT"
	layer.add_child(race_label)

func _process(_delta: float) -> void:
	if car != null and speed_lines_material != null:
		var speed_ratio := clampf(float(car.call("get_speed_kmh")) / 260.0, 0.0, 1.0)
		speed_lines_material.set_shader_parameter("intensity", speed_ratio)
	if echo_system != null and echo_label != null:
		echo_label.text = str(echo_system.call("get_hud_text"))
	if race_progress != null and race_label != null:
		race_label.text = str(race_progress.call("get_hud_text"))

func _apply_track_theme() -> void:
	var theme: Dictionary = TRACK_THEMES[track_index]
	sky_material.sky_top_color = theme["sky_top"]
	sky_material.sky_horizon_color = theme["sky_horizon"]
	sky_material.ground_bottom_color = theme["ground"].darkened(0.32)
	sky_material.ground_horizon_color = theme["ground"]
	ground_material.albedo_color = theme["ground"]
	road_material.albedo_color = theme["road"]
	if weather_controller != null:
		weather_controller.call("update_base_road_color", theme["road"])
	sun.light_color = theme["light"]
	sun.light_energy = 0.45 if night_mode else 1.45
	if night_mode:
		sky_material.sky_top_color = theme["sky_top"].darkened(0.72)
		sky_material.sky_horizon_color = theme["sky_horizon"].darkened(0.48)
		sun.light_energy = 0.18
		world_environment.environment.ambient_light_energy = 0.35
	else:
		world_environment.environment.ambient_light_energy = 0.8
	if hud_label != null:
		hud_label.text = "APEX RUSH  /  " + str(theme["name"]) + ("  /  NIGHT" if night_mode else "  /  DAY") + "  /  " + weather_display + "\nWASD / ARROWS · SHIFT NITRO · X DRIFT\n1 CLEAR · 2 RAIN · 3 FOG · 4 SNOW\nT TRACK THEME · N DAY/NIGHT · V WIPERS"

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_1:
			weather_display = str(weather_controller.call("set_weather", 0))
			_apply_track_theme()
		KEY_2:
			weather_display = str(weather_controller.call("set_weather", 1))
			_apply_track_theme()
		KEY_3:
			weather_display = str(weather_controller.call("set_weather", 2))
			_apply_track_theme()
		KEY_4:
			weather_display = str(weather_controller.call("set_weather", 3))
			_apply_track_theme()
		KEY_T:
			track_index = (track_index + 1) % TRACK_THEMES.size()
			_apply_track_theme()
		KEY_N:
			night_mode = not night_mode
			_apply_track_theme()
		KEY_V:
			var enabled: bool = weather_controller.call("toggle_wipers")
			hud_label.text += "\nWIPERS: " + ("ON" if enabled else "OFF")
		KEY_BRACKETLEFT:
			wiper_color_name = str(car.call("cycle_wiper_color", -1))
			hud_label.text += "\nWIPER COLOR: " + wiper_color_name
		KEY_BRACKETRIGHT:
			wiper_color_name = str(car.call("cycle_wiper_color", 1))
			hud_label.text += "\nWIPER COLOR: " + wiper_color_name
		KEY_ESCAPE:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
