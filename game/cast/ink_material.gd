extends ShaderMaterial
## The character and their socket-mounted parts use the same Blender swatches.
const IBRAHIM := preload("res://cast/ibrahim_ink.png")
const OMER := preload("res://cast/omar_ink.png")


func _init(kit: StringName, hot := false) -> void:
	shader = preload("res://cast/ink.gdshader")
	set_shader_parameter(&"swatches", OMER if kit == &"omar" else IBRAHIM)
	if kit == &"omar":
		set_shader_parameter(&"badge", preload("res://cast/omar_badge.png"))
	set_shader_parameter(&"hot", hot)
	var stroke := ShaderMaterial.new()
	stroke.shader = preload("res://cast/outline.gdshader")
	next_pass = stroke
