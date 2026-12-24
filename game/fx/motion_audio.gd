extends Node3D
## Local presentation only. Sample the visible avatar once per physics tick so
## replaying buffered input on the guest cannot replay the same footsteps.
const Gait := PawnState.Gait
const Router := preload("res://combat/ibrahim_kit.gd")
const Combat := preload("res://combat/combat_rules.gd")
const STONE := [
	preload("res://audio/steps/stone1.wav"), preload("res://audio/steps/stone2.wav"),
	preload("res://audio/steps/stone3.wav"), preload("res://audio/steps/stone4.wav"),
	preload("res://audio/steps/stone5.wav"), preload("res://audio/steps/stone6.wav"),
]
const WOOD := [
	preload("res://audio/steps/wood1.wav"), preload("res://audio/steps/wood2.wav"),
	preload("res://audio/steps/wood3.wav"), preload("res://audio/steps/wood4.wav"),
	preload("res://audio/steps/wood5.wav"),
]
const SLIDE := preload("res://audio/steps/slide.wav")
const JUMP := preload("res://audio/steps/takeoff.wav")
const LAND := preload("res://audio/steps/land.wav")
const RELOAD := preload("res://fx/ibrahim/plug.wav")
const REFILL := preload("res://fx/omar/refill.wav")
# Distance between plants derived from each half-cycle in the locomotion clips.
const STRIDE := {Gait.WALK: .46 * 2.86, Gait.RUN: .30 * 5.5, Gait.SPRINT: .23 * 8.9}
const RANGE := {Gait.WALK: 11., Gait.RUN: 21., Gait.SPRINT: 28.}
const LEVEL := {Gait.WALK: -13., Gait.RUN: -10., Gait.SPRINT: -7.}

var grounded := true
var muted := false
var _live := false
var _gait := Gait.IDLE
var _vertical := 0.
var _speed := 0.
var _blocked := false
var _previous := Vector3.ZERO
var _on_floor := false
var _fall_speed := 0.
var _sliding := false
var _phase := .82
var _cooldown := 0.
var _last_index := -1
var _side := 1.
var _random := RandomNumberGenerator.new()
var _steps: Array[AudioStreamPlayer3D] = []
var _next := 0
var _reload: AudioStreamPlayer3D
var _remaining := 0.
var _scrape: AudioStreamPlayer3D


func _ready() -> void:
	_random.randomize()
	for i in 3:
		_steps.append(_player())
	_scrape = _player()
	_reload = _player()
	_reload.position.y = 1.18
	_reload.stream = RELOAD
	_reload.unit_size = 5.
	_reload.max_distance = 19.
	_reload.volume_db = -6.
	set_physics_process(false)


func _player() -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.bus = &"Effects"
	player.unit_size = 4.5
	player.max_db = -5.
	player.panning_strength = 1.4
	add_child(player)
	return player


# Host velocity lives on the body between snapshots. Use the same inputs as the rig.
func motion(on_floor: bool, gait: PawnState.Gait, speed: float, vertical: float) -> void:
	grounded = on_floor
	_gait = gait
	_speed = speed
	_vertical = vertical


func sync(state: PawnState, active: bool) -> void:
	if muted or not active:
		if _live:
			reset()
		return
	if not _live:
		_previous = global_position
		_on_floor = grounded
		_live = true
		set_physics_process(true)
	var cd := state.cooldowns
	_blocked = cd.get(&"dash_active", 0.) > 0. or cd.get(&"shove_active", 0.) > 0.
	# A single locked recording follows the reload clock even on late snapshots.
	# Avoid playing the latch a second time when the reliable event arrives.
	var remaining: float = cd.get(&"reload", 0.)
	if remaining > 0. and _remaining <= 0.:
		var duration := Combat.reload_time(state.kit)
		_reload.stream = REFILL if state.kit == &"omar" else RELOAD
		_reload.pitch_scale = 1. if state.kit == &"omar" else Router.RELOAD / duration
		_reload.play(maxf(0., duration - remaining) * _reload.pitch_scale)
	elif remaining <= 0. and _remaining > 0. and state.ammo < Combat.capacity(state.kit):
		_reload.stop()
	_remaining = remaining


func reset() -> void:
	_live = false
	set_physics_process(false)
	if not is_node_ready():
		return
	for step in _steps:
		step.stop()
	_reload.stop()
	_scrape.stop()
	_sliding = false
	_remaining = 0.
	_fall_speed = 0.
	_phase = .82
	_cooldown = 0.


func _physics_process(delta: float) -> void:
	var travel := global_position - _previous
	_previous = global_position
	_cooldown = maxf(0., _cooldown - delta)
	var distance := Vector2(travel.x, travel.z).length()
	if travel.length() > 1.4:
		# Teleport, spawn or hard correction.
		_phase = .82
		_on_floor = grounded
		_fall_speed = 0.
		_scrape.stop()
		_sliding = false
		return
	var sliding := grounded and not _blocked and _gait == Gait.SLIDE and _speed > 2.
	if sliding and not _sliding:
		_scrape.stream = SLIDE
		_scrape.max_distance = 23.
		_scrape.volume_db = -9.
		_scrape.pitch_scale = _random.randf_range(.97, 1.04)
		_scrape.play()
	if _sliding and not sliding:
		_scrape.stop()
	_sliding = sliding
	if not grounded:
		if _on_floor and _vertical > 2.:
			_play(JUMP, -12., 16., 1.)
		_fall_speed = maxf(_fall_speed, -_vertical)
		_on_floor = false
		_phase = 0.
		return
	if not _on_floor:
		if _fall_speed > 2.8:
			_play(LAND, lerpf(-12., -5., smoothstep(2.8, 10., _fall_speed)), 24., .98)
			_cooldown = .135
		_fall_speed = 0.
		_on_floor = true
	if _blocked or not STRIDE.has(_gait):
		_phase = .82 if _gait == Gait.IDLE else 0.
		return
	_phase += distance / STRIDE[_gait]
	if _phase < 1. or _cooldown > 0.:
		return
	_phase = fmod(_phase, 1.)
	_cooldown = .15
	var bank := WOOD if _on_wood() else STONE
	var index := _random.randi_range(0, bank.size() - 1)
	if index == _last_index:
		index = (index + _random.randi_range(1, bank.size() - 1)) % bank.size()
	_last_index = index
	_side *= -1.
	var pitch := .99 if _gait == Gait.WALK else 1.07 if _gait == Gait.SPRINT else 1.
	_play(bank[index], LEVEL[_gait], RANGE[_gait], pitch, .13 * _side)


func _on_wood() -> bool:
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * .26,
			global_position + Vector3.DOWN * .45, GameContract.WORLD_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.collider.is_in_group(&"timber")


func _play(stream: AudioStream, volume: float, reach: float, speed: float, side := 0.) -> void:
	var voice := _steps[_next]
	_next = (_next + 1) % _steps.size()
	voice.position = Vector3(side, .09, 0.)
	voice.stream = stream
	voice.volume_db = volume + _random.randf_range(-1., .4)
	voice.pitch_scale = speed * _random.randf_range(.968, 1.032)
	voice.max_distance = reach
	voice.play()
