extends "res://tests/b/signature_smoke.gd"

const FIRE := InputFrame.Action.FIRE
const ULT := InputFrame.Action.ULTIMATE
const Grill := Rules.Adham
const TARGET_X := Pawn.SHOULDER_OFFSET


func _lane(near := 4., far := 8.) -> void:
	await _set_lane(&"adham", Vector3.ZERO, Vector3(TARGET_X, 0., -near), Vector3(TARGET_X, 0., -far))


func _count(phase: StringName) -> int:
	var total := 0
	for e in public_events:
		if e.kind == &"skill" and e.value.phase == phase:
			total += 1
	return total


func _scan_check() -> void:
	await _lane()
	_check(caster._state.hp == 200. and caster._state.ammo == 6, "Adham spawns with six skewers and 200 health")
	await _ticks(1, FIRE)
	_check(_count(&"windup") == 1 and _count(&"throw") == 0 and caster._state.ammo == 5,
			"Windup reserves the skewer")
	await _ticks(6)
	_check(_count(&"throw") == 1 and first._state.hp == 100., "The throw launches after 100 ms with real flight time")
	await _ticks(20)
	_check(first._state.hp == 61. and second._state.hp == 61. and _count(&"pierce") == 2,
			"One straight throw hits each body once")
	await _lane(1.5, 9.)
	rules.hold_fire(0, false, true)
	await _ticks(27)
	_check(is_equal_approx(caster._state.cooldowns.skewer_charge, .5) and caster._state.ammo == 6, "Half charge at 450 ms")
	await _ticks(49)
	_check(_count(&"charge") == 1 and not _count(&"throw") and caster._state.cooldowns.skewer_charge == 1.,
			"Hold full charge without repeating or firing")
	rules.hold_fire(0, false)
	await _ticks(20)
	_check(first._state.hp == 15. and second._state.hp == 15. and _count(&"throw") == 1,
			"Heavy skewer pierces point-blank and distant targets in line for 85 damage")
	await _lane()
	rules.hold_fire(0, false, true)
	await _ticks(27)
	rules.hold_fire(0, false)
	await _ticks(22)
	_check(is_equal_approx(first._state.hp, 38.) and is_equal_approx(second._state.hp, 38.),
			"A half charge interpolates both targets to 62 damage")
	await _lane()
	rules.hold_fire(0, false, true)
	await _ticks(27)
	rules.hold_fire(0, false, false, false, true)
	await _ticks(22)
	_check(caster._state.ammo == 6 and _count(&"lower") == 1 and _count(&"throw") == 0,
			"A menu or lost connection cancels held charge without firing")
	await _set_lane(&"adham", Vector3.ZERO, Vector3(-TARGET_X, 0., 4.), Vector3(-TARGET_X, 0., 8.))
	first._state.kit = &"akeel"
	rules.submit_actions(1, 1, SKILL)
	await _ticks(24, FIRE, PI)
	_check(first._state.hp == 100. and second._state.hp == 100. and _count(&"blocked") == 1,
			"Credit Limit stops the skewer before either player takes damage")
	await _set_lane(&"adham", Vector3(4, 0, 0), Vector3(4.72, 0, -1.8), Vector3(4.72, 0, -5))
	await _ticks(22, FIRE)
	_check(first._state.hp == 61. and second._state.hp == 100. and _count(&"impact") == 1,
			"A wall immediately behind the first victim stops the skewer")


