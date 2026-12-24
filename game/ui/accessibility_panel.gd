extends PanelContainer

signal preferences_changed(sensitivity: float, reduced_shake: bool)
signal caption_enabled_changed(enabled: bool)

const DEFAULT_SENSITIVITY := 0.0025
const AUDIO_BUSES := [&"Music", &"Effects", &"Voice"]
const DISPLAY := preload("res://ui/menu/BarlowSemiCondensed-ExtraBoldItalic.ttf")
const BODY := preload("res://ui/menu/BarlowSemiCondensed-SemiBold.ttf")
const AQUA := Color("#58efe4")
var config_path := "user://accessibility.cfg"

var sensitivity := DEFAULT_SENSITIVITY
var reduced_shake := false
var captions_enabled := true
var volume: Dictionary[StringName, float] = {&"Music": 1.0, &"Effects": 1.0, &"Voice": 1.0}


func _ready() -> void:
	load_preferences()
	theme = Theme.new()
	theme.default_font = BODY
	theme.default_font_size = 18
	add_theme_stylebox_override("panel", _box(Color("#17122cf7"), 12))
	var margin := MarginContainer.new()
	for edge in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 17)
	add_child(margin)
	var column := VBoxContainer.new()
	margin.add_child(column)
	var title := Label.new()
	title.text = "SETTINGS"
	title.add_theme_font_override("font", DISPLAY)
	title.add_theme_font_size_override("font_size", 31)
	column.add_child(title)
	var first := _toggle(column, "Captions", captions_enabled, set_captions)
	visibility_changed.connect(func():
		if is_visible_in_tree():
			first.grab_focus())
	_toggle(column, "Reduced camera shake", reduced_shake, set_reduced_shake)
	_slider(column, "Mouse sensitivity", 0.25, 4.0, 0.05, sensitivity / DEFAULT_SENSITIVITY,
			func(value: float): set_sensitivity(value * DEFAULT_SENSITIVITY))
	for bus in AUDIO_BUSES:
		_slider(column, str(bus) + " volume", 0.0, 1.0, 0.01, volume[bus], set_volume.bind(bus))
	var done := Button.new()
	done.text = "DONE"
	done.custom_minimum_size.y = 40
	done.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	done.add_theme_font_override("font", DISPLAY)
	done.add_theme_font_size_override("font_size", 22)
	for state in ["normal", "hover", "pressed"]:
		done.add_theme_stylebox_override(state, _box(Color("#ffda38") if state == "normal" else AQUA, 6))
	for state in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
		done.add_theme_color_override(state, Color("#160e27"))
	done.pressed.connect(hide)
	column.add_child(done)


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


func set_captions(value: bool) -> void:
	captions_enabled = value
	caption_enabled_changed.emit(value)
	_save()


func set_reduced_shake(value: bool) -> void:
	reduced_shake = value
	preferences_changed.emit(sensitivity, reduced_shake)
	_save()


func set_sensitivity(value: float) -> void:
	sensitivity = clampf(value, DEFAULT_SENSITIVITY * 0.25, DEFAULT_SENSITIVITY * 4.0)
	preferences_changed.emit(sensitivity, reduced_shake)
	_save()


func set_volume(value: float, bus: StringName) -> void:
	if bus not in AUDIO_BUSES:
		return
	volume[bus] = clampf(value, 0.0, 1.0)
	_apply_bus(bus)
	_save()


func _apply_bus(bus: StringName) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		AudioServer.add_bus()
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus)
	AudioServer.set_bus_mute(index, volume[bus] == 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume[bus], 0.0001)))


func load_preferences() -> void:
	var config := ConfigFile.new()
	config.load(config_path)
	captions_enabled = bool(config.get_value("accessibility", "captions", true))
	reduced_shake = bool(config.get_value("accessibility", "reduced_shake", false))
	sensitivity = clampf(float(config.get_value("accessibility", "sensitivity", DEFAULT_SENSITIVITY)),
			DEFAULT_SENSITIVITY * 0.25, DEFAULT_SENSITIVITY * 4.0)
	for bus in AUDIO_BUSES:
		volume[bus] = clampf(float(config.get_value("volume", bus, 1.0)), 0.0, 1.0)
		_apply_bus(bus)


func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("accessibility", "captions", captions_enabled)
	config.set_value("accessibility", "reduced_shake", reduced_shake)
	config.set_value("accessibility", "sensitivity", sensitivity)
	for bus in AUDIO_BUSES:
		config.set_value("volume", bus, volume[bus])
	var result := config.save(config_path)
	if result != OK:
		push_warning("Could not save accessibility settings.")
