extends "res://tests/b/signature_smoke.gd"
const FIRE := InputFrame.Action.FIRE
const ULT := InputFrame.Action.ULTIMATE


func _scan_check() -> void:
	await _set_lane(&"ibrahim", Vector3(-4,0,0), Vector3(-3.28,0,-8), Vector3(-4,0,-10))
	await _ticks(1, SKILL)
	_check(recipients == [0] and private_events[0].target == 1, "Nearest opposing target")
	_check(caster._state.hp == 175., "Ibrahim spawns at 175 HP")
	caster._state.cooldowns[&"dash"] = 5.
	rules.hold_fire(0, true)
	await _ticks(13)
	var cd := caster._state.cooldowns
	_check(caster._state.ammo == 47 and first._state.hp == 79.75, "Beam consumes three cells and damages three times")
	_check(cd.get(&"full_bars",0.) > 0. and absf(cd.dash - 3.283) < .01, "Three contacts refund 1.5 s")
	await _ticks(18)
	_check(cd.dash > 2.95 and caster._state.transmitting, "One refund per cast")
	rules.hold_fire(0,false)
	await _ticks(1)
	_check(not caster._state.transmitting, "Release ends beam")
	await _ticks(1, InputFrame.Action.RELOAD)
	await _ticks(90)
	_check(caster._state.ammo == 50, "USB reload restores cells")
	await _set_lane(&"ibrahim", Vector3(4,0,0), Vector3(4.72,0,-5), Vector3(-4,0,-4))
	rules.hold_fire(0,true)
	await _ticks(8)
	_check(first._state.hp == 100. and caster._state.beam_end.z > -5., "Beam respects cover")
	await _ticks(286)
	_check(caster._state.ammo == 1, "Exactly one cell left at tick 294")
	await _ticks(1)
	_check(caster._state.ammo == 0, "Fiftieth cell fires on tick 295")
	await _ticks(10)
	_check(not caster._state.transmitting and caster._state.ammo == 0, "Empty keyboard stops")
	_check(caster._state.cooldowns.reload > 1. and _of_kind(public_events, &"reload").size() == 1,
			"Held fire starts one automatic reload on the last cell")
	await _ticks(80)
	_check(caster._state.ammo == 49 and caster._state.transmitting, "Held fire resumes after the refill")
	rules.hold_fire(0,false)
	await _ticks(1,InputFrame.Action.DASH)
	_check(caster.position.z > -5. and caster.position.z < -.1, "Blink stops at wall")
	await _set_lane(&"ibrahim", Vector3(-4,0,0), Vector3(-4,0,-8), Vector3(-4,0,-10), 0)
	await _ticks(1, InputFrame.Action.JUMP)
	await _ticks(6)
	var height := caster.position.y
	await _ticks(1, InputFrame.Action.DASH)
	_check(absf(caster.position.z + 5.) < .02 and caster.position.y > height, "Air blink preserves jump")
	_check(caster._state.cooldowns.dash == 8. and not caster._state.cooldowns.dash_active, "Blink uses a single cooldown")
	await _ticks(1, ULT)
	_check(not caster._state.cooldowns.has(&"emp_boot"), "Insufficient charge blocks EMP")
	first._state.kit = &"akeel"
	second._state.kit = &"akeel"
	caster._state.cooldowns.battery = 100.
	rules.submit_actions(1,1,SKILL)
	rules.submit_actions(2,1,SKILL)
	await _ticks(1, ULT)
	await _ticks(50)
	_check(first._state.cooldowns.get(&"credit_limit", 0.) > 0. and first._state.cooldowns.outage == 0., "EMP warning precedes disruption")
	await _ticks(1)
	_check(first._state.cooldowns.get(&"credit_limit", 0.) == 0. and first._state.cooldowns.outage > 3.97 and first._state.hp == 100., "EMP cancels active gadget without damage")
	_check(second._state.cooldowns.get(&"credit_limit", 0.) > 0. and second._state.cooldowns.outage == 0., "Allied shield unaffected")
	first._state.cooldowns.erase(&"skill")
	rules.submit_actions(1,2,SKILL | FIRE)
	await _ticks(1)
	_check(first._state.cooldowns.fire > .25 and first._state.cooldowns.get(&"credit_limit", 0.) == 0., "EMP blocks gadget and reduces fire rate")
	await _ticks(15) # Let all three cards leave the hand before swiping.
	rules.submit_actions(1,3,InputFrame.Action.MELEE)
	await _ticks(1)
	_check(first._state.cooldowns.melee > 0., "Shove still works")
	await _ticks(240)
	rules.submit_actions(1,4,SKILL)
	await _ticks(1)
	_check(first._state.cooldowns.get(&"credit_limit", 0.) > 0., "Gadget returns at expiration")
	await _set_lane(&"ibrahim", Vector3(-4,0,10), Vector3(5,0,-10), Vector3(-4,0,-11))
	await _ticks(1,SKILL)
	_check(private_events.is_empty() and caster._state.cooldowns.get(&"skill",0.) == 0., "Out-of-range ping costs no cooldown")
	caster._state.cooldowns.battery = 100.
	await _ticks(1, ULT)
	await _ticks(52)
	_check(first._state.cooldowns.outage == 0. and second._state.cooldowns.outage == 0., "Outside EMP radius")
	await _set_lane(&"ibrahim", Vector3(-4,0,0), Vector3(-4,0,-8), Vector3(-4,0,-10))
	caster._state.team = GameContract.TEAM_FFA
	first._state.team = GameContract.TEAM_FFA
	second._state.team = GameContract.TEAM_FFA
	await _ticks(1, SKILL)
	_check(recipients == [0], "No sonar leak in free for all")
	rules.unregister_pawn(1)
	_spawn(first,1,1,&"akeel",Vector3(1,0,0))
	await _ticks(100)
	_check(_of_kind(private_events,&"scan_marker").size() == 1, "No relock on a replacement spawn")


func _charge_check() -> void:
	pass


func _authority_check() -> void:
	pass
