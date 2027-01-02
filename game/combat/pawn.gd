extends CharacterBody3D

const Profile := preload("res://combat/movement_profile.gd")
const Gait := PawnState.Gait
const SLIDE_HEIGHT := 1.1
const JUMP_BUFFER := .13
const LEDGE_GRACE := .095
const SLIDE_BUFFER := .15
const SLIDE_RECOVERY := .48
const MOTION_TIMERS := [&"jump_buffer", &"ledge_grace", &"slide_buffer", &"slide_active", &"slide_recovery"]
const GRAVITY := 24.0
const JUMP_SPEED := 7.4
const DASH_SPEED := 20.0
const DASH_DURATION := 0.2
const DASH_COOLDOWN := 7.0
const BLINK_RANGE := 5.0
const PITCH_LIMIT := deg_to_rad(75.0)
const CAMERA_DISTANCE := 3.8
const SHOULDER_OFFSET := 0.72
const HIP_FOV := 71.0
const AIM_FOV := 51.0
const SHOVE_DURATION := 0.2
const SHOVE_TIME_EPSILON := 0.00001
const SHOVE_DISTANCE := 3.0
const MAX_SHOVE_DISTANCE := 5.0
const SHOVE_IMMUNITY := 0.65

@onready var collider: CollisionShape3D = $CollisionShape3D
@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D

var profile: Profile = Profile.for_kit(&"")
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


