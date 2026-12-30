extends CharacterBody3D
## Circuit-aware rival with player-relative passing, defensive lane choice and collision response.

const TRACK_RADIUS_X := 132.0
const TRACK_RADIUS_Z := 178.0
const ROAD_HALF_WIDTH := 11.5
const SAFE_LANE_LIMIT := 6.0
const PLAYER_INTERACTION_DISTANCE := 58.0
const EMERGENCY_DISTANCE := 10.0

var track_angle := 0.0
var lane_offset := 0.0
var target_lane := 0.0
var cruise_speed := 36.0
var current_speed := 36.0
var paint_color := Color("#f05c65")
var player: Node3D
var body_visual: Node3D
var wheel_nodes: Array[MeshInstance3D] = []
var brake_material: StandardMaterial3D
var decision_clock := 0.0
var lane_change_cooldown := 0.0
var avoidance_side := 1.0
var racing_state := "FOLLOWING"
var last_collision_time := 0.0

func configure(start_angle: float, offset: float, speed: float, color: Color, player_target: Node3D = null) -> void:
	track_angle = fposmod(start_angle, TAU)
	lane_offset = clampf(offset, -SAFE_LANE_LIMIT, SAFE_LANE_LIMIT)
	target_lane = lane_offset
	cruise_speed = speed
	current_speed = speed
	paint_color = color
	player = player_target
	_build_vehicle()
	var center := _track_center(track_angle)
	var radial := _track_radial(track_angle)
	position = center + radial * lane_offset + Vector3.UP * 0.05

func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	floor_snap_length = 0.0
	collision_layer = 2
	collision_mask = 3
	add_to_group("rival_drivers")
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.95, 1.25, 4.3)
	collision.shape = shape
	collision.position.y = 0.68
	add_child(collision)

func _track_center(angle: float) -> Vector3:
	return Vector3(TRACK_RADIUS_X * sin(angle), 0.0, TRACK_RADIUS_Z * cos(angle))

func _track_tangent(angle: float) -> Vector3:
	return Vector3(TRACK_RADIUS_X * cos(angle), 0.0, -TRACK_RADIUS_Z * sin(angle)).normalized()

func _track_radial(angle: float) -> Vector3:
	return Vector3(sin(angle) / TRACK_RADIUS_X, 0.0, cos(angle) / TRACK_RADIUS_Z).normalized()

