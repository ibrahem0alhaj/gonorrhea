extends Node3D
## Local presentation only. Sample the visible avatar once per physics tick so
## replaying buffered input on the guest cannot replay the same footsteps.
const Gait := PawnState.Gait
const Router := preload("res://combat/ibrahim_kit.gd")
const Combat := preload("res://combat/combat_rules.gd")
const Mix := preload("res://fx/game_mix.gd")
const STONE := [
	preload("res://audio/steps/stone1.wav"), preload("res://audio/steps/stone2.wav"),
	preload("res://audio/steps/stone3.wav"), preload("res://audio/steps/stone4.wav"),
	preload("res://audio/steps/stone5.wav"), preload("res://audio/steps/stone6.wav"),
	preload("res://audio/steps/stone7.wav"), preload("res://audio/steps/stone8.wav"),
]
const RUN := [
	preload("res://audio/steps/run1.wav"), preload("res://audio/steps/run2.wav"),
	preload("res://audio/steps/run3.wav"), preload("res://audio/steps/run4.wav"),
	preload("res://audio/steps/run5.wav"), preload("res://audio/steps/run6.wav"),
	preload("res://audio/steps/run7.wav"), preload("res://audio/steps/run8.wav"),
]
const SPRINT := [
	preload("res://audio/steps/sprint1.wav"), preload("res://audio/steps/sprint2.wav"),
	preload("res://audio/steps/sprint3.wav"), preload("res://audio/steps/sprint4.wav"),
	preload("res://audio/steps/sprint5.wav"), preload("res://audio/steps/sprint6.wav"),
	preload("res://audio/steps/sprint7.wav"), preload("res://audio/steps/sprint8.wav"),
]
const WOOD := [
	preload("res://audio/steps/wood1.wav"), preload("res://audio/steps/wood2.wav"),
	preload("res://audio/steps/wood3.wav"), preload("res://audio/steps/wood4.wav"),
	preload("res://audio/steps/wood5.wav"), preload("res://audio/steps/wood6.wav"),
	preload("res://audio/steps/wood7.wav"), preload("res://audio/steps/wood8.wav"),
]
const SLIDE := [
	preload("res://audio/steps/slide.wav"), preload("res://audio/steps/slide2.wav"),
	preload("res://audio/steps/slide3.wav"),
]
const JUMP := [
	preload("res://audio/steps/takeoff.wav"), preload("res://audio/steps/takeoff2.wav"),
	preload("res://audio/steps/takeoff3.wav"),
]
const LAND := [
	preload("res://audio/steps/land.wav"), preload("res://audio/steps/land2.wav"),
	preload("res://audio/steps/land3.wav"),
]
const DECK_LAND := [
	preload("res://audio/steps/deck_land.wav"), preload("res://audio/steps/deck_land2.wav"),
]
const SHOE := {Gait.WALK: STONE, Gait.RUN: RUN, Gait.SPRINT: SPRINT}
const MAGAZINE := preload("res://audio/combat/magazine.wav")
const RELOAD := preload("res://fx/ibrahim/plug.wav")
const REFILL := preload("res://fx/omar/refill.wav")
const RELOAD_BANK := {&"omar": REFILL, &"ibrahim": RELOAD}
const SHOE_PITCH := {&"omar": .916, &"ibrahim": 1.025}
# Distance between plants derived from each half-cycle in the locomotion clips.
const STRIDE := {Gait.WALK: .46 * 2.86, Gait.RUN: .30 * 5.5, Gait.SPRINT: .23 * 8.9}
const RANGE := {Gait.WALK: 12., Gait.RUN: 22., Gait.SPRINT: 30.}
const LEVEL := {Gait.WALK: -9., Gait.RUN: -6., Gait.SPRINT: -4.}

var local_player := false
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
var _bags := {}
var _last := {}
var _weight := 1.
var _fade: Tween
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
		_steps.append(_player(true))
	_scrape = _player(true)
	_reload = _player(false)
	_reload.position.y = 1.18
	_reload.volume_db = -5.
	Mix.position_voice(_reload, 19., local_player)
	set_physics_process(false)


