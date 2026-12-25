extends Node3D
## A fixed, private 3D ping. It never reads the target's live position.
const Mix := preload("res://fx/game_mix.gd")
const SONAR := preload("res://fx/ibrahim/ping.wav")


func show_snapshot(world_position: Vector3) -> void:
	var marker := Node3D.new()
	add_child(marker)
	marker.global_position = world_position + Vector3.UP * .07
	var sound := AudioStreamPlayer3D.new()
	sound.stream = SONAR
	sound.bus = &"Effects"
	# Team-only marker already has a gameplay range. Keep it audible from any teammate.
	Mix.position_voice(sound, 0., false)
	sound.volume_db = -6.
	marker.add_child(sound)
	sound.position.y = 1.
	sound.play()
	for i in 2:
		var mesh := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = .42
		ring.outer_radius = .46
		ring.rings = 36
		ring.ring_segments = 5
		mesh.mesh = ring
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.no_depth_test = true
		material.render_priority = 6
		material.albedo_color = Color("#5df4ed")
		mesh.material_override = material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marker.add_child(mesh)
		var ring_tween := mesh.create_tween().set_parallel()
		ring_tween.tween_property(material, "albedo_color:a", 0., .72).set_delay(.2)
		ring_tween.tween_property(mesh, "scale", Vector3.ONE * (1.6 + i * 1.7), 1.)
	var label := Sprite3D.new()
	label.texture = preload("res://ui/icons/radar.svg")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.position.y = 2.46
	label.pixel_size = .00038
	label.modulate = Color("#70fff3")
	marker.add_child(label)
	var tween := marker.create_tween()
	tween.tween_interval(.55)
	tween.tween_property(label, "modulate:a", 0., .45)
	tween.tween_callback(marker.queue_free)
