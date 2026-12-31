extends RefCounted
## All throws, floor traces, healing, damage and lifetimes are owned by the host.
const Pawn := preload("res://combat/pawn.gd")
const Aim := preload("res://combat/aim.gd")
const Router := preload("res://combat/ibrahim_kit.gd")
const PORTIONS := 8
const RELOAD := 1.65
const INTERVAL := .40
const DAMAGE := 34.
const HEAL := 7.
const HOT_TIME := 6.
const SAUCE_COOLDOWN := 21.
const MEAL_COOLDOWN := 22.
const BUCKET_TIME := .42
const BUCKET_COOLDOWN := 18.
const BUCKET_REACH := 4.5
const BUFFET_TIME := 6.
const BUFFET_RATE := .265
const FAN := .145
const TRAIL_TIME := 2.4
const RADIUS := .85
const BURN_TIME := 1.55
const MAX_PATCHES := 48

class Throw:
	var id: int
	var origin: Vector3
	var velocity: Vector3
	var hot := false
	var buffet := false
	var center := true
	var age := 0.
	var trail_at := .035


class Patch:
	var pos: Vector3
	var life := TRAIL_TIME


var _flight: Array[Throw] = []
var _sauce: Array[Patch] = []
var _rush_hit := false
var _windup_forward := Vector3.FORWARD


func _cue(host, pawn: Pawn, phase: StringName, data := {}, target := -1) -> void:
	data[&"kit"] = &"omar"
	data[&"phase"] = phase
	host._record(&"skill", pawn, pawn.global_position, target, data)


func start_buffet(host, pawn: Pawn) -> bool:
	var cd := pawn._state.cooldowns
	if cd.get(&"battery", 0.) < 100. or cd.get(&"outage", 0.) > 0. or cd.get(&"ult_lock", 0.) > 0.:
		return false
	cd[&"battery"] = 0.
	cd[&"ult_lock"] = 12. if host.practice else Router.MIN_ULT_TIME
	cd[&"buffet"] = BUFFET_TIME
	cd[&"reload"] = 0.
	cd[&"fire"] = .33
	pawn._state.ammo = PORTIONS
	_cue(host, pawn, &"buffet")
	return true


static func bucket_ready(state: PawnState) -> bool:
	return state.ammo > 0 and state.cooldowns.get(&"melee",0.) <= 0. \
			and state.cooldowns.get(&"reload",0.) <= 0. and state.cooldowns.get(&"buffet",0.) <= 0.


static func bucket_direction(pawn: Pawn, path: Dictionary) -> Vector3:
	# At arm's length the shoulder sight can be almost a metre off the body
	# axis. Account for a close, visible aim point before locking the cone.
	var forward := -pawn.global_basis.z
	var offset: Vector3 = path.focus - pawn.global_position
	offset.y = 0.
	if path.target is Pawn and not path.cover and offset.length_squared() <= BUCKET_REACH * BUCKET_REACH and offset.dot(forward) > 0.:
		var angle := forward.signed_angle_to(offset.normalized(), Vector3.UP)
		return forward.rotated(Vector3.UP,clampf(angle,-.42,.42))
	return forward


static func bucket_in_cone(diff: Vector3, direction: Vector3) -> bool:
	return diff.length_squared() <= BUCKET_REACH * BUCKET_REACH and diff.normalized().dot(direction) >= .84


func start_bucket(host, pawn: Pawn) -> void:
	var state := pawn._state
	if not bucket_ready(state):
		return
	_windup_forward = bucket_direction(pawn,Aim.solution(pawn,Aim.THROW_RANGE))
	state.cooldowns[&"melee"] = BUCKET_COOLDOWN
	state.cooldowns[&"melee_windup"] = BUCKET_TIME
	_cue(host, pawn, &"windup", {"dir": _windup_forward})


func finish_bucket(host, pawn: Pawn) -> void:
	var state := pawn._state
	state.ammo = 0
	state.cooldowns[&"reload"] = RELOAD
	var start := pawn.global_position + Vector3.UP * pawn.collider.position.y
	var end := start + _windup_forward * BUCKET_REACH
	var wall := Aim.trace(pawn, start, end, GameContract.WORLD_LAYER)
	if wall:
		end = wall.position
	var best: Pawn
	var nearest := BUCKET_REACH
	for entry in host._combatants.values():
		var other: Pawn = entry.pawn
		if not host._is_enemy(pawn, other):
			continue
		var center := other.global_position + Vector3.UP * other.collider.position.y
		var diff := center - start
		if diff.length() > nearest or not bucket_in_cone(diff,_windup_forward):
			continue
		if Aim.trace(pawn, start, center).get("collider") == other:
			best = other
			nearest = diff.length()
			end = center
	_cue(host, pawn, &"bucket", {"start": start, "end": end, "landed": best != null})
	if best:
		host._damage(pawn, best, best._state.hp + best._state.shield, end)


func toss(host, pawn: Pawn, spread: Vector2, buffet: bool) -> void:
	var path := Aim.solution(pawn, Aim.THROW_RANGE, spread)
	if path.blocked:
		_cue(host, pawn, &"splat", {"id": -1, "at": path.from, "hot": false, "heal": false})
		return
	var speed := Aim.launch(path)
	var hot: bool = pawn._state.cooldowns.get(&"hot", 0.) > 0.
	var first_id: int = host._last_tick * 3
	_cue(host, pawn, &"toss", {"id": first_id, "start": path.from, "v": speed, "hot": hot, "fan": buffet})
	for i in (3 if buffet else 1):
		var drum := Throw.new()
		drum.id = first_id + i
		drum.origin = path.from
		drum.velocity = spread_velocity(speed, i)
		drum.hot = hot
		drum.buffet = buffet
		drum.center = i == 0
		_flight.append(drum)


