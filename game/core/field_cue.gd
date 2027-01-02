extends Node3D
## Temporary visual tells for B4 events. These have no gameplay collision.

const LABELS := {
	&"bajunaid": "Taped Burst",
	&"osama": "Glitter decoy",
	&"abdulaziz": "Voice note",
}


func show_event(event: GameEvent) -> void:
	var phase: StringName = event.value.phase
	var kit: StringName = event.value.kit
	global_position = event.value.position + Vector3.UP * 0.08
	var duration: float = event.value.get("duration", 0.35)
	if kit == &"adham":
		_ayran(event.value.radius, duration)
		return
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
	ink.albedo_color = Color("#ffe169")
	ring.material = ink
	var marker := MeshInstance3D.new()
	marker.mesh = ring
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)
	var lifetime := create_tween()
	lifetime.tween_interval(duration)
	lifetime.tween_callback(queue_free)


# Clip the milk to line of sight at floor height. Sample once at cast time.
func _ayran(radius: float, duration: float) -> void:
	var surface := ImmediateMesh.new()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://fx/ayran.gdshader")
	var patch := MeshInstance3D.new()
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.mesh = surface
	patch.material_override = paint
	add_child(patch)
	var start := global_position + Vector3.UP * .07
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(start,start,GameContract.WORLD_LAYER)
	surface.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := Vector3.ZERO
	for i in 65:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 64.)
		query.from = start
		query.to = start + radius * dir
		var wall := space.intersect_ray(query)
		var edge: Vector3 = wall.position - dir * .015 if wall else query.to
		query.from = edge
		query.to = edge - Vector3.UP * 1.25
		var floor_hit := space.intersect_ray(query)
		var point: Vector3 = floor_hit.position - global_position + Vector3.UP * .029 if floor_hit else edge - start - Vector3.UP * .05
		if i > 0:
			for p: Vector3 in [Vector3.DOWN * .051,previous,point]:
				surface.surface_set_uv(Vector2(p.x,p.z) / (2. * radius) + Vector2.ONE * .5)
				surface.surface_add_vertex(p)
		previous = point
	surface.surface_end()
	paint.set_shader_parameter("fill", .04)
	var lifetime := create_tween()
	lifetime.tween_property(paint,"shader_parameter/fill",1.,.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	lifetime.tween_interval(maxf(0., duration - .63))
	lifetime.tween_property(paint,"shader_parameter/fill",.01,.25)
	lifetime.tween_callback(queue_free)
