extends SceneTree

const DELTA := 1.0 / 60.0
const FIRE := InputFrame.Action.FIRE
const RELOAD := InputFrame.Action.RELOAD
const MELEE := InputFrame.Action.MELEE
const Preview := preload("res://tests/b/combat_preview.tscn")

var failures := 0
var source
var target
var rules
var tick := 0
var sequence := 0
var events: Array[GameEvent] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var arena := Preview.instantiate()
	root.add_child(arena)
	arena.set_physics_process(false)
	source = arena.get_node("Pawn")
	target = arena.get_node("StationaryTarget")
	rules = arena.get_node("CombatRules")
	rules.action_event.connect(func(event: GameEvent) -> void: events.append(event))
	check(source.read_state().ammo == 18 and target.read_state().hp == 100.0, "Spawn magazine and HP")

	await setup(Vector3.ZERO, Vector3(0.72, 0, -6))
	await ticks(1, FIRE)
	check(target.read_state().hp == 80.0 and source.read_state().ammo == 17, "First shot deals 20 and spends one round")
	var first_sequence := sequence
	await ticks(1, FIRE)
	check(source.read_state().ammo == 17, "Fire interval rejects early shot")
	await ticks(11)
	check(not rules.submit_actions(0, first_sequence, FIRE), "Old fire sequence rejected after cooldown")
	check(not rules.submit_actions(0, sequence, FIRE), "Duplicate fire sequence rejected after cooldown")
	await ticks(1)
	check(target.read_state().hp == 80.0 and source.read_state().ammo == 17, "Rejected inputs cause no damage or ammo spend")
	for shot in range(4):
		await ticks(11, FIRE)
	check(target.read_state().hp == 0.0 and source.read_state().ammo == 13, "Five shots eliminate the target")
	await ticks(11, FIRE)
	var knockouts := events.filter(func(event: GameEvent) -> bool: return event.kind == &"ko")
	check(knockouts.size() == 1 and knockouts[0].source == 0 and knockouts[0].target == 1,
			"One KO attributed to the host-resolved shooter")

	await ticks(1, RELOAD)
	await ticks(80, FIRE)
	check(source.read_state().ammo == 12, "Reload blocks fire and completes only after 1.35 s")
	await ticks(1)
	check(source.read_state().ammo == 18, "Reload refills the magazine")
	await ticks(1, 0, InputFrame.Action.AIM)
	check(source.camera.fov < source.HIP_FOV, "Aim tightens the local view")

	var almost_empty: PawnState = source.read_state()
	almost_empty.ammo = 1
	source.apply_state(almost_empty)
	await ticks(11, FIRE)
	var event_count := events.size()
	await ticks(1, FIRE)
	check(source.read_state().ammo == 0 and events.size() == event_count,
			"An empty magazine cannot fire")
	await ticks(70)
	check(source.read_state().ammo == 18, "A standard kit refills automatically while idle")

	await setup(Vector3.ZERO, Vector3(0.72, 0, -6), 0)
	await ticks(1, FIRE)
	check(target.read_state().hp == 100.0, "Friendly pawn takes no damage")
	await setup(Vector3(4.55, 0, -1.6), Vector3(5.27, 0, -6))
	var eye: Vector3 = source.camera.global_position
	var eye_hit: Dictionary = rules._trace(source, eye, eye - source.camera.global_basis.z * 45.0)
	check(eye_hit.get("collider") == target, "Shoulder camera sees around the cover")
	await ticks(1, FIRE)
	check(target.read_state().hp == 100.0 and source.read_state().ammo == 17
			and absf(events[0].position.z + 2.5) < 0.01,
			"Muzzle trace stops a shoulder-camera shot through cover")

	# The camera clears this low barrier. A standing barrel clears it too,
	# while a sliding player's lowered muzzle must strike its front face.
	var barrier: StaticBody3D = arena.get_node("Cover")
	var saved := barrier.position
	barrier.position = Vector3(0., .036, -3.)
	await setup(Vector3.ZERO, Vector3(.72, 0., -6.))
	await ticks(1, FIRE)
	check(target.read_state().hp == 80., "Standing shot clears low cover")
	await setup(Vector3.ZERO, Vector3(.72, 0., -6.))
	source.velocity = Vector3.FORWARD * 7.
	var slide := InputFrame.new()
	slide.pressed = InputFrame.Action.SLIDE
	slide.move = Vector2.UP
	source.step(slide, DELTA)
	await ticks(1, FIRE)
	check(source.read_state().gait == PawnState.Gait.SLIDE and source.read_state().ammo == 17
			and target.read_state().hp == 100. and absf(events[0].position.z + 2.5) < .01,
			"Sliding muzzle is stopped by low cover")
	barrier.position = saved

	await setup(Vector3.ZERO, Vector3(0, 0, -1.5))
	var shove_start: Vector3 = target.global_position
	await ticks(8, MELEE | FIRE)
	check(target.read_state().hp == 100.0 and source.read_state().ammo == 18, "Melee winds up and takes priority over fire")
	await ticks(1)
	check(target.read_state().hp == 76.0, "Melee hits once for 24")
	await ticks(13, FIRE)
	var distance: float = shove_start.distance_to(target.global_position)
	check(absf(distance - 3.0) < 0.03, "Open-floor shove travels %.3f m" % distance)
	check(source.read_state().ammo == 18, "Melee recovery blocks fire")
	target.apply_shove(Vector3.FORWARD)
	await ticks(12)
	check(absf(shove_start.distance_to(target.global_position) - distance) < 0.03,
			"Shove immunity prevents stacking")

	await setup(Vector3(0, 0, -9), Vector3(0, 0, -10.6))
	await ticks(24, MELEE)
	check(target.read_state().hp == 76.0 and absf(target.global_position.z + 11.37) < 0.03,
			"Wall stops the shove at z=%.3f m" % target.global_position.z)
	await setup(Vector3(4, 0, -2.05), Vector3(4, 0, -3.95))
	await ticks(24, MELEE)
	check(target.read_state().hp == 100.0, "Cover blocks melee line of sight")
	await setup(Vector3.ZERO, Vector3(-1.5, 0, 0))
	await ticks(24, MELEE)
	check(target.read_state().hp == 100.0, "Melee misses outside its forward arc")
	await authority_smoke()

	print("B1 combat smoke ", "PASS" if failures == 0 else "FAIL (%d)" % failures)
	quit(0 if failures == 0 else 1)


