extends Node3D

@onready var pawn = $Pawn
@onready var overview: Camera3D = $Overview
@onready var status: Label = $HUD/Status

var starts: Array[Marker3D] = []
var start_index := 0
var walking := false
var yaw := 0.0
var pitch := -0.1
var seq := 0


func _ready() -> void:
	var colors := [Color.CYAN, Color.CORAL, Color.WHITE]
	for bank in $Arena/Spawns.get_children():
		for marker in bank.get_children():
			starts.append(marker as Marker3D)
			var disc := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.55
			mesh.bottom_radius = 0.55
			mesh.height = 0.035
			var material := StandardMaterial3D.new()
			material.albedo_color = colors[bank.get_index()]
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mesh.material = material
			disc.mesh = mesh
			marker.add_child(disc)
			disc.position.y = 0.04
	_reset_start()
	_show_overview()


func _reset_start() -> void:
	var marker := starts[start_index]
	yaw = marker.global_rotation.y
	pitch = -0.1
	var spawn_state := PawnState.new()
	spawn_state.position = marker.global_position
	spawn_state.yaw = yaw
	pawn.apply_state(spawn_state)
	status.text = "%s / %s (%d/%d)  |  V view  ·  R next spawn  ·  WASD · Alt walk · Shift sprint · Ctrl slide · Space jump · C dash · Q shoulder" % [marker.get_parent().name, marker.name, start_index + 1, starts.size()]


func _show_overview() -> void:
	walking = false
	pawn.set_local_camera(false)
	overview.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_V:
			if walking:
				_show_overview()
			else:
				walking = true
				pawn.set_local_camera(true)
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.keycode == KEY_R:
			start_index = (start_index + 1) % starts.size()
			_reset_start()
	elif event is InputEventMouseMotion and walking:
		yaw = wrapf(yaw - event.relative.x * 0.0025, -PI, PI)
		pitch = clampf(pitch - event.relative.y * 0.0025, -pawn.PITCH_LIMIT, pawn.PITCH_LIMIT)
	if event.is_action_pressed(&"menu"):
		_show_overview()


func _physics_process(delta: float) -> void:
	if not walking:
		return
	var frame := InputFrame.new()
	frame.seq = seq
	seq += 1
	frame.yaw = yaw
	frame.pitch = pitch
	frame.move = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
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
