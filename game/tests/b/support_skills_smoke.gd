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
	await _set_lane(&"weezly", Vector3.ZERO, Vector3(0, 0, 3), Vector3(0, 0, -3))
	await _ticks(1, SKILL)
	_check(caster._state.cooldowns.get(&"glint", 0.) > 0. and first._state.cooldowns.blind == 0.,
			"The glint warns before the flash")
	await _ticks(20)
	_check(first._state.cooldowns.blind > 1.7 and second._state.cooldowns.blind < .3,
			"Looking at the flash blinds much longer than turning away")
	_check(caster._state.cooldowns.blind == 0. and first._state.hp == 100., "Flash has no self blind or damage")
	await _ticks(114)
	_check(first._state.cooldowns.blind == 0., "Vision recovers")
	await _ticks(1, SKILL)
	_check(not caster._state.cooldowns.has(&"glint"), "Flash cannot bypass its cooldown")
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4., 3., .3)
	collider.shape = box
	wall.add_child(collider)
	wall.position = Vector3(0, 1.5, 1.5)
	arena.add_child(wall)
	await _set_lane(&"weezly", Vector3.ZERO, Vector3(0, 0, 3), Vector3(3, 0, 0), 0)
	await _ticks(22, SKILL)
	_check(first._state.cooldowns.blind == 0. and second._state.cooldowns.blind == 0., "Cover and allies are protected")
	wall.queue_free()
	await _set_lane(&"weezly", Vector3.ZERO, Vector3(0, 0, -1.5), Vector3(5, 0, 0))
	var start := first.global_position
	await _ticks(24, InputFrame.Action.MELEE)
	_check(absf(start.distance_to(first.global_position) - 3.) < .03 and first._state.hp == 76.,
			"High-top kick hits once with the standard shove")
	await _heartbreaker()
	await _love_letter()


func _heartbreaker() -> void:
	await _set_lane(&"weezly", Vector3(0, 0, 8), Vector3(-4, 0, -8), Vector3(5, 0, 0))
	await _ticks(52, 0, 0., Vector2.UP)
	var partial: float = caster._state.cooldowns.get(&"stride", 0.)
	await _ticks(1, InputFrame.Action.FIRE)
	_check(partial > 0. and partial < 1. and caster._state.cooldowns.stride == partial,
			"Ordinary shots preserve distance toward a charged shell")
	await _ticks(85, 0, 0., Vector2.UP)
	_check(caster._state.cooldowns.get(&"stride", 0.) == 1., "Running charges one shell")
	await _ticks(1, InputFrame.Action.FIRE)
	_check(caster._state.cooldowns.stride == 0. and caster._state.ammo == 4,
			"Missing still spends the charged shot and one shell")
	var victim := Vector3(Pawn.SHOULDER_OFFSET, 0, -2)
	await _set_lane(&"weezly", Vector3.ZERO, victim, Vector3(4, 0, -2))
	await _ticks(1, InputFrame.Action.FIRE)
	_check(first._state.hp == 37. and _of_kind(public_events, &"hit").size() == 1,
			"Nine close pellets resolve as a single 63 damage hit")
	await _set_lane(&"weezly", Vector3.ZERO, victim, Vector3(4, 0, -2))
	caster._state.cooldowns[&"stride"] = 1.
	caster._state.ammo = 1
	await _ticks(1, InputFrame.Action.FIRE)
	_check(first._state.hp == 10. and caster._state.cooldowns.reload > 0., "Charged shell deals 90 and auto-reloads")
	await _ticks(95)
	_check(caster._state.ammo == Rules.Weezly.SHELLS, "Reload restores six shells")


func _love_letter() -> void:
	await _set_lane(&"weezly", Vector3.ZERO, Vector3(-3, 0, -5), Vector3(3, 0, -5), 0)
	caster._state.cooldowns[&"battery"] = 100.
	var kit := rules._combatants[0].skill.weezly
	caster.camera_pivot.rotation.x = 1.2
	kit.start_letter(rules, caster)
	_check(caster._state.cooldowns.battery == 100. and caster._state.cooldowns.get(&"no_floor", 0.) > 0.,
			"An invalid marker leaves the ultimate available")
	caster.camera_pivot.rotation.x = -.28
	_check(kit.start_letter(rules, caster), "A visible floor accepts the heart marker")
	await _ticks(65)
	_check(first._state.hp == 100. and caster._state.cooldowns.battery == 0., "Heart warning precedes damage")
	await _ticks(2)
	_check(first._state.hp == 74. and second._state.hp == 100., "Rose rain hits enemies only")
	rules._damage(first, caster, 250., caster.global_position)
	await _ticks(100)
	_check(first._state.hp == 74., "KO cancels the remaining waves")

	await _set_lane(&"weezly", Vector3.ZERO, Vector3(-3, 0, -5), Vector3(3, 0, -5), 0)
	caster._state.cooldowns[&"battery"] = 100.
	caster.camera_pivot.rotation.x = -.28
	first._state.hp = 175.
	kit = rules._combatants[0].skill.weezly
	_check(kit.start_letter(rules, caster), "Fresh spawn can place a new marker")
	await _ticks(180)
	_check(first._state.hp == 45. and second._state.hp == 100., "Love Letter resolves exactly five waves")
	_check(caster._state.cooldowns.battery < 1., "Rose damage does not self-charge the ultimate")


func _set_support_lane(kit: StringName) -> void:
	await _set_lane(kit, Vector3.ZERO, Vector3(0, 0, -2), Vector3(3, 0, -2), 0)


func _authority_check() -> void:
	# Drain the prior cast's end cue before the inherited relay starts listening.
	await _set_support_lane(&"")
	await super()
