extends SceneTree

const DELTA := 1.0 / 60.0
const SKILL := InputFrame.Action.SKILL
const ARENA := preload("res://tests/b/combat_preview.tscn")
const TARGET := preload("res://tests/b/stationary_target.tscn")
const Rules := preload("res://combat/combat_rules.gd")
const Pawn := preload("res://combat/pawn.gd")


class LoopbackRelay extends Node:
	var received: Array[Dictionary] = []

	@rpc("authority", "call_remote", "reliable")
	func receive_event(kind: StringName, source: int, target: int, position: Vector3) -> void:
		received.append({"kind": kind, "source": source, "target": target, "position": position})


var arena: Node3D
var rules: Rules
var caster: Pawn
var first: Pawn
var second: Pawn
var public_events: Array[GameEvent] = []
var private_events: Array[GameEvent] = []
var recipients: Array[int] = []
var tick := 0
var sequence := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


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
	rules.private_action_event.connect(_record_private)
	await _scan_check()
	await _charge_check()
	await _authority_check()
	print("B2 signature smoke ", "PASS" if failures == 0 else "FAIL (%d)" % failures)
	quit(0 if failures == 0 else 1)


func _scan_check() -> void:
	await _set_lane(&"ibrahim", Vector3(4, 0, 0), Vector3(4, 0, -5), Vector3(-4, 0, -2), 0)
	await _ticks(1, SKILL)
	var cast_tick := tick
	var original := first.global_position
	var markers := _of_kind(private_events, &"scan_marker")
	_check(markers.size() == 2 and markers[0].target == 1 and recipients == [0, 2],
			"One enemy behind cover, two living friendly listeners")
	_check(_of_kind(public_events, &"scan_marker").is_empty() and public_events.size() == 1
			and public_events[0].kind == &"skill" and public_events[0].target == -1,
			"Public cast carries no target")
	if markers.is_empty():
		return
	var initial: GameEvent = markers[0]
	_check(initial.host_tick == cast_tick and initial.value.duration == 1.0
			and initial.position.is_equal_approx(original), "Immediate one-second snapshot")
	_check(caster._state.cooldowns[&"skill"] == 18. and first._state.cooldowns[&"pinged"] > 3.9,
			"Ping starts cooldown and warns target")
	_check(not rules.submit_actions(0, sequence, SKILL), "Repeated skill sequence rejected")
	var moved: PawnState = first.read_state()
	moved.position += Vector3.RIGHT * 2.0
	first.apply_state(moved)
	await _ticks(89, SKILL)
	_check(private_events.size() == 2 and initial.position.is_equal_approx(original), "Position stays frozen")
	await _ticks(1)
	_check(private_events.size() == 4 and private_events[2].host_tick == cast_tick + 90
			and private_events[2].position.is_equal_approx(first.global_position), "Second pulse follows target")
	await _ticks(90)
	_check(private_events.size() == 6 and recipients == [0,2,0,2,0,2], "Exactly three pulses per listener")
	await _ticks(899)
	await _ticks(1, SKILL)
	_check(tick == cast_tick + 1080 and private_events.size() == 8, "Ping rearms at eighteen seconds")
	rules._damage(first, caster, 175.0, caster.global_position)
	await _ticks(91)
	_check(_of_kind(private_events, &"scan_marker").size() == 8
			and _of_kind(private_events, &"scan_clear").size() == 2, "Death clears both listeners")
	_check(caster.read_state().cooldowns[&"skill"] < 17., "Cooldown continues after death")


