extends "res://tests/b/signature_smoke.gd"
const A := InputFrame.Action
const START := Vector3(-4, 0, 4)
const LANE := Vector3(-3.28, 0, -4)
const OTHER := Vector3(6, 0, 5)


func _scan_check() -> void:
	await _set_lane(&"omar", START, LANE, OTHER)
	_check(caster._state.hp == 300. and caster.collider.shape.radius > .52 and caster._state.ammo == 8,
			"Heavy body with 300 HP and eight portions")
	await _ticks(5, A.FIRE)
	_check(first._state.hp == 100. and caster._state.ammo == 7, "Drumsticks have travel time")
	await _ticks(15)
	_check(first._state.hp == 66., "Direct throw connects")
	caster._state.hp = 285.
	await _ticks(131, A.RELOAD)
	_check(caster._state.ammo == 8 and caster._state.hp == 290., "Refill starts Family Meal")
	await _ticks(220)
	_check(caster._state.hp == 300., "Meal respects Omer's health limit")
	caster._state.ammo = 1
	await _ticks(1, A.FIRE)
	_check(caster._state.ammo == 0 and caster._state.cooldowns.reload > 1.6, "Last portion starts refill")
	await _ticks(99)
	_check(caster._state.ammo == 8, "Refills automatically after releasing fire")
	await _set_lane(&"omar", START, LANE, OTHER)
	first._state.team = 0
	first._state.kit = &"ibrahim"
	first._state.hp = 166.
	await _ticks(25, A.FIRE)
	_check(first._state.hp == 173., "Throw heals a teammate a little")
	await _ticks(25, A.FIRE)
	_check(first._state.hp == 175., "Healing is capped per hero")
	first._state.team = -1
	caster._state.team = -1
	await _ticks(25, A.FIRE)
	_check(first._state.hp == 141., "FFA has no allies")
	await _set_lane(&"omar", START, LANE, OTHER)
	await _ticks(1, SKILL)
	await _ticks(20, A.FIRE)
	_check(first._state.hp == 66. and first._state.cooldowns.scorch > 0., "Hot Sauce marks a victim")
	_check(rules._combatants[0].skill.chef._sauce.size() > 3, "Ground trail behind the throw")
	await _ticks(30)
	_check(first._state.hp == 63., "Overlapping direct and floor burns do not stack")
	var walk := second.read_state()
	walk.position = Vector3(-3.5,.01,0.)
	second.apply_state(walk)
	await _ticks(36)
	_check(second._state.hp == 97., "Crossing the trail burns another enemy")
	await _ticks(210)
	_check(rules._combatants[0].skill.chef._sauce.is_empty() and second._state.cooldowns.scorch <= 0., "Floor and burn expire")
	await _set_lane(&"omar", Vector3(4,0,0), Vector3(4.72,0,-5), OTHER)
	await _ticks(40, A.FIRE)
	_check(first._state.hp == 100., "Drumstick stops at cover")


func _charge_check() -> void:
	await _set_lane(&"omar", START, START + Vector3.FORWARD * 1.6, OTHER)
	first._state.shield = 30.
	first._state.hp = 300.
	await _ticks(25, A.MELEE)
	_check(first._state.hp == 300., "Visible windup gives time to dodge")
	await _ticks(2)
	_check(first._state.hp == 0. and caster._state.ammo == 0 and caster._state.cooldowns.reload > 1.6,
			"Close bucket eliminates one target and forces a refill")
	await _set_lane(&"omar", START, START + Vector3.FORWARD * 4.4, OTHER)
	await _ticks(32, A.MELEE)
	_check(first._state.hp == 0., "Bucket reaches a visible enemy at 4.4 metres")
	await _set_lane(&"omar", Vector3(4,0,0), Vector3(4,0,-4.2), OTHER)
	await _ticks(32, A.MELEE)
	_check(first._state.hp == 100., "Extended bucket still stops at a wall")
	await _set_lane(&"omar", START, START + Vector3.FORWARD * 4.6, OTHER)
	await _ticks(32, A.MELEE)
	_check(first._state.hp == 100. and caster._state.ammo == 0, "A miss also costs the bucket")
	await _set_lane(&"omar", START, START + Vector3.FORWARD * 1.35, OTHER)
	first._state.team = 0
	await _ticks(32, A.MELEE)
	_check(first._state.hp == 100., "Finisher cannot kill teammates")
	await _set_lane(&"omar", START, START + Vector3.FORWARD * 3., OTHER)
	await _ticks(21, A.DASH)
	_check(first._state.hp == 82. and first.global_position.z < .5, "Belly rush pushes and hits only once")


func _authority_check() -> void:
	await _set_lane(&"omar", START, LANE, OTHER)
	caster._state.cooldowns.battery = 100.
	await _ticks(22, A.ULTIMATE)
	await _ticks(1, A.FIRE)
	_check(rules._combatants[0].skill.chef._flight.size() == 3 and caster._state.ammo == 8,
			"Open Buffet fires a three-drumstick fan for free")
	await _ticks(25)
	_check(first._state.hp == 84., "Center of buffet fan hits at range")
	await _ticks(351)
	caster._state.cooldowns.battery = 100.
	await _ticks(1, A.ULTIMATE)
	_check(caster._state.cooldowns.buffet == 0. and caster._state.cooldowns.ult_lock > 58., "Ultimate has a minimum recharge")
	await _set_lane(&"ibrahim", START, LANE, OTHER)
	_check(caster._state.hp == 175. and caster.collider.shape.radius < .39, "Switching back restores a narrow body")
