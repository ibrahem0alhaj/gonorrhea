extends Node3D

const ACTION_BINDINGS := {
	&"jump": InputFrame.Action.JUMP,
	&"dash": InputFrame.Action.DASH,
	&"shoulder": InputFrame.Action.SHOULDER,
	&"fire": InputFrame.Action.FIRE,
	&"reload": InputFrame.Action.RELOAD,
	&"melee": InputFrame.Action.MELEE,
}

@onready var session: PeerSession = $Session
@onready var shell = $HUD/Shell
@onready var status: Label = $HUD/Status
@onready var reticle: Label = $HUD/Reticle
@onready var overview: Camera3D = $Overview

var _yaw := 0.0
var _pitch := 0.0
var _shown_phase := PeerSession.Phase.LOBBY


func _ready() -> void:
	session.status_changed.connect(func(message: String): status.text = message)
	session.local_pawn_changed.connect(_local_pawn_changed)
	session.view_changed.connect(_render)
	shell.host_requested.connect(session.host)
	shell.join_requested.connect(session.join)
	shell.leave_requested.connect(session.leave)
	shell.rematch_requested.connect(session.request_rematch)


func _render() -> void:
	if not session.local_pawn:
		shell.show_connect()
		_shown_phase = PeerSession.Phase.LOBBY
		return
	var view := session.match_view
	var phase: int = view.get("phase", PeerSession.Phase.LOBBY)
	var scores: Array = view.get("scores", [0, 0])
	var headline := "Waiting for opponent"
	match phase:
		PeerSession.Phase.COUNTDOWN:
			headline = "Round starts in %d" % ceili(view.seconds)
		PeerSession.Phase.LIVE:
			headline = "%ds left | First to %d" % [ceili(view.seconds), view.limit]
		PeerSession.Phase.ROUND_END, PeerSession.Phase.SET_END:
			headline = "Draw" if view.winner < 0 else "Player %d wins" % (view.winner + 1)
	var ended := phase == PeerSession.Phase.SET_END
	if ended and _shown_phase != phase:
		_capture_mouse(false)
	elif _shown_phase == PeerSession.Phase.SET_END and phase == PeerSession.Phase.COUNTDOWN:
		_capture_mouse(true)
	_shown_phase = phase
	var local := session.local_pawn.read_state()
	var players := "%s   |   %s\nYou are Player %d  ·  Ammo %d" % [
		_player_label(0, view), _player_label(1, view), local.slot + 1, local.ammo,
	]
	if local.cooldowns.get(&"reload", 0.0) > 0.0:
		players += " (reloading)"
	shell.render_match(headline, "P1 %d  —  %d P2" % [scores[0], scores[1]], players, ended)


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
	_capture_mouse(true)


func _capture_mouse(enabled: bool) -> void:
	if enabled:
		var focused := get_viewport().gui_get_focus_owner()
		if focused:
			focused.release_focus()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if enabled else Input.MOUSE_MODE_VISIBLE
	reticle.visible = enabled


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"menu") and session.local_pawn:
		_capture_mouse(false)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and session.local_pawn:
		_capture_mouse(false)


func _unhandled_input(event: InputEvent) -> void:
	if session.local_pawn and event is InputEventMouseButton and event.pressed \
			and session.match_view.get("phase") != PeerSession.Phase.SET_END:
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
