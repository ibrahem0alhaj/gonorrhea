extends "res://tests/b/signature_smoke.gd"


func _scan_check() -> void:
	await _set_support_lane(&"akeel")
	await _ticks(1, SKILL)
	_check(rules._blocked(caster, Vector3.BACK, Vector3.UP), "The raised card catches frontal shots")
	_check(not rules._blocked(caster, Vector3.FORWARD, Vector3.UP), "The card leaves Akeel's back exposed")
	await _ticks(119)
	_check(caster._state.cooldowns.get(&"credit_limit", 0.) > 0., "Guard lasts until the last tick")
	await _ticks(1)
	_check(not rules._blocked(caster, Vector3.BACK, Vector3.UP), "Guard releases at exactly two seconds")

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
	var victim := Vector3(Pawn.SHOULDER_OFFSET, 0, -1.6)
	await _set_lane(&"weezly", Vector3.ZERO, victim, Vector3(4, 0, -2))
	await _ticks(1, SKILL)
	_check(caster._state.cooldowns.get(&"skill", 0.) == 0., "No tags means no E cooldown")
	await _ticks(5, InputFrame.Action.FIRE)
	_check(first._state.hp == 100. and caster._state.ammo == 5, "The hand draws one pouch before release")
	await _ticks(10)
	_check(first._state.hp == 74. and caster._state.cooldowns.get(&"stuck",0.) == 1.,
			"One wet pouch flies to the target and sticks")
	await _ticks(26, InputFrame.Action.MELEE)
	_check(first._state.hp == 54. and caster._state.cooldowns.get(&"stuck",0.) == 3.,
			"Slap deals 20 and adds two more pouches")
	await _ticks(2, SKILL)
	_check(first._state.hp == 6. and caster._state.cooldowns.get(&"stuck",0.) == 0.,
			"E consumes three stacks for 48 damage")
	_check(caster._state.cooldowns.get(&"skill",0.) > 5.9 and second._state.hp == 100.,
			"Successful pop spends cooldown without damaging untagged players")

	await _set_lane(&"weezly", Vector3.ZERO, victim, Vector3(3,0,0))
	caster._state.ammo = 1
	await _ticks(16, InputFrame.Action.FIRE)
	_check(first._state.hp == 74. and caster._state.cooldowns.reload > 0.,
			"The final pouch lands during auto-refill")
	await _ticks(10, InputFrame.Action.DASH, 0., Vector2.LEFT)
	_check(caster._state.ammo == 2 and caster._state.cooldowns.reload == 0.,
			"One dash restores two pouches once and cancels the refill")
	await _ticks(96, InputFrame.Action.RELOAD)
	_check(caster._state.ammo == Rules.Weezly.CAPACITY, "A manual refill restores all six pouches")
	await _ticks(208)
	_check(caster._state.cooldowns.get(&"stuck",0.) == 0., "Unpopped stacks expire after five seconds")

	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4., 3., .3)
	collider.shape = box
	wall.add_child(collider)
	wall.position = Vector3(0, 1.5, -1.5)
	arena.add_child(wall)
	await _set_lane(&"weezly", Vector3.ZERO, Vector3(0,0,-3), Vector3(3,0,0), 0)
	await _ticks(16, InputFrame.Action.FIRE)
	_check(first._state.hp == 100. and not caster._state.cooldowns.has(&"stuck"), "Cover stops a flying pouch")
	wall.queue_free()
	await _sticky_ownership()
	await _full_tin()


func _sticky_ownership() -> void:
	await _set_lane(&"weezly", Vector3.ZERO, Vector3(0,0,-3), Vector3(3,0,0), 0)
	var ours := rules._combatants[0].skill.weezly
	var theirs := rules._combatants[2].skill.weezly
	ours._stick(rules,caster,first,2)
	ours._stick(rules,caster,first,2)
	theirs._stick(rules,second,first,1)
	ours._stick(rules,caster,second,1)
	_check(ours._stacks.size() == 1 and ours._stacks[1].amount == 3, "Three is the cap and allies never stick")
	_check(ours.pop(rules,caster) and first._state.hp == 52. and theirs._stacks.has(1),
			"Pop spends only the casting Weezly's tags")
	rules.unregister_pawn(1)
	_spawn(first, 1, 1, &"", Vector3(0,0,-3))
	theirs.step(rules, second, DELTA)
	_check(not theirs.pop(rules,second) and first._state.hp == 100., "A new life never inherits old tags")


func _full_tin() -> void:
	for interrupted in [true,false]:
		await _set_lane(&"weezly", Vector3.ZERO, Vector3(-2,0,-5), Vector3(2,0,-5), 0)
		caster._state.cooldowns[&"battery"] = 100.
		var kit := rules._combatants[0].skill.weezly
		_check(kit.start_can(rules, caster) and not kit.start_can(rules, caster), "Full Tin spends charge once")
		await _ticks(52, 0, 0., Vector2.ZERO, -.28)
		_check(kit._fuse > 0. and first._state.hp == 100., "The tin lands with a visible warning before damage")
		if interrupted:
			rules._damage(first, caster, 250., caster.global_position)
		await _ticks(70)
		if interrupted:
			_check(first._state.hp == 100. and kit._fuse == 0., "KO disarms the pending can")
		else:
			_check(first._state.hp == 48. and second._state.hp == 100., "Burst only hits exposed foes")
			_check(caster._state.cooldowns.get(&"stuck",0.) == 3., "Burst primes a full stack")
			await _ticks(1, SKILL)
			_check(first._state.hp == 0. and second._state.hp == 100., "Full Tin and Pop Off can finish a 100 HP enemy")


func _set_support_lane(kit: StringName) -> void:
	await _set_lane(kit, Vector3.ZERO, Vector3(0, 0, -2), Vector3(3, 0, -2), 0)


func _authority_check() -> void:
	# Drain the prior cast's end cue before the inherited relay starts listening.
	await _set_support_lane(&"")
	await super()
