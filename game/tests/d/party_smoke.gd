extends SceneTree

const Lobby := preload("res://modes/party_lobby.gd")
const Rules := preload("res://modes/round_rules.gd")
const Preview := preload("res://tests/d/party_preview.tscn")

var failures := 0
var _rules: Rules
var _tick := 0
var _event_id := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_lobbies()
	_check_receipts()
	_check_sudden_death()
	_check_ffa()
	_check_preview()
	print("D2 party smoke: %d failures" % failures)
	quit(1 if failures else 0)


func _check_lobbies() -> void:
	for count in range(2, 11):
		var lobby := Lobby.new()
		for slot in count:
			check(lobby.add_player(slot, "Player %d" % (slot + 1)), "Stable lobby slot")
		check(not lobby.set_ready(0, true), "Picking is required before ready")
		check(lobby.pick(0, GameContract.KIT_IDS[0]), "First pick locks the character")
		check(not lobby.pick(1, GameContract.KIT_IDS[0]), "A second simultaneous pick loses the lock")
		for slot in count:
			check(lobby.pick(slot, GameContract.KIT_IDS[slot]) and lobby.set_ready(slot, true), "Unique picks and ready")
		var teams := lobby.teams()
		check(teams.values().count(0) == ceili(count / 2.0) and teams.values().count(1) == floori(count / 2.0), "Balanced split for %d players" % count)
		var odd := count % 2 == 1
		check(lobby.needs_confirmation() == odd and lobby.can_start() == (not odd), "Only odd team rooms need confirmation")
		if odd:
			lobby.confirm_uneven(true)
			check(lobby.can_start() and not lobby.rotate_extra(), "Confirmation starts uneven casual play")
			for slot in count:
				lobby.set_rotation_consent(slot, true)
			check(lobby.rotate_extra(), "Rotation requires agreement from all seats")
		_new_match(Rules.RECEIPTS, teams, lobby.rotate_extra())
		check(_rules.alive.count(true) == count and _rules.seconds_left == 120.0, "Receipts live for %d players" % count)
		_step(0.01, [[0, 1]])
		check(_rules.scores == [1, 0], "Receipts scores by team for %d players" % count)
		lobby.set_mode(Rules.LEFT_ON_READ)
		check(not lobby.needs_confirmation() and not lobby.can_start(), "FFA clears team confirmation and readiness")
		check(lobby.teams().values().count(-1) == count, "FFA has no team split")
		_new_match(Rules.LEFT_ON_READ, lobby.teams())
		_step(0.01, [[0, 1]])
		check(_rules.alive.count(true) == count - 1 and _rules.scores[0] == 1 and _rules.seconds_left < 90.0, "FFA scores by slot for %d players" % count)
		if count == 10:
			check(not lobby.add_player(10, "Overflow") and not lobby.add_player(9, "Duplicate"), "Full lobby rejects an eleventh player or duplicate slot")

	var odd_lobby := Lobby.new()
	for slot in 3:
		odd_lobby.add_player(slot, str(slot))
	odd_lobby.confirm_uneven(true)
	check(odd_lobby.swap_teams(0, 1) and odd_lobby.teams() == {0: 1, 1: 0, 2: 0}, "Pre-match swap preserves team counts")
	odd_lobby.pick(0, &"ibrahim")
	odd_lobby.pick(0, &"akeel")
	check(odd_lobby.pick(1, &"ibrahim"), "Replacing a pick releases its old lock")
	odd_lobby.remove_player(2)
	check(not odd_lobby.uneven_confirmed and not odd_lobby.needs_confirmation(), "Roster changes clear odd confirmation")
	_new_match(Rules.RECEIPTS, {0: 0, 3: 0, 8: 1}, true)
	check(_rules.teams_for_round(2) == {0: 1, 3: 0, 8: 1}, "Consented extra seat rotates on the second round")
	check(_rules.teams_for_round(4) == {0: 0, 3: 1, 8: 1}, "Later extra-seat rotation uses the next eligible slot")


