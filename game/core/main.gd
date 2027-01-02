extends Node3D

const Phase = PeerSession.Phase
const TEAM_NAMES := ["Blue", "Orange"]

const ACTION_BINDINGS := {
	&"jump": InputFrame.Action.JUMP,
	&"dash": InputFrame.Action.DASH,
	&"slide": InputFrame.Action.SLIDE,
	&"shoulder": InputFrame.Action.SHOULDER,
	&"fire": InputFrame.Action.FIRE,
	&"reload": InputFrame.Action.RELOAD,
	&"melee": InputFrame.Action.MELEE,
	&"skill": InputFrame.Action.SKILL,
	&"ultimate": InputFrame.Action.ULTIMATE,
}

@onready var session: PeerSession = $Session
@onready var shell = $HUD/Shell
@onready var status: Label = $HUD/Status
@onready var reticle: Label = $HUD/Reticle
@onready var overview: Camera3D = $Overview

var _yaw := 0.0
var _pitch := 0.0
var _score_signature := 0
var _show_stats := false
var _last_picks: Dictionary = {}
var _repick := false
var _shown_phase := PeerSession.Phase.LOBBY
var _initial_3d_disabled: bool
var _audio := preload("res://audio/audio_manager.gd").new()


func _ready() -> void:
	_audio.name = "AudioManager"
	add_child(_audio)
	_audio.interface.bind(shell)
	shell.settings.visibility_changed.connect(_settings_visibility)
	var lobby = shell.party_lobby
	_initial_3d_disabled = get_viewport().disable_3d
	shell.connect_panel.visibility_changed.connect(_sync_world_rendering)
	lobby.visibility_changed.connect(_sync_world_rendering)
	_sync_world_rendering()
	lobby.name_requested.connect(session.set_lobby_name)
	lobby.pick_requested.connect(func(_slot: int, kit: StringName): session.set_lobby_kit(kit))
	lobby.ready_requested.connect(func(_slot: int, ready: bool): session.set_lobby_ready(ready))
	lobby.mode_requested.connect(session.set_lobby_mode)
	lobby.arena_requested.connect(session.set_lobby_arena)
	lobby.night_requested.connect(session.set_lobby_night)
	lobby.uneven_requested.connect(session.set_lobby_uneven)
	lobby.rotation_requested.connect(func(_slot: int, consent: bool): session.set_lobby_rotation(consent))
	lobby.swap_requested.connect(func(_slot: int, other: int): session.swap_lobby_team(other))
	lobby.start_requested.connect(session.request_start)
	lobby.leave_requested.connect(session.leave)
	shell.instruments.sight = session.play_camera
	session.local_impact.connect(shell.instruments.impact)
	session.kill_streak_changed.connect(shell.instruments.show_kill)
	status.hide()
	reticle.text = ""
	shell.return_requested.connect(session.request_lobby)
	shell.resume_requested.connect(_resume)
	session.status_changed.connect(_show_status)
	session.connection_error.connect(_audio.play.bind(&"ui_error"))
	session.local_pawn_changed.connect(_local_pawn_changed)
	session.view_changed.connect(_render)
	shell.host_requested.connect(session.host)
	shell.join_requested.connect(_join)
	shell.reconnect_requested.connect(_reconnect)
	shell.leave_requested.connect(session.leave)
	shell.rematch_requested.connect(session.request_rematch)


func _exit_tree() -> void:
	get_viewport().disable_3d = _initial_3d_disabled


func _sync_world_rendering() -> void:
	# These two opaque screens cover the world. The Ready lineup has its
	# own viewport, and the in-match overlays still need the live arena.
	get_viewport().disable_3d = _initial_3d_disabled or shell.connect_panel.is_visible_in_tree() \
			or shell.party_lobby.is_visible_in_tree()


func _join(address: String) -> void:
	if session.join(address) == OK:
		shell.connect_panel.show_connecting(status.text)


func _reconnect() -> void:
	session.reconnect()
	if session.multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		shell.connect_panel.show_connecting(status.text)


func _show_status(message: String) -> void:
	status.text = message
	if shell.connect_panel.visible:
		shell.connect_panel.show_notice(message)
		shell.connect_panel.reconnect.visible = not session.last_address.is_empty()


func _render() -> void:
	if not session.local_pawn:
		_audio.offline()
		shell.show_connect()
		shell.connect_panel.reconnect.visible = not session.last_address.is_empty()
		if session.waiting_for_round:
			shell.connect_panel.show_connecting(status.text, true)
		_shown_phase = Phase.LOBBY
		_repick = false
		_clear_stats()
		return
	var view := session.match_view
	$Arena.set_night(view.lobby.get("night", false))
	var phase: int = view.get("phase", Phase.LOBBY)
	var local := session.local_pawn.read_state()
	_audio.present(view, local, session.arena)
	if phase == Phase.LOBBY:
		if not shell.party_lobby.visible:
			_capture_mouse(false)
		session.play_camera.listener.clear_current()
		overview.make_current()
		shell.render_party_lobby(view.lobby, local.slot, session.is_host())
		_shown_phase = phase
		_repick = false
		_clear_stats()
		return
	if phase != _shown_phase:
		if _shown_phase != Phase.COUNTDOWN:
			_clear_stats()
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
		shell.present_game(view, local, session.is_host())
	_render_scoreboard(view, phase)


