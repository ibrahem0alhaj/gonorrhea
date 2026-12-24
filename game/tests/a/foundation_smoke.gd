extends SceneTree

var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var keys: Dictionary[StringName, Key] = {
		&"move_left": KEY_A, &"move_right": KEY_D,
		&"move_forward": KEY_W, &"move_back": KEY_S,
		&"jump": KEY_SPACE, &"dash": KEY_C,
		&"walk": KEY_ALT, &"sprint": KEY_SHIFT, &"slide": KEY_CTRL,
		&"reload": KEY_R, &"melee": KEY_F, &"skill": KEY_E, &"ultimate": KEY_V, &"training_target": KEY_T,
		&"shoulder": KEY_Q, &"scoreboard": KEY_TAB, &"menu": KEY_ESCAPE,
	}
	for action in keys:
		var key := InputEventKey.new()
		key.physical_keycode = keys[action]
		check(InputMap.action_has_event(action, key), "Missing key for %s" % action)
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	check(InputMap.action_has_event(&"fire", mouse), "Missing fire binding")
	mouse.button_index = MOUSE_BUTTON_RIGHT
	check(InputMap.action_has_event(&"aim", mouse), "Missing aim binding")

	check(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "forward_plus", "Forward+ disabled")
	check(ProjectSettings.get_setting("application/run/main_scene") == "res://core/main.tscn", "Wrong main scene")
	var shell := preload("res://core/main.tscn").instantiate()
	root.add_child(shell)
	var floor_body := shell.get_node("Arena/Geometry/Floor") as StaticBody3D
	check(floor_body.collision_layer == GameContract.WORLD_LAYER, "Floor collision layer")
	var shape := floor_body.get_node("Collider") as CollisionShape3D
	check(shape.shape is BoxShape3D and not shape.disabled, "Floor collider missing")
	check((shell.get_node("Overview") as Camera3D).current, "Camera not current")
	check(shell.get_node("DirectionalLight3D") is DirectionalLight3D, "Light missing")
	shell.free()

	var frame := InputFrame.new()
	frame.held = InputFrame.Action.FIRE | InputFrame.Action.AIM
	check(frame.pressed == 0 and frame.move == Vector2.ZERO, "Input frame defaults")
	var pawn := PawnState.new()
	pawn.cooldowns[&"dash"] = 1.0
	check(pawn.hp == 100.0 and PawnState.new().cooldowns.is_empty(), "Pawn state defaults")
	var event := GameEvent.new()
	check(event.source == -1 and event.target == -1 and event.value == null, "Event defaults")
	check(GameContract.KIT_IDS.size() == GameContract.MAX_PLAYERS and GameContract.MODE_IDS.size() == 3, "Roster or modes missing")

	if failures == 0:
		print("A0 foundation smoke passed")
	quit(failures)


func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1
