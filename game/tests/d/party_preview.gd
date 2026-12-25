extends Node3D
## Local controls stand in for peers and validated combat events.

const Lobby := preload("res://modes/party_lobby.gd")
const Arenas := preload("res://maps/arenas.gd")
const Rules := preload("res://modes/round_rules.gd")
const TEAM_NAMES := ["Blue", "Orange"]

@onready var shell = $Overlay/Shell
@onready var seat: OptionButton = %Seat
@onready var target: OptionButton = %Target

var lobby := Lobby.new()
var rules: Rules
var local_slot := 0
var target_hits := 0
var zone_slots: Array[int] = []
var _tokens: Dictionary[int, Label3D] = {}
var _events: Array[GameEvent] = []
var _tick := 0
var _event_id := 0
var _shown_phase := -1


func _ready() -> void:
	var panel = shell.party_lobby
	panel.name_requested.connect(func(value: String):
		lobby.rename(local_slot, value)
		_render_lobby())
	panel.mode_requested.connect(_choose_mode)
	panel.arena_requested.connect(func(id: StringName):
		if lobby.set_arena(id):
			Arenas.select($Arena, id).set_night(lobby.night)
			_render_lobby())
	panel.night_requested.connect(func(value: bool):
		if lobby.set_night(value):
			$Arena.set_night(value)
			_render_lobby())
	panel.pick_requested.connect(_pick)
	panel.ready_requested.connect(_set_ready)
	panel.uneven_requested.connect(_confirm_uneven)
	panel.rotation_requested.connect(_set_rotation)
	panel.swap_requested.connect(_swap)
	panel.start_requested.connect(_start)
	panel.leave_requested.connect(_leave)
	shell.leave_requested.connect(_leave)
	shell.rematch_requested.connect(_rematch)
	%Count.value_changed.connect(func(count: float): _set_player_count(int(count)))
	%AutoReady.pressed.connect(_auto_ready)
	seat.item_selected.connect(_select_seat)
	%KO.pressed.connect(_queue_selected_ko.bind(false))
	%Trade.pressed.connect(_queue_selected_ko.bind(true))
	%Skip.pressed.connect(func(): step_match(rules.seconds_left))
	%HitTarget.pressed.connect(func(): target_hits += 1)
	%ResetPractice.pressed.connect(func(): rules.reset_practice())
	%Zone.add_item("Zone empty", 0)
	%Zone.add_item("Blue in zone", 1)
	%Zone.add_item("Orange in zone", 2)
	%Zone.add_item("Both in zone", 3)
	%Zone.item_selected.connect(_select_zone)
	_set_player_count(int(%Count.value))


func _set_player_count(count: int) -> void:
	for slot in GameContract.MAX_PLAYERS:
		if slot < count and not lobby.players.has(slot):
			lobby.add_player(slot, "Player %d" % (slot + 1))
		elif slot >= count and lobby.players.has(slot):
			lobby.remove_player(slot)
	local_slot = mini(local_slot, count - 1)
	seat.clear()
	for slot in lobby.players:
		seat.add_item(lobby.players[slot].name, slot)
	seat.select(seat.get_item_index(local_slot))
	_render_lobby()


func _select_seat(index: int) -> void:
	local_slot = seat.get_item_id(index)
	_refresh_targets()
	if rules == null or _is_repicking():
		_render_lobby()


func _choose_mode(mode: StringName) -> void:
	lobby.set_mode(mode)
	_render_lobby()


func _pick(slot: int, kit: StringName) -> void:
	if rules != null and not _is_repicking():
		return
	var accepted := lobby.pick(slot, kit)
	_render_lobby()
	if not accepted:
		shell.party_lobby.show_feedback("That character is locked. Choose another.")


func _set_ready(slot: int, ready: bool) -> void:
	lobby.set_ready(slot, ready)
	_render_lobby()


func _confirm_uneven(confirmed: bool) -> void:
	lobby.confirm_uneven(confirmed)
	_render_lobby()


