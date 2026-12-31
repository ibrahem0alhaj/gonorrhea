extends RefCounted
## One host-side instance per Weezly. Each throw and each target's stack belongs
## to this caster. Clients only animate the reported launches and contacts.
const Pawn := preload("res://combat/pawn.gd")
const Aim := preload("res://combat/aim.gd")
const Router := preload("res://combat/ibrahim_kit.gd")
const CAPACITY := 6
const RELOAD := 1.55
const INTERVAL := .38
const RELEASE := .10
const REACH := 24.
const DAMAGE := 26.
const LIMIT := 3
const STICK_TIME := 5.
const POP_DAMAGE := 16.
const POP_COOLDOWN := 6.
const SLAP_DAMAGE := 20.
const SLAP_COOLDOWN := 4.
const RESTOCK := 2
const HEAVE := .30
const CAN_SPEED := 20.
const FUSE := .75
const RADIUS := 4.5
const BURST_DAMAGE := 52.


class Throw:
	var id: int
	var origin: Vector3
	var velocity: Vector3
	var large: bool
	var age := 0.


class Stack:
	var pawn: Pawn
	var registration: WeakRef
	var amount := 0
	var remaining := 0.


var _stacks: Dictionary[int, Stack] = {}
var _flight: Array[Throw] = []
var _wind := 0.
var _large := false
var _spread := Vector2.ZERO
var _dash := false
var _fuse := 0.
var _center := Vector3.ZERO


func _cue(host, pawn: Pawn, phase: StringName, data := {}, target := -1) -> void:
	data[&"kit"] = &"weezly"
	data[&"phase"] = phase
	host._record(&"skill", pawn, data.get("point", pawn.global_position), target, data)


func wind_up(host, pawn: Pawn, spread: Vector2) -> void:
	_wind = RELEASE
	_spread = spread
	_large = false
	_cue(host, pawn, &"draw")


func start_can(host, pawn: Pawn) -> bool:
	var cd := pawn._state.cooldowns
	if _wind > 0. or _fuse > 0. or cd.get(&"battery", 0.) < 100. \
			or cd.get(&"outage", 0.) > 0. or cd.get(&"ult_lock", 0.) > 0.:
		return false
	cd[&"battery"] = 0.
	cd[&"ult_lock"] = 12. if host.practice else Router.MIN_ULT_TIME
	cd[&"fire"] = maxf(cd.get(&"fire", 0.), HEAVE + .25)
	_wind = HEAVE
	_spread = Vector2.ZERO
	_large = true
	_cue(host, pawn, &"heave")
	return true


func _release(host, pawn: Pawn) -> void:
	var path := Aim.solution(pawn, REACH, _spread)
	var item := Throw.new()
	item.id = host._last_tick
	item.large = _large
	item.origin = path.from
	if path.blocked:
		_contact(host, pawn, item, item.origin, Vector3.UP, null)
		return
	var offset: Vector3 = path.end - path.from
	if item.large:
		var duration := maxf(.01, offset.length() / CAN_SPEED)
		item.velocity = offset.normalized() * CAN_SPEED - Aim.GRAVITY * (.5 * duration)
	else:
		item.velocity = Aim.launch(path)
	_flight.append(item)
	_cue(host, pawn, &"launch", {"id": item.id, "point": item.origin, "v": item.velocity, "large": item.large})


func _advance(host, pawn: Pawn, item: Throw, delta: float) -> bool:
	var from := Aim.point(item.origin, item.velocity, item.age)
	var lifetime := REACH / (CAN_SPEED if item.large else Aim.THROW_SPEED)
	item.age = minf(lifetime, item.age + delta)
	var to := Aim.point(item.origin, item.velocity, item.age)
	var hit := Aim.trace(pawn, from, to)
	if hit:
		_contact(host, pawn, item, hit.position, hit.normal, hit.collider as Pawn)
	elif item.age < lifetime:
		return false
	elif item.large:
		_arm(host, pawn, item.id, to, Vector3.UP, false)
	else:
		_cue(host, pawn, &"miss", {"id": item.id})
	return true


func _contact(host, pawn: Pawn, item: Throw, at: Vector3, normal: Vector3, other: Pawn) -> void:
	if normal.is_zero_approx():
		normal = Vector3.UP
	if item.large:
		_arm(host, pawn, item.id, at + normal * .16, normal, true)
		return
	_cue(host, pawn, &"splat", {"id": item.id, "point": at, "normal": normal})
	if host._is_enemy(pawn, other) and not host._blocked(other, item.velocity + Aim.GRAVITY * item.age, at):
		host._damage(pawn, other, DAMAGE, at)
		_stick(host, pawn, other, 1)


