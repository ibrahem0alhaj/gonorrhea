extends "res://tests/b/signature_smoke.gd"


func _scan_check() -> void:
	await _set_support_lane(&"akeel")
	await _ticks(1, SKILL)
	rules._damage(first, caster, 20.0, caster.global_position)
	_check(caster._state.hp == 100.0 and caster._state.shield == 10.0, "Shield absorbs damage first")
	await _ticks(209)
	_check(caster._state.shield == 10.0, "Shield persists until expiry")
	await _ticks(1)
	_check(caster._state.shield == 0.0 and caster._state.hp == 100.0, "Shield expires at 3.5 s")

	await _set_support_lane(&"omar")
	var skill := rules._combatants[0].skill
	skill.on_refill(rules, caster)
	_check(not caster._state.cooldowns.has(&"meal_lock"), "Full HP blocks passive meal")
	caster._state.hp = 250.
	skill.on_refill(rules, caster)
	await _ticks(29)
	_check(caster._state.hp == 250., "Meal waits half a second")
	await _ticks(1)
	_check(caster._state.hp == 255., "Meal heals 5 HP per tick")
	rules._damage(first, caster, 10.0, caster.global_position)
	await _ticks(60)
	_check(caster._state.hp == 245., "Enemy damage interrupts meal")
	caster._state.cooldowns.erase(&"meal_lock")
	skill.on_refill(rules, caster)
	await _ticks(240)
	_check(caster._state.hp == 285., "Uninterrupted meal delivers eight ticks")

	await _set_support_lane(&"muath")
	first._state.team = 0
	first._state.hp = 60.0
	second._state.team = 1
	second._state.hp = 50.0
	await _ticks(1, SKILL)
	_check(first._state.hp == 95.0 and second._state.hp == 50.0, "Rescue heals a visible injured ally")
	caster._state.team = GameContract.TEAM_FFA
	caster._state.hp = 60.0
	caster._state.cooldowns.erase(&"skill")
	await _ticks(1, SKILL)
	_check(caster._state.hp == 82.0 and first._state.hp == 95.0, "FFA rescue heals self only")


func _charge_check() -> void:
	await _set_lane(&"weezly", Vector3(0, 0, -8), Vector3(-5, 0, 0), Vector3(5, 0, 0))
	await _ticks(1, SKILL)
	# Measure the boost at cruising speed after acceleration.
	await _ticks(11, 0, 0.0, Vector2.UP)
	var start := caster.global_position
	var stable := true
	for frame in range(6):
		var previous := caster.global_position
		await _ticks(1, 0, 0.0, Vector2.UP)
		stable = stable and absf(previous.distance_to(caster.global_position) - 1.015 / 6.0) < 0.002
	_check(stable, "Boosted open-floor displacement is consistent across physics ticks")
	_check(absf(start.distance_to(caster.global_position) - 1.015) < 0.02, "Sole Mate adds 45 percent run speed")
	await _ticks(30, 0, 0.0, Vector2.UP)
	_check(absf(caster.global_position.z + 11.37) < 0.03, "Boosted movement respects wall clearance")

	await _set_lane(&"weezly", Vector3.ZERO, Vector3(0, 0, -1.5), Vector3(5, 0, 0))
	await _ticks(1, SKILL)
	start = first.global_position
	await _ticks(24, InputFrame.Action.MELEE)
	_check(absf(start.distance_to(first.global_position) - 5.0) < 0.03 and first._state.hp == 76.0,
			"First connected kick pushes 5 m without bonus damage")
	await _ticks(44)
	var state := first.read_state()
	state.position = start
	first.apply_state(state)
	await _ticks(24, InputFrame.Action.MELEE)
	_check(absf(start.distance_to(first.global_position) - 3.0) < 0.03 and first._state.hp == 52.0,
			"Second connected kick uses the standard shove")


func _set_support_lane(kit: StringName) -> void:
	await _set_lane(kit, Vector3.ZERO, Vector3(0, 0, -2), Vector3(3, 0, -2), 0)


func _authority_check() -> void:
	# Drain the prior cast's end cue before the inherited relay starts listening.
	await _set_support_lane(&"")
	await super()