func _set_rotation(slot: int, consent: bool) -> void:
	lobby.set_rotation_consent(slot, consent)
	_render_lobby()


func _swap(first: int, second: int) -> void:
	lobby.swap_teams(first, second)
	_render_lobby()


func _auto_ready() -> void:
	for slot in lobby.players:
		if lobby.players[slot].kit == &"":
			for kit in GameContract.KIT_IDS:
				if lobby.pick(slot, kit):
					break
		lobby.set_ready(slot, true)
	_render_lobby()


func _start() -> void:
	if not lobby.can_start():
		return
	rules = Rules.new()
	if not rules.configure(lobby.mode, lobby.teams(), lobby.rotate_extra()):
		rules = null
		return
	rules.round_started.connect(_reset_tokens)
	rules.start_match()
	_show_phase()


func _rematch() -> void:
	if rules.start_match():
		_show_phase()


func _leave() -> void:
	rules = null
	_events.clear()
	_shown_phase = -1
	$Arena/Hotspot.set_objective_state(0, 0.0)
	for token in _tokens.values():
		token.hide()
	_render_lobby()


func _is_repicking() -> bool:
	return rules != null and rules.phase == Rules.Phase.ROUND_END and rules.set_winners.is_empty()


func _render_lobby() -> void:
	var repick_title := _repick_title() if _is_repicking() else ""
	var view := lobby.view()
	if _is_repicking():
		var next_teams := rules.teams_for_round(rules.round_number + 1)
		for slot in next_teams:
			view.players[slot].team = next_teams[slot]
	shell.render_party_lobby(view, local_slot, true, repick_title)
	shell.party_lobby.show_feedback("")
	%Setup.visible = rules == null
	%Combat.hide()
	%Practice.hide()
	%PracticeTarget.hide()


func _repick_title() -> String:
	var outcome := "Round tied" if rules.winner < 0 else "%s wins round" % _name(rules.winner)
	var next_round := "Sudden death" if rules.mode != Rules.LEFT_ON_READ and rules.round_number == 3 else "Next round"
	return "%s • Repick • %s in %ds" % [outcome, next_round, ceili(rules.seconds_left)]


func _reset_tokens() -> void:
	target_hits = 0
	zone_slots.clear()
	%Zone.select(0)
	$Arena/Hotspot.set_objective_state(0, 0.0)
	var bank_sizes := {}
	for slot in rules.round_teams:
		var bank: int = rules.bank_for_slot(slot)
		var index: int = bank_sizes.get(bank, 0)
		bank_sizes[bank] = index + 1
		var bank_name := "FFA" if bank < 0 else "Team%d" % bank
		var spawn: Node3D = get_node("Arena/Spawns/" + bank_name).get_child(index)
		if not _tokens.has(slot):
			var label := Label3D.new()
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.font_size = 96
			label.no_depth_test = true
			label.text = str(slot + 1)
			add_child(label)
			_tokens[slot] = label
		var token := _tokens[slot]
		var team: int = rules.round_teams[slot]
		token.modulate = [Color.SKY_BLUE, Color.SANDY_BROWN][team] if team >= 0 else Color.WHITE
		token.global_position = spawn.global_position + Vector3.UP
	for slot in _tokens:
		_tokens[slot].visible = rules.round_teams.has(slot)
	_refresh_targets()


func _refresh_targets() -> void:
	target.clear()
	if rules == null:
		return
	for slot in rules.round_teams:
		if slot == local_slot:
			continue
		if rules.mode != Rules.LEFT_ON_READ and rules.round_teams[slot] == rules.round_teams[local_slot]:
			continue
		target.add_item(lobby.players[slot].name, slot)
	%KO.disabled = target.item_count == 0
	%Trade.disabled = target.item_count == 0


func _queue_selected_ko(trade: bool) -> void:
	if rules.phase != Rules.Phase.LIVE or target.selected < 0:
		return
	var victim := target.get_selected_id()
	if not rules.alive[victim] or not rules.alive[local_slot]:
		return
	_add_ko(local_slot, victim)
	if trade:
		_add_ko(victim, local_slot)


