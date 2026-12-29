extends Control
## Windowed uses the client size. Both fullscreen modes keep the UI native
## and scale only the 3D viewport, preserving the monitor's aspect ratio.

signal pending_changed(value: bool)
signal confirmed

const UI := preload("res://ui/match_theme.gd")
const MODES := [Window.MODE_WINDOWED, Window.MODE_EXCLUSIVE_FULLSCREEN, Window.MODE_FULLSCREEN]
const NAMES := ["Windowed", "Fullscreen", "Windowed fullscreen"]
const CONFIRM_SECONDS := 15
const HEIGHTS := [540, 648, 720, 768, 900, 1080, 1200, 1440, 1600, 2160, 2880, 4320]

var modes := OptionButton.new()
var resolutions := OptionButton.new()
var apply_button: Button
var keep_button: Button
var revert_button: Button
var help: Label
var pending := false
var _previous: Dictionary
var _deadline: int
var _last_second := -1
var _headless := false
var _saved: Dictionary = {}


func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"
	set_process(false)
	UI.label(self, Rect2(0,0,310,36), "DISPLAY", 24, UI.AQUA, true)
	UI.label(self, Rect2(0,49,310,23), "Window mode", 17, UI.DIM)
	UI.label(self, Rect2(0,132,310,23), "Resolution", 17, UI.DIM)
	for i in MODES.size():
		modes.add_item(NAMES[i], MODES[i])
	for option in [modes, resolutions]:
		UI.style_option(option)
		option.fit_to_longest_item = false
		option.accessibility_name = "Window mode" if option == modes else "Resolution"
		UI.place(self, option, Rect2(0,76 if option == modes else 159,310,42))
	modes.item_selected.connect(func(_index: int): _fill_sizes(_selected_size()))
	resolutions.item_selected.connect(func(_index: int): _refresh())
	help = UI.label(self, Rect2(0,208,310,62), "", 16, UI.DIM)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	apply_button = UI.button(self, Rect2(0,284,310,46), "APPLY DISPLAY", UI.AQUA)
	keep_button = UI.button(self, Rect2(0,284,150,46), "KEEP", UI.AQUA)
	revert_button = UI.button(self, Rect2(160,284,150,46), "REVERT")
	apply_button.pressed.connect(apply)
	keep_button.pressed.connect(keep)
	revert_button.pressed.connect(revert)
	visibility_changed.connect(_visibility)
	_visibility()


func load_display(config: ConfigFile) -> void:
	var mode = config.get_value("display", "mode", -1)
	var resolution = config.get_value("display", "resolution", Vector2i.ZERO)
	if mode not in MODES or not resolution is Vector2i or _headless:
		return
	if resolution not in _options(mode):
		return
	_saved = {"mode": mode, "size": resolution}
	# Launch overrides take precedence for development captures.
	if "--resolution" not in OS.get_cmdline_args() and "--windowed" not in OS.get_cmdline_args():
		_set_display(mode, resolution)


func store_display(config: ConfigFile) -> void:
	if not _saved.is_empty():
		config.set_value("display", "mode", _saved.mode)
		config.set_value("display", "resolution", _saved.size)


func _visibility() -> void:
	if not is_visible_in_tree():
		if pending:
			revert()
		return
	var current := _snapshot()
	modes.select(MODES.find(current.mode))
	_fill_sizes(current.size)


func _screen() -> Vector2i:
	return Vector2i(1920,1080) if _headless else DisplayServer.screen_get_size(get_window().current_screen)


func _options(mode: int) -> Array[Vector2i]:
	var bounds := _screen()
	var items: Array[Vector2i] = []
	var windowed := mode == Window.MODE_WINDOWED
	for height in HEIGHTS:
		var width := roundi(float(height) * (16. / 9. if windowed else float(bounds.x) / bounds.y))
		if windowed and height == 768:
			width = 1366
		if not windowed and height < .25 * bounds.y:
			continue
		if height <= bounds.y and width <= bounds.x:
			items.append(Vector2i(width, height))
	if bounds not in items:
		items.append(bounds)
	return items


