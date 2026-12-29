extends Panel

signal preferences_changed(sensitivity: float, reduced_shake: bool)
signal crosshair_changed(mode: int, factor: float)

const DEFAULT_SENSITIVITY := 0.0025
const AUDIO_BUSES := [&"Music", &"Ambience", &"Effects", &"Own steps"]
const UI := preload("res://ui/match_theme.gd")
const DisplayOptions := preload("res://ui/display_options.gd")
const SightMark := preload("res://ui/crosshair.gd")
const SIZE_MIN := .75
const SIZE_MAX := 1.5
var display := DisplayOptions.new()
var done: Button
var config_path := "user://accessibility.cfg"

var sight_options := OptionButton.new()
var sight_size := HSlider.new()
var crosshair: int = SightMark.Style.HERO
var crosshair_size := 1.
var preview_kit: StringName
var _sample := Control.new()
var _primary_sight := SightMark.new()
var _secondary_sight := SightMark.new()
var _size_label: Label
var sensitivity := DEFAULT_SENSITIVITY
var aim_sensitivity := .68
var reduced_shake := false
var volume: Dictionary[StringName, float] = {&"Music": 1.0, &"Ambience": 1.0, &"Effects": 1.0, &"Own steps": 1.0}


func _ready() -> void:
	size = Vector2(768,628)
	theme = Theme.new()
	theme.default_font = UI.BODY
	theme.default_font_size = 18
	theme.set_color("font_color", "Label", UI.PAPER)
	add_theme_stylebox_override("panel", UI.surface(UI.INK, UI.EDGE, 4, 2))
	UI.label(self, Rect2(74,6,322,58), "SETTINGS", 37, UI.PAPER, true)
	UI.panel(self, Rect2(22,77,350,373), UI.PANEL, UI.EDGE)
	var controls := UI.panel(self, Rect2(388,77,358,373), UI.PANEL, UI.EDGE)
	controls.name = "ControlsAudio"
	UI.place(self, display, Rect2(42,92,310,332))
	load_preferences()
	UI.label(controls, Rect2(20,15,310,36), "CONTROLS & AUDIO", 24, UI.AQUA, true)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	UI.place(controls, column, Rect2(19,51,316,310))
	_toggle(column, "Reduced camera shake", reduced_shake, set_reduced_shake)
	_slider(column, "Mouse sensitivity", 0.25, 4.0, 0.05, sensitivity / DEFAULT_SENSITIVITY,
			func(value: float): set_sensitivity(value * DEFAULT_SENSITIVITY))
	_slider(column, "Aim sensitivity", .25, 1., .01, aim_sensitivity, set_aim_sensitivity)
	for bus in AUDIO_BUSES:
		var title := "Own footsteps" if bus == &"Own steps" else str(bus) + " volume"
		_slider(column, title, 0.0, _volume_limit(bus), 0.01, volume[bus], set_volume.bind(bus))
	_build_sights()
	UI.label(self, Rect2(28,554,465,49), "Audio, controls and crosshair save automatically.", 17, UI.DIM)
	done = UI.button(self, Rect2(512,554,234,49), "DONE", UI.GOLD, 23)
	done.pressed.connect(hide)
	display.confirmed.connect(_save)
	display.pending_changed.connect(func(value: bool): done.disabled = value)


func _draw() -> void:
	UI.stripes(self, Vector2(25,24), UI.GOLD)
	UI.slash(self, Rect2(22,63,724,2), UI.EDGE, 1.)
	UI.slash(self, Rect2(22,62,203,4), UI.GOLD, 2.)
	UI.slash(self, Rect2(687,62,59,4), UI.AQUA, 2.)