func slap(host, pawn: Pawn, other: Pawn) -> void:
	var at := other.global_position + Vector3.UP
	_cue(host, pawn, &"slap", {"point": at})
	host._damage(pawn, other, SLAP_DAMAGE, at)
	_stick(host, pawn, other, 2)


func _arm(host, pawn: Pawn, id: int, at: Vector3, normal: Vector3, landed: bool) -> void:
	_center = at
	_fuse = FUSE
	_cue(host, pawn, &"arm", {"point": at, "normal": normal, "landed": landed, "id": id})


func _burst(host, pawn: Pawn) -> void:
	_cue(host, pawn, &"burst", {"point": _center})
	for entry in host._combatants.values():
		var other: Pawn = entry.pawn
		if not host._is_enemy(pawn, other):
			continue
		var center := other.global_position + Vector3.UP * other.collider.position.y
		if center.distance_squared_to(_center) > RADIUS * RADIUS:
			continue
		if Aim.trace(pawn, _center, center, GameContract.WORLD_LAYER):
			continue
		host._damage(pawn, other, BURST_DAMAGE, center, false)
		_stick(host, pawn, other, LIMIT)


func _stick(host, pawn: Pawn, target: Pawn, amount: int) -> void:
	if not host._is_enemy(pawn, target):
		return
	var slot := target._state.slot
	if not _stacks.has(slot) or _stacks[slot].pawn != target:
		_stacks[slot] = Stack.new()
		_stacks[slot].pawn = target
		_stacks[slot].registration = weakref(host._combatants[slot])
	var tag := _stacks[slot]
	tag.amount = mini(LIMIT, tag.amount + amount)
	tag.remaining = STICK_TIME
	_cue(host, pawn, &"stick", {"count": tag.amount}, slot)
	_readout(pawn)


func _readout(pawn: Pawn) -> void:
	var strongest := 0
	for tag: Stack in _stacks.values():
		strongest = maxi(strongest, tag.amount)
	pawn._state.cooldowns[&"stuck"] = float(strongest)


func pop(host, pawn: Pawn) -> bool:
	var spent := false
	for slot: int in _stacks.keys():
		var tag := _stacks[slot]
		if not is_instance_valid(tag.pawn) or not host._is_enemy(pawn, tag.pawn):
			continue
		if not spent:
			_cue(host, pawn, &"squeeze")
			spent = true
		var at := tag.pawn.global_position + Vector3.UP
		_stacks.erase(slot)
		_cue(host, pawn, &"pop", {"point": at, "count": tag.amount}, slot)
		host._damage(pawn, tag.pawn, POP_DAMAGE * tag.amount, at)
	if spent:
		_readout(pawn)
	return spent


func step(host, pawn: Pawn, dt: float) -> bool:
	var state := pawn._state
	var cd := state.cooldowns
	if pawn.dashed_this_step and not _dash and state.ammo < CAPACITY:
		state.ammo = mini(CAPACITY, state.ammo + RESTOCK)
		cd[&"reload"] = 0.
	_dash = pawn.dashed_this_step
	var time := 16. if host.practice else Router.CHARGE_TIME
	cd[&"battery"] = minf(100., cd.get(&"battery", 0.) + dt * 100. / time)
	for slot: int in _stacks.keys():
		var tag := _stacks[slot]
		tag.remaining -= dt
		# A practice target or respawn can reuse both the slot and Pawn.
		if tag.remaining <= .00001 or not is_instance_valid(tag.pawn) \
				or tag.registration.get_ref() != host._combatants.get(slot) or not host._is_enemy(pawn, tag.pawn):
			_stacks.erase(slot)
			_cue(host, pawn, &"clear", {}, slot)
			_readout(pawn)
	if _fuse > 0.:
		_fuse = maxf(0., _fuse - dt)
		if _fuse <= .00001:
			_fuse = 0.
			_burst(host, pawn)
	for i in range(_flight.size() - 1, -1, -1):
		if _advance(host, pawn, _flight[i], dt):
			_flight.remove_at(i)
	if _wind <= 0.:
		return false
	_wind -= dt
	if _wind <= .00001:
		_wind = 0.
		_release(host, pawn)
	return true


func cancel(host, pawn: Pawn) -> void:
	if _wind > 0. or _fuse > 0. or not _flight.is_empty() or not _stacks.is_empty():
		_cue(host, pawn, &"cancel")
	_wind = 0.
	_fuse = 0.
	_dash = false
	_flight.clear()
	_stacks.clear()
	pawn._state.cooldowns.erase(&"stuck")
