extends PanelContainer

signal preferences_changed(sensitivity: float, reduced_shake: bool)
signal caption_enabled_changed(enabled: bool)

const DEFAULT_SENSITIVITY := 0.0025
const AUDIO_BUSES := [&"Music", &"Effects", &"Voice"]
var config_path := "user://accessibility.cfg"

var sensitivity := DEFAULT_SENSITIVITY
var reduced_shake := false
var captions_enabled := true
var volume: Dictionary[StringName, float] = {&"Music": 1.0, &"Effects": 1.0, &"Voice": 1.0}


func _ready() -> void:
	load_preferences()
	var margin := MarginContainer.new()
	for edge in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 12)
	add_child(margin)
	var column := VBoxContainer.new()
	margin.add_child(column)
	var title := Label.new()
	title.text = "Accessibility & audio"
	column.add_child(title)
	_toggle(column, "Captions", captions_enabled, set_captions)
	_toggle(column, "Reduced camera shake", reduced_shake, set_reduced_shake)
	_slider(column, "Mouse sensitivity", 0.25, 4.0, 0.05, sensitivity / DEFAULT_SENSITIVITY,
			func(value: float): set_sensitivity(value * DEFAULT_SENSITIVITY))
	for bus in AUDIO_BUSES:
		_slider(column, str(bus) + " volume", 0.0, 1.0, 0.01, volume[bus], set_volume.bind(bus))
	var done := Button.new()
	done.text = "Done"
	done.pressed.connect(hide)
	column.add_child(done)


func _toggle(parent: Control, title: String, enabled: bool, callback: Callable) -> void:
	var control := CheckButton.new()
	control.text = title
	control.button_pressed = enabled
	control.toggled.connect(callback)
	parent.add_child(control)


func _slider(parent: Control, title: String, low: float, high: float, step: float,
		initial: float, callback: Callable) -> void:
	var label := Label.new()
	label.text = title
	parent.add_child(label)
	var slider := HSlider.new()
	slider.accessibility_name = title
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = initial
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