func _material(color: Color, metallic: float = 0.35, roughness: float = 0.32) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func _box(parent: Node3D, size: Vector3, position_offset: Vector3, material: Material, rotation_value: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.position = position_offset
	part.rotation = rotation_value
	part.material_override = material
	parent.add_child(part)
	return part

func _build_vehicle() -> void:
	body_visual = Node3D.new()
	body_visual.name = "RivalCarVisual"
	add_child(body_visual)
	var paint := _material(paint_color, 0.74, 0.23)
	var glass := _material(Color("#142b3a"), 0.62, 0.16)
	var carbon := _material(Color("#0b1119"), 0.35, 0.42)
	var rim := _material(Color("#b9c8d5"), 0.9, 0.2)
	var lamp := _material(Color("#e8f7ff"), 0.1, 0.15)
	lamp.emission_enabled = true
	lamp.emission = Color("#b9eaff")
	lamp.emission_energy_multiplier = 1.7
	brake_material = _material(Color("#7d1426"), 0.15, 0.22)
	brake_material.emission_enabled = true
	brake_material.emission = Color("#ff193e")
	brake_material.emission_energy_multiplier = 0.35
	# Sculpted body, front splitter and rear diffuser.
	_box(body_visual, Vector3(1.92, 0.52, 4.18), Vector3(0.0, 0.70, 0.0), paint)
	_box(body_visual, Vector3(1.55, 0.56, 1.72), Vector3(0.0, 1.20, 0.12), paint)
	_box(body_visual, Vector3(1.46, 0.06, 0.68), Vector3(0.0, 1.50, -0.15), glass, Vector3(deg_to_rad(-12.0), 0.0, 0.0))
	_box(body_visual, Vector3(1.46, 0.06, 0.62), Vector3(0.0, 1.48, 0.91), glass, Vector3(deg_to_rad(12.0), 0.0, 0.0))
	_box(body_visual, Vector3(2.06, 0.10, 0.48), Vector3(0.0, 0.40, -2.12), carbon)
	_box(body_visual, Vector3(1.78, 0.10, 0.38), Vector3(0.0, 0.40, 2.12), carbon)
	# Hood creases, side skirts, wheel arches and mirrors.
	for side in [-1.0, 1.0]:
		_box(body_visual, Vector3(0.035, 0.02, 1.05), Vector3(side * 0.55, 0.97, -1.30), glass)
		_box(body_visual, Vector3(0.13, 0.20, 2.55), Vector3(side * 0.91, 0.48, 0.0), carbon)
		_box(body_visual, Vector3(0.22, 0.12, 0.30), Vector3(side * 0.91, 1.30, -0.55), carbon)
		_box(body_visual, Vector3(0.10, 0.12, 0.42), Vector3(side * 0.78, 0.79, -2.10), lamp)
		_box(body_visual, Vector3(0.32, 0.12, 0.08), Vector3(side * 0.70, 0.76, 2.12), brake_material)
		_box(body_visual, Vector3(0.12, 0.20, 0.58), Vector3(side * 0.98, 0.82, 0.15), paint)
	# Rear wing with supports and diffuser strakes.
	for side in [-0.62, 0.62]:
		_box(body_visual, Vector3(0.08, 0.40, 0.10), Vector3(side, 1.48, 1.55), carbon)
	_box(body_visual, Vector3(2.02, 0.10, 0.38), Vector3(0.0, 1.68, 1.55), carbon)
	for side in [-0.55, 0.0, 0.55]:
		_box(body_visual, Vector3(0.055, 0.16, 0.48), Vector3(side, 0.34, 1.98), carbon)
	# Detailed wheels, metallic hubs and five spokes.
	for z in [-1.38, 1.38]:
		for side in [-1.0, 1.0]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.43
			wheel_mesh.bottom_radius = 0.43
			wheel_mesh.height = 0.28
			wheel.mesh = wheel_mesh
			wheel.rotation.x = PI * 0.5
			wheel.position = Vector3(side * 1.02, 0.43, z)
			wheel.material_override = carbon
			body_visual.add_child(wheel)
			wheel_nodes.append(wheel)
			var hub := MeshInstance3D.new()
			var hub_mesh := CylinderMesh.new()
			hub_mesh.top_radius = 0.19
			hub_mesh.bottom_radius = 0.19
			hub_mesh.height = 0.30
			hub.mesh = hub_mesh
			hub.material_override = rim
			wheel.add_child(hub)
			for spoke_index in range(5):
				var spoke := _box(wheel, Vector3(0.045, 0.025, 0.30), Vector3.ZERO, rim)
				spoke.rotation.y = TAU * float(spoke_index) / 5.0

func _player_track_offset(player_angle: float) -> float:
	var radial := _track_radial(player_angle)
	return (player.global_position - _track_center(player_angle)).dot(radial)

func _update_race_decision() -> void:
	if player == null or not is_instance_valid(player):
		racing_state = "FOLLOWING"
		target_lane = lane_offset
		return
	var player_position := player.global_position
	var player_angle := atan2(player_position.x / TRACK_RADIUS_X, player_position.z / TRACK_RADIUS_Z)
	var angle_gap := wrapf(player_angle - track_angle, -PI, PI)
	var arc_distance := absf(angle_gap) * (TRACK_RADIUS_X + TRACK_RADIUS_Z) * 0.5
	var world_distance := global_position.distance_to(player_position)
	var player_lane := _player_track_offset(player_angle)
	var player_ahead := angle_gap > 0.0
	var player_near := arc_distance < PLAYER_INTERACTION_DISTANCE
	var same_lane := absf(player_lane - lane_offset) < 4.2
	if player_near and same_lane:
		avoidance_side = -1.0 if player_lane >= 0.0 else 1.0
		target_lane = avoidance_side * 4.8
		if player_ahead:
			racing_state = "OVERTAKING"
			current_speed = minf(current_speed, cruise_speed * 1.08)
		else:
			racing_state = "DEFENDING"
			current_speed = minf(current_speed, cruise_speed * 1.04)
	elif world_distance < EMERGENCY_DISTANCE:
		target_lane = clampf(lane_offset + avoidance_side * 4.0, -SAFE_LANE_LIMIT, SAFE_LANE_LIMIT)
		racing_state = "AVOIDING"
	else:
		target_lane = clampf(lane_offset, -SAFE_LANE_LIMIT, SAFE_LANE_LIMIT)
		racing_state = "FOLLOWING"
	if world_distance < EMERGENCY_DISTANCE * 0.72:
		current_speed = minf(current_speed, cruise_speed * 0.72)

func _physics_process(delta: float) -> void:
	decision_clock += delta
	lane_change_cooldown = maxf(0.0, lane_change_cooldown - delta)
	if decision_clock >= 0.12:
		decision_clock = 0.0
		_update_race_decision()
	var lane_delta := target_lane - lane_offset
	var lane_rate := clampf(lane_delta * 1.7, -5.5, 5.5)
	lane_offset = move_toward(lane_offset, target_lane, 4.0 * delta)
	var speed_target := cruise_speed
	if racing_state == "OVERTAKING":
		speed_target *= 1.10
	elif racing_state == "DEFENDING":
		speed_target *= 1.04
	elif racing_state == "AVOIDING":
		speed_target *= 0.78
	current_speed = move_toward(current_speed, speed_target, 8.0 * delta)
	var tangent := _track_tangent(track_angle)
	var radial := _track_radial(track_angle)
	var derivative_length := Vector3(TRACK_RADIUS_X * cos(track_angle), 0.0, -TRACK_RADIUS_Z * sin(track_angle)).length()
	var angular_rate := current_speed / maxf(1.0, derivative_length)
	track_angle = fposmod(track_angle + angular_rate * delta, TAU)
	velocity = tangent * current_speed + radial * lane_rate
	move_and_slide()
	var next_tangent := _track_tangent(track_angle)
	rotation.y = atan2(-next_tangent.x, -next_tangent.z)
	if get_slide_collision_count() > 0:
		current_speed = minf(current_speed, cruise_speed * 0.68)
		racing_state = "CONTACT"
	if body_visual != null:
		var lean_target := clampf(lane_rate * -0.012, -0.08, 0.08)
		body_visual.rotation.z = lerpf(body_visual.rotation.z, lean_target, 1.0 - exp(-delta * 5.0))
		var wheel_spin := current_speed * delta * 0.72
		for wheel in wheel_nodes:
			wheel.rotate_x(wheel_spin)