func _player(footfall: bool) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	add_child(player)
	player.bus = &"Own steps" if local_player and footfall else &"Effects"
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
		_weight = SHOE_PITCH.get(state.kit, 1.)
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
		_reload.stream = RELOAD_BANK.get(state.kit, MAGAZINE)
		_reload.pitch_scale = Router.RELOAD / duration if state.kit == &"ibrahim" else 1.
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
	_stop_scrape()
	_sliding = false
	_remaining = 0.
	_fall_speed = 0.
	_phase = .82
	_cooldown = 0.


func _stop_scrape() -> void:
	if _fade:
		_fade.kill()
	_scrape.stop()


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
		_stop_scrape()
		_sliding = false
		return
	var sliding := grounded and not _blocked and _gait == Gait.SLIDE and _speed > 2.
	if sliding and not _sliding:
		_stop_scrape()
		_scrape.stream = SLIDE[_draw(SLIDE)]
		_scrape.volume_db = -5. + _movement_gain(_scrape, 23.)
		_scrape.pitch_scale = _weight * _random.randf_range(.98, 1.02)
		_scrape.play()
	if _sliding and not sliding and _scrape.playing:
		_fade = create_tween()
		_fade.tween_property(_scrape, "volume_linear", 0., .095)
		_fade.tween_callback(_scrape.stop)
	_sliding = sliding
	if not grounded:
		if _on_floor and _vertical > 2.:
			_play(JUMP[_draw(JUMP)], -5., 18., 1.)
		_fall_speed = maxf(_fall_speed, -_vertical)
		_on_floor = false
		_phase = 0.
		return
	if not _on_floor:
		if _fall_speed > 2.8:
			var surface := DECK_LAND if _on_wood() else LAND
			var force := smoothstep(2.8, 10., _fall_speed)
			_play(surface[_draw(surface)], lerpf(-10., -2., force), 24., 1.04 - force * .08)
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
	var bank: Array = WOOD if _on_wood() else SHOE[_gait]
	_last_index = _draw(bank)
	_side *= -1.
	var pitch := 1.06 if _gait == Gait.SPRINT else 1.
	_play(bank[_last_index], LEVEL[_gait], RANGE[_gait], pitch, .13 * _side)


# Each bank has its own shuffle bag. Keep the last draw out of the first
# slot after a refill, even if the player changed gait or surface meanwhile.
func _draw(bank: Array) -> int:
	var key: AudioStream = bank[0]
	var bag: Array = _bags.get(key, [])
	if bag.is_empty():
		bag = range(bank.size())
		_bags[key] = bag
	var i := _random.randi_range(0, bag.size() - 1)
	if bag.size() > 1 and bag[i] == _last.get(key, -1):
		i = (i + _random.randi_range(1, bag.size() - 1)) % bag.size()
	var result: int = bag.pop_at(i)
	_last[key] = result
	return result


func _on_wood() -> bool:
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * .26,
			global_position + Vector3.DOWN * .45, GameContract.WORLD_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.collider.is_in_group(&"timber")


# Check the world once per audible remote contact, never on every render frame.
# A wall softens the attack without turning the other player completely silent.
func _movement_gain(voice: AudioStreamPlayer3D, reach: float) -> float:
	Mix.position_voice(voice, reach, local_player)
	if local_player:
		return 0.
	var listener := get_viewport().get_audio_listener_3d()
	if not listener or global_position.distance_squared_to(listener.global_position) >= reach * reach:
		return 0.
	var ray := PhysicsRayQueryParameters3D.create(listener.global_position,
			global_position + Vector3.UP * .72, GameContract.WORLD_LAYER)
	if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		return 0.
	voice.attenuation_filter_cutoff_hz = 1900.
	voice.attenuation_filter_db = -11.
	return -2.5


func _play(stream: AudioStream, volume: float, reach: float, speed: float, side := 0.) -> void:
	var voice := _steps[_next]
	_next = (_next + 1) % _steps.size()
	voice.position = Vector3(side, .09, 0.)
	voice.stream = stream
	voice.volume_db = volume + _movement_gain(voice, reach) + _random.randf_range(-.5, .45)
	voice.pitch_scale = speed * _weight * _random.randf_range(.97, 1.03)
	voice.play()
