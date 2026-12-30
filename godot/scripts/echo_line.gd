extends Node3D
## Delayed replay of the player's current-session driving line.
## This is a live echo system, not a previous-lap or persistent best-lap ghost.

const SAMPLE_INTERVAL := 0.08
const PLAYBACK_DELAY := 5.0
const LANE_HALF_WIDTH := 9.0
const CHARGE_SPEED_KMH := 45.0
const CHARGE_RADIUS := 3.8

var player: RigidBody3D
var samples: Array[Dictionary] = []
var elapsed := 0.0
var sample_clock := 0.0
var ghost: Node3D
var lap_ghost: Node3D
var lap_samples: Array[Dictionary] = []
var previous_lap_samples: Array[Dictionary] = []
var lap_recording_active := false
var lap_playback_elapsed := 0.0
var previous_lap_duration := 0.0
var echo_delta := 0.0
var line_accuracy := 0.0
var echo_charge := 0.0
var is_ready := false

func configure(target: RigidBody3D) -> void:
	player = target
	_build_ghost()
	_build_lap_ghost()

func _build_ghost() -> void:
	ghost = Node3D.new()
	ghost.name = "EchoReplayCar"
	ghost.visible = false
	add_child(ghost)
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(1.92, 0.55, 4.2)
	var body := MeshInstance3D.new()
	body.mesh = body_mesh
	body.position.y = 0.72
	body.material_override = _ghost_material(Color("#54dfff"), 0.34)
	ghost.add_child(body)
	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3(1.48, 0.62, 1.72)
	var roof := MeshInstance3D.new()
	roof.mesh = roof_mesh
	roof.position = Vector3(0.0, 1.27, 0.22)
	roof.material_override = _ghost_material(Color("#9ceeff"), 0.2)
	ghost.add_child(roof)


func _build_lap_ghost() -> void:
	lap_ghost = Node3D.new()
	lap_ghost.name = "PreviousLapGhost"
	lap_ghost.visible = false
	add_child(lap_ghost)
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(1.92, 0.55, 4.2)
	body.mesh = body_mesh
	body.position.y = 0.72
	body.material_override = _ghost_material(Color("#ffb45c"), 0.3)
	lap_ghost.add_child(body)
	var roof := MeshInstance3D.new()
	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3(1.48, 0.62, 1.72)
	roof.mesh = roof_mesh
	roof.position = Vector3(0.0, 1.27, 0.22)
	roof.material_override = _ghost_material(Color("#ffe0ad"), 0.22)
	lap_ghost.add_child(roof)

func begin_new_lap() -> void:
	lap_samples.clear()
	lap_playback_elapsed = 0.0
	lap_recording_active = true
	if player != null:
		lap_samples.append({"time": 0.0, "transform": player.global_transform})

func record_completed_lap(duration: float) -> void:
	if lap_samples.size() >= 2:
		previous_lap_samples = lap_samples.duplicate(true)
		previous_lap_duration = duration
		lap_ghost.visible = true
	lap_recording_active = false

func _update_previous_lap_ghost() -> void:
	if previous_lap_samples.size() < 2 or lap_playback_elapsed > previous_lap_duration:
		lap_ghost.visible = false
		return
	var left_index := 0
	for index in range(previous_lap_samples.size() - 1):
		if float(previous_lap_samples[index + 1]["time"]) >= lap_playback_elapsed:
			left_index = index
			break
	var left: Dictionary = previous_lap_samples[left_index]
	var right: Dictionary = previous_lap_samples[min(left_index + 1, previous_lap_samples.size() - 1)]
	var span := maxf(0.001, float(right["time"]) - float(left["time"]))
	var weight := clampf((lap_playback_elapsed - float(left["time"])) / span, 0.0, 1.0)
	var old_transform: Transform3D = left["transform"]
	var next_transform: Transform3D = right["transform"]
	lap_ghost.global_transform = old_transform.interpolate_with(next_transform, weight)
	lap_ghost.visible = true

func _ghost_material(color: Color, alpha: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color.r, color.g, color.b, alpha)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.4
	return material

func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	elapsed += delta
	sample_clock += delta
	if sample_clock >= SAMPLE_INTERVAL:
		sample_clock = fmod(sample_clock, SAMPLE_INTERVAL)
		samples.append({"time": elapsed, "transform": player.global_transform, "speed": float(player.call("get_speed_kmh"))})
		if lap_recording_active:
			lap_samples.append({"time": lap_playback_elapsed, "transform": player.global_transform})
		_trim_samples()
	_update_replay()
	if lap_recording_active:
		lap_playback_elapsed += delta
	_update_previous_lap_ghost()
	_update_line_score(delta)

func _trim_samples() -> void:
	var cutoff := elapsed - PLAYBACK_DELAY - 2.0
	while samples.size() > 2 and float(samples[1]["time"]) < cutoff:
		samples.pop_front()

func _update_replay() -> void:
	var target_time := elapsed - PLAYBACK_DELAY
	if samples.size() < 2 or target_time < float(samples[0]["time"]):
		ghost.visible = false
		is_ready = false
		return
	var left_index := 0
	for index in range(samples.size() - 1):
		if float(samples[index + 1]["time"]) >= target_time:
			left_index = index
			break
	var left: Dictionary = samples[left_index]
	var right: Dictionary = samples[min(left_index + 1, samples.size() - 1)]
	var span := maxf(0.001, float(right["time"]) - float(left["time"]))
	var weight := clampf((target_time - float(left["time"])) / span, 0.0, 1.0)
	var old_transform: Transform3D = left["transform"]
	var next_transform: Transform3D = right["transform"]
	ghost.global_transform = old_transform.interpolate_with(next_transform, weight)
	var replay_speed := lerpf(float(left["speed"]), float(right["speed"]), weight)
	echo_delta = float(player.call("get_speed_kmh")) - replay_speed
	ghost.visible = true
	is_ready = true

func _update_line_score(delta: float) -> void:
	var position := player.global_position
	var z_index := maxf(0.0, -position.z / 5.0)
	var center_x := sin(z_index * 0.036) * 22.0 + sin(z_index * 0.011) * 10.0
	var lateral_error := absf(position.x - center_x)
	line_accuracy = clampf(1.0 - lateral_error / LANE_HALF_WIDTH, 0.0, 1.0)
	var speed := float(player.call("get_speed_kmh"))
	if lateral_error <= CHARGE_RADIUS and speed >= CHARGE_SPEED_KMH:
		echo_charge = minf(100.0, echo_charge + 15.0 * delta)
		var current_nitro := float(player.get("nitro_amount"))
		if echo_charge >= 100.0 and current_nitro < 100.0:
			player.set("nitro_amount", minf(100.0, current_nitro + 24.0))
			echo_charge = 0.0
	else:
		echo_charge = maxf(0.0, echo_charge - 5.0 * delta)

func get_hud_text() -> String:
	var state := "REPLAY LIVE" if is_ready else "RECORDING LINE"
	return "ECHO %s  Δ %+.0f km/h\nLINE ACCURACY %d%%  /  CHARGE %d%%\nPREVIOUS LAP GHOST: %s" % [state, echo_delta, roundi(line_accuracy * 100.0), roundi(echo_charge), "READY" if previous_lap_samples.size() >= 2 else "WAITING FOR LAP"]