func _charge_check() -> void:
	await _lane()
	first._state.hp = 200.
	second._state.hp = 200.
	rules.hold_fire(0, true)
	await _ticks(70)
	rules.hold_fire(0, false)
	_check(not first._state.cooldowns.get(&"scorch", 0.) and _count(&"windup") == 3,
			"Held primary throws at a fixed rate and the first two do not burn")
	await _ticks(119)
	_check(first._state.hp == 74. and second._state.hp == 74. and caster._state.cooldowns.grill == 0.,
			"Third skewer burns both targets for three extra ticks")
	await _lane()
	await _ticks(13, InputFrame.Action.DASH, 0., Vector2(-1,-1))
	_check(caster.position.x < -3.8 and absf(caster.position.z) < .2 and _count(&"sear") == 1
			and caster._state.cooldowns.grill == 2. and caster._state.ammo == 6,
			"Side Sear goes sideways four metres and primes once without spending ammo")
	caster._state.ammo = 1
	await _ticks(1, FIRE)
	_check(caster._state.ammo == 0 and caster._state.cooldowns.reload > 0. and caster._state.cooldowns.grill == 0.,
			"Firing the last hot skewer starts auto reload")
	await _ticks(84)
	_check(caster._state.ammo == 6 and _count(&"throw") == 1, "Reload replenishes all six after 1.4 seconds")
	await _lane()
	caster._state.cooldowns.outage = 3.
	await _ticks(15, InputFrame.Action.DASH)
	_check(not _count(&"sear") and caster.position.x == 0., "An outage prevents Side Sear")
	await _lane()
	await _ticks(2, SKILL)
	_check(first._state.cooldowns.get(&"ayran_slow", 0.) > 0. and _count(&"cast") == 1, "Ayran Spill still slows enemies")
	await _set_lane(&"adham", Vector3.ZERO, Vector3(1.6, 0, -1.), Vector3(-1.6, 0, -1.))
	await _ticks(11, InputFrame.Action.MELEE)
	_check(first._state.hp == 100. and second._state.hp == 100., "Sweep waits for the long skewer to swing")
	await _ticks(14)
	_check(first._state.hp == 68. and second._state.hp == 68. and second.position.x < -3.,
			"Skewer Sweep pushes and damages all visible targets across the arc")
	await _set_lane(&"adham", Vector3(4, 0, -2), Vector3(4, 0, -4), Vector3(4, 0, -.4))
	await _ticks(20, InputFrame.Action.MELEE)
	_check(first._state.hp == 100. and second._state.hp == 100., "Sweep ignores enemies behind cover and behind Adham")


func _authority_check() -> void:
	await _lane(7., 9.)
	await _ticks(1, ULT)
	_check(not _count(&"shutters"), "Closing Time requires a full battery")
	caster._state.cooldowns.battery = 100.
	await _ticks(1, ULT)
	var door := rules.get_node_or_null("Shutters0") as Grill.Shutters
	_check(door and door.get_child_count() == 3 and _count(&"shutters") == 1
			and caster._state.cooldowns.battery == 0., "Closing Time deploys three colliders and spends the battery")
	if not door:
		return
	await _ticks(25, FIRE)
	_check(first._state.hp == 100. and _count(&"impact") == 1, "The center blocks skewers")
	await _ticks(8, ULT)
	_check(not _count(&"toggle"), "Rapid recasts respect the shutter cooldown")
	await _ticks(1, ULT)
	_check(_count(&"toggle") == 1 and caster._state.cooldowns.door_open == 1., "V opens the center panel")
	await _ticks(34, FIRE)
	_check(first._state.hp == 61. and second._state.hp == 61., "Open panel allows piercing throws")
	var ray := Grill.Aim.trace(caster, Vector3(-2.4,1.,0.), Vector3(-2.4,1.,-7.))
	_check(ray.get("collider") == door, "Side panels remain solid")
	first.position = Vector3(0,0,-5)
	await _ticks(2)
	await _ticks(1, ULT)
	_check(_count(&"toggle") == 1 and caster._state.cooldowns.target_blocked > 0., "Closing an occupied doorway is rejected")
	first.position = Vector3(0,0,-7)
	await _ticks(2)
	await _ticks(1, ULT)
	_check(_count(&"toggle") == 2 and not caster._state.cooldowns.door_open, "Close again after the doorway clears")
	await _ticks(12, 0, 0., Vector2.UP)
	await _ticks(48, 0, 0., Vector2.UP)
	_check(caster.position.z > -4.6 and caster.position.z < -4.3, "Closed shutters stop a running player")
	await _ticks(440)
	_check(not rules.has_node("Shutters0") and _count(&"retract") == 1, "The wall expires after nine seconds")
	await _lane(5., 8.)
	caster._state.cooldowns.battery = 100.
	await _ticks(2, ULT)
	_check(not _count(&"shutters") and caster._state.cooldowns.battery == 100.,
			"An occupied spawn rejects the whole wall and keeps the battery")
	await _lane(7., 9.)
	caster._state.cooldowns.battery = 100.
	await _ticks(2, ULT)
	rules._damage(first, caster, 999., caster.position)
	_check(not rules.has_node("Shutters0"), "KO retracts the wall immediately")
