extends Button
## A button keeps native keyboard, gamepad and screen reader support.

const UI := preload("res://ui/match_theme.gd")
const Info := preload("res://ui/roster.gd")
const Symbol := preload("res://ui/symbols.gd")
const FACE := preload("res://ui/ibrahim.png")
const OMER := preload("res://ui/omar.png")
const WEEZLY := preload("res://ui/weezly.png")
const AKEEL := preload("res://ui/akeel.png")
const ADHAM := preload("res://ui/adham.png")
const PORTRAITS := {&"ibrahim": FACE, &"omar": OMER, &"weezly": WEEZLY, &"akeel": AKEEL, &"adham": ADHAM}
const Standin := preload("res://ui/menu/crew_roster.gd")
const Style := preload("res://ui/hud_style.gd")
var code: StringName
var chosen := false
var taken_by := ""
var is_mode := false
var _hot := false
var _art: Control
var _legend: Control
var _fade: GradientTexture2D
var _accent: Color
var _lift: Tween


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
	if not is_mode:
		_build_portrait()


func _hover(active: bool) -> void:
	_hot = active
	if _art and not disabled:
		if _lift:
			_lift.kill()
		_lift = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_lift.tween_property(_art,"position:y",-4. if active else 0.,.15)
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
	tooltip_text = "Taken by " + owner if owner else ""
	if _art:
		_art.modulate = Color("9293a79c") if locked else Color.WHITE
	mouse_default_cursor_shape = Control.CURSOR_ARROW if locked else Control.CURSOR_POINTING_HAND
	queue_redraw()


func _draw() -> void:
	if not is_mode:
		_pick()
		return
	var active := not disabled and (_hot or has_focus())
	var fill := Color("313b73") if active else UI.CARD
	if chosen:
		fill = UI.AQUA
	elif disabled:
		fill = Color("1b1c38")
	var box := Rect2(Vector2.ZERO,size)
	UI.slash(self,Rect2(1,4,size.x,size.y), Color("0b0b20"),6.)
	if active:
		UI.slash(self,box.grow(2.),UI.PAPER,6.)
	UI.slash(self,box,fill,6.)
	_mode()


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


func _build_portrait() -> void:
	_accent = Style.accent(code)
	var crop := Control.new()
	crop.mouse_filter = MOUSE_FILTER_IGNORE
	crop.clip_contents = true
	add_child(crop)
	crop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	crop.offset_left = 2
	crop.offset_top = 2
	crop.offset_right = -2
	crop.offset_bottom = -2
	if code in PORTRAITS:
		var photo := TextureRect.new()
		var atlas := AtlasTexture.new()
		# Frame head and shoulders, with room for the ready check.
		if code in [&"akeel",&"adham"]:
			atlas.atlas = Standin.ADHAM if code == &"adham" else Standin.AKEEL
			var pixels := atlas.atlas.get_size()
			var corner := Vector2(.244,.013) if code == &"adham" else Vector2(.283,.008)
			atlas.region = Rect2(pixels * corner, pixels * Vector2(.44,.44))
		elif code == &"weezly":
			atlas.atlas = preload("res://ui/weezly_poster.png")
			var pixels := atlas.atlas.get_size()
			atlas.region = Rect2(pixels * Vector2(.288,.01), pixels * Vector2(.451,.45))
		else:
			atlas.atlas = UI.CREW
			atlas.region = Rect2(1805,69,715,984) if code == &"omar" else Rect2(390,28,670,922)
		photo.texture = atlas
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.mouse_filter = MOUSE_FILTER_IGNORE
		_art = photo
	else:
		var drawing := Standin.new()
		drawing.portrait = code
		drawing.tint = _accent
		_art = drawing
	crop.add_child(_art)
	_art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_fade = GradientTexture2D.new()
	_fade.width = 2
	_fade.height = 128
	_fade.fill_to = Vector2(0,1)
	_fade.gradient = Gradient.new()
	_fade.gradient.offsets = PackedFloat32Array([0.,.43,.75,1.])
	_fade.gradient.colors = PackedColorArray([Color("11132a00"),Color("11132a5c"),Color("11132af8"),Color("11132a")])
	_legend = Control.new()
	_legend.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_legend)
	_legend.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_legend.draw.connect(_draw_legend)


func _pick() -> void:
	var box := Rect2(Vector2.ZERO,size)
	var active := not disabled and (_hot or has_focus())
	var outline := UI.GOLD if chosen else UI.PAPER if active else Color.TRANSPARENT
	if outline.a > 0.:
		draw_rect(box.grow(2.),outline)
	var ink := UI.PANEL.lerp(_accent,.32 if chosen or active else .15)
	draw_rect(box,ink)
	var halo := Color(_accent,.44 if chosen else .21 if not disabled else .07)
	draw_circle(Vector2(size.x*.5,83),size.x*.44,halo,true,-1.,true)
	# Printed dots fade toward the face.
	for i in 18:
		for j in 9:
			var origin := Vector2(6+i*8+(j%2)*4,7+j*7)
			if origin.x < size.x-3:
				draw_circle(origin,1.6-j*.15,Color(UI.INK,.26))
	_legend.queue_redraw()


func _draw_legend() -> void:
	var c := _legend
	var focus := not disabled and (_hot or has_focus())
	var tint := UI.GOLD if chosen else UI.PAPER if focus else _accent
	var w := size.x
	var h := size.y
	c.draw_texture_rect(_fade,Rect2(0,h*.38,w,h*.62),false)
	if chosen or taken_by:
		var mark := Vector2(w-17,17)
		c.draw_circle(mark,12.,UI.GOLD if chosen else UI.INK,true,-1.,true)
		Symbol.paint(c,&"ready" if chosen else &"lock",mark,15.,UI.INK if chosen else UI.PAPER)
	if disabled:
		c.draw_rect(Rect2(Vector2.ZERO,size),Color("0c0e2655"))
	var title := Info.name_for(code).to_upper()
	var ink := UI.DIM if disabled else UI.GOLD if chosen else UI.PAPER
	UI.text(c,title,w*.5,h-26,23,ink,true,HORIZONTAL_ALIGNMENT_CENTER)
	c.draw_rect(Rect2(0,h-3,w,3),Color(tint,.32 if disabled else .94))
