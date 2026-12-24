extends Node3D

const Phase = PeerSession.Phase
const TEAM_NAMES := ["Blue", "Orange"]
const Skill := preload("res://combat/signature_skill.gd")
const OBJECTIVE_LABELS := ["Empty", "Blue holds", "Orange holds", "Contested"]

const ACTION_BINDINGS := {
	&"jump": InputFrame.Action.JUMP,
	&"dash": InputFrame.Action.DASH,
	&"shoulder": InputFrame.Action.SHOULDER,
	&"fire": InputFrame.Action.FIRE,
	&"reload": InputFrame.Action.RELOAD,
	&"melee": InputFrame.Action.MELEE,
	&"skill": InputFrame.Action.SKILL,
}

@onready var session: PeerSession = $Session
@onready var shell = $HUD/Shell
@onready var status: Label = $HUD/Status
@onready var reticle: Label = $HUD/Reticle
@onready var overview: Camera3D = $Overview

var _yaw := 0.0
var _pitch := 0.0
var _score_signature: Array = []
var _last_picks: Dictionary = {}
var _repick := false
var _return_button: Button
var _connection_action: Button
var _shown_phase := PeerSession.Phase.LOBBY


func _ready() -> void:
	get_tree().node_added.connect(_route_audio)
	shell.settings.visibility_changed.connect(_settings_visibility)
	var lobby = shell.party_lobby
	lobby.pick_requested.connect(func(_slot: int, kit: StringName): session.set_lobby_kit(kit))
	lobby.ready_requested.connect(func(_slot: int, ready: bool): session.set_lobby_ready(ready))
	lobby.mode_requested.connect(session.set_lobby_mode)
	lobby.uneven_requested.connect(session.set_lobby_uneven)
	lobby.rotation_requested.connect(func(_slot: int, consent: bool): session.set_lobby_rotation(consent))
	lobby.swap_requested.connect(func(_slot: int, other: int): session.swap_lobby_team(other))
	lobby.start_requested.connect(session.request_start)
	lobby.leave_requested.connect(session.leave)
	_return_button = Button.new()
	_return_button.text = "Back to lobby"
	_return_button.position = Vector2(16, 45)
	$HUD.add_child(_return_button)
	_return_button.pressed.connect(session.request_lobby)
	_return_button.hide()
	_connection_action = Button.new()
	_connection_action.position = Vector2(16, 50)
	$HUD.add_child(_connection_action)
	_connection_action.hide()
	_connection_action.pressed.connect(_connection_action_pressed)
	shell.updates.busy_changed.connect(_connection_action.set_disabled)
	session.status_changed.connect(func(message: String): status.text = message)
	session.local_pawn_changed.connect(_local_pawn_changed)
	session.view_changed.connect(_render)
	shell.host_requested.connect(session.host)
	shell.join_requested.connect(_join)
	shell.leave_requested.connect(session.leave)
	shell.rematch_requested.connect(session.request_rematch)


func _join(address: String) -> void:
	if session.join(address) == OK:
		_connection_action.hide()
		shell.updates.hide()


func _connection_action_pressed() -> void:
	if session.waiting_for_round:
		session.leave()
	else:
		session.reconnect()
		if session.multiplayer.multiplayer_peer is ENetMultiplayerPeer:
			_connection_action.hide()
			shell.updates.hide()


