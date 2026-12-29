extends MeshInstance3D
## A single transparent full-screen pass following the active game camera.
## Layer 20 is excluded by both the sea and the atrium mirror cameras.
func _ready() -> void:
	if DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_method() != "forward_plus":
		queue_free()
		return
	name = "WorldInk"
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2., 2.)
	mesh = sheet
	layers = 1 << 19
	ignore_occlusion_culling = true
	extra_cull_margin = 64.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://fx/world_ink.gdshader")
	# Opaque geometry and lighting have resolved. Draw before glass, effects and HUD.
	surface.render_priority = -120
	material_override = surface
	_process(0.)


func _process(_delta: float) -> void:
	visible = get_viewport().get_camera_3d() == get_parent()
