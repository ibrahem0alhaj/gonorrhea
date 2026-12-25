extends Panel

signal preferences_changed(sensitivity: float, reduced_shake: bool)

const DEFAULT_SENSITIVITY := 0.0025
const AUDIO_BUSES := [&"Music", &"Ambience", &"Effects", &"Voice", &"Own steps"]
const DISPLAY := preload("res://ui/menu/BarlowSemiCondensed-ExtraBoldItalic.ttf")
const BODY := preload("res://ui/menu/BarlowSemiCondensed-SemiBold.ttf")
const AQUA := Color("#58efe4")
const UI := preload("res://ui/match_theme.gd")
const DisplayOptions := preload("res://ui/display_options.gd")
var display := DisplayOptions.new()
var done: Button
var config_path := "user://accessibility.cfg"

var sensitivity := DEFAULT_SENSITIVITY
var aim_sensitivity := .68
var reduced_shake := false
var volume: Dictionary[StringName, float] = {&"Music": 1.0, &"Ambience": 1.0, &"Effects": 1.0, &"Voice": 1.0, &"Own steps": 1.0}


func _ready() -> void:
	size = Vector2(768,538)
	theme = Theme.new()
	theme.default_font = BODY
	theme.default_font_size = 18
	add_theme_stylebox_override("panel", UI.surface(UI.INK, UI.EDGE, 14, 2))
	UI.label(self, Rect2(28,10,340,58), "SETTINGS", 37, UI.PAPER, true)
	UI.panel(self, Rect2(22,77,350,373), UI.PANEL, UI.EDGE)
	var controls := UI.panel(self, Rect2(388,77,358,373), UI.PANEL, UI.EDGE)
	controls.name = "ControlsAudio"
	UI.place(self, display, Rect2(42,92,310,332))
	load_preferences()
	UI.label(controls, Rect2(20,15,310,36), "CONTROLS & AUDIO", 24, UI.AQUA, true)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	UI.place(controls, column, Rect2(19,51,316,310))
	_toggle(column, "Reduced camera shake", reduced_shake, set_reduced_shake)
	_slider(column, "Mouse sensitivity", 0.25, 4.0, 0.05, sensitivity / DEFAULT_SENSITIVITY,
			func(value: float): set_sensitivity(value * DEFAULT_SENSITIVITY))
	_slider(column, "Aim sensitivity", .25, 1., .01, aim_sensitivity, set_aim_sensitivity)
	for bus in AUDIO_BUSES:
		var title := "Own footsteps" if bus == &"Own steps" else str(bus) + " volume"
		_slider(column, title, 0.0, _volume_limit(bus), 0.01, volume[bus], set_volume.bind(bus))
	UI.label(self, Rect2(29,462,465,49), "Audio and control changes save automatically.", 17, UI.DIM)
	done = UI.button(self, Rect2(512,464,234,49), "DONE", UI.GOLD, 23)
	done.pressed.connect(hide)
	display.confirmed.connect(_save)
	display.pending_changed.connect(func(value: bool): done.disabled = value)


func _box(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	return box


func _toggle(parent: Control, title: String, enabled: bool, callback: Callable) -> CheckButton:
	var control := CheckButton.new()
	control.text = title
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	control.add_theme_color_override("button_checked_color", AQUA)
	control.add_theme_color_override("button_unchecked_color", Color("#9f94bd"))
	control.button_pressed = enabled
	control.toggled.connect(callback)
	parent.add_child(control)
	return control


func _slider(parent: Control, title: String, low: float, high: float, step: float,
		initial: float, callback: Callable) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var value_label := Label.new()
	value_label.add_theme_color_override("font_color", AQUA)
	row.add_child(value_label)
	var display := func(value: float):
		value_label.text = "%.2f×" % value if high > 1.0 else "%d%%" % roundi(value * 100)
	display.call(initial)
	var slider := HSlider.new()
	var track := _box(Color("#464063"), 3)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", _box(AQUA, 3))
	slider.add_theme_stylebox_override("grabber_area_highlight", _box(Color("#ffda38"), 3))
	slider.accessibility_name = title
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = initial
	slider.value_changed.connect(display)
	slider.value_changed.connect(callback)
	parent.add_child(slider)


func set_reduced_shake(value: bool) -> void:
	reduced_shake = value
	preferences_changed.emit(sensitivity, reduced_shake)
	_save()


func set_sensitivity(value: float) -> void:
	sensitivity = clampf(value, DEFAULT_SENSITIVITY * 0.25, DEFAULT_SENSITIVITY * 4.0)
	preferences_changed.emit(sensitivity, reduced_shake)
	_save()


func set_aim_sensitivity(value: float) -> void:
	aim_sensitivity = clampf(value,.25,1.)
	_save()


func _volume_limit(bus: StringName) -> float:
	return 1.5 if bus == &"Own steps" else 1.


func set_volume(value: float, bus: StringName) -> void:
	if bus not in AUDIO_BUSES:
		return
	volume[bus] = clampf(value, 0.0, _volume_limit(bus))
	_apply_bus(bus)
	_save()


func _apply_bus(bus: StringName) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		AudioServer.add_bus()
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus)
	if bus == &"Own steps":
		AudioServer.set_bus_send(index, &"Effects")
	AudioServer.set_bus_mute(index, volume[bus] == 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume[bus], 0.0001)))


func load_preferences() -> void:
	var config := ConfigFile.new()
	config.load(config_path)
	display.load_display(config)
	aim_sensitivity = clampf(float(config.get_value("accessibility","aim_sensitivity",.68)),.25,1.)
	reduced_shake = bool(config.get_value("accessibility", "reduced_shake", false))
	sensitivity = clampf(float(config.get_value("accessibility", "sensitivity", DEFAULT_SENSITIVITY)),
			DEFAULT_SENSITIVITY * 0.25, DEFAULT_SENSITIVITY * 4.0)
	for bus in AUDIO_BUSES:
		# Quay sound previously followed Effects. Carry a saved mute across the upgrade.
		var initial: float = config.get_value("volume", "Effects", 1.) if bus == &"Ambience" else 1.
		volume[bus] = clampf(float(config.get_value("volume", bus, initial)), 0.0, _volume_limit(bus))
		_apply_bus(bus)


func _save() -> void:
	var config := ConfigFile.new()
	config.load(config_path)
	display.store_display(config)
	config.set_value("accessibility","aim_sensitivity",aim_sensitivity)
	config.set_value("accessibility", "reduced_shake", reduced_shake)
	config.set_value("accessibility", "sensitivity", sensitivity)
	for bus in AUDIO_BUSES:
		config.set_value("volume", bus, volume[bus])
	var result := config.save(config_path)
	if result != OK:
		push_warning("Could not save accessibility settings.")
