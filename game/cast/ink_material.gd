extends ShaderMaterial
## The character and their socket-mounted parts use the same Blender swatches.
const IBRAHIM := preload("res://cast/ibrahim_ink.png")
const AKEEL := preload("res://cast/akeel_ink.png")
const WEEZLY := preload("res://cast/weezly_ink.png")
const OMER := preload("res://cast/omar_ink.png")


func _init(kit: StringName, hot := false) -> void:
	shader = preload("res://cast/ink.gdshader")
	var palette := OMER if kit == &"omar" else WEEZLY if kit == &"weezly" else IBRAHIM
	if kit == &"akeel":
		palette = AKEEL
	elif kit == &"adham":
		palette = preload("res://cast/adham_ink.png")
	set_shader_parameter(&"swatches", palette)
	if kit == &"omar":
		set_shader_parameter(&"badge", preload("res://cast/omar_badge.png"))
	elif kit == &"weezly":
		set_shader_parameter(&"badge", preload("res://cast/weezly_lid.png"))
	set_shader_parameter(&"hot", hot)
	var stroke := ShaderMaterial.new()
	stroke.shader = preload("res://cast/outline.gdshader")
	next_pass = stroke
