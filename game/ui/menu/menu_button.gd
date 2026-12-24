extends Button
## One keyboard / pointer focus state for the main menu's actions.

enum Glyph { PLAY, PARTY, SETTINGS, DOWNLOAD, EXIT, BACK, RECONNECT }

const DISPLAY := preload("res://ui/menu/BarlowSemiCondensed-ExtraBoldItalic.ttf")
const INK := Color("#100b29")
const GOLD := Color("#ffda38")
const AQUA := Color("#53f4ef")
const PAPER := Color("#fcfbff")

@export var glyph: Glyph
@export var prominent := false

var _highlight := 0.0
var _motion: Tween


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_theme_font_override("font", DISPLAY)
	add_theme_font_size_override("font_size", 29 if prominent else 23)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var primary := prominent and glyph == Glyph.PLAY
	var fill := GOLD if primary else Color("#25204b")
	var edge := Color("#ff9228") if primary else Color("#7267b0")
	var hover := Color("#ffea69") if primary else Color("#363463")
	var text_color := INK if primary else PAPER
	if not prominent:
		fill = Color.TRANSPARENT
		edge = Color.TRANSPARENT
		hover = Color("#6860c536")
	add_theme_stylebox_override("normal", _surface(fill, edge))
	add_theme_stylebox_override("hover", _surface(hover, GOLD if primary else AQUA))
	add_theme_stylebox_override("pressed", _surface(hover.darkened(0.15), edge, true))
	add_theme_stylebox_override("disabled", _surface(Color("#24203b99"), Color("#393154")))
	add_theme_color_override("font_color", text_color)
	add_theme_color_override("font_hover_color", INK if primary else AQUA)
	add_theme_color_override("font_pressed_color", text_color)
	add_theme_color_override("font_focus_color", text_color if prominent else AQUA)
	add_theme_color_override("font_disabled_color", Color("#968caf"))
	mouse_entered.connect(_focus_pointer)
	focus_entered.connect(_animate.bind(1.0))
	focus_exited.connect(_animate.bind(0.0))


func _surface(fill: Color, edge: Color, pressed := false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.skew = Vector2(0.16, 0)
	box.set_corner_radius_all(6)
	box.content_margin_left = 66 if prominent else 56
	box.content_margin_right = 44
	box.content_margin_top = 0
	box.content_margin_bottom = 0
	if prominent:
		box.border_color = edge
		box.set_border_width_all(2)
		if not pressed:
			box.border_width_bottom = 5
			box.shadow_color = Color("#07041ab0")
			box.shadow_size = 2
			box.shadow_offset = Vector2(0, 4)
	return box


func _focus_pointer() -> void:
	if not disabled and is_visible_in_tree():
		grab_focus()


func _animate(target: float) -> void:
	if _motion:
		_motion.kill()
	_motion = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_motion.tween_method(_set_highlight, _highlight, target, 0.13)


func _set_highlight(amount: float) -> void:
	_highlight = amount
	queue_redraw()


func _draw() -> void:
	var active := 0.0 if disabled else _highlight
	var color := (INK if glyph == Glyph.PLAY else AQUA) if prominent else Color("#c6bdf2").lerp(AQUA, active)
	if disabled:
		color = Color("#968caf")
	var mid := size.y * 0.5 - (1.5 if prominent else 0.0)
	var origin := Vector2(34 if prominent else 26, mid)
	draw_set_transform(origin)
	match glyph:
		Glyph.PLAY:
			draw_colored_polygon(PackedVector2Array([Vector2(-8, -12), Vector2(12, 0), Vector2(-8, 12)]), color)
		Glyph.PARTY:
			_person(Vector2(7, 0), 0.82, color.darkened(0.23))
			_person(Vector2(-4, 0), 1.0, color)
		Glyph.SETTINGS:
			for tooth in 8:
				draw_set_transform(origin, tooth * PI / 4)
				draw_rect(Rect2(-2.1, -11, 4.2, 4), color)
			draw_arc(Vector2.ZERO, 6.5, 0, TAU, 36, color, 4.4, true)
		Glyph.DOWNLOAD:
			draw_line(Vector2(0, -10), Vector2(0, 3), color, 3, true)
			_stroke([Vector2(-6, -2), Vector2(0, 4), Vector2(6, -2)], color)
			_stroke([Vector2(-9, 4), Vector2(-9, 9), Vector2(9, 9), Vector2(9, 4)], color)
		Glyph.EXIT:
			draw_arc(Vector2(0, 1), 8.5, -PI * 0.31, PI * 1.31, 36, color, 3, true)
			draw_line(Vector2(0, -11), Vector2(0, 1), color, 3, true)
		Glyph.BACK:
			draw_line(Vector2(-9, 0), Vector2(10, 0), color, 3, true)
			_stroke([Vector2(-1, -8), Vector2(-9, 0), Vector2(-1, 8)], color)
		Glyph.RECONNECT:
			draw_arc(Vector2.ZERO, 9, -PI * 0.25, PI * 1.5, 40, color, 3, true)
			_stroke([Vector2(0, -4), Vector2(7, -7), Vector2(7, -13)], color)
	if prominent:
		draw_set_transform(Vector2(size.x - 34 + active * 5, mid))
		_stroke([Vector2(-10, -7), Vector2(-3, 0), Vector2(-10, 7)], Color(color, 0.55))
		_stroke([Vector2(-1, -7), Vector2(6, 0), Vector2(-1, 7)], color)
	if active > 0.0:
		draw_set_transform(Vector2(-27 + 6 * active, mid))
		draw_colored_polygon(PackedVector2Array([Vector2(-6, -7), Vector2(5, 0), Vector2(-6, 7)]), Color(GOLD, active))


func _person(center: Vector2, factor: float, color: Color) -> void:
	draw_circle(center + Vector2(0, -5) * factor, 5.0 * factor, color, true, -1, true)
	draw_arc(center + Vector2(0, 9) * factor, 5.0 * factor, PI, TAU, 24, color, 7 * factor, true)


func _stroke(points: PackedVector2Array, color: Color) -> void:
	draw_polyline(points, color, 3, true)
