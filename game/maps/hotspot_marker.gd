extends Area3D

const STATES := ["Wi-Fi • Empty", "Wi-Fi • Blue holds", "Wi-Fi • Orange holds", "Wi-Fi • Contested"]


func _ready() -> void:
	var zone_shape: CylinderShape3D = $Collider.shape
	var radius := zone_shape.radius
	var ring := TorusMesh.new()
	ring.inner_radius = radius - 0.13
	ring.outer_radius = radius + 0.13
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.92, 0.60)
	ring.material = material
	var boundary := MeshInstance3D.new()
	boundary.mesh = ring
	boundary.position.y = 0.05
	add_child(boundary)


func set_objective_state(mask: int, contested_seconds: float) -> void:
	var label: Label3D = $ObjectiveLabel
	label.text = STATES[clampi(mask, 0, 3)]
	if mask == 3:
		label.text += " • %.1fs" % contested_seconds
