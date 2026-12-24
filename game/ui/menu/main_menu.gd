extends Control
## The menu scales independently so changing the window never scales the match HUD.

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

var _settings: SettingsPanel


func _ready() -> void:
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
	_settings.visibility_changed.connect(_settings_visibility)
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
	var factor := minf(size.y / 720.0, size.x / 1130.0)
	# Keep the entire group visible, with the FJ running off the lower right edge.
	var art_size := _artwork.texture.get_size()
	_artwork.size = (art_size * minf(size.y * 0.95 / art_size.y, size.x * 0.61 / art_size.x)).round()
	_artwork.position = size - _artwork.size
	var margin := 82 * factor + maxf(0, size.x - 1280 * factor) * 0.42
	_stage.position = Vector2(margin, (size.y - 600 * factor) / 2).round()
	_stage.scale = Vector2.ONE * factor
	$Stage/Logo.size.x = minf(466, (_artwork.position.x - margin) / maxf(factor, 0.01) + 46)
	$Ink.material.set_shader_parameter("seam", (margin + 360 * factor + _artwork.position.x) / 2.0)
	if is_visible_in_tree() and _settings and _settings.visible:
		_place_settings()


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
	_pages.hide()
	_guide.hide()
	_settings.show()


func _settings_visibility() -> void:
	if not is_visible_in_tree():
		return
	if _settings.visible:
		_place_settings()
	elif not _pages.visible:
		_pages.show()
		_guide.visible = not _notice.visible
		%MenuSettings.grab_focus()


func _place_settings() -> void:
	_settings.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_settings.position = _stage.position + _pages.position * _stage.scale
	_settings.scale = _stage.scale
	_settings.size = Vector2(336, 0)


func _setup_guide() -> void:
	var bindings := {
		"Move": "W A S D", "Jump": "Space", "Dash": "Shift",
		"Fire / Aim": "Left / Right click", "Reload": "R", "Shove": "F",
		"Character skill": "E", "Swap shoulder": "Q", "Scoreboard": "Tab", "Release mouse": "Esc",
	}
	for action in bindings:
		var label := Label.new()
		label.text = action
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var key := Label.new()
		key.text = bindings[action]
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		key.add_theme_color_override("font_color", Color("#60fff1"))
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
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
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
