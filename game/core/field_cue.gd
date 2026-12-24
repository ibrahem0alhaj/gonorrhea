extends Node3D
## Temporary visual tells for B4 events. These have no gameplay collision.

const LABELS := {
	&"bajunaid": "Taped Burst",
	&"adham": "Ayran spill",
	&"osama": "Glitter decoy",
	&"abdulaziz": "Voice note",
}


func show_event(event: GameEvent) -> void:
	var phase: StringName = event.value.phase
	var kit: StringName = event.value.kit
	global_position = event.value.position + Vector3.UP * 0.08
	var duration: float = event.value.get("duration", 0.35)
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 48
	label.outline_size = 10
	label.pixel_size = 0.007
	label.position.y = 0.6
	label.text = LABELS[kit]
	match phase:
		&"windup": label.text += " · Incoming"
		&"pulse": label.text += " · Pulse"
		&"burst": label.text += " · Burst"
		&"land": label.text = "Glitter blink"
	add_child(label)

	var ring := TorusMesh.new()
	var radius: float = event.value.get("radius", 0.55)
	if phase == &"pulse":
		radius *= 0.92
	ring.inner_radius = radius - 0.06
	ring.outer_radius = radius + 0.06
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color.WHITE if kit == &"adham" else Color("#ffe169")
	ring.material = ink
	var marker := MeshInstance3D.new()
	marker.mesh = ring
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)
	var lifetime := create_tween()
	lifetime.tween_interval(duration)
	lifetime.tween_callback(queue_free)