# Host simulation and prediction both consume this exact path. Movement
# timers live on PawnState so replay starts from the acknowledged action.
func step(input_frame: InputFrame, delta: float) -> void:
	rotation.y = wrapf(input_frame.yaw, -PI, PI)
	aim_pitch = clampf(input_frame.pitch, -PITCH_LIMIT, PITCH_LIMIT)
	aiming = _state.kit != &"akeel" and (input_frame.held & InputFrame.Action.AIM) != 0
	var pressed := input_frame.pressed
	var direction := Vector3(input_frame.move.x, 0.0, input_frame.move.y).limit_length()
	direction = direction.rotated(Vector3.UP, rotation.y)
	skill_move_direction = direction.normalized()
	dashed_this_step = false
	var charging: bool = _state.cooldowns.get(&"charge_windup", 0.0) > 0.0 or _state.cooldowns.get(&"charge_active", 0.0) > 0.0
	if _state.hp <= 0.0 or charging:
		pressed &= InputFrame.Action.SHOULDER
		direction = Vector3.ZERO

	var timers := _state.cooldowns
	var dealer := _state.kit == &"akeel"
	var grill := _state.kit == &"adham"
	if grill and timers.get(&"outage", 0.) > 0.:
		pressed &= ~InputFrame.Action.DASH
	if dealer and (timers.get(&"credit_limit", 0.) > 0. or timers.get(&"royal", 0.) > 0. or timers.get(&"outage", 0.) > 0.):
		pressed &= ~InputFrame.Action.DASH
	var cooldown := maxf(0.0, timers.get(&"dash", 0.0) - delta)
	var active := float(timers.get(&"dash_active", 0.0))
	var shove := float(timers.get(&"shove_active", 0.0))
	if shove <= SHOVE_TIME_EPSILON:
		shove = 0.0
	var shove_velocity := Vector3.ZERO
	var was_shoved := shove > 0.0
	var locked := _state.hp <= 0.0 or charging or was_shoved
	var low := _state.gait == Gait.SLIDE
	var blocked := low and not _room_to_stand()
	var grounded := is_on_floor() and velocity.y <= .01
	var current := Vector3(velocity.x, 0., velocity.z)
	if not locked and not blocked and pressed & InputFrame.Action.DASH and cooldown <= 0.0 \
			and timers.get(&"melee_windup", 0.) <= 0.:
		_dash_direction = direction.normalized() if not direction.is_zero_approx() else -basis.z
		if dealer or grill:
			# A/D chooses the side. With no strafe input, go toward the active shoulder.
			_dash_direction = basis.x * (signf(input_frame.move.x) if absf(input_frame.move.x) > .1 else shoulder_sign)
			active = DASH_DURATION
			cooldown = GameContract.dash_time(_state.kit)
		elif _state.kit == &"ibrahim":
			# Sweep the full standing capsule along the route, even out of a slide.
			# Retain vertical momentum so a mid-air blink cannot cancel gravity.
			if timers.get(&"outage", 0.) <= 0. and timers.get(&"emp_boot", 0.) <= 0.:
				var start := global_position
				_cancel_movement()
				sweep_charge(_dash_direction, BLINK_RANGE)
				if start.distance_squared_to(global_position) > .0004:
					cooldown = GameContract.dash_time(_state.kit)
					dashed_this_step = true
					reset_physics_interpolation()
		else:
			active = .30 if _state.kit == &"omar" else DASH_DURATION
			cooldown = GameContract.dash_time(_state.kit)
	if locked:
		active = 0.
	var dashing := active > SHOVE_TIME_EPSILON
	var slow: bool = timers.get(&"ayran_slow", 0.0) > 0.0
	var gait := _pace(input_frame.held, direction)
	var goal := direction * _pace_speed(gait)
	var jump := _wants_jump(pressed, grounded, locked, blocked, delta)
	var slide := _wants_slide(pressed, grounded, locked or dashing or dashed_this_step or jump or slow,
			gait, current, delta)
	if jump:
		velocity.y = JUMP_SPEED
		if low:
			current = current.limit_length(profile.sprint * 1.12)
	elif not grounded:
		velocity.y -= GRAVITY * (1.25 if velocity.y < 0.0 else 1.0) * delta

	var horizontal := Vector3.ZERO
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
	elif dashed_this_step:
		horizontal = Vector3.ZERO
	elif dashing:
		dashed_this_step = true
		horizontal = _dash_direction * (18. if _state.kit == &"omar" else DASH_SPEED)
		active = maxf(0.0, active - delta)
	elif locked:
		gait = Gait.IDLE
	elif slide:
		horizontal = _glide(current, direction, delta)
	elif blocked:
		# Under a low overhang keep a slow exit, never force the capsule through it.
		horizontal = direction * profile.walk
	elif slow:
		var cap := profile.run * .7
		horizontal = (goal * .7).limit_length(cap).lerp(current.limit_length(cap), exp(-16.0 * delta))
	else:
		horizontal = _accelerate(current, goal, grounded and not jump, delta)
	_set_gait(Gait.SLIDE if slide or blocked or (dealer and dashing) else gait)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()
	if is_on_wall():
		active = 0.0
		shove = 0.0
		if slide and get_wall_normal().dot(horizontal.normalized()) < -.36:
			_end_slide()
			if _room_to_stand():
				_set_gait(Gait.IDLE)
	elif dashing and active <= SHOVE_TIME_EPSILON:
		# Keep the established four-metre dash, without coasting at dash speed.
		velocity.x = goal.x
		velocity.z = goal.z
	if dashed_this_step and _state.kit == &"ibrahim":
		velocity.x = goal.x
		velocity.z = goal.z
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


func _pace(held: int, direction: Vector3) -> PawnState.Gait:
	if direction.is_zero_approx():
		return Gait.IDLE
	if aiming or held & InputFrame.Action.WALK:
		return Gait.WALK
	return Gait.SPRINT if held & InputFrame.Action.SPRINT else Gait.RUN


func _pace_speed(gait: PawnState.Gait) -> float:
	match gait:
		Gait.WALK: return profile.walk
		Gait.SPRINT: return profile.sprint
		_: return profile.run


