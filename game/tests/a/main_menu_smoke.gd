extends SceneTree
## Exercises the actual menu's focus, scaled pointer targets and session transitions.

const Main := preload("res://core/main.tscn")
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var game := Main.instantiate()
	var shell := game.get_node("HUD/Shell")
	shell.settings.config_path = "user://menu-settings-%d.cfg" % OS.get_process_id()
	root.add_child(game)
	await process_frame
	await process_frame
	var menu: Control = shell.connect_panel
	var address: LineEdit = shell.get_node("%Address")
	var host: Button = shell.get_node("%Host")
	var update: Button = shell.get_node("%Updates/Update")
	_check(host.has_focus() and update.is_visible_in_tree(), "Direct launch and Update")

	_key(KEY_DOWN)
	_check(shell.get_node("%OpenJoin").has_focus(), "Arrow navigation")
	_key(KEY_ENTER)
	_check(address.is_visible_in_tree() and address.has_focus(), "Join page has keyboard focus")
	_check(game._audio._next_allowed.has(&"ui_open") and game._audio._next_allowed.has(&"ui_focus"),
			"Keyboard and open cues reach the effects pool")
	_key(KEY_ENTER)
	_check(shell.get_node("%ConnectError").is_visible_in_tree(), "Blank join stays in the form")
	_check(game._audio._next_allowed.has(&"ui_error"), "Invalid address feedback")
	_key(KEY_ESCAPE)
	_check(host.is_visible_in_tree() and not address.is_visible_in_tree(), "Escape from address field")
	_check(game._audio._next_allowed.has(&"ui_back"), "Back cue on Escape")
	_key(KEY_F1)
	_check(shell.get_node("%CloseControls").is_visible_in_tree(), "Controls shortcut")
	_key(KEY_ESCAPE)
	await process_frame

	_click(shell.get_node("%MenuSettings"))
	await process_frame
	await process_frame
	_check(shell.settings.is_visible_in_tree() and shell._shade.is_visible_in_tree()
			and menu.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED
			and shell.settings.display.modes.has_focus(), "Settings owns input above the shaded menu")
	var controls := shell.settings.get_node("ControlsAudio") as Panel
	var sliders := controls.find_children("*", "HSlider", true, false)
	var inset := controls.get_global_rect().grow(-8. * controls.get_global_transform().get_scale().x)
	_check(sliders.any(func(slider: HSlider): return slider.accessibility_name == "Ambience volume"),
			"Independent ambience control")
	for slider: HSlider in sliders:
		_check(slider.is_visible_in_tree() and inset.encloses(slider.get_global_rect()),
				"Slider fits in Controls & Audio: " + slider.accessibility_name)
		if slider.accessibility_name == "Own footsteps":
			_click(slider)
			_check(is_equal_approx(slider.value, .75), "Own footsteps accepts pointer input")
			slider.value = 1.
	_click(host)
	_check(not game.get_node("Session").local_pawn and shell.settings.visible, "Overlay blocks Host clicks")
	_key(KEY_ESCAPE)
	_check(not shell.settings.visible and host.is_visible_in_tree(), "Return from settings")
	await process_frame
	_click(shell.get_node("%OpenJoin"))
	address.text = "127.0.0.1"
	_key(KEY_ENTER)
	_check(shell.get_node("%Cancel").is_visible_in_tree() and not update.is_visible_in_tree(),
			"Connecting suppresses updates")
	_key(KEY_ESCAPE)
	_check(host.is_visible_in_tree() and shell.get_node("%Reconnect").visible, "Cancel and reconnect")
	await process_frame
	_click(shell.get_node("%Reconnect"))
	_check(shell.get_node("%Cancel").is_visible_in_tree(), "Reconnect starts a fresh attempt")
	_key(KEY_ESCAPE)
	await process_frame

	_click(host)
	_check(shell.party_lobby.visible and not menu.visible, "Host enters lobby")
	shell.party_lobby.leave_requested.emit()
	_check(menu.visible and update.is_visible_in_tree(), "Return to menu after leaving")
	game.queue_free()
	await create_timer(.25).timeout
	print("Main menu smoke: %d failures" % _failures)
	quit(1 if _failures else 0)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)


func _click(button: Control) -> void:
	var center := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = center
	root.push_input(motion, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = center
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event, true)


func _check(passed: bool, label: String) -> void:
	if not passed:
		_failures += 1
		push_error(label)
