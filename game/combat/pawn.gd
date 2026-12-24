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
const SHOVE_TIME_EPSILON := 0.00001
const SHOVE_DISTANCE := 3.0
const MAX_SHOVE_DISTANCE := 5.0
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
var skill_move_direction := Vector3.ZERO
var dashed_this_step := false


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
	skill_move_direction = direction.normalized()
	dashed_this_step = false
	var charging: bool = _state.cooldowns.get(&"charge_windup", 0.0) > 0.0 or _state.cooldowns.get(&"charge_active", 0.0) > 0.0
	if _state.hp <= 0.0 or charging:
		pressed &= InputFrame.Action.SHOULDER
		direction = Vector3.ZERO

	var cooldown := maxf(0.0, _state.cooldowns.get(&"dash", 0.0) - delta)
	var active := float(_state.cooldowns.get(&"dash_active", 0.0))
	var shove := float(_state.cooldowns.get(&"shove_active", 0.0))
	# Normalize snapshots that still contain an expired timer residue.
	if shove <= SHOVE_TIME_EPSILON:
		shove = 0.0
	var shove_velocity := Vector3.ZERO
	var was_shoved := shove > 0.0
	if pressed & InputFrame.Action.DASH and cooldown <= 0.0 and shove <= 0.0:
		_dash_direction = direction.normalized() if not direction.is_zero_approx() else -basis.z
		active = DASH_DURATION
		cooldown = DASH_COOLDOWN

	if is_on_floor() and pressed & InputFrame.Action.JUMP:
		velocity.y = JUMP_SPEED
	elif not is_on_floor():
		velocity.y -= GRAVITY * delta

	var speed_scale := 1.45 if _state.cooldowns.get(&"sole_mate", 0.0) > 0.0 else 1.0
	var horizontal := direction * MOVE_SPEED * speed_scale
	if _state.cooldowns.get(&"ayran_slow", 0.0) > 0.0:
		var prior := Vector3(velocity.x, 0.0, velocity.z).limit_length(MOVE_SPEED * speed_scale * 0.7)
		horizontal = (horizontal * 0.7).lerp(prior, exp(-16.0 * delta))
	if was_shoved:
		# Integrate the falling speed over this tick, then retain its end value
		# in velocity so a snapshot preserves the remaining impulse.
		var elapsed := minf(shove, delta)
		var remaining := shove - elapsed
		if remaining <= SHOVE_TIME_EPSILON:
			remaining = 0.0
		var start_velocity := Vector3(velocity.x, 0.0, velocity.z)
		shove_velocity = start_velocity * (remaining / shove)
		horizontal = (start_velocity + shove_velocity) * (0.5 * elapsed / delta)
		shove = remaining
	elif active > 0.00001 and _state.hp > 0.0 and not charging:
		dashed_this_step = true
		horizontal = _dash_direction * DASH_SPEED
		active = maxf(0.0, active - delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()
	if is_on_wall():
		active = 0.0
		shove = 0.0
	if was_shoved and not is_on_wall():
		velocity.x = shove_velocity.x
		velocity.z = shove_velocity.z
	_state.cooldowns[&"dash"] = cooldown
	_state.cooldowns[&"dash_active"] = active
	if host_combat or _state.cooldowns.has(&"shove_immunity"):
		_state.cooldowns[&"shove_active"] = shove
		_state.cooldowns[&"shove_immunity"] = maxf(0.0, _state.cooldowns.get(&"shove_immunity", 0.0) - delta)

	if _local_camera or host_combat:
		if pressed & InputFrame.Action.SHOULDER:
			shoulder_sign *= -1.0
		_update_camera(delta)


func apply_shove(direction: Vector3, distance: float = SHOVE_DISTANCE) -> void:
	if _state.cooldowns.get(&"shove_immunity", 0.0) > 0.0:
		return
	var horizontal := Vector3(direction.x, 0.0, direction.z).normalized()
	var initial_velocity := horizontal * (2.0 * clampf(distance, 0.0, MAX_SHOVE_DISTANCE) / SHOVE_DURATION)
	velocity.x = initial_velocity.x
	velocity.z = initial_velocity.z
	_state.cooldowns[&"shove_active"] = SHOVE_DURATION
	_state.cooldowns[&"shove_immunity"] = SHOVE_IMMUNITY
	_state.cooldowns[&"dash_active"] = 0.0


func sweep_charge(direction: Vector3, distance: float) -> KinematicCollision3D:
	# Follow walkable inclines. Use short sweeps so a
	# blink crossing the crest doesn't continue climbing into empty air.
	var collision: KinematicCollision3D
	var steps := maxi(1, ceili(distance / 0.35))
	for i in steps:
		collision = move_and_collide(direction * (distance / steps))
		if collision and collision.get_collider() is StaticBody3D and collision.get_normal().y >= cos(floor_max_angle):
			var remainder := collision.get_remainder()
			var tangent := remainder.slide(collision.get_normal()).normalized()
			collision = move_and_collide(tangent * remainder.length())
		if collision:
			break
	_update_camera(0.0)
	return collision


func blink(direction: Vector3, distance: float) -> void:
	sweep_charge(direction, distance)
	velocity = Vector3.ZERO
	_state.cooldowns.erase(&"dash_active")
	reset_physics_interpolation()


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