func _render() -> void:
	_return_button.hide()
	_connection_action.hide()
	if not session.local_pawn:
		shell.show_connect()
		shell.updates.visible = not session.multiplayer.multiplayer_peer is ENetMultiplayerPeer
		shell.connect_panel.visible = not session.waiting_for_round
		_connection_action.text = "Leave queue" if session.waiting_for_round else "Reconnect"
		_connection_action.visible = session.waiting_for_round or not session.last_address.is_empty()
		_shown_phase = Phase.LOBBY
		_repick = false
		_score_signature.clear()
		return
	var view := session.match_view
	var phase: int = view.get("phase", Phase.LOBBY)
	var local := session.local_pawn.read_state()
	if phase == Phase.LOBBY:
		if not shell.party_lobby.visible:
			_capture_mouse(false)
		overview.make_current()
		shell.render_party_lobby(view.lobby, local.slot, session.is_host())
		_shown_phase = phase
		_repick = false
		_score_signature.clear()
		return
	if phase != _shown_phase:
		if phase in [Phase.LOBBY, Phase.ROUND_END, Phase.SET_END]:
			_capture_mouse(false)
		elif _shown_phase != Phase.COUNTDOWN:
			session.activate_play_camera(session.local_pawn.rotation.y, 0.0)
			_yaw = session.local_pawn.rotation.y
			_pitch = 0.0
			_capture_mouse(not shell.settings.visible)
	_shown_phase = phase
	var ffa: bool = view.mode == &"left_on_read"
	if view.repick:
		var title := "%s · Repick · Next round in %ds" % [_winner_label(view.winner, ffa), ceili(view.seconds)]
		if not _repick or _last_picks != view.lobby.players:
			shell.render_party_lobby(view.lobby, local.slot, session.is_host(), title)
			_last_picks = view.lobby.players
		else:
			shell.party_lobby.set_title(title)
		_repick = true
	else:
		_repick = false
		_render_match(view, local, ffa)
	_render_scoreboard(view, phase)


func _render_match(view: Dictionary, local: PawnState, ffa: bool) -> void:
	var headline := ""
	match view.phase:
		Phase.COUNTDOWN:
			headline = "Round %d starts in %d" % [view.number, ceili(view.seconds)]
		Phase.LIVE:
			headline = "Solo practice" if view.practice else "Round %d · %ds left · First to %d" % [
				view.number, ceili(view.seconds), view.limit,
			]
			if view.sudden_death:
				headline = "Sudden death · %ds left" % ceili(view.seconds)
		Phase.ROUND_END:
			headline = _winner_label(view.winner, ffa)
		Phase.SET_END:
			headline = _winner_label(view.set_winners[0] if view.set_winners.size() == 1 else -1, ffa)
	var slots: Array = view.lobby.players.keys()
	slots.sort()
	var labels := PackedStringArray()
	var standings := PackedStringArray()
	var scores: Array = view.scores
	for slot: int in slots:
		labels.append(_player_label(slot, view))
		if ffa:
			standings.append("P%d %d" % [slot + 1, scores[slot]])
	var score_text := ""
	if not view.practice:
		score_text = "   ".join(standings) if ffa else "Blue %d  —  %d Orange" % [scores[0], scores[1]]
	var rows := PackedStringArray()
	for offset in range(0, labels.size(), 3):
		rows.append("  |  ".join(labels.slice(offset, offset + 3)))
	rows.append("You are Player %d · Ammo %d%s" % [local.slot + 1, local.ammo,
		" (reloading)" if local.cooldowns.get(&"reload", 0.0) > 0.0 else ""])
	if view.mode == &"hotspot" and view.phase == Phase.LIVE and not view.practice:
		var objective: Vector2 = view.objective
		var label: String = OBJECTIVE_LABELS[int(objective.x)]
		if int(objective.x) == 3:
			label += " · %.1fs" % objective.y
		rows.append("Wi-Fi · " + label)
	if local.shield > 0.0:
		rows.append("Shield %d HP" % ceili(local.shield))
	if local.cooldowns.get(&"sole_mate", 0.0) > 0.0:
		rows.append("Speed boost %.1fs" % local.cooldowns.sole_mate)
	if local.cooldowns.get(&"ayran_slow", 0.0) > 0.0:
		rows.append("Slowed · Dash to escape")
	var skill := float(local.cooldowns.get(&"skill", 0.0))
	if Skill.KITS.has(local.kit):
		rows.append("Skill ready" if skill <= 0.0 else "Skill %.1fs" % skill)
	_return_button.visible = session.is_host() and (view.practice or view.phase == Phase.SET_END) and not reticle.visible
	shell.render_match(headline, score_text, "\n".join(rows), view.phase == Phase.SET_END)


