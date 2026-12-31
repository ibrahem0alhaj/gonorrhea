extends RefCounted
## Authoritative card flights. Peers receive one launch per fan, then only contacts.
const Pawn := preload("res://combat/pawn.gd")
const Aim := preload("res://combat/aim.gd")
const Router := preload("res://combat/ibrahim_kit.gd")
const CAPACITY := 18
const COST := 3
const RELOAD := 1.25
const INTERVAL := .54
const RELEASE := .05
const GAP := .085
const REACH := 40.
const SPEED := 54.
const DAMAGE := 17.
const FAN_ANGLE := deg_to_rad(11.)
const CASHBACK := 15.
const CASH_TIME := 3.
const GUARD_TIME := 2.
const GUARD_COOLDOWN := 14.
const GUARD_DOT := .5
const COUNTER_DAMAGE := 45.
const SWIPE_DAMAGE := 24.
const SWIPE_COOLDOWN := 3.
const PUSH := 4.
const LEAP_SPEED := 10.8
const AIM_TIME := 1.4
const MIN_AIM := .22
const ROYAL_COUNT := 9
const ROYAL_DAMAGE := 14.
const ROYAL_TIME := .58
const ROYAL_RANGE := 28.


class Burst:
	# Compare the registration too. A respawn can reuse a slot and even the same body.
	var recipient: WeakRef
	var hits := 0


class Card:
	var id: int
	var mode: StringName
	var from: Vector3
	var to: Vector3
	var arc: Vector3
	var duration: float
	var time := 0.
	var burst: Burst


var _flight: Array[Card] = []
var _next := 0
var _burst: Burst
var _left := 0
var _fan := false
var _gap := 0.
var _spread := Vector2.ZERO
var _slide := false
var _block_cue := 0.
var holding_ultimate := false


static func point(start: Vector3, end: Vector3, arc: Vector3, t: float) -> Vector3:
	return start.lerp(end, t) + arc * (4. * t * (1. - t))


static func shape(mode: StringName, index: int, start: Vector3, end: Vector3) -> Vector3:
	if mode != &"royal":
		return Vector3.ZERO
	var wing := (2. * index / (ROYAL_COUNT - 1)) - 1.
	var side := (end - start).cross(Vector3.UP).normalized()
	var size := clampf(start.distance_to(end) * .47, 1.25, 5.)
	return (side * wing + Vector3.UP * (.42 - .25 * wing * wing)) * size


static func mark_normal(path: Dictionary) -> Vector3:
	# Mount a mark on the surface actually selected, including vertical walls.
	if path.in_range and not path.cover and not path.hit.is_empty():
		var normal: Vector3 = path.hit.normal
		if not normal.is_zero_approx():
			return normal
	return Vector3.UP


static func endpoint(mode: StringName, index: int, start: Vector3, end: Vector3) -> Vector3:
	if mode == &"fan" or mode == &"slide":
		return start + (end - start).rotated(Vector3.UP, (index - 1) * FAN_ANGLE)
	return end


func _cue(host, pawn: Pawn, phase: StringName, data := {}) -> void:
	data[&"kit"] = &"akeel"
	data[&"phase"] = phase
	host._record(&"skill", pawn, data.get("at", pawn.global_position), -1, data)


func deal(host, pawn: Pawn, fan: bool, spread: Vector2) -> void:
	# Reserve the burst at input, but sample actual aim at each release.
	# The three-tick wrist preparation is shared by the host and observers.
	_burst = Burst.new()
	_fan = fan
	_spread = spread
	_left = COST
	_gap = RELEASE
	_cue(host, pawn, &"draw", {"mode": &"fan" if fan else &"single"})


func guard(host, pawn: Pawn) -> void:
	pawn._state.cooldowns[&"credit_limit"] = GUARD_TIME
	_cue(host, pawn, &"guard")


func block(host, pawn: Pawn, travel: Vector3, contact: Vector3) -> bool:
	if pawn._state.cooldowns.get(&"credit_limit", 0.) <= 0.:
		return false
	# Use the incoming trajectory, so walking past an in-flight card cannot turn its hit around.
	if travel.normalized().dot(pawn.global_basis.z) < GUARD_DOT:
		return false
	if _block_cue <= 0.:
		_block_cue = .09
		_cue(host, pawn, &"blocked", {"at": contact})
	return true


func leap(host, pawn: Pawn) -> bool:
	var cd := pawn._state.cooldowns
	if cd.get(&"battery", 0.) < 100. or cd.get(&"outage", 0.) > 0. or cd.get(&"ult_lock", 0.) > 0. \
			or cd.get(&"shove_active", 0.) > 0. or pawn._state.gait == PawnState.Gait.SLIDE and not pawn._room_to_stand():
		return false
	pawn._cancel_movement()
	pawn.velocity.y = LEAP_SPEED
	cd[&"battery"] = 0.
	cd[&"ult_lock"] = 12. if host.practice else Router.MIN_ULT_TIME
	cd[&"royal"] = AIM_TIME
	_cue(host, pawn, &"leap")
	return true


