extends Node3D
## Instantiate on the owning client's presentation layer. Inputs are approved snapshot
## positions, one call per pulse. This node never queries pawns or schedules a rescan.

func show_snapshot(world_position: Vector3) -> void:
    var marker := MeshInstance3D.new()
    var ring := TorusMesh.new()
    ring.inner_radius = .35
    ring.outer_radius = .43
    marker.mesh = ring
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.albedo_color = Color("#5df4ed")
    marker.material_override = material
    marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(marker)
    marker.global_position = world_position + Vector3.UP * .07
    var label := Label3D.new()
    label.text = "LAST SEEN"
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.position.y = .58
    label.pixel_size = .005
    label.modulate = Color("#5df4ed")
    marker.add_child(label)
    var tween := marker.create_tween()
    tween.tween_interval(.72)
    tween.tween_property(material, "albedo_color:a", 0.0, .28)
    tween.parallel().tween_property(label, "modulate:a", 0.0, .28)
    tween.tween_callback(marker.queue_free)