func _winner_label(winner: int, ffa: bool) -> String:
	if winner < 0:
		return "Draw"
	return ("Player %d wins" % (winner + 1)) if ffa else ("%s wins" % TEAM_NAMES[winner])


func _render_scoreboard(view: Dictionary, phase: int) -> void:
	var scoreboard: Control = shell.party_scoreboard
	scoreboard.visible = not view.practice and (phase in [Phase.ROUND_END, Phase.SET_END]
		or Input.is_action_pressed(&"scoreboard"))
	if not scoreboard.visible:
		return
	var signature := [view.round, view.kos, view.deaths, view.history.size(), view.team_wins]
	if signature == _score_signature:
		return
	_score_signature = signature
	var history: Array[Dictionary] = []
	var kos: Array[int] = []
	var deaths: Array[int] = []
	var wins: Array[int] = []
	history.assign(view.history)
	kos.assign(view.kos)
	deaths.assign(view.deaths)
	wins.assign(view.team_wins)
	scoreboard.render(history, view.lobby.players, kos, deaths, view.mode, wins)


func _player_label(slot: int, view: Dictionary) -> String:
	var pawn := session.pawn_for_slot(slot)
	if not pawn:
		return "Player %d —" % (slot + 1)
	var hp := pawn.read_state().hp
	if hp > 0.0:
		return "Player %d · %d HP" % [slot + 1, roundi(hp)]
	if view.get("phase") == PeerSession.Phase.LIVE:
		return "Player %d respawns in %ds" % [slot + 1, ceili(view.respawn[slot])]
	return "Player %d KO" % (slot + 1)


func _local_pawn_changed(pawn: CharacterBody3D) -> void:
	if pawn == null:
		overview.make_current()
		_capture_mouse(false)
		return
	_yaw = pawn.rotation.y
	_pitch = 0.0


func _capture_mouse(enabled: bool) -> void:
	if enabled:
		var focused := get_viewport().gui_get_focus_owner()
		if focused:
			focused.release_focus()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if enabled else Input.MOUSE_MODE_VISIBLE
	reticle.visible = enabled
	_return_button.visible = session.match_view.get("practice", false) and not enabled


func _settings_visibility() -> void:
	if shell.settings.visible:
		_capture_mouse(false)


func _route_audio(node: Node) -> void:
	if node is AudioStreamPlayer3D and is_ancestor_of(node):
		node.bus = &"Effects"


func _apply_mouse_look(relative: Vector2) -> void:
	var sensitivity: float = shell.settings.sensitivity
	_yaw = wrapf(_yaw - relative.x * sensitivity, -PI, PI)
	_pitch = clampf(_pitch - relative.y * sensitivity, -PeerSession.PITCH_LIMIT, PeerSession.PITCH_LIMIT)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"menu") and session.local_pawn:
		_capture_mouse(false)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and session.local_pawn:
		_capture_mouse(false)


func _unhandled_input(event: InputEvent) -> void:
	if session.local_pawn and not shell.settings.visible and event is InputEventMouseButton and event.pressed \
			and session.match_view.get("phase") in [PeerSession.Phase.COUNTDOWN, PeerSession.Phase.LIVE]:
		_capture_mouse(true)
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_apply_mouse_look(event.screen_relative)


func _physics_process(_delta: float) -> void:
	if not session.local_pawn:
		return
	var move := Vector2.ZERO
	var pressed := 0
	var aiming := false
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		move = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
		aiming = Input.is_action_pressed(&"aim")
		for action: StringName in ACTION_BINDINGS:
			if Input.is_action_just_pressed(action):
				pressed |= ACTION_BINDINGS[action]
	session.set_local_input(move, _yaw, _pitch, pressed, aiming)

func _process(delta: float) -> void:
	var aiming := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_action_pressed(&"aim")
	session.present_local_camera(_yaw, _pitch, aiming, delta, shell.settings.reduced_shake)
