extends RefCounted
## Shared type, inks and controls for the match screens. Coordinates are at 720p.

const TITLE := preload("res://ui/menu/BarlowSemiCondensed-ExtraBoldItalic.ttf")
const BODY := preload("res://ui/menu/BarlowSemiCondensed-SemiBold.ttf")
const INK := Color("10112a")
const PANEL := Color("1a1b3c")
const CARD := Color("26284e")
const EDGE := Color("464971")
const DIM := Color("bac1de")
const PAPER := Color("fff8e8")
const GOLD := Color("ffdc32")
const AQUA := Color("51f7d1")
const BLUE := Color("51beff")
const ORANGE := Color("ff9054")
const RED := Color("ff5268")
const LIGHT := Color("796cd4")
const COBALT := Color("3950ea")
const BERRY := Color("f23b68")
const CREW := preload("res://ui/menu/crew.png")
const CUTOUT := preload("res://ui/menu/cutout.gdshader")


static func cover(parent: Node, rect: Rect2, heavy: bool, art := TextureRect.new()) -> TextureRect:
	var material := ShaderMaterial.new()
	material.shader = CUTOUT
	material.set_shader_parameter("side", 1. if heavy else 0.)
	art.material = material
	art.texture = CREW
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not art.get_parent():
		parent.add_child(art)
	art.position = rect.position
	art.size = rect.size
	return art


static func slash(canvas: CanvasItem, box: Rect2, tint: Color, lean := 9.) -> void:
	if not box.has_area():
		return
	# A cooldown can start as a subpixel sliver. Never cross its two ends.
	lean = clampf(lean, -box.size.x*.5, box.size.x*.5)
	var p := box.position
	var q := box.end
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(lean,0), Vector2(q.x,p.y),
			q - Vector2(lean,0), Vector2(p.x,q.y)]), tint)


static func stripes(canvas: CanvasItem, at: Vector2, tint: Color, height := 24.) -> void:
	for i in 3:
		slash(canvas, Rect2(at + Vector2(i*10,0), Vector2(6+height*.34,height)),tint,height*.34)


static func star(canvas: CanvasItem, at: Vector2, radius: float, tint: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		var dir := Vector2.UP.rotated(i*PI*.25)
		points.append(at + dir * radius * (.22 if i%2 else 1.))
	canvas.draw_colored_polygon(points, tint)


static func place(parent: Node, child: Control, rect: Rect2) -> void:
	parent.add_child(child)
	child.position = rect.position
	child.size = rect.size


static func fit(stage: Control, bounds: Vector2, design := Vector2(1280, 720)) -> void:
	var factor := maxf(.01, minf(bounds.x / design.x, bounds.y / design.y))
	stage.size = design
	stage.scale = Vector2.ONE * factor
	stage.position = ((bounds - design * factor) * .5).round()


static func surface(fill: Color, edge := Color.TRANSPARENT, radius := 9, weight := 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(mini(radius, 4))
	if edge.a > 0.:
		box.set_border_width_all(weight)
		box.border_color = edge
	return box


static func panel(parent: Node, rect: Rect2, fill := PANEL, edge := EDGE, radius := 10) -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", surface(fill, edge, radius))
	place(parent, p, rect)
	return p


static func label(parent: Node, rect: Rect2, content: String, font_size := 18,
		color := PAPER, headline := false, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", TITLE if headline else BODY)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment = align
	l.clip_text = true
	l.text = content
	place(parent, l, rect)
	return l


static func button(parent: Node, rect: Rect2, title: String, fill := CARD, font_size := 19) -> Button:
	var b := Button.new()
	b.text = title
	style_button(b, fill, font_size)
	place(parent, b, rect)
	return b


static func style_button(b: Button, fill := CARD, font_size := 19) -> void:
	var accent := fill == AQUA or fill == GOLD
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", TITLE)
	b.add_theme_font_size_override("font_size", font_size)
	var normal := surface(fill, fill.darkened(.29) if accent else EDGE, 3)
	var hover := surface(fill.lightened(.13), PAPER if accent else AQUA, 3, 2)
	var focus := surface(Color.TRANSPARENT, PAPER if accent else AQUA, 8, 2)
	var off := surface(Color("252746"), Color("373a5d"), 3)
	for style in [normal, hover, off]:
		style.skew = Vector2(.065,0) if not b is OptionButton else Vector2.ZERO
		style.border_width_bottom = 4 if accent else 2
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", surface(fill.darkened(.12), AQUA if not accent else INK, 3))
	b.add_theme_stylebox_override("disabled", off)
	b.add_theme_stylebox_override("focus", focus)
	for state in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, INK if accent else PAPER)
	b.add_theme_color_override("font_disabled_color", Color("#a09ab9"))


static func style_option(option: OptionButton) -> void:
	style_button(option, CARD, 18)
	option.add_theme_font_override("font", BODY)
	option.add_theme_constant_override("h_separation", 8)
	for state in ["normal", "pressed", "hover", "disabled"]:
		var style := option.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		style.content_margin_left = 12
		style.content_margin_right = 10
		option.add_theme_stylebox_override(state, style)
	var popup := option.get_popup()
	popup.add_theme_font_override("font", BODY)
	popup.add_theme_font_size_override("font_size", 18)
	popup.add_theme_constant_override("v_separation", 10)
	popup.add_theme_stylebox_override("panel", surface(PANEL, LIGHT, 5, 2))
	popup.add_theme_stylebox_override("hover", surface(CARD, AQUA, 4))


## Center a single line vertically within a row. All HUD text shares this baseline.
static func text(c: CanvasItem, title: String, x: float, y: float, px: int,
		color := PAPER, bold := false, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var font := TITLE if bold else BODY
	if align != HORIZONTAL_ALIGNMENT_LEFT:
		var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		x -= width if align == HORIZONTAL_ALIGNMENT_RIGHT else width * .5
	var point := Vector2(x, y + (font.get_ascent(px) - font.get_descent(px)) * .5)
	c.draw_string(font, point.round(), title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


static func short_name(value: String, width: int, px: int) -> String:
	if BODY.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= width:
		return value
	while value.length() > 1 and BODY.get_string_size(value + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		value = value.left(-1)
	return value + "…"


static func team_color(team: int) -> Color:
	return BLUE if team == 0 else ORANGE if team == 1 else AQUA