func _winner_label(winner: int, ffa: bool) -> String:
	if winner < 0:
		return "Draw"
	if ffa:
		var player: Dictionary = session.match_view.lobby.players.get(winner, {})
		return "%s wins" % player.get("name", "Player %d" % (winner + 1))
	return "%s wins" % TEAM_NAMES[winner]


func _clear_stats() -> void:
	_score_signature = 0
	_show_stats = false
	shell.party_scoreboard.hide()


func _render_scoreboard(view: Dictionary, phase: int) -> void:
	var board = shell.party_scoreboard
	var result: bool = phase == Phase.SET_END or (phase == Phase.ROUND_END and not view.repick)
	board.mouse_filter = Control.MOUSE_FILTER_STOP if view.repick else Control.MOUSE_FILTER_IGNORE
	board.visible = result or (_show_stats and not shell.menu.visible and not shell.settings.visible)
	if not board.visible:
		return
	var signature := hash([phase, view.round, view.kos, view.deaths, view.damage,
		view.history.size(), view.team_wins, view.lobby.players])
	if signature == _score_signature:
		return
	_score_signature = signature
	var title := ""
	if result:
		var winner: int = view.set_winners[0] if view.set_winners.size() == 1 else -1
		title = _winner_label(winner, view.mode == &"left_on_read")
	board.render(view.history, view.lobby.players, view.kos, view.deaths, view.mode,
		view.team_wins, view.damage, session.local_pawn.read_state().slot, view.number, title)


func _local_pawn_changed(pawn: CharacterBody3D) -> void:
	if pawn == null:
		session.play_camera.listener.clear_current()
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


func _resume() -> void:
	shell.show_menu(false, false)
	_capture_mouse(true)


func _open_menu() -> void:
	_clear_stats()
	_capture_mouse(false)
	shell.show_menu(true, session.is_host() and session.match_view.get("practice", false))


func _settings_visibility() -> void:
	if shell.settings.visible:
		_capture_mouse(false)
	elif session.local_pawn and not shell.menu.visible and not reticle.visible \
			and session.match_view.get("phase") in [Phase.COUNTDOWN, Phase.LIVE]:
		_open_menu()


func _apply_mouse_look(relative: Vector2) -> void:
	var sensitivity: float = shell.settings.sensitivity
	sensitivity *= lerpf(1.,shell.settings.aim_sensitivity, session.play_camera.focus)
	_yaw = wrapf(_yaw - relative.x * sensitivity, -PI, PI)
	_pitch = clampf(_pitch - relative.y * sensitivity, -PeerSession.PITCH_LIMIT, PeerSession.PITCH_LIMIT)


func _input(event: InputEvent) -> void:
	if not session.local_pawn:
		return
	var phase: int = session.match_view.get("phase", Phase.LOBBY)
	if event.is_echo() and event.is_action(&"scoreboard") and phase in [Phase.LIVE, Phase.COUNTDOWN]:
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"menu"):
		if shell.settings.visible:
			shell.settings.hide()
		elif phase in [Phase.COUNTDOWN, Phase.LIVE]:
			if shell.menu.visible:
				_resume()
			else:
				_open_menu()
		else:
			return
		get_viewport().set_input_as_handled()
	elif phase in [Phase.LIVE, Phase.COUNTDOWN] and not shell.menu.visible and not shell.settings.visible:
		if not event.is_action(&"scoreboard"):
			return
		_show_stats = event.is_action_pressed(&"scoreboard")
		if _show_stats != shell.party_scoreboard.visible:
			_audio.play(&"board" if _show_stats else &"ui_back", -12., 65)
		_render_scoreboard(session.match_view, phase)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and session.local_pawn:
		if reticle.visible and session.match_view.get("phase") in [Phase.COUNTDOWN, Phase.LIVE]:
			_open_menu()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_apply_mouse_look(event.screen_relative)


func _physics_process(_delta: float) -> void:
	if not session.local_pawn:
		return
	var move := Vector2.ZERO
	var pressed := 0
	var firing := false
	var pace := 0
	var aiming := false
	var dealer := session.local_pawn._state.kit == &"akeel"
	var grill := session.local_pawn._state.kit == &"adham"
	var holding_ultimate := false
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		move = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
		aiming = Input.is_action_pressed(&"aim")
		if dealer:
			holding_ultimate = Input.is_action_pressed(&"ultimate")
			if Input.is_action_just_pressed(&"aim"):
				aiming = true
				pressed |= InputFrame.Action.FIRE
		pace = InputFrame.read_pace()
		firing = Input.is_action_pressed(&"fire")
		if Input.is_action_just_pressed(&"training_target"):
			session.place_target()
		for action: StringName in ACTION_BINDINGS:
			if Input.is_action_just_pressed(action):
				pressed |= ACTION_BINDINGS[action]
	_audio.controls(session.local_pawn._state, pressed, aiming and not (dealer or grill))
	session.set_local_input(move, _yaw, _pitch, pressed, aiming, pace, firing, holding_ultimate,
			grill and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED)

func _process(delta: float) -> void:
	var aiming := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_action_pressed(&"aim")
	if session.local_pawn and session.local_pawn._state.kit == &"akeel":
		aiming = false
	session.present_local_camera(_yaw, _pitch, aiming, delta, shell.settings.reduced_shake)