func authority_smoke() -> void:
	var server := ENetMultiplayerPeer.new()
	var client := ENetMultiplayerPeer.new()
	if server.create_server(0, 1) != OK:
		check(false, "ENet starts a loopback server")
		return
	var port := server.get_host().get_local_port()
	if client.create_client("127.0.0.1", port) != OK:
		check(false, "ENet starts a loopback client")
		server.close()
		return
	get_multiplayer().multiplayer_peer = server
	var client_root := Node.new()
	root.add_child(client_root)
	var client_api := SceneMultiplayer.new()
	set_multiplayer(client_api, client_root.get_path())
	client_api.multiplayer_peer = client
	for _i in range(120):
		if client.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			break
		await physics_frame
	check(client.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED,
			"Two ENet peers connect on loopback")
	var client_rules := preload("res://combat/combat_rules.gd").new()
	client_root.add_child(client_rules)
	check(not client_rules.register_pawn(source) and not client_rules.submit_actions(0, 1, FIRE),
			"Connected client cannot register or submit authoritative combat")
	await setup(Vector3.ZERO, Vector3(0.72, 0, -6))
	await ticks(1, FIRE)
	check(target.read_state().hp == 80.0, "Connected host still resolves a shot")
	client.close()
	server.close()
	set_multiplayer(null, client_root.get_path())
	client_root.free()
	get_multiplayer().multiplayer_peer = null


func setup(source_position: Vector3, target_position: Vector3, target_team: int = 1) -> void:
	reset_pawn(source, 0, 0, source_position)
	reset_pawn(target, 1, target_team, target_position)
	events.clear()
	await ticks(6)


func reset_pawn(pawn, slot: int, team: int, position: Vector3) -> void:
	var state := PawnState.new()
	state.slot = slot
	state.team = team
	state.ammo = 18
	state.position = position + Vector3.UP * 0.01
	pawn.apply_state(state)


func ticks(count: int, pressed: int = 0, held: int = 0) -> void:
	for i in range(count):
		await physics_frame
		tick += 1
		var frame := InputFrame.new()
		frame.held = held
		source.step(frame, DELTA)
		target.step(InputFrame.new(), DELTA)
		if i == 0 and pressed != 0:
			sequence += 1
			rules.submit_actions(0, sequence, pressed)
		rules.step(tick, DELTA)


func check(condition: bool, detail: String) -> void:
	if condition:
		print("PASS: ", detail)
	else:
		failures += 1
		push_error(detail)
