extends Control
## The menu scales independently so changing the window never scales the match HUD.

const UI := preload("res://ui/match_theme.gd")
const HARBOR := preload("res://ui/port_noor.jpg")
const SettingsPanel := preload("res://ui/accessibility_panel.gd")

@onready var reconnect: Button = %Reconnect
@onready var _artwork: TextureRect = $Artwork
@onready var _stage: Control = $Stage
@onready var _pages: VBoxContainer = $Stage/Pages
@onready var _home: VBoxContainer = $Stage/Pages/Home
@onready var _join_form: VBoxContainer = $Stage/Pages/JoinForm
@onready var _notice: Label = $Stage/Pages/Notice
@onready var _controls: VBoxContainer = $Stage/Pages/Controls
@onready var _guide: Button = $Stage/Guide

var _crew := preload("res://ui/menu/crew_roster.gd").new()
var _second := TextureRect.new()
var _settings: SettingsPanel


func _ready() -> void:
	$Ink.material.set_shader_parameter("harbor", HARBOR)
	$Ink.mouse_filter = MOUSE_FILTER_IGNORE
	UI.cover(self, Rect2(), true, _second)
	move_child(_second, _artwork.get_index())
	UI.cover(self, Rect2(), false, _artwork)
	add_child(_crew)
	move_child(_crew, _second.get_index())
	$Stage/Logo.mouse_filter = MOUSE_FILTER_IGNORE
	$Stage/Logo.self_modulate = Color.WHITE
	_guide.add_theme_color_override("font_color", UI.PAPER)
	_guide.get_node("Keycap").add_theme_stylebox_override("normal", UI.surface(UI.CARD,UI.LIGHT,3))
	resized.connect(_layout)
	_layout()
	%OpenJoin.pressed.connect(show_join)
	%Back.pressed.connect(_back)
	%Address.text_changed.connect(func(_text: String): %ConnectError.hide())
	%Quit.pressed.connect(get_tree().quit)
	%Updates.busy_changed.connect(_set_busy)
	_guide.pressed.connect(_show_controls)
	%CloseControls.pressed.connect(_close_controls)
	_setup_guide()


func bind_settings(panel: SettingsPanel) -> void:
	_settings = panel
	%MenuSettings.pressed.connect(_open_settings)
	_settings.preferences_changed.connect(_motion_preference)
	_motion_preference(_settings.sensitivity, _settings.reduced_shake)
	if not _settings.reduced_shake:
		var logo := $Stage/Logo as TextureRect
		logo.pivot_offset = logo.size * 0.5
		var intro := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		intro.tween_property(logo, "scale", Vector2.ONE, 0.32).from(Vector2.ONE * 0.88)


func _motion_preference(_sensitivity: float, reduced: bool) -> void:
	$Ink.material.set_shader_parameter("drift", 0.0 if reduced else 0.035)


func _layout() -> void:
	var factor := maxf(.01,minf(size.y / 720., size.x / 1280.))
	var origin := (size - Vector2(1280,720)*factor)*.5
	var drop := minf(origin.y, 84.*factor)
	_crew.position = origin + Vector2.DOWN*drop
	_crew.size = Vector2(1280,720)
	_crew.scale = Vector2.ONE*factor
	_second.position = origin + Vector2(712,205)*factor + Vector2.DOWN*drop
	_second.size = Vector2(583,700)*factor
	_artwork.position = origin + Vector2(315,193)*factor + Vector2.DOWN*drop
	_artwork.size = Vector2(720,864)*factor
	_stage.position = (origin + Vector2(68,32)*factor).round()
	_stage.scale = Vector2.ONE * factor
	$Stage/Logo.position = Vector2(-24,0)
	$Stage/Logo.size = Vector2(416,147)
	_pages.position = Vector2(5,187)
	_pages.size = Vector2(338,0)
	_guide.position = Vector2(8,614)
	$Ink.material.set_shader_parameter("seam", 483.)
	queue_redraw()


func show_home() -> void:
	show()
	_pages.show()
	_home.show()
	_controls.hide()
	_join_form.hide()
	%Cancel.hide()
	%ConnectError.hide()
	%Updates.get_node("Message").hide()
	_notice.hide()
	_guide.show()
	%Host.grab_focus()


func show_join() -> void:
	_home.hide()
	_guide.hide()
	_notice.hide()
	_join_form.show()
	%Address.grab_focus()
	%Address.select_all()


func _back() -> void:
	show_home()
	%OpenJoin.grab_focus()


func show_connecting(message: String, queued := false) -> void:
	_home.hide()
	_guide.hide()
	_join_form.hide()
	show_notice(message)
	%Cancel.text = "LEAVE QUEUE" if queued else "CANCEL"
	%Cancel.show()
	%Cancel.grab_focus()


func show_notice(message: String) -> void:
	_notice.text = message
	_notice.visible = message != "Offline" and not message.is_empty()
	_guide.visible = _home.visible and not _notice.visible


func _set_busy(busy: bool) -> void:
	for action in [%Host, %OpenJoin, %Join, %MenuSettings, %Reconnect]:
		action.disabled = busy
	%Address.editable = not busy
	%ConnectError.hide()
	_notice.hide()
	_guide.visible = not busy


func _open_settings() -> void:
	_settings.show()


func _setup_guide() -> void:
	var bindings := {
		"Run": "W A S D", "Walk / Sprint": "Alt / Shift", "Slide": "Ctrl while running",
		"Jump / Movement skill": "Space / C",
		"Fire / Aim, fan or charge": "Left / Right click", "Reload": "R or empty", "Melee": "F",
		"Skill / Ultimate": "E / V", "Swap shoulder": "Q", "Scoreboard / Menu": "Hold Tab / Esc", "Practice target": "T",
	}
	for action in bindings:
		var label := Label.new()
		label.text = action
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var key := Label.new()
		key.text = bindings[action]
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		key.add_theme_color_override("font_color", UI.AQUA)
		%Keys.add_child(label)
		%Keys.add_child(key)


func _show_controls() -> void:
	_home.hide()
	_guide.hide()
	_controls.show()
	%CloseControls.grab_focus()


func _close_controls() -> void:
	show_home()
	_guide.grab_focus()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1 and not _settings.visible:
		if _controls.visible:
			_close_controls()
		elif _guide.visible:
			_show_controls()
		get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if _settings.visible:
		_settings.hide()
	elif _controls.visible:
		_close_controls()
	elif _join_form.visible:
		_back()
	elif %Cancel.visible:
		%Cancel.pressed.emit()
	else:
		return
	get_viewport().set_input_as_handled()
