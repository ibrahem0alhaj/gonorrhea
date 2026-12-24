extends RefCounted
## One instance per registered combatant. CombatRules owns all calls and event IDs.

const Pawn := preload("res://combat/pawn.gd")
const FieldSkill := preload("res://combat/field_skill.gd")
const KITS: Dictionary[StringName, Dictionary] = {
	&"bajunaid": {"handler": &"burst", "cooldown": 12.0, "tuning": {"duration": 0.25, "range": 10.0, "angle": 20.0, "damage": 32.0, "push": 2.0}},
	&"adham": {"handler": &"spill", "cooldown": 13.0, "tuning": {"duration": 4.0, "range": 4.0, "radius": 3.6}},
	&"osama": {"handler": &"blink", "cooldown": 13.0, "tuning": {"duration": 2.0, "range": 5.0}},
	&"abdulaziz": {"handler": &"voice", "cooldown": 14.0, "tuning": {"duration": 1.4, "range": 12.0, "radius": 3.8, "damage": 38.0, "push": 2.0}},
	&"akeel": {"handler": &"shield", "cooldown": 14.0, "tuning": {"duration": 3.5, "hp": 30.0}},
	&"omar": {"handler": &"meal", "cooldown": 13.0, "tuning": {"interval": 0.5, "ticks": 8, "hp": 5.0}},
	&"muath": {"handler": &"rescue", "cooldown": 12.0, "tuning": {"range": 9.0, "ally": 35.0, "self": 22.0}},
	&"weezly": {"handler": &"speed", "cooldown": 11.0, "tuning": {"duration": 3.0}},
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
var _meal_ticks := 0
var _meal_elapsed := 0.0
var field := FieldSkill.new()


func cast(host, pawn: Pawn) -> bool:
	var state := pawn._state
	var kit: Dictionary = KITS.get(state.kit, {})
	if kit.is_empty() or state.cooldowns.get(&"skill", 0.0) > 0.0:
		return false
	var tuning: Dictionary = kit.tuning
	match kit.handler:
		&"burst", &"spill", &"blink", &"voice":
			if not field.cast(host, pawn, kit.handler, tuning):
				return false
		&"shield":
			state.shield = tuning.hp
			state.cooldowns[&"credit_limit"] = tuning.duration
			_phase(host, pawn, &"cast", {"duration": tuning.duration})
		&"meal":
			if state.hp >= host.MAX_HP:
				return false
			_meal_ticks = tuning.ticks
			_meal_elapsed = 0.0
			_phase(host, pawn, &"cast", {"duration": tuning.interval * tuning.ticks})
		&"rescue":
			var patient: Pawn = host._rescue_patient(pawn, tuning.range)
			var restored: float = minf(host.MAX_HP - patient._state.hp, tuning.self if patient == pawn else tuning.ally)
			if restored <= 0.0:
				return false
			patient._state.hp += restored
			_phase(host, pawn, &"cast", {"amount": restored}, patient._state.slot)
		&"speed":
			state.cooldowns[&"sole_mate"] = tuning.duration
			state.cooldowns[&"sole_mate_kick"] = tuning.duration
			_phase(host, pawn, &"cast", {"duration": tuning.duration})
		&"scan":
			_scan_delay = tuning.second_pulse
			_phase(host, pawn, &"cast")
			_scan(host, pawn, tuning.marker_lifetime)
		&"charge":
			if state.cooldowns.get(&"shove_active", 0.0) > 0.0:
				return false
			state.cooldowns[&"dash_active"] = 0.0
			pawn._cancel_movement()
			state.cooldowns[&"charge_windup"] = tuning.windup
			_charge_direction = -pawn.global_basis.z
			_charge_direction.y = 0.0
			_charge_direction = _charge_direction.normalized()
			_phase(host, pawn, &"windup", {"duration": tuning.windup})
	state.cooldowns[&"skill"] = kit.cooldown
	return true


## True while a charge reserves the pawn's offensive action for this tick.
func step(host, pawn: Pawn, delta: float) -> bool:
	var timers := pawn._state.cooldowns
	if timers.has(&"skill"):
		timers[&"skill"] = _remaining(timers[&"skill"], delta)
	if pawn._state.hp <= 0.0:
		cancel(host, pawn)
		return false
	var field_busy := field.step(host, pawn, delta)
	for effect in [&"credit_limit", &"sole_mate"]:
		if timers.has(effect):
			timers[effect] = _remaining(timers[effect], delta)
			if timers[effect] == 0.0:
				timers.erase(effect)
				if effect == &"credit_limit":
					pawn._state.shield = 0.0
				else:
					timers.erase(&"sole_mate_kick")
				_phase(host, pawn, &"end", {"reason": &"expired"})
	if _meal_ticks > 0:
		var meal: Dictionary = KITS[&"omar"].tuning
		_meal_elapsed += delta
		while _meal_ticks > 0 and _meal_elapsed + 0.00001 >= meal.interval:
			_meal_elapsed -= meal.interval
			_meal_ticks -= 1
			var amount := minf(meal.hp, host.MAX_HP - pawn._state.hp)
			pawn._state.hp += amount
			_phase(host, pawn, &"tick", {"amount": amount})
			if _meal_ticks == 0:
				_phase(host, pawn, &"end", {"reason": &"expired"})
	_scan_marker_time = _remaining(_scan_marker_time, delta)
	if _scan_delay > 0.0:
		_scan_delay = _remaining(_scan_delay, delta)
		if _scan_delay == 0.0:
			_scan(host, pawn, KITS[&"ibrahim"].tuning.marker_lifetime)

	var windup := float(timers.get(&"charge_windup", 0.0))
	var active := float(timers.get(&"charge_active", 0.0))
	if windup <= 0.0 and active <= 0.0:
		return field_busy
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
	field.clear(host, pawn, &"interrupted")
	interrupt_meal(host, pawn)
	pawn._state.shield = 0.0
	for effect in [&"credit_limit", &"sole_mate"]:
		if pawn._state.cooldowns.erase(effect):
			_phase(host, pawn, &"end", {"reason": &"interrupted"})
	pawn._state.cooldowns.erase(&"sole_mate_kick")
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


func interrupt_meal(host, pawn: Pawn) -> void:
	if _meal_ticks > 0:
		_meal_ticks = 0
		_phase(host, pawn, &"end", {"reason": &"interrupted"})


func _phase(host, pawn: Pawn, phase: StringName, value: Dictionary = {}, target: int = -1) -> void:
	var payload := value.duplicate()
	payload["kit"] = pawn._state.kit
	payload["phase"] = phase
	if pawn._state.kit == &"meshari":
		payload["direction"] = _charge_direction
	host._record(&"skill", pawn, pawn.global_position, target, payload)


func _remaining(seconds: float, delta: float) -> float:
	var remaining := seconds - delta
	return remaining if remaining > 0.00001 else 0.0
