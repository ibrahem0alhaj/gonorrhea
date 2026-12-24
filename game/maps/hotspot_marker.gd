extends Area3D

const STATES := ["الشبكة متاحة", "الشبكة مع الأزرق", "الشبكة مع البرتقالي", "صراع على الشبكة"]

const COLORS := [Color("ffcd32"), Color("22bdff"), Color("ff5629"), Color("f457ce")]
var ink := StandardMaterial3D.new()


func _ready() -> void:
	var zone_shape: CylinderShape3D = $Collider.shape
	var radius := zone_shape.radius
	var ring := TorusMesh.new()
	ring.inner_radius = radius - 0.13
	ring.outer_radius = radius + 0.13
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = COLORS[0]
	ring.material = ink
	var boundary := MeshInstance3D.new()
	boundary.mesh = ring
	boundary.position.y = 0.09
	boundary.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(boundary)


func set_objective_state(mask: int, contested_seconds: float) -> void:
	var label: Label3D = $ObjectiveLabel
	var state := clampi(mask, 0, 3)
	ink.albedo_color = COLORS[state]
	label.text = STATES[state]
	if mask == 3:
		label.text += " • " + TextServerManager.get_primary_interface().format_number("%.1f" % contested_seconds, "ar") + " ث"