func _select_zone(mask: int) -> void:
	zone_slots.clear()
	for slot in rules.round_teams:
		if mask & (1 << rules.round_teams[slot]):
			zone_slots.append(slot)


func _add_ko(source: int, victim: int) -> void:
	_event_id += 1
	var event := GameEvent.new()
	event.event_id = _event_id
	event.host_tick = _tick + 1
	event.kind = &"ko"
	event.source = source
	event.target = victim
	_events.append(event)


func _physics_process(delta: float) -> void:
	if rules != null:
		step_match(delta)


func step_match(delta: float) -> void:
	_tick += 1
	var scored := not _events.is_empty()
	rules.advance(_tick, delta, _events, zone_slots)
	$Arena/Hotspot.set_objective_state(rules.hotspot_mask, rules.hotspot_contested_seconds)
	_events.clear()
	for slot in _tokens:
		_tokens[slot].visible = rules.round_teams.has(slot) and rules.alive[slot]
	if rules.phase != _shown_phase:
		_show_phase()
	elif _is_repicking():
		shell.party_lobby.set_title(_repick_title())
	else:
		_render_match()
		if scored:
			_render_scoreboard()


func _show_phase() -> void:
	_shown_phase = rules.phase
	if _is_repicking():
		_render_lobby()
		return
	%Setup.hide()
	%Combat.visible = not rules.is_practice()
	%Zone.visible = rules.mode == Rules.HOTSPOT and rules.phase == Rules.Phase.LIVE
	%KO.visible = rules.phase == Rules.Phase.LIVE
	%Trade.visible = rules.phase == Rules.Phase.LIVE
	target.visible = rules.phase == Rules.Phase.LIVE
	%Skip.visible = rules.seconds_left > 0.0
	%Practice.visible = rules.is_practice()
	%PracticeTarget.visible = rules.is_practice()
	_render_match()
	_render_scoreboard()


func _render_match() -> void:
	var status := "Sudden death" if rules.sudden_death else "Round %d of 3" % rules.round_number
	var line := ""
	var score := ""
	var ended := rules.phase == Rules.Phase.SET_END
	if rules.is_practice():
		status = "Solo practice"
		line = "Target hits %d" % target_hits
	else:
		if rules.phase == Rules.Phase.COUNTDOWN:
			line = "Starts in %ds" % ceili(rules.seconds_left)
		elif rules.phase == Rules.Phase.LIVE:
			line = "%ds left" % ceili(rules.seconds_left)
			if rules.mode == Rules.HOTSPOT:
				line += "   |   " + $Arena/Hotspot/ObjectiveLabel.text
		elif not rules.set_winners.is_empty():
			status = _set_result()
		if rules.mode != Rules.LEFT_ON_READ:
			score = "Blue %d   —   %d Orange" % rules.scores
		else:
			score = "Your KOs  %d" % rules.scores[local_slot]
		if rules.phase == Rules.Phase.LIVE and not rules.alive[local_slot]:
			line += "   |   Respawn in %ds" % ceili(rules.respawn_left[local_slot])
	shell.render_match(status, score, line, ended)


func _render_scoreboard() -> void:
	shell.party_scoreboard.visible = not rules.is_practice()
	if shell.party_scoreboard.visible:
		shell.party_scoreboard.render(rules.round_history, lobby.players, rules.total_kos,
				rules.total_deaths, rules.mode, rules.team_wins, rules.total_damage, local_slot, rules.round_number)


func _set_result() -> String:
	if rules.set_winners.size() == 1:
		return "%s wins the set" % _name(rules.set_winners[0])
	var names := PackedStringArray()
	for side in rules.set_winners:
		names.append(_name(side))
	return "%s share the set" % ", ".join(names)


func _name(side: int) -> String:
	return lobby.players[side].name if rules.mode == Rules.LEFT_ON_READ else TEAM_NAMES[side]
