extends RefCounted
## One instance per registered combatant. CombatRules owns all calls and event IDs.

const Pawn := preload("res://combat/pawn.gd")
const KITS: Dictionary[StringName, Dictionary] = {
	&"ibrahim": {
		"handler": &"scan",
		"cooldown": 14.0,
		"tuning": {"second_pulse": 1.0, "marker_lifetime": 1.0},
	},
	&"meshari": {
		"handler": &"charge",
		"cooldown": 13.0,
		"tuning": {"windup": 0.35, "duration": 0.35, "distance": 7.0, "damage": 26.0, "push": 5.0},
	},
}

var _scan_delay := 0.0
var _scan_marker_time := 0.0
var _charge_direction := Vector3.ZERO


func cast(host, pawn: Pawn) -> bool:
	var state := pawn._state
	var kit: Dictionary = KITS.get(state.kit, {})
	if kit.is_empty() or state.cooldowns.get(&"skill", 0.0) > 0.0:
		return false
	var tuning: Dictionary = kit.tuning
	match kit.handler:
		&"scan":
			state.cooldowns[&"skill"] = kit.cooldown
			_scan_delay = tuning.second_pulse
			_phase(host, pawn, &"cast")
			_scan(host, pawn, tuning.marker_lifetime)
		&"charge":
			if state.cooldowns.get(&"shove_active", 0.0) > 0.0:
				return false
			state.cooldowns[&"skill"] = kit.cooldown
			state.cooldowns[&"dash_active"] = 0.0
			state.cooldowns[&"charge_windup"] = tuning.windup
			_charge_direction = -pawn.global_basis.z
			_charge_direction.y = 0.0
			_charge_direction = _charge_direction.normalized()
			_phase(host, pawn, &"windup", {"duration": tuning.windup})
	return true


## True while a charge reserves the pawn's offensive action for this tick.
func step(host, pawn: Pawn, delta: float) -> bool:
	var timers := pawn._state.cooldowns
	if timers.has(&"skill"):
		timers[&"skill"] = _remaining(timers[&"skill"], delta)
	if pawn._state.hp <= 0.0:
		cancel(host, pawn)
		return false
	_scan_marker_time = _remaining(_scan_marker_time, delta)
	if _scan_delay > 0.0:
		_scan_delay = _remaining(_scan_delay, delta)
		if _scan_delay == 0.0:
			_scan(host, pawn, KITS[&"ibrahim"].tuning.marker_lifetime)

	var windup := float(timers.get(&"charge_windup", 0.0))
	var active := float(timers.get(&"charge_active", 0.0))
	if windup <= 0.0 and active <= 0.0:
		return false
	if timers.get(&"shove_active", 0.0) > 0.0:
		cancel(host, pawn)
		return true
	var tuning: Dictionary = KITS[&"meshari"].tuning
	if windup > 0.0:
		timers[&"charge_windup"] = _remaining(windup, delta)
		if timers[&"charge_windup"] > 0.0:
			return true
		active = tuning.duration
		timers.erase(&"charge_windup")
		timers[&"charge_active"] = active
		_phase(host, pawn, &"rush", {"duration": tuning.duration})
		delta = maxf(0.0, delta - windup)
		if delta <= 0.00001:
			return true
	_rush(host, pawn, tuning, active, delta)
	return true


func cancel(host, pawn: Pawn) -> void:
	_scan_delay = 0.0
	if _scan_marker_time > 0.0:
		_scan_marker_time = 0.0
		host._record(&"scan_clear", pawn, pawn.global_position, -1, null, pawn._state.slot)
	var timers := pawn._state.cooldowns
	if timers.get(&"charge_windup", 0.0) > 0.0 or timers.get(&"charge_active", 0.0) > 0.0:
		timers.erase(&"charge_windup")
		_end_charge(host, pawn, &"interrupted")


func _rush(host, pawn: Pawn, tuning: Dictionary, active: float, delta: float) -> void:
	var speed: float = tuning.distance / tuning.duration
	var collision := pawn.sweep_charge(_charge_direction, speed * minf(active, delta))
	if collision != null:
		var target := collision.get_collider() as Pawn
		var hit_enemy: bool = host._is_enemy(pawn, target)
		_end_charge(host, pawn, &"hit" if hit_enemy else &"blocked")
		if hit_enemy:
			target.apply_shove(_charge_direction, tuning.push)
			host._damage(pawn, target, tuning.damage, collision.get_position())
		return
	pawn._state.cooldowns[&"charge_active"] = _remaining(active, delta)
	if pawn._state.cooldowns[&"charge_active"] == 0.0:
		_end_charge(host, pawn, &"range")
	else:
		pawn.velocity.x = _charge_direction.x * speed
		pawn.velocity.z = _charge_direction.z * speed


func _end_charge(host, pawn: Pawn, reason: StringName) -> void:
	pawn._state.cooldowns.erase(&"charge_active")
	# Preserve a newly applied shove when it interrupts the charge.
	if pawn._state.cooldowns.get(&"shove_active", 0.0) <= 0.0:
		pawn.velocity.x = 0.0
		pawn.velocity.z = 0.0
	_phase(host, pawn, &"end", {"reason": reason})


func _scan(host, pawn: Pawn, lifetime: float) -> void:
	_scan_marker_time = lifetime
	for combatant in host._combatants.values():
		var enemy: Pawn = combatant.pawn
		if host._is_enemy(pawn, enemy):
			host._record(&"scan_marker", pawn, enemy.global_position, enemy._state.slot,
					{"duration": lifetime}, pawn._state.slot)


func _phase(host, pawn: Pawn, phase: StringName, value: Dictionary = {}) -> void:
	var payload := value.duplicate()
	payload["kit"] = pawn._state.kit
	payload["phase"] = phase
	if pawn._state.kit == &"meshari":
		payload["direction"] = _charge_direction
	host._record(&"skill", pawn, pawn.global_position, -1, payload)


func _remaining(seconds: float, delta: float) -> float:
	var remaining := seconds - delta
	return remaining if remaining > 0.00001 else 0.0
