extends SceneTree

const Preview := preload("res://tests/d/rounds_preview.tscn")
const Rules := preload("res://modes/round_rules.gd")

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var preview = Preview.instantiate()
	root.add_child(preview)
	preview.set_physics_process(false)
	var shell = preview.shell
	var rules: Rules = preview.rules

	shell.get_node("%Join").pressed.emit()
	check(rules.phase == Rules.Phase.LOBBY and shell.get_node("%ConnectError").visible, "Blank join stays on connect screen")
	shell.get_node("%Host").pressed.emit()
	check(rules.phase == Rules.Phase.COUNTDOWN and rules.seconds_left == 3.0, "Host starts three-second countdown")
	preview.queue_ko(0)
	preview._physics_process(2.0)
	check(rules.phase == Rules.Phase.COUNTDOWN and rules.scores == [0, 0], "Countdown blocks scoring")
	preview._physics_process(1.0)
	check(rules.phase == Rules.Phase.LIVE and rules.seconds_left == Rules.ROUND_SECONDS, "Live round starts with full clock")

	preview.queue_ko(0)
	preview.queue_ko(0)
	preview._physics_process(0.1)
	check(rules.scores == [1, 0] and not rules.alive[1] and preview.players[1].hp == 0.0, "One score and one elimination per victim")
	check(shell.get_node("%Score").text == "Blue 1   —   0 Orange", "HUD renders the host score")
	check(rules.eliminated_by[1] == 0 and rules.respawn_left[1] == 3.0, "KO source and full respawn timer")
	preview._physics_process(2.0)
	check(not rules.alive[1] and rules.respawn_left[1] == 1.0, "Respawn waits three seconds")
	preview._physics_process(1.0)
	check(rules.alive[1] and preview.players[1].hp == 100.0 and rules.eliminated_by[1] == -1, "Respawn restores life and clears KO attribution")

	preview.queue_ko(0)
	preview._physics_process(0.1)
	check(rules.phase == Rules.Phase.ROUND_END and rules.winner == 0 and rules.scores == [2, 0], "Second KO ends round and declares winner")
	check(not rules.start_match(), "Rematch waits for round result")
	preview._physics_process(Rules.RESULT_SECONDS)
	check(rules.phase == Rules.Phase.SET_END and shell.get_node("%Rematch").visible, "Set result offers rematch")
	check(rules.respawn_left[1] > 0.0, "Rematch test starts with pending respawn state")
	var old_blue: PawnState = preview.players[0]
	old_blue.shield = 25.0
	old_blue.velocity = Vector3.ONE
	old_blue.cooldowns[&"test"] = 5.0

	shell.get_node("%Rematch").pressed.emit()
	check(rules.phase == Rules.Phase.COUNTDOWN and rules.seconds_left == 3.0 and rules.winner == -1, "Rematch restarts countdown and clears prior result")
	check(rules.scores == [0, 0] and rules.respawn_left == [0.0, 0.0] and rules.eliminated_by == [-1, -1], "Rematch clears scores, timers and KO attribution")
	check(rules.alive == [true, true], "Both rematch slots are alive")
	for slot in 2:
		var player: PawnState = preview.players[slot]
		check(player.hp == 100.0 and player.shield == 0.0 and player.velocity == Vector3.ZERO and player.cooldowns.is_empty(), "Fresh rematch pawn state")
		check(player.position == preview.spawns[slot].global_position and player.slot == slot and player.team == slot, "Rematch restores starting positions and slot identities")
	preview._physics_process(3.0)
	preview.queue_ko(1)
	preview._physics_process(0.1)
	check(rules.scores == [0, 1] and rules.alive == [false, true], "Second round independently records Orange KO")
	shell.get_node("%Leave").pressed.emit()
	shell.get_node("%Address").text = "127.0.0.1"
	shell.get_node("%Join").pressed.emit()
	check(preview.rules.phase == Rules.Phase.COUNTDOWN and preview.rules.scores == [0, 0], "Leave returns to connect and Join starts a fresh simulation")
	for tick in 180:
		preview._physics_process(1.0 / 60.0)
	check(preview.rules.phase == Rules.Phase.LIVE, "Countdown finishes after 180 fixed ticks")

	_check_host_ticks()
	print("D1 rounds smoke: %d failures" % failures)
	quit(1 if failures else 0)


func _check_host_ticks() -> void:
	var rules := Rules.new()
	rules.start_match()
	rules.advance(1, 3.0)
	rules.advance(2, 1.0, [_ko(1, 2, 0, 1)])
	rules.advance(2, 3.0, [_ko(2, 2, 1, 0)])
	check(rules.scores == [1, 0] and rules.respawn_left[1] == 3.0, "Repeated host tick cannot score or advance timers")
	rules.advance(3, 3.0, [_ko(1, 3, 0, 1)])
	check(rules.scores == [1, 0] and rules.alive[1], "Duplicate event ID cannot KO after respawn")
	rules.advance(4, Rules.ROUND_SECONDS, [_ko(3, 4, 0, 1), _ko(4, 4, 1, 0)])
	check(rules.scores == [2, 1] and rules.winner == 0, "Both final-tick KOs count before deciding winner")
	rules.advance(5, Rules.RESULT_SECONDS)
	rules.start_match()
	rules.advance(6, 3.0)
	rules.advance(7, Rules.ROUND_SECONDS, [_ko(5, 6, 0, 1)])
	check(rules.phase == Rules.Phase.ROUND_END and rules.winner == -1 and rules.scores == [0, 0], "Clock can end a scoreless match and stale events cannot score")


func _ko(id: int, tick: int, source: int, target: int) -> GameEvent:
	var event := GameEvent.new()
	event.event_id = id
	event.host_tick = tick
	event.kind = &"ko"
	event.source = source
	event.target = target
	return event


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
