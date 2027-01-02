extends ColorRect
## A single antialiased reticle shared by the camera and the settings previews.
enum Style { HERO, CROSS, DOT }
enum Shape { BRACKETS, CROSS, DOT, ARCS, SPLIT_RING, CARDS, SKEWER }
const BRUSH := preload("res://ui/crosshair.gdshader")
const EXTENT := 72.
var _brush := ShaderMaterial.new()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2.ONE * EXTENT
	_brush.shader = BRUSH
	_brush.set_shader_parameter(&"extent", EXTENT)
	material = _brush


func paint(at: Vector2, mode: int, factor: float, kit: StringName, gap: float,
		ink: Color, healing := false) -> void:
	position = at - size * scale * .5
	self_modulate = ink
	var shape := Shape.CROSS
	if mode == Style.DOT:
		shape = Shape.DOT
	elif mode == Style.HERO:
		if kit == &"omar":
			shape = Shape.ARCS
		elif kit == &"weezly":
			shape = Shape.SPLIT_RING
		elif kit == &"akeel":
			shape = Shape.CARDS
		elif kit == &"adham":
			shape = Shape.SKEWER
		elif kit == &"ibrahim":
			shape = Shape.BRACKETS
	_brush.set_shader_parameter(&"shape", shape)
	_brush.set_shader_parameter(&"sight_scale", factor)
	_brush.set_shader_parameter(&"gap", gap)
	_brush.set_shader_parameter(&"healing", healing)


func feedback(blocked: bool, out_of_range: bool, hit_radius: float, tint: Color,
		progress: float, progress_ink: Color, charge := -1.) -> void:
	_brush.set_shader_parameter(&"blocked", blocked)
	_brush.set_shader_parameter(&"out_of_range", out_of_range)
	_brush.set_shader_parameter(&"hit_radius", hit_radius)
	_brush.set_shader_parameter(&"hit_tint", tint)
	_brush.set_shader_parameter(&"progress", progress)
	_brush.set_shader_parameter(&"charge", charge)
	if progress >= 0. or charge >= 0.:
		_brush.set_shader_parameter(&"progress_ink", progress_ink)