func _charge_check() -> void:
	await _set_lane(&"meshari", Vector3(-4, 0, 0), Vector3(-4, 0, -3), Vector3(-4, 0, -6))
	var start := caster.global_position
	await _ticks(1, SKILL)
	var cast_tick := tick
	await _ticks(20, 0, PI / 2.0, Vector2.RIGHT)
	_check(caster.global_position.is_equal_approx(start) and public_events.size() == 1,
			"Charge stays planted through the telegraph and retains its cast heading")
	await _ticks(1, InputFrame.Action.FIRE, PI / 2.0)
	_check(public_events.size() == 2 and public_events[1].value.phase == &"rush"
			and public_events[1].host_tick == cast_tick + 21, "Rush begins after a 0.35-second telegraph")
	await _ticks(21, SKILL | InputFrame.Action.DASH, PI / 2.0, Vector2.RIGHT)
	var hits := _of_kind(public_events, &"hit")
	var phases := _of_kind(public_events, &"skill")
	_check(hits.size() == 1 and hits[0].target == 1 and hits[0].value == 26.0
			and first.read_state().hp == 74.0 and second.read_state().hp == 100.0,
			"Capsule sweep hits the first foe once for 26")
	_check(phases.size() == 3 and phases[2].value.reason == &"hit"
			and absf(phases[2].position.x + 4.0) < 0.01 and absf(phases[2].position.z + 2.24) < 0.03
			and _of_kind(public_events, &"fire").is_empty(), "Charge stops on contact despite steering and fire inputs")
	_check(absf(caster.read_state().cooldowns[&"skill"] - 17.3) < 0.001,
			"Charge uses its 18-second cooldown and ignores a repeat cast")
	await _ticks(1036)
	await _ticks(1, SKILL)
	_check(_of_kind(public_events, &"skill").size() == 3, "Charge stays locked until its full cooldown elapses")
	await _ticks(1, SKILL)
	_check(tick == cast_tick + 1080 and public_events.back().value.phase == &"windup",
			"Charge rearms at 18 seconds")

	await _set_lane(&"meshari", Vector3(-4, 0, 2), Vector3(-4, 0, -1.4), Vector3(0, 0, -6))
	var target_start := first.global_position
	await _ticks(43, SKILL)
	_check(absf(target_start.distance_to(first.global_position) - 5.0) < 0.03,
			"Parking Assist pushes 5 m on open floor")

	await _set_lane(&"meshari", Vector3(-4, 0, 2), Vector3(0, 0, -4), Vector3(1, 0, -6))
	start = caster.global_position
	await _ticks(43, SKILL)
	_check(absf(start.distance_to(caster.global_position) - 7.0) < 0.03
			and public_events.back().value.reason == &"range", "Open rush travels 7 m over 0.35 seconds")

	await _set_lane(&"meshari", Vector3(4, 0, 0), Vector3(4, 0, -4.5), Vector3(0, 0, -6))
	await _ticks(43, SKILL)
	_check(absf(caster.global_position.z + 2.12) < 0.03 and first.read_state().hp == 100.0
			and public_events.back().value.reason == &"blocked", "Solid cover stops the rush at capsule clearance")

	await _set_lane(&"meshari", Vector3(0, 0, -7), Vector3(0, 0, -9), Vector3(3, 0, -6))
	await _ticks(43, SKILL)
	_check(first.read_state().hp == 74.0 and absf(first.global_position.z + 11.37) < 0.03,
			"Wall stops the charged pawn's push at capsule clearance")


