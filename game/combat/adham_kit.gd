extends RefCounted
## Owner of Adham's skewer charge, delayed throw and piercing flights on the host.
const Pawn := preload("res://combat/pawn.gd")
const Aim := preload("res://combat/aim.gd")
const Router := preload("res://combat/ibrahim_kit.gd")
const Shutters := preload("res://combat/shop_shutters.gd")
const SHUTTER_TIME := 9.
const SHUTTER_RANGE := 5.
const TOGGLE_TIME := .55
const CAPACITY := 6
const RELOAD := 1.4
const INTERVAL := .52
const RELEASE := .10
const CHARGE := .90
const REACH := 42.
const SPEED := 47.
const HEAVY_SPEED := 70.
const DAMAGE := 39.
const HEAVY_DAMAGE := 85.
const SWEEP_COOLDOWN := 3.
const SWEEP_WINDUP := .18
const SWEEP_REACH := 3.
const SWEEP_DAMAGE := 32.
const SWEEP_ARC_DOT := cos(deg_to_rad(75.))
const SWEEP_PUSH := 2.


class Skewer:
	var id: int
	var position: Vector3
	var direction: Vector3
	var speed: float
	var distance := REACH
	var charge: float
	var hot: bool
	var exclude: Array[RID] = []


var _flight: Array[Skewer] = []
var _next := 0
var _windup := 0.
var _charge := 0.
var _hot := false
var _spread := Vector2.ZERO
var _sliding := false
var holding := false
var abort_charge := false
var _shutters: Shutters


func _cue(host, pawn: Pawn, phase: StringName, data := {}) -> void:
	data[&"kit"] = &"adham"
	data[&"phase"] = phase
	host._record(&"skill", pawn, data.get("at", pawn.global_position), -1, data)


func lower(host, pawn: Pawn) -> void:
	if pawn._state.cooldowns.erase(&"skewer_charge"):
		_cue(host, pawn, &"lower")


func draw(host, pawn: Pawn, dt: float) -> void:
	var cd := pawn._state.cooldowns
	if not cd.has(&"skewer_charge"):
		_cue(host, pawn, &"charge", {"hot": cd.get(&"grill", 0.) >= 2.})
	cd[&"skewer_charge"] = minf(1., cd.get(&"skewer_charge", 0.) + dt / CHARGE)


func wind_up(host, pawn: Pawn, spread: Vector2) -> void:
	var cd := pawn._state.cooldowns
	_charge = cd.get(&"skewer_charge", 0.)
	cd.erase(&"skewer_charge")
	_hot = cd.get(&"grill", 0.) >= 2.
	cd[&"grill"] = 0. if _hot else cd.get(&"grill", 0.) + 1.
	_spread = spread
	_windup = RELEASE
	_cue(host, pawn, &"windup", {"charge": _charge, "hot": _hot})


func _launch(host, pawn: Pawn) -> void:
	var path := Aim.solution(pawn, REACH, _spread)
	var start: Vector3 = path.from
	if path.blocked or start.is_equal_approx(path.end):
		_cue(host, pawn, &"impact", {"at": start, "id": -1, "hot": _hot, "charge": _charge})
		return
	var shot := Skewer.new()
	shot.id = _next
	_next += 1
	shot.position = start
	shot.direction = start.direction_to(path.end)
	# Minimize shoulder parallax on lined-up enemies. Only extend the aim
	# point if the adjusted straight ray still reaches the same first body.
	if path.target is Pawn and path.hit.get("collider") == path.target and path.in_range:
		var forward := (pawn.camera.global_basis * Vector3(_spread.x, _spread.y, -1.)).normalized()
		var along := start.direction_to(path.focus + forward * 12.)
		if Aim.trace(pawn, start, start + along * REACH).get("collider") == path.target:
			shot.direction = along
	shot.charge = _charge
	shot.hot = _hot
	shot.speed = lerpf(SPEED, HEAVY_SPEED, _charge)
	shot.exclude.append(pawn.get_rid())
	_flight.append(shot)
	_cue(host, pawn, &"throw", {"id": shot.id, "at": start, "end": start + shot.direction * REACH,
		"duration": REACH / shot.speed, "charge": shot.charge, "hot": shot.hot})


func _advance(host, pawn: Pawn, shot: Skewer, dt: float) -> bool:
	var distance := minf(shot.distance, shot.speed * dt)
	var end := shot.position + shot.direction * distance
	var space := pawn.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(shot.position, end, Aim.MASK, shot.exclude)
	query.hit_from_inside = true
	# Resolve the whole swept segment. A fast skewer can cross two bodies or
	# pierce a player and meet a wall in the same simulation tick.
	while true:
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			break
		var victim := hit.collider as Pawn
		var contact := {"at": hit.position, "id": shot.id, "charge": shot.charge, "hot": shot.hot}
		if not victim or not host._is_enemy(pawn, victim) or host._blocked(victim, shot.direction, hit.position):
			_cue(host, pawn, &"impact", contact)
			return true
		shot.exclude.append(hit.rid)
		query.exclude = shot.exclude
		_cue(host, pawn, &"pierce", contact)
		host._damage(pawn, victim, lerpf(DAMAGE, HEAVY_DAMAGE, shot.charge), hit.position)
		if shot.hot and victim._state.hp > 0.:
			host._burn(pawn, victim)
	shot.position = end
	shot.distance -= distance
	return shot.distance <= .00001