func _accelerate(current: Vector3, goal: Vector3, grounded: bool, delta: float) -> Vector3:
	if not grounded:
		# Keep take-off momentum. Steering costs speed, releasing input coasts.
		if goal.is_zero_approx():
			return current.move_toward(Vector3.ZERO, 3.2 * delta)
		var carry := maxf(0., current.dot(goal.normalized()) - goal.length())
		var target := goal + goal.normalized() * maxf(0., carry - 2. * delta)
		return current.move_toward(target, profile.air_control * delta)
	var braking := goal.length_squared() < current.length_squared() or current.dot(goal) < 0.
	return current.move_toward(goal, (profile.braking if braking else profile.acceleration) * delta)


func _wants_jump(pressed: int, grounded: bool, locked: bool, blocked: bool, delta: float) -> bool:
	var timers := _state.cooldowns
	var grace := _age(&"ledge_grace", delta)
	var buffer := _age(&"jump_buffer", delta)
	if locked:
		timers.erase(&"ledge_grace")
		timers.erase(&"jump_buffer")
		return false
	if grounded:
		grace = LEDGE_GRACE
		timers[&"ledge_grace"] = grace
	if pressed & InputFrame.Action.JUMP:
		buffer = JUMP_BUFFER
		timers[&"jump_buffer"] = buffer
	if grace > 0. and buffer > 0. and not blocked:
		timers.erase(&"jump_buffer")
		timers.erase(&"ledge_grace")
		return true
	return false


func _wants_slide(pressed: int, grounded: bool, cancel: bool, gait: PawnState.Gait,
		current: Vector3, delta: float) -> bool:
	var timers := _state.cooldowns
	var recovery := _age(&"slide_recovery", delta)
	var buffer := _age(&"slide_buffer", delta)
	var moving := float(timers.get(&"slide_active", 0.)) > 0.
	if cancel or (moving and not grounded):
		_end_slide()
		return false
	if moving:
		var downhill := current.normalized().dot(get_floor_normal())
		var left := _age(&"slide_active", delta * clampf(1. - downhill * .60, .66, 1.4))
		if left > 0. and current.length() > profile.walk:
			return true
		timers[&"slide_recovery"] = SLIDE_RECOVERY
		timers.erase(&"slide_active")
		return false
	if recovery > 0.:
		return false
	if pressed & InputFrame.Action.SLIDE:
		buffer = SLIDE_BUFFER
		timers[&"slide_buffer"] = buffer
	if buffer <= 0. or not grounded or gait == Gait.WALK or current.length() < profile.run * .8:
		return false
	timers.erase(&"slide_buffer")
	timers[&"slide_active"] = profile.slide_time
	return true


func _glide(current: Vector3, intent: Vector3, delta: float) -> Vector3:
	var dir := current.normalized()
	var speed := current.length()
	if _state.gait != Gait.SLIDE:
		speed = maxf(speed, profile.slide_speed)
	var braking := dir.dot(intent) < -.55
	if not intent.is_zero_approx() and not braking:
		var steer := profile.turn_rate * delta
		dir = dir.rotated(Vector3.UP, clampf(dir.signed_angle_to(intent, Vector3.UP), -steer, steer))
	# Gravity acts along the grade. A flat slide tapers into running pace.
	var friction := profile.run * 1.19 + (profile.braking * .9 if braking else 0.)
	var downhill := dir.dot(get_floor_normal())
	speed = clampf(speed + (downhill * 29. - friction) * delta, 0., profile.slide_speed * 1.14)
	return dir * speed


func _age(key: StringName, elapsed: float) -> float:
	var timers := _state.cooldowns
	var left: float = timers.get(key, 0.)
	if left <= 0.:
		return 0.
	left -= elapsed
	if left <= .00001:
		timers.erase(key)
		return 0.
	timers[key] = left
	return left


func _end_slide() -> void:
	if _state.cooldowns.get(&"slide_active", 0.) > 0.:
		_state.cooldowns[&"slide_recovery"] = SLIDE_RECOVERY
	_state.cooldowns.erase(&"slide_active")
	_state.cooldowns.erase(&"slide_buffer")


