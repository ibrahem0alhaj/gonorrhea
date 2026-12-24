extends "res://tests/b/signature_smoke.gd"

var pitch := 0.0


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
	await _burst_check()
	await _spill_check()
	await _blink_check()
	await _voice_check()
	await _guest_check()
	print("B4 final skills smoke ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)


func _burst_check() -> void:
	await _set_lane(&"bajunaid", Vector3(4, 0, 0), Vector3(4, 0, -4), Vector3(6.8, 0, -5))
	await _ticks(15, SKILL, -0.25)
	_check(first._state.hp == 100.0 and second._state.hp == 100.0, "Rattle precedes damage")
	await _ticks(1, 0, -0.25)
	_check(first._state.hp == 100.0 and second._state.hp == 68.0,
			"Cone hits one visible foe and skips the closer occluded foe")


func _spill_check() -> void:
	await _set_lane(&"adham", Vector3(4, 0, 0), Vector3(4, 0, -1), Vector3(6, 0, 0))
	await _ticks(1, SKILL)
	var patch: GameEvent = public_events[0]
	_check(patch.position.z > -2.5 and patch.value.radius == 3.6, "Spill placement stops before cover")
	var state := second.read_state()
	state.kit = &"adham"
	state.team = 0
	second.apply_state(state)
	rules.submit_actions(2, 1, SKILL)
	await _ticks(1)
	var start := first.global_position
	var move := InputFrame.new()
	move.move = Vector2.LEFT
	for i in range(12):
		await physics_frame
		tick += 1
		first.step(move, DELTA)
		rules.step(tick, DELTA)
	_check(first.global_position.distance_to(start) < 0.98 and first.velocity.length() > 4.6,
			"Overlapping spills apply one 30 percent slow")
	await physics_frame
	tick += 1
	move.pressed = InputFrame.Action.DASH
	first.step(move, DELTA)
	rules.step(tick, DELTA)
	_check(not first._state.cooldowns.has(&"ayran_slow") and first.velocity.length() > 19.0,
			"Dash removes the slow and keeps dash speed")
	rules._damage(first, caster, 100.0, caster.global_position)
	rules.unregister_pawn(2)
	await _ticks(1)
	var ends := public_events.filter(func(event: GameEvent) -> bool: return event.kind == &"skill" and event.value.phase == &"end")
	_check(ends.size() == 2 and not first._state.cooldowns.has(&"ayran_slow"),
			"Death and unregister remove both patches")


func _blink_check() -> void:
	await _set_lane(&"osama", Vector3(4, 0, 0), Vector3(0, 0, -6), Vector3(0, 0, 6))
	await _ticks(1, SKILL)
	_check(absf(caster.global_position.z + 2.12) < 0.03, "Blink stops at capsule clearance")
	_check(public_events.size() == 2 and public_events[0].value.phase == &"land"
			and absf(public_events[1].position.z) < 0.01 and public_events[1].value.duration == 2.0,
			"Blink sends landing and a stationary two-second double")
	await _ticks(119)
	_check(public_events.size() == 2, "Double remains through its lifetime")
	await _ticks(1)
	_check(public_events.back().value.phase == &"end", "Double expires on time")


func _voice_check() -> void:
	await _set_lane(&"abdulaziz", Vector3(3.28, 0, 0), Vector3(1, 0, -1.4), Vector3(4, 0, -4.2))
	pitch = -0.7
	await _ticks(1, SKILL)
	_check(public_events.size() == 1 and public_events[0].value.phase == &"windup"
			and public_events[0].value.duration == 1.4, "Voice Note publishes a 1.4-second warning")
	if public_events.is_empty():
		return
	var warning: GameEvent = public_events[0]
	await _ticks(83)
	_check(first._state.hp == 100.0 and second._state.hp == 100.0, "Warning deals no early damage")
	await _ticks(1)
	var hits := _of_kind(public_events, &"hit")
	_check(hits.size() == 1 and first._state.hp == 62.0 and second._state.hp == 100.0
			and warning.position.distance_to(second.global_position) < 3.8, "Pulse hits once and cover protects the foe inside its radius")
	await _set_lane(&"abdulaziz", Vector3(3.28, 0, 0), Vector3(1, 0, -1.4), Vector3(4, 0, -4.2))
	await _ticks(1, SKILL)
	var reset := caster.read_state()
	reset.cooldowns.clear()
	rules.unregister_pawn(0)
	caster.apply_state(reset)
	rules.register_pawn(caster)
	await _ticks(85)
	_check(_of_kind(public_events, &"hit").is_empty() and public_events.back().value.phase == &"end",
			"Round reset cancels an armed warning before damage")


func _ticks(count: int, pressed: int = 0, yaw: float = 0.0, move: Vector2 = Vector2.ZERO) -> void:
	for i in range(count):
		await physics_frame
		tick += 1
		var frame := InputFrame.new()
		frame.yaw = yaw
		frame.pitch = pitch
		frame.move = move
		caster.step(frame, DELTA)
		first.step(InputFrame.new(), DELTA)
		second.step(InputFrame.new(), DELTA)
		if i == 0 and pressed != 0:
			sequence += 1
			rules.submit_actions(0, sequence, pressed)
		rules.step(tick, DELTA)


func _guest_check() -> void:
	var server := ENetMultiplayerPeer.new()
	var guest := ENetMultiplayerPeer.new()
	if server.create_server(17444, 1) != OK or guest.create_client("127.0.0.1", 17444) != OK:
		_check(false, "B4 loopback peers start on port 17444")
		server.close()
		return
	get_multiplayer().multiplayer_peer = server
	var guest_root := Node.new()
	root.add_child(guest_root)
	var guest_api := SceneMultiplayer.new()
	set_multiplayer(guest_api, guest_root.get_path())
	guest_api.multiplayer_peer = guest
	for i in range(120):
		if guest.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			break
		await physics_frame
	_check(guest.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, "B4 loopback guest connects")
	var guest_rules := Rules.new()
	guest_root.add_child(guest_rules)
	_check(not guest_rules.register_pawn(caster) and not guest_rules.submit_actions(0, 1, SKILL),
			"Guest cannot create authoritative B4 effects")
	await _set_lane(&"osama", Vector3(4, 0, 0), Vector3(0, 0, -6), Vector3(0, 0, 6))
	await _ticks(1, SKILL)
	_check(public_events.size() == 2, "Connected host still resolves blink and double")
	guest.close()
	server.close()
	set_multiplayer(null, guest_root.get_path())
	guest_root.free()
	get_multiplayer().multiplayer_peer = null
