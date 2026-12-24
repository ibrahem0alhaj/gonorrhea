extends Node3D

@onready var session: PeerSession = $Session
@onready var panel: PanelContainer = $HUD/ConnectionPanel
@onready var address: LineEdit = $HUD/ConnectionPanel/Rows/Address
@onready var status: Label = $HUD/Status
@onready var overview: Camera3D = $Overview

var _yaw := 0.0
var _pitch := 0.0


func _ready() -> void:
	session.status_changed.connect(_show_status)
	session.local_pawn_changed.connect(_local_pawn_changed)
	$HUD/ConnectionPanel/Rows/Buttons/Host.pressed.connect(session.host)
	$HUD/ConnectionPanel/Rows/Buttons/Join.pressed.connect(func(): session.join(address.text.strip_edges()))
	$HUD/ConnectionPanel/Rows/Buttons/Leave.pressed.connect(session.leave)


func _show_status(message: String) -> void:
	status.text = message
	if session.local_pawn:
		status.text += " | Esc: connection menu"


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
	panel.visible = not enabled


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"menu"):
		_capture_mouse(false)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and session.local_pawn:
		_capture_mouse(false)


func _unhandled_input(event: InputEvent) -> void:
	if session.local_pawn and event is InputEventMouseButton and event.pressed:
		_capture_mouse(true)
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw = wrapf(_yaw - event.relative.x * 0.0025, -PI, PI)
		_pitch = clampf(_pitch - event.relative.y * 0.0025, -PeerSession.PITCH_LIMIT, PeerSession.PITCH_LIMIT)


func _physics_process(_delta: float) -> void:
	if not session.local_pawn:
		return
	var move := Vector2.ZERO
	var pressed := 0
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		move = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
		if Input.is_action_just_pressed(&"jump"):
			pressed |= InputFrame.Action.JUMP
		if Input.is_action_just_pressed(&"dash"):
			pressed |= InputFrame.Action.DASH
		if Input.is_action_just_pressed(&"shoulder"):
			pressed |= InputFrame.Action.SHOULDER
	session.set_local_input(move, _yaw, _pitch, pressed)
