extends CanvasLayer
## One speaker per local player. Banter never competes with another line or the EMP call.
const CUES := {
	&"accept": [preload("res://fx/ibrahim/accept.wav"), "Who clicked Accept All again?"],
	&"hunt": [preload("res://fx/ibrahim/hunt.wav"), "Let’s see where you’re hiding."],
	&"task": [preload("res://fx/ibrahim/task.wav"), "End task."],
	&"lag": [preload("res://fx/ibrahim/lag.wav"), "It’s the ping, guys. The ping!"],
	&"win": [preload("res://fx/ibrahim/win.wav"), "See? The problem was between the chair and the keyboard."],
	&"outage": [preload("res://fx/ibrahim/outage.wav"), "Guys, I just cut your internet!"],
}
var _voice := AudioStreamPlayer.new()
var _label := Label.new()
var _last := {}
var _quiet_until := 0


func _ready() -> void:
	layer = 2
	_voice.bus = &"Voice"
	_voice.volume_db = -3.
	add_child(_voice)
	add_child(_label)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", preload("res://ui/menu/BarlowSemiCondensed-SemiBold.ttf"))
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#120f27d1")
	bg.set_corner_radius_all(6)
	bg.set_content_margin_all(6)
	_label.add_theme_stylebox_override("normal", bg)
	_label.add_theme_color_override("font_color", Color("#f5fffc"))
	_label.hide()
	_voice.finished.connect(_label.hide)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	var h := get_viewport().get_visible_rect().size.y
	_label.add_theme_font_size_override("font_size", maxi(13, roundi(h / 46.)))
	_label.size = _label.get_combined_minimum_size()
	_label.position = Vector2((get_viewport().get_visible_rect().size.x - _label.size.x) * .5, h * .118)


func say(key: StringName) -> void:
	var now := Time.get_ticks_msec()
	if key != &"outage" and key != &"win":
		if _voice.playing or now < _quiet_until or now < _last.get(key, 0):
			return
	_last[key] = now + 45000
	_quiet_until = now + 8000
	_voice.stream = CUES[key][0]
	_label.text = "  IBRAHIM    " + CUES[key][1] + "  "
	_layout()
	_label.show()
	_voice.play()


func clear() -> void:
	_voice.stop()
	_label.hide()