static func spread_velocity(speed: Vector3, index: int) -> Vector3:
	return speed if index == 0 else speed.rotated(Vector3.UP, FAN if index == 1 else -FAN)


func step(host, pawn: Pawn, dt: float) -> void:
	var cd := pawn._state.cooldowns
	for key in [&"buffet", &"hot", &"meal_lock"]:
		if cd.has(key):
			cd[key] = maxf(0., cd[key] - dt)
	if cd.get(&"buffet", 0.) <= 0.:
		var time := 16. if host.practice else Router.CHARGE_TIME
		cd[&"battery"] = minf(100., cd.get(&"battery", 0.) + dt * 100. / time)
	if pawn.dashed_this_step and not _rush_hit:
		_rush(host, pawn)
	elif not pawn.dashed_this_step:
		_rush_hit = false
	for i in range(_flight.size() - 1, -1, -1):
		if _advance(host, pawn, _flight[i], dt):
			_flight.remove_at(i)
	for i in range(_sauce.size() - 1, -1, -1):
		_sauce[i].life -= dt
		if _sauce[i].life <= 0.:
			_sauce.remove_at(i)
	if not _sauce.is_empty():
		_check_floor(host, pawn)


func _rush(host, pawn: Pawn) -> void:
	for i in pawn.get_slide_collision_count():
		var enemy := pawn.get_slide_collision(i).get_collider() as Pawn
		if host._is_enemy(pawn, enemy):
			enemy.apply_shove(enemy.global_position - pawn.global_position, 3.5)
			host._damage(pawn, enemy, 18., enemy.global_position + Vector3.UP)
			pawn._state.cooldowns[&"dash_active"] = 0.
			_rush_hit = true
			break


func _advance(host, pawn: Pawn, drum: Throw, dt: float) -> bool:
	var prev := Aim.point(drum.origin, drum.velocity, drum.age)
	drum.age = minf(1., drum.age + dt)
	var next := Aim.point(drum.origin, drum.velocity, drum.age)
	var hit := Aim.trace(pawn, prev, next)
	var at: Vector3 = hit.get("position", next)
	if drum.hot and drum.center and (drum.age >= drum.trail_at or hit):
		drum.trail_at += .034
		_splash(host, pawn, at)
	if hit.is_empty() and drum.age < 1.:
		return false
	var target := hit.get("collider") as Pawn
	var aid := false
	if host._is_enemy(pawn, target) and not host._blocked(target, next - prev, at):
		host._damage(pawn, target, 16. if drum.buffet else DAMAGE, at)
		if drum.hot and target._state.hp > 0.:
			_burn(pawn, target)
	elif is_instance_valid(target) and target._state.hp > 0. and target != pawn \
			and pawn._state.team != GameContract.TEAM_FFA and target._state.team == pawn._state.team:
		var amount := minf(GameContract.max_health(target._state.kit) - target._state.hp, 3. if drum.buffet else HEAL)
		if amount > 0.:
			target._state.hp += amount
			aid = true
	_cue(host, pawn, &"splat", {"id": drum.id, "at": at, "hot": drum.hot, "heal": aid,
			"impact": not hit.is_empty()}, target._state.slot if target else -1)
	return true


func _splash(host, pawn: Pawn, at: Vector3) -> void:
	var floor_hit := Aim.trace(pawn, at + Vector3.UP * .04, at + Vector3.DOWN * 3.6, GameContract.WORLD_LAYER)
	if not floor_hit or floor_hit.normal.y < .7:
		return
	for old in _sauce:
		if old.pos.distance_squared_to(floor_hit.position) < .3:
			# Use the same retirement time on guests. Do not silently extend a puddle.
			return
	if _sauce.size() >= MAX_PATCHES:
		return
	var patch := Patch.new()
	patch.pos = floor_hit.position
	_sauce.append(patch)
	_cue(host, pawn, &"sauce", {"at": patch.pos, "up": floor_hit.normal})


func _check_floor(host, pawn: Pawn) -> void:
	for entry in host._combatants.values():
		var other: Pawn = entry.pawn
		if not host._is_enemy(pawn, other):
			continue
		for pool in _sauce:
			var gap := other.global_position - pool.pos
			if absf(gap.y) > .32 or gap.length_squared() > RADIUS * RADIUS:
				continue
			if not Aim.trace(pawn, pool.pos + Vector3.UP * .15, other.global_position + Vector3.UP * .2, GameContract.WORLD_LAYER):
				_burn(pawn, other)
				break


func _burn(pawn: Pawn, target: Pawn) -> void:
	# A single victim timer prevents overlapping spills from multiplying the DPS.
	var cd := target._state.cooldowns
	if cd.get(&"scorch", 0.) <= 0.:
		cd[&"sizzle"] = .5
	cd[&"scorch"] = BURN_TIME
	cd[&"chef"] = float(pawn._state.slot)


func cancel(host, pawn: Pawn) -> void:
	var cd := pawn._state.cooldowns
	var active: bool = not _flight.is_empty() or not _sauce.is_empty() or cd.get(&"buffet", 0.) > 0. or cd.get(&"hot", 0.) > 0.
	_flight.clear()
	_sauce.clear()
	cd.erase(&"hot")
	cd.erase(&"buffet")
	if active:
		_cue(host, pawn, &"clear")
	for entry in host._combatants.values():
		var other: Pawn = entry.pawn
		if is_instance_valid(other) and other._state.cooldowns.get(&"chef", -1.) == pawn._state.slot:
			other._state.cooldowns.erase(&"scorch")
			other._state.cooldowns.erase(&"chef")
