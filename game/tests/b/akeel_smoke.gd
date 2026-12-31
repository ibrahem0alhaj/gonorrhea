extends "res://tests/b/signature_smoke.gd"

const FIRE := InputFrame.Action.FIRE
const ULT := InputFrame.Action.ULTIMATE
const Cards := Rules.Akeel
const TARGET_POS := Vector3(Pawn.SHOULDER_OFFSET, 0, -6)


func _lane(pos := TARGET_POS) -> void:
	await _set_lane(&"akeel", Vector3.ZERO, pos, Vector3(-5,0,-4), 0)


func _count(phase: StringName, mode: StringName = &"") -> int:
	var total := 0
	for e in public_events:
		if e.kind == &"skill" and e.value.phase == phase and (not mode or e.value.mode == mode):
			total += 1
	return total


func _scan_check() -> void:
	await _lane()
	await _ticks(1, FIRE)
	_check(first._state.hp == 100. and caster._state.ammo == 15, "Spend three cards up front. No hitscan.")
	_check(_count(&"draw") == 1 and not _count(&"deal"), "Start the hand motion before releasing the first card")
	await _ticks(2)
	_check(not _count(&"deal"), "Draw lasts until the third simulation tick")
	await _ticks(1)
	_check(_count(&"deal",&"single") == 1, "First card releases after 50 ms")
	await _ticks(19)
	_check(first._state.hp == 49. and _count(&"deal", &"single") == 3, "Three distinct hits for 51 damage")
	_check(caster._state.shield == 15. and _count(&"cashback") == 1, "Perfect burst earns one shield")
	rules._damage(first, caster, 11., caster.global_position)
	_check(caster._state.hp == 175. and caster._state.shield == 4., "Cashback is spent first")
	await _ticks(180)
	_check(caster._state.shield == 0., "Unused Cashback expires")
	await _lane()
	await _ticks(1, FIRE, PI/2.)
	await _ticks(3)
	await _ticks(20, 0, PI/2.)
	_check(first._state.hp == 83. and _count(&"deal",&"single") == 3 and not caster._state.shield,
			"Each card samples current aim. Two misses cannot grant Cashback.")
	await _lane(Vector3(Pawn.SHOULDER_OFFSET, 0, 1.))
	await _ticks(24, FIRE)
	_check(first._state.hp == 100. and not _count(&"deal") and _count(&"impact") == 3,
			"A target between the camera and the wrist cannot pull cards backwards")
	await _lane()
	rules.hold_fire(0, false, true)
	await _ticks(1)
	rules.hold_fire(0, false)
	await _ticks(18)
	_check(first._state.hp == 83. and _count(&"deal",&"fan") == 1 and not caster._state.shield,
			"At range only the center card lands. No Cashback.")
	await _lane(Vector3(Pawn.SHOULDER_OFFSET, 0, -1.4))
	caster._state.ammo = 3
	rules.hold_fire(0, false, true)
	await _ticks(1)
	rules.hold_fire(0, false)
	await _ticks(6)
	_check(first._state.hp == 49. and caster._state.shield == 15., "Point blank fan can also earn Cashback")
	_check(not caster._state.ammo and caster._state.cooldowns.reload > 0., "Empty hand auto reloads")
	await _ticks(70)
	_check(caster._state.ammo == 18, "Reload restores all six bursts")
	await _set_lane(&"akeel", Vector3(4,0,0), Vector3(4.72,0,-6), Vector3(-3,0,0))
	await _ticks(40, FIRE)
	_check(first._state.hp == 100. and _count(&"impact") == 3, "All cards stop at cover")


func _charge_check() -> void:
	await _lane()
	await _ticks(1, SKILL)
	await _ticks(119, FIRE)
	_check(_count(&"deal") == 0 and caster._state.ammo == 18, "E reserves the hand for two seconds")
	await _ticks(1)
	_check(_count(&"deal",&"counter") == 1 and not caster._state.cooldowns.has(&"credit_limit"), "E throws automatically")
	await _ticks(16)
	_check(first._state.hp == 55., "Thrown gold card hits the reticle target")
	await _lane()
	first._state.kit = &"akeel"
	rules.submit_actions(1, 1, SKILL)
	await _ticks(2, FIRE)
	first.rotation.y = PI
	_check(rules._blocked(first, Vector3.FORWARD, first.position), "Facing the incoming burst blocks it")
	await _ticks(22)
	_check(first._state.hp == 49., "Turning away exposes the target to all three shots")
	await _lane()
	await _ticks(14, InputFrame.Action.DASH, 0., Vector2(-1,-1))
	_check(caster.position.x < -3.8 and absf(caster.position.z) < .2 and _count(&"deal",&"slide") == 1,
			"Side Slide stays lateral and fans once")
	await _lane()
	await _ticks(3, InputFrame.Action.DASH, 0., Vector2.RIGHT)
	# EMP interrupts the skill while the original lateral movement is still active.
	rules._combatants[0].skill.cancel(rules, caster)
	caster._state.cooldowns[&"outage"] = 4.
	await _ticks(12)
	_check(_count(&"deal",&"slide") == 1, "A disrupted slide cannot deal a second fan")
	await _lane(Vector3(0,0,-1.4))
	await _ticks(23, InputFrame.Action.MELEE)
	_check(first._state.hp == 76. and first.position.z < -5.25, "Card Declined knocks enemies four metres back")


func _authority_check() -> void:
	await _lane()
	await _ticks(1, ULT)
	_check(_count(&"leap") == 0, "No free ultimate")
	first._state.hp = 175.
	caster._state.cooldowns[&"battery"] = 100.
	rules.hold_fire(0, false, false, true)
	await _ticks(1, ULT)
	await _ticks(30)
	_check(caster.position.y > 1. and _count(&"leap") == 1 and not _count(&"deal"),
			"Royal Flush leaps and waits for release")
	rules.hold_fire(0, false)
	var pitch := -atan2(caster.position.y + .55, 6.)
	await _ticks(40, 0, 0., Vector2.ZERO, pitch)
	_check(_count(&"deal",&"royal") == 1 and first._state.hp == 49., "Nine cards converge on the marked target")
	_check(not caster._state.shield and caster._state.cooldowns.ult_lock > 0., "No passive or immediate second ultimate")
	await _lane()
	caster._state.cooldowns.battery = 100.
	rules.hold_fire(0, false, false, true)
	await _ticks(85, ULT)
	_check(_count(&"deal",&"royal") == 1 and not caster._state.cooldowns.has(&"royal"),
			"Holding V auto-throws once at the end of the aim window")
	await _lane()
	caster._state.cooldowns.battery = 100.
	await _ticks(1, ULT)
	rules._damage(first, caster, 999., caster.position)
	await _ticks(96)
	_check(_count(&"cancel") == 1 and not _count(&"deal"), "KO cancels the pending ultimate")