func _fill_sizes(target: Vector2i) -> void:
	resolutions.clear()
	var list := _options(modes.get_selected_id())
	var selected := 0
	for i in list.size():
		var dims := list[i]
		var label := "%d × %d" % [dims.x,dims.y]
		if dims == _screen():
			label += "    Native"
		resolutions.add_item(label)
		resolutions.set_item_metadata(i, dims)
		if dims.distance_squared_to(target) < list[selected].distance_squared_to(target):
			selected = i
	resolutions.select(selected)
	_refresh()


func _selected_size() -> Vector2i:
	return resolutions.get_item_metadata(resolutions.selected)


func _snapshot() -> Dictionary:
	var window := get_window()
	var mode: int = window.mode if window.mode in MODES else Window.MODE_WINDOWED
	var resolution := window.size
	if mode != Window.MODE_WINDOWED:
		resolution = Vector2i((Vector2(_screen()) * window.scaling_3d_scale).round())
	return {"mode": mode, "size": resolution, "position": window.position,
		"maximized": window.mode == Window.MODE_MAXIMIZED}


func _set_display(mode: int, resolution: Vector2i) -> void:
	if _headless:
		return
	var window := get_window()
	var screen := window.current_screen
	if mode == Window.MODE_WINDOWED:
		window.mode = Window.MODE_WINDOWED
		_render_scale(window,1.)
		window.size = resolution
		var work := DisplayServer.screen_get_usable_rect(screen)
		var top := window.position - window.get_position_with_decorations()
		window.position = (work.get_center() - resolution / 2).max(work.position + top)
	else:
		window.mode = mode as Window.Mode
		_render_scale(window,clampf(float(resolution.y)/_screen().y,.25,1.))


func _render_scale(window: Window, factor: float) -> void:
	# When the player requests a smaller fullscreen render, spatial FSR keeps
	# edges crisp without borrowing samples from the previous frame. At native
	# size the 3D view passes through untouched. UI always runs at window size.
	window.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if factor < 1. else Viewport.SCALING_3D_MODE_BILINEAR
	window.scaling_3d_scale = factor


func _refresh() -> void:
	modes.disabled = pending
	resolutions.disabled = pending
	keep_button.visible = pending
	revert_button.visible = pending
	apply_button.visible = not pending
	if pending:
		return
	var now := _snapshot()
	var mode := modes.get_selected_id()
	apply_button.disabled = _headless or (mode == now.mode and _selected_size() == now.size and not now.maximized)
	match mode:
		Window.MODE_WINDOWED:
			help.text = "Resolution sets the size of the game window."
		Window.MODE_FULLSCREEN:
			help.text = "Borderless. Select Native for the sharpest 3D view."
		Window.MODE_EXCLUSIVE_FULLSCREEN:
			help.text = "Exclusive fullscreen. Select Native for the sharpest 3D view."


func apply() -> void:
	if pending or apply_button.disabled:
		return
	_previous = _snapshot()
	pending = true
	_deadline = Time.get_ticks_msec() + CONFIRM_SECONDS * 1000
	_last_second = -1
	_refresh()
	pending_changed.emit(true)
	_set_display(modes.get_selected_id(), _selected_size())
	_process(0.)
	set_process(true)
	keep_button.grab_focus()


func _process(_delta: float) -> void:
	var left := ceili((_deadline - Time.get_ticks_msec()) / 1000.)
	if left <= 0:
		revert()
	elif left != _last_second:
		_last_second = left
		help.text = "Keep these settings? Reverting in %d s." % left


func keep() -> void:
	if not pending:
		return
	_saved = {"mode": modes.get_selected_id(), "size": _selected_size()}
	confirmed.emit()
	_finish()


func revert() -> void:
	if not pending:
		return
	_set_display(_previous.mode, _previous.size)
	if _previous.mode == Window.MODE_WINDOWED:
		get_window().position = _previous.position
		if _previous.maximized:
			get_window().mode = Window.MODE_MAXIMIZED
	_finish()


func _finish() -> void:
	pending = false
	set_process(false)
	pending_changed.emit(false)
	if is_visible_in_tree():
		_visibility()
		modes.grab_focus()