func _build_sights() -> void:
	var row := UI.panel(self, Rect2(22,465,724,73))
	UI.label(row, Rect2(20,18,132,36), "CROSSHAIR", 24, UI.AQUA, true)
	for title in ["Hero", "Cross", "Dot"]:
		sight_options.add_item(title)
	sight_options.accessibility_name = "Crosshair style"
	sight_options.tooltip_text = "Hero uses the selected character's crosshair."
	UI.style_option(sight_options)
	UI.place(row, sight_options, Rect2(151,15,142,43))
	sight_options.select(crosshair)
	sight_options.item_selected.connect(_select_sight)
	UI.label(row, Rect2(318,17,48,38), "Size", 18)
	_configure_slider(sight_size, "Crosshair size", SIZE_MIN, SIZE_MAX, .05, crosshair_size)
	UI.place(row, sight_size, Rect2(365,21,166,31))
	_size_label = UI.label(row, Rect2(537,17,52,38), "", 18, UI.AQUA, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_size_label.text = "%d%%" % roundi(100. * crosshair_size)
	sight_size.value_changed.connect(_scale_sight)
	_sample.mouse_filter = MOUSE_FILTER_IGNORE
	_sample.add_child(_primary_sight)
	_sample.add_child(_secondary_sight)
	_sample.draw.connect(_draw_sample)
	UI.place(row, _sample, Rect2(602,8,104,57))


func _draw_sample() -> void:
	_sample.draw_rect(Rect2(Vector2.ZERO, _sample.size), UI.INK)
	UI.slash(_sample, Rect2(27,0,77,57), UI.COBALT.darkened(.42), 22.)
	var mid := _sample.size * .5
	_secondary_sight.visible = crosshair == SightMark.Style.HERO and preview_kit == &""
	if _secondary_sight.visible:
		_primary_sight.paint(mid - Vector2(26,0), crosshair, crosshair_size, &"ibrahim", 6.5, UI.PAPER)
		_secondary_sight.paint(mid + Vector2(26,0), crosshair, crosshair_size, &"omar", 6.5, UI.PAPER)
	else:
		_primary_sight.paint(mid, crosshair, crosshair_size, preview_kit, 6.5, UI.PAPER)


func _select_sight(mode: int) -> void:
	crosshair = mode
	_update_sight()


func _scale_sight(factor: float) -> void:
	crosshair_size = factor
	_size_label.text = "%d%%" % roundi(100. * factor)
	_update_sight()


func _update_sight() -> void:
	_sample.queue_redraw()
	crosshair_changed.emit(crosshair, crosshair_size)
	_save()


func _box(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	return box


func _toggle(parent: Control, title: String, enabled: bool, callback: Callable) -> CheckButton:
	var control := CheckButton.new()
	control.text = title
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	control.add_theme_color_override("button_checked_color", UI.AQUA)
	control.add_theme_color_override("button_unchecked_color", UI.DIM)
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
	value_label.add_theme_color_override("font_color", UI.AQUA)
	row.add_child(value_label)
	var display := func(value: float):
		value_label.text = "%.2f×" % value if high > 1.0 else "%d%%" % roundi(value * 100)
	display.call(initial)
	var slider := HSlider.new()
	_configure_slider(slider, title, low, high, step, initial)
	slider.value_changed.connect(display)
	slider.value_changed.connect(callback)
	parent.add_child(slider)


func _configure_slider(slider: HSlider, title: String, low: float, high: float, step: float, initial: float) -> void:
	var track := _box(UI.EDGE, 3)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", _box(UI.AQUA, 3))
	slider.add_theme_stylebox_override("grabber_area_highlight", _box(UI.GOLD, 3))
	slider.accessibility_name = title
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = initial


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
	# Renaming the project moved Godot's Windows profile. Only migrate a
	# real player's first launch, leaving test profiles and existing saves alone.
	if config_path == "user://accessibility.cfg" and not FileAccess.file_exists(config_path):
		var old := OS.get_user_data_dir().get_base_dir().path_join("10 Unread/accessibility.cfg")
		if FileAccess.file_exists(old) and config.load(old) == OK:
			config.save(config_path)
	config.load(config_path)
	display.load_display(config)
	crosshair = clampi(int(config.get_value("accessibility", "crosshair", SightMark.Style.HERO)),
			SightMark.Style.HERO, SightMark.Style.DOT)
	crosshair_size = clampf(float(config.get_value("accessibility", "crosshair_size", 1.)), SIZE_MIN, SIZE_MAX)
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
	config.set_value("accessibility", "crosshair", crosshair)
	config.set_value("accessibility", "crosshair_size", crosshair_size)
	config.set_value("accessibility","aim_sensitivity",aim_sensitivity)
	config.set_value("accessibility", "reduced_shake", reduced_shake)
	config.set_value("accessibility", "sensitivity", sensitivity)
	for bus in AUDIO_BUSES:
		config.set_value("volume", bus, volume[bus])
	var result := config.save(config_path)
	if result != OK:
		push_warning("Could not save accessibility settings.")
