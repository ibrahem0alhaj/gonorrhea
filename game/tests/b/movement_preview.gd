extends Node3D

@onready var pawn = $Pawn
@onready var status: Label = $HUD/Status

var _yaw := 0.0
var _pitch := -0.1
var _seq := 0


func _ready() -> void:
	pawn.set_local_camera(true)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"menu"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw = wrapf(_yaw - event.relative.x * 0.0025, -PI, PI)
		_pitch = clampf(_pitch - event.relative.y * 0.0025, -pawn.PITCH_LIMIT, pawn.PITCH_LIMIT)


func _physics_process(delta: float) -> void:
	var frame := InputFrame.new()
	frame.seq = _seq
	_seq += 1
	frame.yaw = _yaw
	frame.pitch = _pitch
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		frame.move = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
		if Input.is_action_pressed(&"aim"):
			frame.held |= InputFrame.Action.AIM
		frame.held |= InputFrame.read_pace()
		if Input.is_action_just_pressed(&"slide"):
			frame.pressed |= InputFrame.Action.SLIDE
		if Input.is_action_just_pressed(&"jump"):
			frame.pressed |= InputFrame.Action.JUMP
		if Input.is_action_just_pressed(&"dash"):
			frame.pressed |= InputFrame.Action.DASH
		if Input.is_action_just_pressed(&"shoulder"):
			frame.pressed |= InputFrame.Action.SHOULDER
	pawn.step(frame, delta)
	var speed := Vector2(pawn.velocity.x, pawn.velocity.z).length()
	var cooldown: float = pawn.read_state().cooldowns[&"dash"]
	status.text = "Speed %.1f m/s  |  Dash %s" % [speed, "%.1fs" % cooldown if cooldown > 0.0 else "ready"]
