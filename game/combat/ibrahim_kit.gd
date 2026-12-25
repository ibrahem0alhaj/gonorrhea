extends RefCounted
## Host only. A ping follows one spawn, never another player who inherits its slot.
const Pawn := preload("res://combat/pawn.gd")
const CELLS := 50
const BEAM_RANGE := 26.
const CELL_TIME := .10
const DAMAGE := 6.75
const RELOAD := 1.5
const REACH := 20.
const PING_COOLDOWN := 18.
const PING_LIFE := 4.
const INTERVAL := 1.5
const CHARGE_TIME := 105.
const MIN_ULT_TIME := 65.
const BOOT := .85
const RADIUS := 18.
const DISABLE := 4.
const RATE := .70
const SPREAD := .025

var _mark: Pawn
var _spawn: WeakRef
var _left := 0.
var _next := 0.
var _contacts := 0
var _refunded := false


func ping(host, pawn: Pawn) -> bool:
	var nearest: Pawn
	var best := REACH * REACH
	for entry in host._combatants.values():
		var enemy: Pawn = entry.pawn
		if not host._is_enemy(pawn, enemy):
			continue
		var d := pawn.global_position.distance_squared_to(enemy.global_position)
		if d > best or (d == best and nearest and nearest._state.slot < enemy._state.slot):
			continue
		nearest = enemy
		best = d
	if not nearest:
		pawn._state.cooldowns[&"no_signal"] = .95
		return false
	pawn._state.cooldowns.erase(&"no_signal")
	_mark = nearest
	_spawn = weakref(host._combatants[nearest._state.slot])
	_left = PING_LIFE
	_next = PING_LIFE - INTERVAL
	_contacts = 0
	_refunded = false
	_mark._state.cooldowns[&"pinged"] = PING_LIFE
	_team(host, pawn, &"scan_marker")
	return true


func _team(host, pawn: Pawn, kind: StringName) -> void:
	var source := pawn._state
	for entry in host._combatants.values():
		var ally: Pawn = entry.pawn
		if ally != pawn and (source.team == GameContract.TEAM_FFA or ally._state.team != source.team):
			continue
		if kind == &"scan_marker":
			if ally._state.hp > 0.:
				host._record(kind, pawn, _mark.global_position, _mark._state.slot,
						{"duration": 1.0}, ally._state.slot)
		else:
			host._record(kind, pawn, pawn.global_position, -1, null, ally._state.slot)


func cancel(host, pawn: Pawn) -> void:
	pawn._state.cooldowns.erase(&"link")
	if pawn._state.cooldowns.erase(&"emp_boot"):
		_event(host, pawn, &"cancel")
	if _left > 0.:
		_team(host, pawn, &"scan_clear")
	_clear_mark(host)


func _clear_mark(host) -> void:
	if is_instance_valid(_mark) and _spawn and _spawn.get_ref() != null \
			and host._combatants.get(_mark._state.slot) == _spawn.get_ref():
		_mark._state.cooldowns.erase(&"pinged")
	_mark = null
	_spawn = null
	_left = 0.


func contact(host, pawn: Pawn, hit: Pawn) -> void:
	if not _refunded and _left > 0. and hit and hit == _mark:
		_contacts += 1
		pawn._state.cooldowns[&"link"] = minf(_contacts,3.)
		var cd := pawn._state.cooldowns
		if _contacts >= 3 and cd.get(&"dash", 0.) > 0.:
			cd[&"dash"] = maxf(0., cd[&"dash"] - 1.5)
			cd[&"full_bars"] = 1.
			_refunded = true
			_event(host, pawn, &"refund")
	else:
		_contacts = 0
		pawn._state.cooldowns.erase(&"link")


func begin_emp(host, pawn: Pawn) -> bool:
	var cd := pawn._state.cooldowns
	if cd.get(&"ult_lock", 0.) > 0. or cd.get(&"battery", 0.) < 100. or cd.get(&"outage", 0.) > 0. or cd.get(&"emp_boot", 0.) > 0.:
		return false
	contact(host, pawn, null)
	cd[&"battery"] = 0.
	cd[&"ult_lock"] = 12. if host.practice else MIN_ULT_TIME
	cd[&"emp_boot"] = BOOT
	cd.erase(&"reload")
	_event(host, pawn, &"boot")
	return true


func step(host, pawn: Pawn, delta: float) -> bool:
	var cd := pawn._state.cooldowns
	if _left <= 0. or _refunded:
		cd.erase(&"link")
	if _left > 0.:
		_left -= delta
		if not is_instance_valid(_mark) or not host._is_enemy(pawn, _mark) \
				or _spawn.get_ref() != host._combatants.get(_mark._state.slot):
			_team(host, pawn, &"scan_clear")
			_clear_mark(host)
		elif _left <= .00001:
			_clear_mark(host)
		elif _left <= _next + .00001:
			_team(host, pawn, &"scan_marker")
			_next -= INTERVAL
	if cd.get(&"emp_boot", 0.) > 0.:
		cd[&"emp_boot"] -= delta
		if cd[&"emp_boot"] <= .00001:
			cd.erase(&"emp_boot")
			_discharge(host, pawn)
		return true
	var time := 16. if host.practice else CHARGE_TIME
	cd[&"battery"] = minf(100., cd.get(&"battery", 0.) + delta * 100. / time)
	return false


func _discharge(host, pawn: Pawn) -> void:
	_event(host, pawn, &"outage")
	for entry in host._combatants.values():
		var enemy: Pawn = entry.pawn
		if host._is_enemy(pawn, enemy) and pawn.global_position.distance_squared_to(enemy.global_position) <= RADIUS * RADIUS:
			# Interrupt ongoing specials, including placed fields and queued charges.
			entry.skill.cancel(host, enemy)
			enemy._state.cooldowns[&"outage"] = DISABLE


func _event(host, pawn: Pawn, phase: StringName) -> void:
	host._record(&"skill", pawn, pawn.global_position, -1, {"kit": &"ibrahim", "phase": phase})
