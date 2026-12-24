extends "res://tests/b/signature_smoke.gd"


func _run() -> void:
	arena = ARENA.instantiate()
	root.add_child(arena)
	arena.set_physics_process(false)
	rules = arena.get_node("CombatRules")
	caster = arena.get_node("Pawn")
	first = arena.get_node("StationaryTarget")
	second = TARGET.instantiate()
	arena.add_child(second)
	rules.action_event.connect(func(event: GameEvent) -> void: public_events.append(event))
	await _set_lane(&"meshari", Vector3.ZERO, Vector3(-5, 0, -5), Vector3(-5, 0, 5))
	var start := caster.global_position
	caster.apply_shove(Vector3.RIGHT)
	await _ticks(1, SKILL)
	_check(caster._state.cooldowns[&"shove_active"] > 0.0 and public_events.is_empty(),
			"Charge is blocked during an active shove")
	await _ticks(20)
	_check(absf(caster.global_position.x - start.x - 3.0) < 0.01 and caster.velocity.is_zero_approx(),
			"Rightward shove travels 3 m and comes to rest")
	var remaining: float = caster.read_state().cooldowns[&"shove_active"]
	_check(remaining == 0.0, "Stationary shove state is zero (remaining %.20f)" % remaining)
	await _ticks(1, SKILL)
	_check(public_events.size() == 1 and public_events[0].value.phase == &"windup",
			"Charge starts after the shove without respawning")

	await _set_lane(&"meshari", Vector3(10, 0, 0), Vector3(-5, 0, -5), Vector3(-5, 0, 5))
	caster.apply_shove(Vector3.RIGHT)
	await _ticks(20)
	_check(absf(caster.global_position.x - 11.37) < 0.03 and caster._state.cooldowns[&"shove_active"] == 0.0,
			"Wall stops the shove at capsule clearance and clears the timer")
	quit(0 if failures == 0 else 1)