func _check_receipts() -> void:
	_new_match(Rules.RECEIPTS, {0: 0, 1: 1, 2: 0})
	_step(0.01, [[0, 2], [1, 1], [8, 9]])
	check(_rules.scores == [0, 0] and _rules.slot_deaths == [0, 1, 1], "Ally and self KOs award zero points; invalid slots are ignored")
	_step(3.0)
	for point in 16:
		_step(3.0, [[0, 1]])
	check(_rules.phase == Rules.Phase.ROUND_END and _rules.scores == [16, 0], "Receipts ends at the 16-point cap")
	check(_rules.team_wins == [1, 0] and _rules.seconds_left == 12.0, "Round win is recorded and repicks get 12 seconds")
	_next_round()
	check(_rules.bank_for_slot(0) == 1 and _rules.bank_for_slot(1) == 0, "Teams switch physical sides on round two")
	check(_rules.scores == [0, 0] and _rules.alive.count(true) == 3 and _rules.respawn_left == [0.0, 0.0, 0.0] and _rules.eliminated_by == [-1, -1, -1], "Round reset clears scores, deaths in progress and KO attribution")
	check(_rules.slot_kos == [0, 0, 0] and _rules.slot_deaths == [0, 0, 0] and _rules.total_kos[0] == 16, "Round stats reset and set stats persist")
	_step(120.0, [[0, 1]])
	check(_rules.set_winners == [0] and _rules.team_wins == [2, 0], "First to two round wins clinches Receipts")
	_step(2.0)
	check(_rules.start_match() and _rules.round_number == 1 and _rules.round_history.is_empty() and _rules.team_wins == [0, 0] and _rules.total_kos == [0, 0, 0], "One-click rematch clears set state")

	_new_match(Rules.RECEIPTS, {0: 0, 1: 1})
	_step(120.0, [[1, 0]])
	for index in 2:
		_next_round()
		_step(120.0)
	check(_rules.round_history.size() == 3 and _rules.team_wins == [0, 1] and _rules.set_winners == [1], "Receipts leader after three rounds wins despite draws")


func _check_sudden_death() -> void:
	_new_match(Rules.RECEIPTS, {0: 0, 1: 1})
	for point in 16:
		_step(3.0, [[0, 1], [1, 0]])
	check(_rules.scores == [16, 16] and _rules.winner == -1 and _rules.team_wins == [0, 0], "Both simultaneous final KOs count and the tied round awards no win")
	for index in 2:
		_next_round()
		_step(120.0)
	_next_round()
	check(_rules.round_history.size() == 3 and _rules.sudden_death and _rules.seconds_left == 30.0, "Three tied rounds open a 30-second sudden death")
	_step(1.0, [[0, 1], [1, 0]])
	check(_rules.phase == Rules.Phase.LIVE, "A scoring tick for both sides continues sudden death")
	_step(3.0, [[1, 0]])
	check(_rules.set_winners == [1], "First uncontested scoring tick wins sudden death")

	_new_match(Rules.RECEIPTS, {0: 0, 1: 1})
	for index in 3:
		_step(120.0)
		_next_round()
	_step(30.0, [[0, 1], [1, 0]])
	check(_rules.set_winners == [0, 1], "Sudden death timeout shares the result")


func _check_ffa() -> void:
	_new_match(Rules.LEFT_ON_READ, {0: -1, 1: -1})
	for point in 8:
		_step(3.0, [[0, 1], [1, 0]])
	check(_rules.scores == [8, 8] and _rules.round_history[0].winner == -1 and _rules.total_kos == [8, 8], "Simultaneous FFA cap tie gives no bonus")
	for index in 2:
		_next_round()
		_step(90.0)
	check(_rules.set_winners == [0, 1] and _rules.round_history.size() == 3, "FFA shares equal total KOs and deaths after three rounds")

	_new_match(Rules.LEFT_ON_READ, {0: -1, 5: -1, 9: -1})
	_step(90.0, [[0, 5], [5, 9]])
	for index in 2:
		_next_round()
		_step(90.0)
	check(_rules.set_winners == [0] and _rules.total_kos[0] == _rules.total_kos[5] and _rules.total_deaths[0] < _rules.total_deaths[5], "Fewer deaths wins the FFA tiebreak, including sparse stable slots")

	_new_match(Rules.LEFT_ON_READ, {0: -1, 1: -1, 2: -1})
	_step(0.1, [[0, 1], [0, 2]])
	_step(90.0)
	_next_round()
	for point in 4:
		_step(3.0, [[1, 2]])
	_step(90.0)
	_next_round()
	_step(90.0, [[0, 1]])
	check(_rules.set_winners == [1] and _rules.total_kos == [3, 4, 0], "FFA winner is the total KO leader even with fewer round wins")