func _cancel_movement() -> void:
	_end_slide()
	_state.cooldowns.erase(&"jump_buffer")
	_state.cooldowns.erase(&"ledge_grace")
	if _state.gait == Gait.SLIDE and _room_to_stand():
		_set_gait(Gait.IDLE)


func _room_to_stand() -> bool:
	return not test_move(global_transform, Vector3.UP * (GameContract.CAPSULE_HEIGHT - SLIDE_HEIGHT))


func _set_gait(next: PawnState.Gait) -> void:
	var low := next == Gait.SLIDE
	if low != (_state.gait == Gait.SLIDE):
		var shape := collider.shape as CapsuleShape3D
		shape.height = SLIDE_HEIGHT if low else GameContract.CAPSULE_HEIGHT
		collider.position.y = shape.height * .5
		camera_pivot.position.y = .88 if low else 1.5
	_state.gait = next


func apply_shove(direction: Vector3, distance: float = SHOVE_DISTANCE) -> void:
	if _state.cooldowns.get(&"shove_immunity", 0.0) > 0.0:
		return
	var horizontal := Vector3(direction.x, 0.0, direction.z).normalized()
	if _state.kit == &"omar":
		distance *= .65
	var initial_velocity := horizontal * (2.0 * clampf(distance, 0.0, MAX_SHOVE_DISTANCE) / SHOVE_DURATION)
	velocity.x = initial_velocity.x
	velocity.z = initial_velocity.z
	_state.cooldowns[&"shove_active"] = SHOVE_DURATION
	_state.cooldowns[&"shove_immunity"] = SHOVE_IMMUNITY
	_state.cooldowns[&"dash_active"] = 0.0
	_cancel_movement()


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
	_cancel_movement()
	reset_physics_interpolation()


func boom_length() -> float:
	return 4.22 if _state.kit == &"omar" else CAMERA_DISTANCE


func _update_camera(delta: float) -> void:
	camera_pivot.rotation.x = aim_pitch
	camera.fov = AIM_FOV if aiming else HIP_FOV
	var width := .93 if _state.kit == &"omar" else SHOULDER_OFFSET
	var offset := Vector3(shoulder_sign * width, 0., boom_length())
	# Sweep the entire offset, including the shoulder, so side walls also block the camera.
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _camera_shape
	query.transform = Transform3D(Basis.IDENTITY, camera_pivot.global_position)
	query.motion = camera_pivot.global_basis * offset
	query.collision_mask = GameContract.WORLD_LAYER
	var safe := get_world_3d().direct_space_state.cast_motion(query)[0]
	_camera_fraction = minf(safe, lerpf(_camera_fraction, 1., 1. - exp(-10. * delta)))
	camera.position = offset * _camera_fraction


func apply_state(state: PawnState) -> void:
	if _state.kit != state.kit:
		profile = Profile.for_kit(state.kit)
		(collider.shape as CapsuleShape3D).radius = .53 if state.kit == &"omar" else GameContract.CAPSULE_RADIUS
	_set_gait(state.gait)
	global_position = state.position
	velocity = state.velocity
	rotation.y = state.yaw
	_state.slot = state.slot
	_state.kit = state.kit
	_state.team = state.team
	_state.hp = state.hp
	_state.shield = state.shield
	_state.ammo = state.ammo
	_state.transmitting = state.transmitting
	_state.beam_end = state.beam_end
	_state.cooldowns = state.cooldowns.duplicate()
	_dash_direction = Vector3(velocity.x, 0.0, velocity.z).normalized()


func read_state() -> PawnState:
	var state := PawnState.new()
	state.slot = _state.slot
	state.kit = _state.kit
	state.team = _state.team
	state.position = global_position
	state.velocity = velocity
	state.gait = _state.gait
	state.yaw = rotation.y
	state.hp = _state.hp
	state.shield = _state.shield
	state.ammo = _state.ammo
	state.transmitting = _state.transmitting
	state.beam_end = _state.beam_end
	state.cooldowns = _state.cooldowns.duplicate()
	return state
