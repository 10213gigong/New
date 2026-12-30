extends Node3D
class_name ApexWiperController

const WIPER_COLORS: Array[Color] = [
	Color("#151b23"),
	Color("#d9e4ec"),
	Color("#e14d5a"),
	Color("#40d8ef"),
	Color("#e3b65b")
]

var enabled: bool = false
var sweep_time: float = 0.0
var sweep_speed: float = 2.2
var color_index: int = 0
var pivots: Array[Node3D] = []
var wiper_material: StandardMaterial3D

func build(material: StandardMaterial3D) -> void:
	wiper_material = material
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(side * 0.12, 1.34, -0.75)
		add_child(pivot)
		var blade := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.72, 0.045, 0.055)
		blade.mesh = mesh
		blade.position = Vector3(side * 0.36, 0.0, 0.0)
		blade.material_override = wiper_material
		pivot.add_child(blade)
		var tip := MeshInstance3D.new()
		var tip_mesh := BoxMesh.new()
		tip_mesh.size = Vector3(0.10, 0.065, 0.065)
		tip.mesh = tip_mesh
		tip.position = Vector3(side * 0.72, 0.0, 0.0)
		tip.material_override = wiper_material
		pivot.add_child(tip)
		pivots.append(pivot)

func _process(delta: float) -> void:
	if not enabled:
		for pivot in pivots:
			pivot.rotation.z = lerpf(pivot.rotation.z, 0.0, 1.0 - exp(-delta * 7.0))
		return
	sweep_time += delta * sweep_speed
	var sweep := sin(sweep_time) * 0.78
	if pivots.size() == 2:
		pivots[0].rotation.z = sweep * 0.72
		pivots[1].rotation.z = -sweep * 0.72

func set_enabled(value: bool) -> void:
	enabled = value

func set_speed(value: float) -> void:
	sweep_speed = value

func cycle_color(direction: int) -> String:
	color_index = posmod(color_index + direction, WIPER_COLORS.size())
	if wiper_material != null:
		wiper_material.albedo_color = WIPER_COLORS[color_index]
	return ["Graphite", "Silver", "Red", "Cyan", "Gold"][color_index]
