extends CharacterBody3D

const MOVE_SPEED := 7.0
const GRAVITY := 24.0
const JUMP_SPEED := 7.4
const DASH_SPEED := 20.0
const DASH_DURATION := 0.2
const DASH_COOLDOWN := 5.0
const PITCH_LIMIT := deg_to_rad(75.0)
const CAMERA_DISTANCE := 3.8
const SHOULDER_OFFSET := 0.72
const HIP_FOV := 75.0
const AIM_FOV := 55.0
const SHOVE_DURATION := 0.2
const SHOVE_DISTANCE := 3.0
const SHOVE_IMMUNITY := 0.65

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D

var aim_pitch := 0.0
var aiming := false
var shoulder_sign := 1.0
var host_combat := false
var _local_camera := false
var _camera_fraction := 1.0
var _camera_shape := SphereShape3D.new()
var _state := PawnState.new()
var _dash_direction := Vector3.ZERO
var _shove_direction := Vector3.ZERO


func _ready() -> void:
	_camera_shape.radius = 0.22
	set_local_camera(_local_camera)


func set_local_camera(enabled: bool) -> void:
	_local_camera = enabled
	if is_node_ready():
		if enabled:
			camera.make_current()
		else:
			camera.clear_current(false)


# Called once per physics tick by the local preview or a future simulation driver.
func step(input_frame: InputFrame, delta: float) -> void:
	rotation.y = wrapf(input_frame.yaw, -PI, PI)
	aim_pitch = clampf(input_frame.pitch, -PITCH_LIMIT, PITCH_LIMIT)
	aiming = (input_frame.held & InputFrame.Action.AIM) != 0
	var pressed := input_frame.pressed
	var direction := Vector3(input_frame.move.x, 0.0, input_frame.move.y).limit_length()
	direction = direction.rotated(Vector3.UP, rotation.y)
	if _state.hp <= 0.0:
		pressed &= InputFrame.Action.SHOULDER
		direction = Vector3.ZERO

	var cooldown := maxf(0.0, _state.cooldowns.get(&"dash", 0.0) - delta)
	var active := float(_state.cooldowns.get(&"dash_active", 0.0))
	var shove := float(_state.cooldowns.get(&"shove_active", 0.0))
	if pressed & InputFrame.Action.DASH and cooldown <= 0.0 and shove <= 0.0:
		_dash_direction = direction.normalized() if not direction.is_zero_approx() else -basis.z
		active = DASH_DURATION
		cooldown = DASH_COOLDOWN

	if is_on_floor() and pressed & InputFrame.Action.JUMP:
		velocity.y = JUMP_SPEED
	elif not is_on_floor():
		velocity.y -= GRAVITY * delta

	var horizontal := direction * MOVE_SPEED
	if shove > 0.00001:
		# Average the linear deceleration over this tick to cover 3 m on open floor.
		var elapsed := minf(shove, delta)
		var distance := 2.0 * SHOVE_DISTANCE * elapsed * (shove - elapsed * 0.5) / (SHOVE_DURATION * SHOVE_DURATION)
		horizontal = _shove_direction * (distance / delta)
		shove -= elapsed
	elif active > 0.00001 and _state.hp > 0.0:
		horizontal = _dash_direction * DASH_SPEED
		active = maxf(0.0, active - delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()
	if is_on_wall():
		active = 0.0
		shove = 0.0
	_state.cooldowns[&"dash"] = cooldown
	_state.cooldowns[&"dash_active"] = active
	if host_combat or _state.cooldowns.has(&"shove_immunity"):
		_state.cooldowns[&"shove_active"] = shove
		_state.cooldowns[&"shove_immunity"] = maxf(0.0, _state.cooldowns.get(&"shove_immunity", 0.0) - delta)

	if _local_camera or host_combat:
		if pressed & InputFrame.Action.SHOULDER:
			shoulder_sign *= -1.0
		_update_camera(delta)


func apply_shove(direction: Vector3) -> void:
	if _state.cooldowns.get(&"shove_immunity", 0.0) > 0.0:
		return
	_shove_direction = Vector3(direction.x, 0.0, direction.z).normalized()
	var initial_velocity := _shove_direction * (2.0 * SHOVE_DISTANCE / SHOVE_DURATION)
	velocity.x = initial_velocity.x
	velocity.z = initial_velocity.z
	_state.cooldowns[&"shove_active"] = SHOVE_DURATION
	_state.cooldowns[&"shove_immunity"] = SHOVE_IMMUNITY
	_state.cooldowns[&"dash_active"] = 0.0


func _update_camera(delta: float) -> void:
	camera_pivot.rotation.x = aim_pitch
	camera.fov = AIM_FOV if aiming else HIP_FOV
	var offset := Vector3(shoulder_sign * SHOULDER_OFFSET, 0.0, CAMERA_DISTANCE)
	# Sweep the entire offset, including the shoulder, so side walls also block the camera.
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _camera_shape
	query.transform = Transform3D(Basis.IDENTITY, camera_pivot.global_position)
	query.motion = camera_pivot.global_basis * offset
	query.collision_mask = GameContract.WORLD_LAYER
	var safe := get_world_3d().direct_space_state.cast_motion(query)[0]
	_camera_fraction = minf(safe, move_toward(_camera_fraction, 1.0, 4.0 * delta))
	camera.position = offset * _camera_fraction


func apply_state(state: PawnState) -> void:
	global_position = state.position
	velocity = state.velocity
	rotation.y = state.yaw
	_state.slot = state.slot
	_state.kit = state.kit
	_state.team = state.team
	_state.hp = state.hp
	_state.shield = state.shield
	_state.ammo = state.ammo
	_state.cooldowns = state.cooldowns.duplicate()
	_dash_direction = Vector3(velocity.x, 0.0, velocity.z).normalized()
	_shove_direction = _dash_direction


func read_state() -> PawnState:
	var state := PawnState.new()
	state.slot = _state.slot
	state.kit = _state.kit
	state.team = _state.team
	state.position = global_position
	state.velocity = velocity
	state.yaw = rotation.y
	state.hp = _state.hp
	state.shield = _state.shield
	state.ammo = _state.ammo
	state.cooldowns = _state.cooldowns.duplicate()
	return state
