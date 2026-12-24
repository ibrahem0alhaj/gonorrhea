extends Node3D

const LobbyPanel := preload("res://core/lobby_panel.gd")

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
var _lobby_panel: LobbyPanel
var _return_button: Button
var _shown_phase := PeerSession.Phase.LOBBY


func _ready() -> void:
	_lobby_panel = LobbyPanel.new()
	_lobby_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_lobby_panel.position = Vector2(16, 45)
	$HUD.add_child(_lobby_panel)
	_lobby_panel.hide()
	_lobby_panel.kit_selected.connect(session.set_lobby_kit)
	_lobby_panel.ready_selected.connect(session.set_lobby_ready)
	_lobby_panel.mode_selected.connect(session.set_lobby_mode)
	_lobby_panel.start_requested.connect(session.request_start)
	_lobby_panel.leave_requested.connect(session.leave)
	_return_button = Button.new()
	_return_button.text = "Back to lobby"
	_return_button.position = Vector2(16, 45)
	$HUD.add_child(_return_button)
	_return_button.pressed.connect(session.request_lobby)
	_return_button.hide()
	session.status_changed.connect(func(message: String): status.text = message)
	session.local_pawn_changed.connect(_local_pawn_changed)
	session.view_changed.connect(_render)
	shell.host_requested.connect(session.host)
	shell.join_requested.connect(session.join)
	shell.leave_requested.connect(session.leave)
	shell.rematch_requested.connect(session.request_rematch)


func _render() -> void:
	_return_button.hide()
	if not session.local_pawn:
		_lobby_panel.hide()
		shell.show()
		shell.show_connect()
		_shown_phase = PeerSession.Phase.LOBBY
		return
	var view := session.match_view
	var phase: int = view.get("phase", PeerSession.Phase.LOBBY)
	if phase == PeerSession.Phase.LOBBY:
		if not _lobby_panel.visible:
			_capture_mouse(false)
		overview.make_current()
		shell.hide()
		_lobby_panel.show()
		_lobby_panel.render(view, multiplayer.get_unique_id(), session.is_host())
		_shown_phase = phase
		return

	_lobby_panel.hide()
	shell.show()
	var ffa: bool = view.mode == &"left_on_read"
	var headline := ""
	match phase:
		PeerSession.Phase.COUNTDOWN:
			headline = "Round starts in %d" % ceili(view.seconds)
		PeerSession.Phase.LIVE:
			headline = "Solo practice" if view.practice else "%ds left | First to %d" % [ceili(view.seconds), view.limit]
		PeerSession.Phase.ROUND_END, PeerSession.Phase.SET_END:
			var label := "Player" if ffa or view.members.size() == 2 else "Team"
			headline = "Draw" if view.winner < 0 else "%s %d wins" % [label, view.winner + 1]
	var ended := phase == PeerSession.Phase.SET_END
	if ended and _shown_phase != phase:
		_capture_mouse(false)
	elif _shown_phase in [PeerSession.Phase.LOBBY, PeerSession.Phase.SET_END]:
		session.local_pawn.camera.make_current()
		_yaw = session.local_pawn.rotation.y
		_pitch = 0.0
		_capture_mouse(true)
	_shown_phase = phase

	var local := session.local_pawn.read_state()
	var scores: Array = view.scores
	var labels := PackedStringArray()
	var standings := PackedStringArray()
	var ordered: Array = view.members.values()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary): return a.slot < b.slot)
	for member: Dictionary in ordered:
		labels.append(_player_label(member.slot, view))
		if ffa:
			standings.append("P%d %d" % [member.slot + 1, scores[member.slot]])
	var score_text := "P1 %d  —  %d P2" % [scores[0], scores[1]]
	if ffa:
		score_text = "   ".join(standings)
	elif ordered.size() > 2:
		score_text = "Team 1 %d  —  %d Team 2" % [scores[0], scores[1]]
	if view.practice:
		score_text = ""
	var rows := PackedStringArray()
	for offset in range(0, labels.size(), 3):
		rows.append("  |  ".join(labels.slice(offset, offset + 3)))
	rows.append("You are Player %d  ·  Ammo %d%s" % [local.slot + 1, local.ammo,
		" (reloading)" if local.cooldowns.get(&"reload", 0.0) > 0.0 else ""])
	var players := "\n".join(rows)
	_return_button.visible = view.practice and not reticle.visible
	shell.render_match(headline, score_text, players, ended)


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


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"menu") and session.local_pawn:
		_capture_mouse(false)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and session.local_pawn:
		_capture_mouse(false)


func _unhandled_input(event: InputEvent) -> void:
	if session.local_pawn and event is InputEventMouseButton and event.pressed \
			and session.match_view.get("phase") in [PeerSession.Phase.COUNTDOWN, PeerSession.Phase.LIVE]:
		_capture_mouse(true)
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw = wrapf(_yaw - event.relative.x * 0.0025, -PI, PI)
		_pitch = clampf(_pitch - event.relative.y * 0.0025, -PeerSession.PITCH_LIMIT, PeerSession.PITCH_LIMIT)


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
