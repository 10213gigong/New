extends Node3D
## Ordered checkpoint and lap timing system for the closed coastal circuit.

const CHECKPOINT_COUNT := 16
const RADIUS_X := 132.0
const RADIUS_Z := 178.0

signal lap_recorded(duration: float)
signal new_lap_started

var player: RigidBody3D
var next_checkpoint := 1
var completed_laps := 0
var lap_elapsed := 0.0
var best_lap := INF
var lap_started := false
var last_lap := 0.0
var status_text := "CROSS CHECKPOINT 01"

func configure(target: RigidBody3D) -> void:
	player = target
	_build_checkpoints()

func _build_checkpoints() -> void:
	for index in range(CHECKPOINT_COUNT):
		var angle := TAU * float(index) / float(CHECKPOINT_COUNT)
		var center := Vector3(RADIUS_X * sin(angle), 0.0, RADIUS_Z * cos(angle))
		var next_angle := TAU * float(index + 1) / float(CHECKPOINT_COUNT)
		var next_center := Vector3(RADIUS_X * sin(next_angle), 0.0, RADIUS_Z * cos(next_angle))
		var tangent := (next_center - center).normalized()
		var gate := Area3D.new()
		gate.name = "Checkpoint_%02d" % (index + 1)
		gate.position = center + Vector3.UP * 2.0
		gate.rotation.y = atan2(tangent.x, tangent.z)
		gate.collision_layer = 0
		gate.collision_mask = 1
		gate.monitoring = true
		gate.monitorable = false
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(23.0, 4.0, 6.0)
		shape_node.shape = shape
		gate.add_child(shape_node)
		add_child(gate)
		gate.body_entered.connect(_on_checkpoint_entered.bind(index))

func _process(delta: float) -> void:
	if lap_started:
		lap_elapsed += delta

func _on_checkpoint_entered(body: Node3D, index: int) -> void:
	if body != player:
		return
	if index != next_checkpoint:
		return
	if index == 0:
		if not lap_started:
			return
		last_lap = lap_elapsed
		lap_recorded.emit(last_lap)
		completed_laps += 1
		if last_lap < best_lap:
			best_lap = last_lap
		lap_elapsed = 0.0
		status_text = "LAP %02d COMPLETE" % completed_laps
		new_lap_started.emit()
	else:
		status_text = "CHECKPOINT %02d / %02d" % [index + 1, CHECKPOINT_COUNT]
		if not lap_started:
			lap_started = true
			lap_elapsed = 0.0
			new_lap_started.emit()
	next_checkpoint = (index + 1) % CHECKPOINT_COUNT

func _format_time(seconds: float) -> String:
	if is_inf(seconds):
		return "--:--.---"
	var minutes := int(floor(seconds / 60.0))
	var remainder := fmod(seconds, 60.0)
	return "%02d:%06.3f" % [minutes, remainder]

func get_hud_text() -> String:
	return "LAP %02d   TIME %s\nBEST %s   LAST %s\n%s" % [
		completed_laps + 1,
		_format_time(lap_elapsed),
		_format_time(best_lap),
		_format_time(last_lap),
		status_text
	]
