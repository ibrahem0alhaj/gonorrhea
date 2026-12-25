extends Node
## Bind both the scene controls and later-created cards, menus and sliders.
## Selection signals run before the generic press, so a click has one sound.
signal cue(key: StringName, level: float, cooldown: int)

const Preview := preload("res://ui/ibrahim_preview.gd")

var _shell: Control
var _action_frame := -1
var _last_focus := -1
var _last_focus_time := 0


func bind(shell: Control) -> void:
	_shell = shell
	for item in shell.find_children("*", "Control", true, false):
		_route(item)
	get_tree().node_added.connect(_route)
	var lobby = shell.party_lobby
	lobby.pick_requested.connect(func(_slot, _kit): _action(&"pick"))
	lobby.ready_requested.connect(func(_slot, value): _action(&"ready" if value else &"ui_back"))
	lobby.mode_requested.connect(func(_mode): _action(&"pick"))
	lobby.arena_requested.connect(func(_arena): _action(&"pick"))
	lobby.night_requested.connect(func(_night): _action(&"ui_toggle"))
	lobby.uneven_requested.connect(func(_enabled): _action(&"ui_toggle"))
	lobby.rotation_requested.connect(func(_slot, _enabled): _action(&"ui_toggle"))
	lobby.swap_requested.connect(func(_slot, _other): _action(&"pick"))
	lobby.name_requested.connect(func(_name): _action(&"ui_confirm"))
	lobby.start_requested.connect(_action.bind(&"ui_confirm"))
	shell.host_requested.connect(_action.bind(&"ui_confirm"))
	shell.join_requested.connect(func(_address): _action(&"ui_confirm"))
	shell.reconnect_requested.connect(_action.bind(&"ui_confirm"))
	shell.rematch_requested.connect(_action.bind(&"ui_confirm"))
	shell.resume_requested.connect(_action.bind(&"ui_back"))
	shell.return_requested.connect(_action.bind(&"ui_back"))
	shell.settings.display.confirmed.connect(_action.bind(&"ui_confirm"))
	shell.updates.busy_changed.connect(_update_busy)
	for panel: Control in [shell.settings, shell.menu, shell.connect_panel.find_child("Controls"),
			shell.connect_panel.find_child("JoinForm")]:
		panel.visibility_changed.connect(_panel_changed.bind(panel))
	var error := shell.connect_panel.get_node("%ConnectError") as Control
	error.visibility_changed.connect(func():
		if error.is_visible_in_tree():
			_action(&"ui_error")
	)


func _route(node: Node) -> void:
	if node is Preview and _shell.is_ancestor_of(node):
		_action(&"ui_open")
		node.closed.connect(_action.bind(&"ui_back"))
		return
	if not (node is BaseButton or node is Slider or node is LineEdit) or not _shell.is_ancestor_of(node):
		return
	if node.focus_entered.is_connected(_focus.bind(node)):
		return
	node.focus_entered.connect(_focus.bind(node))
	if node is BaseButton:
		node.mouse_entered.connect(_focus.bind(node))
		node.pressed.connect(_press.bind(node))
		if node is OptionButton:
			node.item_selected.connect(func(_index): _action(&"ui_confirm"))
	elif node is Slider:
		node.value_changed.connect(func(_value): cue.emit(&"ui_slider", -14., 85))


func _focus(control: Control) -> void:
	if not control.is_visible_in_tree() or (control is BaseButton and control.disabled):
		return
	var now := Time.get_ticks_msec()
	if _last_focus == control.get_instance_id() and now - _last_focus_time < 220:
		return
	_last_focus = control.get_instance_id()
	_last_focus_time = now
	if _action_frame != Engine.get_process_frames():
		cue.emit(&"ui_focus", -17., 80)


func _press(button: BaseButton) -> void:
	# In the editor the updater reports unavailability without starting a request.
	if button == _shell.updates.get_node("Update") and not _shell.updates.busy:
		_action(&"ui_error")
		return
	if _action_frame == Engine.get_process_frames():
		return
	if button.toggle_mode:
		_action(&"ui_toggle")
	elif button.name in [&"Back", &"Cancel", &"CloseControls", &"Leave"]:
		_action(&"ui_back")
	else:
		_action(&"ui_press")


func _action(key: StringName) -> void:
	_action_frame = Engine.get_process_frames()
	cue.emit(key, -10., 60)


func _panel_changed(panel: Control) -> void:
	if panel.is_inside_tree() and _shell.is_inside_tree():
		if panel.name == &"JoinForm" and not panel.visible and not _shell.get_node("%Host").is_visible_in_tree():
			return
		_action(&"ui_open" if panel.is_visible_in_tree() else &"ui_back")


func _update_busy(busy: bool) -> void:
	if busy:
		_action(&"ui_confirm")
	else:
		var updater = _shell.updates
		var message: String = updater.get_node("Message").text
		_action(&"ui_error" if message in [updater.FAILED, updater.UNAVAILABLE] else &"ui_confirm")