func _check_preview() -> void:
	var preview = Preview.instantiate()
	root.add_child(preview)
	preview.set_physics_process(false)
	var panel = preview.shell.party_lobby
	preview.get_node("%Count").value = 3
	preview.get_node("%AutoReady").pressed.emit()
	check(panel._cells.size() == 50 and panel._start.disabled, "Ten-slot UI requires odd-team confirmation")
	panel.pick_requested.emit(0, preview.lobby.players[1].kit)
	check("locked" in panel._feedback.text, "Rejected pick reports a lock in the UI")
	panel.uneven_requested.emit(true)
	panel.start_requested.emit()
	check(preview.rules != null and preview.rules.phase == Rules.Phase.COUNTDOWN, "Confirmed ready room starts a match")
	preview.step_match(3.0)
	preview.get_node("%KO").pressed.emit()
	preview.step_match(120.0)
	check(panel.visible and "Repick" in panel._title.text, "Round result opens the repick view")
	panel.pick_requested.emit(0, &"osama")
	preview.step_match(12.0)
	check(preview.rules.round_number == 2 and preview.lobby.players[0].kit == &"osama", "Next round keeps the updated pick")
	preview.shell.leave_requested.emit()
	preview.get_node("%Count").value = 10
	panel.mode_requested.emit(&"left_on_read")
	preview.get_node("%AutoReady").pressed.emit()
	panel.start_requested.emit()
	for index in 3:
		preview.step_match(3.0)
		preview.step_match(90.0)
		preview.step_match(preview.rules.seconds_left)
	check(preview.shell.party_scoreboard.visible and preview.shell.party_scoreboard.rows.size() == 10 and preview.shell.party_scoreboard.rows[0].rounds.size() == 3, "Ten-player scoreboard renders three rounds and a total")
	preview.shell.rematch_requested.emit()
	check(preview.rules.round_number == 1 and preview.rules.round_history.is_empty(), "HUD rematch starts a clean set")
	preview.shell.leave_requested.emit()
	preview.get_node("%Count").value = 1
	preview.get_node("%AutoReady").pressed.emit()
	check(panel._title.text == "Solo practice" and panel._start.text == "START PRACTICE", "One player sees practice instead of a versus match")
	panel.start_requested.emit()
	preview.get_node("%HitTarget").pressed.emit()
	preview.step_match(1.0)
	check(preview.rules.is_practice() and preview.rules.phase == Rules.Phase.LIVE and preview.rules.seconds_left == 0.0 and preview.target_hits == 1, "Practice provides an untimed target")
	preview.get_node("%ResetPractice").pressed.emit()
	check(preview.target_hits == 0 and preview.rules.round_history.is_empty(), "Practice resets instantly without scoring a round")
	preview.queue_free()


func _new_match(mode: StringName, teams: Dictionary, rotate_extra := false) -> void:
	_rules = Rules.new()
	check(_rules.configure(mode, teams, rotate_extra) and _rules.start_match(), "Party match configuration accepted")
	_step(3.0)


func _next_round() -> void:
	_step(12.0)
	_step(3.0)


func _step(delta: float, pairs: Array = []) -> void:
	_tick += 1
	var events: Array[GameEvent] = []
	for pair in pairs:
		_event_id += 1
		var event := GameEvent.new()
		event.event_id = _event_id
		event.host_tick = _tick
		event.kind = &"ko"
		event.source = pair[0]
		event.target = pair[1]
		events.append(event)
	_rules.advance(_tick, delta, events)


func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