func sweep(host, pawn: Pawn) -> void:
	var origin: Vector3 = pawn.global_position + host.TARGET_HEIGHT
	for combatant in host._combatants.values():
		var target: Pawn = combatant.pawn
		if not host._is_enemy(pawn, target):
			continue
		var center: Vector3 = target.global_position + host.TARGET_HEIGHT
		var offset: Vector3 = center - origin
		if offset.length_squared() > SWEEP_REACH * SWEEP_REACH:
			continue
		offset.y = 0.
		if offset.normalized().dot(-pawn.global_basis.z) < SWEEP_ARC_DOT:
			continue
		if Aim.trace(pawn, origin, center, GameContract.WORLD_LAYER).is_empty():
			target.apply_shove(offset, SWEEP_PUSH)
			host._damage(pawn, target, SWEEP_DAMAGE, center)


func operate(host, pawn: Pawn) -> void:
	var cd := pawn._state.cooldowns
	if cd.get(&"outage", 0.) > 0.:
		return
	if is_instance_valid(_shutters):
		if cd.get(&"toggle", 0.) > 0.:
			return
		var open: bool = cd.get(&"door_open", 0.) <= 0.
		if not open and Shutters.occupied(pawn, _shutters.global_transform, 1):
			cd[&"target_blocked"] = .95
			return
		_shutters.set_open(open)
		cd[&"door_open"] = 1. if open else 0.
		_cue(host, pawn, &"toggle", {"at": _shutters.global_position, "yaw": _shutters.global_rotation.y, "open": open})
	else:
		if cd.get(&"battery", 0.) < 100. or cd.get(&"ult_lock", 0.) > 0.:
			return
		var placement := Shutters.placement_for(pawn, SHUTTER_RANGE)
		if not placement.is_finite():
			cd[&"target_blocked"] = .95
			return
		_shutters = Shutters.new()
		_shutters.deploy(host.round_entities if host.round_entities else host,
				pawn._state.slot, placement, pawn.global_rotation.y)
		cd[&"battery"] = 0.
		cd[&"ult_lock"] = 12. if host.practice else Router.MIN_ULT_TIME
		cd[&"shutters"] = SHUTTER_TIME
		cd[&"door_open"] = 0.
		_cue(host, pawn, &"shutters", {"at": placement, "yaw": pawn.global_rotation.y,
			"duration": SHUTTER_TIME, "open": false})
	cd[&"target_blocked"] = 0.
	cd[&"toggle"] = TOGGLE_TIME
	lower(host, pawn)


func _retract(host, pawn: Pawn) -> void:
	if is_instance_valid(_shutters) and _shutters.is_inside_tree():
		_cue(host, pawn, &"retract", {"at": _shutters.global_position})
		_shutters.retract()
	_shutters = null
	for key in [&"shutters", &"door_open", &"toggle"]:
		pawn._state.cooldowns.erase(key)


func step(host, pawn: Pawn, dt: float) -> bool:
	var cd := pawn._state.cooldowns
	if abort_charge:
		lower(host, pawn)
		abort_charge = false
	var time := 16. if host.practice else Router.CHARGE_TIME
	cd[&"battery"] = minf(100., cd.get(&"battery", 0.) + dt * 100. / time)
	if cd.get(&"shutters", 0.) > 0.:
		cd[&"shutters"] -= dt
		var remaining := float(cd.get(&"toggle", 0.)) - dt
		cd[&"toggle"] = remaining if remaining > .00001 else 0.
		if cd[&"shutters"] <= .00001:
			_retract(host, pawn)
	for i in range(_flight.size() - 1, -1, -1):
		if _advance(host, pawn, _flight[i], dt):
			_flight.remove_at(i)
	if pawn.dashed_this_step and not _sliding and cd.get(&"outage", 0.) <= 0.:
		cd[&"grill"] = 2.
		_cue(host, pawn, &"sear")
	_sliding = pawn.dashed_this_step
	if _windup > 0.:
		_windup -= dt
		if _windup <= .00001:
			_windup = 0.
			_launch(host, pawn)
		return true
	return false


func cancel(host, pawn: Pawn) -> void:
	var cd := pawn._state.cooldowns
	if cd.erase(&"skewer_charge") or _windup > 0. or not _flight.is_empty() or _sliding:
		_cue(host, pawn, &"cancel")
	if is_instance_valid(_shutters):
		_retract(host, pawn)
	cd.erase(&"grill")
	_flight.clear()
	_windup = 0.
	_sliding = false
	host._clear_burn(pawn)
