extends Button
## A button keeps native keyboard, gamepad and screen reader support.

const UI := preload("res://ui/match_theme.gd")
const Info := preload("res://ui/roster.gd")
const Symbol := preload("res://ui/symbols.gd")
const FACE := preload("res://ui/ibrahim.png")
const OMER := preload("res://ui/omar.png")
var code: StringName
var chosen := false
var taken_by := ""
var is_mode := false
var _hot := false


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var blank := StyleBoxEmpty.new()
	for state in ["normal", "disabled", "hover", "focus", "pressed"]:
		add_theme_stylebox_override(state, blank)
	mouse_entered.connect(_hover.bind(true))
	mouse_exited.connect(_hover.bind(false))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _hover(active: bool) -> void:
	_hot = active
	queue_redraw()


func refresh(selected: bool, locked: bool, owner := "") -> void:
	chosen = selected
	taken_by = owner
	disabled = locked
	accessibility_name = Info.MODES[code][0] if is_mode else Info.name_for(code)
	if chosen:
		accessibility_name += ", selected"
	if owner:
		accessibility_name += ", taken by " + owner
	mouse_default_cursor_shape = Control.CURSOR_ARROW if locked else Control.CURSOR_POINTING_HAND
	queue_redraw()


func _draw() -> void:
	var active := not disabled and (_hot or has_focus())
	var fill := UI.CARD.lightened(.12) if active else UI.CARD
	var border := UI.AQUA if active else UI.EDGE
	if chosen:
		fill = UI.GOLD if not is_mode else Color("#284449")
		border = UI.PAPER if active else (UI.AQUA if is_mode else Color("#ffe778"))
	elif disabled and not is_mode:
		fill = Color("#211d37")
		border = Color("#3a3357")
	var surface := UI.surface(fill, border, 7, 2 if active or chosen else 1)
	surface.border_width_bottom = 3
	draw_style_box(surface, Rect2(Vector2.ZERO, size))
	if is_mode:
		_mode()
	else:
		_pick()


func _mode() -> void:
	var data: Array = Info.MODES[code]
	var mid := size.y * .5
	var accent := UI.AQUA if chosen else UI.DIM
	Symbol.paint(self, code, Vector2(24, mid), 22, accent)
	UI.text(self, data[0].to_upper(), 47, mid, 19, UI.PAPER, true)
	UI.text(self, data[1], 228, mid, 16, accent)
	UI.text(self, data[3], size.x - 43, mid, 16, accent, false, HORIZONTAL_ALIGNMENT_RIGHT)
	if chosen:
		Symbol.paint(self, &"ready", Vector2(size.x - 21, mid), 17, accent)


func _pick() -> void:
	var data: Array = Info.CAST[code]
	var accent: Color = data[3]
	var name_color := UI.INK if chosen else UI.DIM if disabled else UI.PAPER
	var detail_color := Color("#493714") if chosen else UI.DIM
	var portrait := code in [&"ibrahim",&"omar"]
	var x := 66 if portrait else 22
	if portrait:
		draw_texture_rect(FACE if code == &"ibrahim" else OMER, Rect2(6,8,53,53),false,Color("#ffffff99") if disabled else Color.WHITE)
	else:
		draw_style_box(UI.surface(UI.INK if chosen else accent.darkened(.48) if disabled else accent,
				Color.TRANSPARENT, 2), Rect2(10, 16, 4, size.y - 33))
	var y := size.y * (.35 if taken_by else .49)
	UI.text(self,Info.name_for(code).to_upper(),x,y,19 if portrait else 21,name_color,true)
	if taken_by:
		UI.text(self,UI.short_name(taken_by, size.x-x-12,14),x,size.y*.7,14,detail_color)
	if chosen or disabled:
		Symbol.paint(self, &"ready" if chosen else &"lock", Vector2(size.x - 14, 13), 13, name_color)
