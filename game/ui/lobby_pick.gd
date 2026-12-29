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
	var fill := Color("313b73") if active else UI.CARD
	if chosen:
		fill = UI.AQUA if is_mode else UI.GOLD
	elif disabled:
		fill = Color("1b1c38")
	var box := Rect2(Vector2.ZERO,size)
	UI.slash(self,Rect2(1,4,size.x,size.y), Color("0b0b20"),6.)
	if active:
		UI.slash(self,box.grow(2.),UI.PAPER,6.)
	UI.slash(self,box,fill,6.)
	if is_mode:
		_mode()
	else:
		_pick()


func _mode() -> void:
	var data: Array = Info.MODES[code]
	var mid := size.y * .5
	var fg := UI.INK if chosen else UI.PAPER
	var detail := UI.INK if chosen else UI.DIM
	Symbol.paint(self, code, Vector2(30,mid), 26, UI.INK if chosen else UI.AQUA)
	UI.text(self,data[0].to_upper(),56,mid,20,fg,true)
	UI.text(self,data[1],size.x-149,mid,16,detail)
	UI.text(self,data[3],size.x-55,mid,16,detail,false,HORIZONTAL_ALIGNMENT_RIGHT)
	if chosen:
		Symbol.paint(self,&"ready",Vector2(size.x-27,mid),18,UI.INK)


func _pick() -> void:
	var data: Array = Info.CAST[code]
	var accent: Color = data[3]
	var fg := UI.INK if chosen else UI.DIM if disabled else UI.PAPER
	var detail := Color("56381c") if chosen else UI.DIM
	var photo := code in [&"ibrahim",&"omar"]
	var center := Vector2(40,size.y*.5)
	UI.slash(self,Rect2(0,0,11,size.y),UI.INK if chosen else accent,6.)
	if photo:
		draw_texture_rect(FACE if code == &"ibrahim" else OMER,Rect2(10,7,61,61),false,
				Color("ffffff85") if disabled else Color.WHITE)
	else:
		draw_circle(center,25.,UI.INK if chosen else accent.darkened(.67),true,-1.,true)
		draw_arc(center,25.,-2.7,1.8,42,UI.INK if chosen else accent,1.5,true)
		Symbol.paint(self,code,center,31.,accent)
	UI.text(self,Info.name_for(code).to_upper(),76,28,20,fg,true)
	var hint := UI.short_name(taken_by,104,15) if taken_by else str(data[0])
	UI.text(self,hint,76,50,15,detail)
	if chosen or taken_by:
		Symbol.paint(self,&"ready" if chosen else &"lock",Vector2(size.x-14,12),13,fg)