func _authority_check() -> void:
	var server := ENetMultiplayerPeer.new()
	var guest := ENetMultiplayerPeer.new()
	if server.create_server(0, 1) != OK or guest.create_client("127.0.0.1", server.get_host().get_local_port()) != OK:
		_check(false, "Loopback peers start")
		server.close()
		return
	get_multiplayer().multiplayer_peer = server
	var guest_root := Node.new()
	root.add_child(guest_root)
	var guest_api := SceneMultiplayer.new()
	set_multiplayer(guest_api, guest_root.get_path())
	guest_api.multiplayer_peer = guest
	for _frame in range(120):
		if guest.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			break
		await physics_frame
	_check(guest.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, "Two ENet peers connect on an ephemeral port")
	var guest_rules := Rules.new()
	guest_root.add_child(guest_rules)
	_check(not guest_rules.register_pawn(caster) and not guest_rules.submit_actions(0, 1, SKILL),
			"Guest cannot submit or apply an authoritative skill cast")
	var host_relay := LoopbackRelay.new()
	var guest_relay := LoopbackRelay.new()
	host_relay.name = "SkillRelay"
	guest_relay.name = "SkillRelay"
	root.add_child(host_relay)
	guest_root.add_child(guest_relay)
	var guest_id := guest.get_unique_id()
	var relay_event := func(event: GameEvent) -> void:
		host_relay.receive_event.rpc_id(guest_id, event.kind, event.source, event.target, event.position)
	var relay_private := func(recipient: int, event: GameEvent) -> void:
		if recipient == 1:
			relay_event.call(event)
	rules.action_event.connect(relay_event)
	rules.private_action_event.connect(relay_private)
	await _set_lane(&"ibrahim", Vector3(4, 0, 0), Vector3(4, 0, -5), Vector3(-4, 0, -2), 0)
	await _ticks(61, SKILL)
	await _wait_for_events(guest_relay, 1)
	_check(guest_relay.received.size() == 1 and guest_relay.received[0].kind == &"skill"
			and _of_kind(private_events, &"scan_marker").size() == 2,
			"Loopback enemy gets public cast without friendly sonar")
	guest_relay.received.clear()
	await _set_lane(&"meshari", Vector3(-4, 0, 0), Vector3(-4, 0, -3), Vector3(-4, 0, -6))
	await _ticks(43, SKILL)
	_check(first.read_state().hp == 74.0 and second.read_state().hp == 100.0,
			"Connected host resolves only the first swept hit")
	await _wait_for_events(guest_relay, 4)
	var hits := guest_relay.received.filter(func(event: Dictionary) -> bool: return event.kind == &"hit")
	var host_hits := _of_kind(public_events, &"hit")
	_check(hits.size() == 1 and host_hits.size() == 1 and hits[0].target == host_hits[0].target
			and hits[0].position.is_equal_approx(host_hits[0].position),
			"Loopback guest receives the host's one collision target and position")
	rules.action_event.disconnect(relay_event)
	rules.private_action_event.disconnect(relay_private)
	host_relay.free()
	guest.close()
	server.close()
	set_multiplayer(null, guest_root.get_path())
	guest_root.free()
	get_multiplayer().multiplayer_peer = null


func _wait_for_events(relay: LoopbackRelay, count: int) -> void:
	for _frame in range(120):
		if relay.received.size() >= count:
			break
		await physics_frame


func _set_lane(kit: StringName, origin: Vector3, a: Vector3, b: Vector3, second_team: int = 1) -> void:
	for slot in range(3):
		rules.unregister_pawn(slot)
	_spawn(caster, 0, 0, kit, origin)
	_spawn(first, 1, 1, &"", a)
	_spawn(second, 2, second_team, &"", b)
	await _ticks(5)
	public_events.clear()
	private_events.clear()
	recipients.clear()


func _spawn(pawn: Pawn, slot: int, team: int, kit: StringName, position: Vector3) -> void:
	var state := PawnState.new()
	state.slot = slot
	state.team = team
	state.kit = kit
	state.position = position + Vector3.UP * 0.01
	pawn.apply_state(state)
	rules.register_pawn(pawn)


func _ticks(count: int, pressed: int = 0, yaw: float = 0.0, move: Vector2 = Vector2.ZERO, pitch := 0.) -> void:
	for i in range(count):
		await physics_frame
		tick += 1
		var frame := InputFrame.new()
		frame.yaw = yaw
		frame.pitch = pitch
		frame.move = move
		if i == 0:
			frame.pressed = pressed
		caster.step(frame, DELTA)
		first.step(InputFrame.new(), DELTA)
		second.step(InputFrame.new(), DELTA)
		if i == 0 and pressed != 0:
			sequence += 1
			rules.submit_actions(0, sequence, pressed)
		rules.step(tick, DELTA)


func _record_private(recipient: int, event: GameEvent) -> void:
	recipients.append(recipient)
	private_events.append(event)


func _of_kind(events: Array[GameEvent], kind: StringName) -> Array[GameEvent]:
	return events.filter(func(event: GameEvent) -> bool: return event.kind == kind)


func _check(condition: bool, detail: String) -> void:
	if condition:
		print("PASS: ", detail)
	else:
		failures += 1
		push_error(detail)