func _launch(host, pawn: Pawn, mode: StringName, count: int, burst: Burst = null, spread := Vector2.ZERO) -> void:
	var royal := mode == &"royal"
	var reach := ROYAL_RANGE if royal else REACH
	var path := Aim.solution(pawn, reach, spread)
	var start: Vector3 = path.from
	var end: Vector3 = path.end
	if path.blocked or start.is_equal_approx(end):
		_cue(host, pawn, &"impact", {"at": start, "id": -1})
		return
	# At arm's length the shoulder camera sees the near face of the capsule.
	# Center the fan half a radius deeper so its outer cards straddle that same target.
	if path.target is Pawn and not path.cover and path.in_range and mode in [&"fan", &"slide"]:
		end = path.focus - pawn.camera.global_basis.z * .25
	# A normal card travels on past the point of aim if its target moves.
	if not royal:
		end = start + start.direction_to(end) * reach
	var duration := ROYAL_TIME if royal else reach / (36. if mode == &"counter" else SPEED)
	var first := _next
	_next += count
	var launch := {"id": first, "mode": mode, "count": count, "at": start, "end": end,
			"duration": duration, "index": COST - 1 - _left if mode == &"single" else 0}
	if royal:
		launch.normal = mark_normal(path)
	_cue(host, pawn, &"deal", launch)
	for i in count:
		var card := Card.new()
		card.id = first + i
		card.mode = mode
		card.from = start
		card.to = endpoint(mode, i, start, end)
		card.arc = shape(mode, i, start, end)
		card.duration = duration
		card.burst = burst
		_flight.append(card)


func _advance(host, pawn: Pawn, card: Card, dt: float) -> bool:
	var prev := point(card.from, card.to, card.arc, card.time / card.duration)
	card.time = minf(card.duration, card.time + dt)
	var next := point(card.from, card.to, card.arc, card.time / card.duration)
	var hit := Aim.trace(pawn, prev, next)
	if hit.is_empty():
		return card.time >= card.duration
	var victim := hit.collider as Pawn
	_cue(host, pawn, &"impact", {"id": card.id, "at": hit.position})
	if not host._is_enemy(pawn, victim) or host._blocked(victim, next - prev, hit.position):
		return true
	var damage := COUNTER_DAMAGE if card.mode == &"counter" else ROYAL_DAMAGE if card.mode == &"royal" else DAMAGE
	host._damage(pawn, victim, damage, hit.position, card.mode != &"royal")
	if card.burst:
		var target: RefCounted = host._combatants[victim._state.slot]
		if card.burst.hits == 0:
			card.burst.recipient = weakref(target)
		if card.burst.recipient.get_ref() != target:
			return true
		card.burst.hits += 1
		if card.burst.hits == COST:
			pawn._state.shield = CASHBACK
			pawn._state.cooldowns[&"cashback"] = CASH_TIME
			_cue(host, pawn, &"cashback")
	return true


func step(host, pawn: Pawn, dt: float) -> bool:
	var cd := pawn._state.cooldowns
	var time := 16. if host.practice else Router.CHARGE_TIME
	cd[&"battery"] = minf(100., cd.get(&"battery", 0.) + dt * 100. / time)
	_block_cue = maxf(0., _block_cue - dt)
	if cd.get(&"cashback", 0.) > 0.:
		cd[&"cashback"] -= dt
		if cd[&"cashback"] <= .00001 or pawn._state.shield <= 0.:
			cd.erase(&"cashback")
			pawn._state.shield = 0.
	for i in range(_flight.size() - 1, -1, -1):
		if _advance(host, pawn, _flight[i], dt):
			_flight.remove_at(i)
	if cd.get(&"credit_limit", 0.) > 0.:
		cd[&"credit_limit"] -= dt
		if cd[&"credit_limit"] <= .00001:
			cd.erase(&"credit_limit")
			_launch(host, pawn, &"counter", 1)
		return true
	if cd.get(&"royal", 0.) > 0.:
		cd[&"royal"] -= dt
		if cd[&"royal"] <= .00001 or (not holding_ultimate and cd[&"royal"] <= AIM_TIME - MIN_AIM):
			cd.erase(&"royal")
			_launch(host, pawn, &"royal", ROYAL_COUNT)
		return true
	# EMP can cancel our fan before the pawn finishes its lateral movement.
	# Do not treat the remaining dash ticks as a second cast.
	if pawn.dashed_this_step and not _slide and cd.get(&"outage", 0.) <= 0.:
		_launch(host, pawn, &"slide", COST, Burst.new())
	_slide = pawn.dashed_this_step
	if _left:
		_gap -= dt
		while _left and _gap <= .00001:
			_left -= COST if _fan else 1
			_gap += GAP
			_launch(host, pawn, &"fan" if _fan else &"single", COST if _fan else 1, _burst, _spread)
		if not _left:
			_burst = null
		return true
	return _slide


func cancel(host, pawn: Pawn) -> void:
	var cd := pawn._state.cooldowns
	var active := cd.erase(&"credit_limit")
	active = cd.erase(&"royal") or active
	active = cd.erase(&"cashback") or active
	if active or _left or _slide or not _flight.is_empty():
		_cue(host, pawn, &"cancel")
	_flight.clear()
	_left = 0
	_burst = null
	_slide = false
