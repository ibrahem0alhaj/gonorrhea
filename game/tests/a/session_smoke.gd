extends SceneTree
## Session transitions through real loopback ENet, with B4 skills and D4 match results.
const MAIN := preload("res://core/main.tscn")
const Phase := PeerSession.Phase
const PORT := 17434
var worlds: Array[SubViewport] = []
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await _exercise()
	for world in worlds:
		world.get_node("Main/Session").leave()
		world.queue_free()
	await process_frame
	await process_frame
	print("A4 session smoke %s" % ("passed" if failures == 0 else "failed"))
	quit(failures)


func _exercise() -> void:
	var host := _world("Host")
	var client := _world("Client")
	var late := _world("Late")
	var cancelled := _world("Cancelled")
	_check(host.host(PORT) == OK and client.join("127.0.0.1", PORT) == OK, "Host and client connect")
	if not await _until(func(): return client.local_pawn != null, "Client owns a lobby pawn"):
		return
	host.set_lobby_kit(&"bajunaid")
	await _pick(host, client, &"osama")
	await _start(host, [client])
	_place(host, 0, Vector3(0, 0, -7))
	_place(host, 1, Vector3(0, 0, -11))
	host.set_local_input(Vector2.ZERO, 0, -0.1, InputFrame.Action.SKILL)
	await _until(func(): return _cue(client, "Field_0_bajunaid"), "Bajunaid windup reaches client")
	await _until(func(): return _cue(client, "Field_0_bajunaid_burst"), "Bajunaid burst reaches client")
	# Put Osama less than 3.5 m from the wall to verify a short-blink reset.
	_place(host, 1, Vector3(0, 0, -16))
	await create_timer(0.8).timeout
	client.set_local_input(Vector2.ZERO, 0, 0, InputFrame.Action.SKILL)
	await _until(func(): return _cue(host, "Field_1_osama") and _cue(client, "Field_1_osama_land"),
		"Osama departure and landing cues replicate")
	var client_id := client.multiplayer.get_unique_id()
	_check(client._blink_epochs.get(client_id, 0) > 0, "Short blink resets owner's interpolation epoch")
	_check(cancelled.join("127.0.0.1", PORT) == OK, "First late peer connects")
	await _until(func(): return cancelled.waiting_for_round, "Late peer queued")
	cancelled.leave()
	await _until(func(): return host._late_joins.is_empty(), "Leaving the queue releases the reservation")
	_check(late.join("127.0.0.1", PORT) == OK, "Second late peer connects")
	await _until(func(): return late.waiting_for_round, "Second late peer queued")
	_check(late.local_pawn == null and late.session_id == 0 and host.pawns.size() == 2, "Queue creates no pawn or authority")
	_check(host.match_view.phase == Phase.LIVE, "Late join does not interrupt live play")

	host._rules.seconds_left = 0.001
	await _until(func(): return host.match_view.phase == Phase.ROUND_END, "Host ends the round")
	host._rules.seconds_left = 0.001
	if not await _until(func(): return late.local_pawn != null and client.pawns.size() == 3, "Queued peer enters boundary lobby"):
		return
	_check(late.match_view.phase == Phase.LOBBY and not late.waiting_for_round, "Late peer can pick and ready")
	_check(late.local_pawn.read_state().slot != client.local_pawn.read_state().slot, "Distinct owned slots")
	host.set_lobby_kit(&"abdulaziz")
	await _pick(host, client, &"adham")
	await _start(host, [client, late])

	_place(host, 1, Vector3(0, 0, -7))
	_place(host, 0, Vector3(0, 0, -10))
	_place(host, 2, Vector3(1.5, 0, -10))
	client.set_local_input(Vector2.ZERO, 0, 0, InputFrame.Action.SKILL)
	await _until(func(): return _cue(host, "Field_1_adham") and _cue(late, "Field_1_adham"),
		"Real Adham hazard appears on both surviving views")
	await _until(func(): return host.local_pawn.read_state().cooldowns.has(&"ayran_slow"),
		"B4 hazard applies a real slow before disconnect")
	await _until(func(): return late.local_pawn.read_state().cooldowns.get(&"ayran_slow", 0.0) > 0.0,
		"Owner receives the slow in movement snapshots")
	var old_id := client.multiplayer.get_unique_id()
	var old_slot := client.local_pawn.read_state().slot
	client.leave()
	await _until(func(): return late.match_view.phase == Phase.LOBBY and late.pawns.size() == 2, "Disconnect returns survivors to lobby")
	_check(not host.pawns.has(old_id) and not host._inputs.has(old_id), "Departed pawn and authority removed")
	_check(host.get_node("RoundEntities").get_child_count() == 0 and late.get_node("RoundEntities").get_child_count() == 0,
		"Hazard and its replica removed")
	_check(late._prediction.is_empty(), "Lobby clears client prediction")
	client.reconnect()
	if not await _until(func(): return client.local_pawn != null and late.pawns.size() == 3, "Reconnect enters current lobby"):
		return
	_check(client.local_pawn.read_state().slot == old_slot and not client.match_view.can_start, "Reclaimed slot and fresh readiness")
	await _start(host, [client, late])

	_place(host, 0, Vector3(0, 0, -7))
	_place(host, 1, Vector3(0, 0, -13))
	_place(host, 2, Vector3(7, 0, -9))
	host.set_local_input(Vector2.ZERO, 0, -0.7, InputFrame.Action.SKILL)
	await _until(func(): return _cue(client, "Field_0_abdulaziz"), "Abdulaziz warning reaches client")
	await _until(func(): return _cue(late, "Field_0_abdulaziz_pulse"), "Abdulaziz pulse reaches the other client")
	# Fast-forward the result phase with a nonzero score.
	host._rules.scores[0] = 1
	host._rules.set_winners = [0]
	host._rules.phase = Phase.ROUND_END
	host._rules.seconds_left = 0.001
	host._needs_commit = true
	await _until(func(): return late.match_view.phase == Phase.SET_END, "Result reaches client")
	var shell := late.get_parent().get_node("HUD/Shell")
	var button := shell.get_node("%Rematch") as Button
	_check(shell.get_node("%MatchComplete").visible and button.visible and button.text == "Play again",
		"D4 end card and one-click rematch render")
	button.pressed.emit()
	await _until(func(): return client.match_view.phase == Phase.COUNTDOWN, "Play again starts a fresh set")
	_check(host.get_node("RoundEntities").get_child_count() == 0 and client.match_view.history.is_empty()
		and client.match_view.scores == [0, 0] and client.local_pawn.read_state().cooldowns.get(&"ayran_slow", 0) == 0,
		"Rematch has no stale cues, history, score or slow")
	var status: Array[String] = []
	client.status_changed.connect(func(message: String): status.append(message))
	host.leave()
	await _until(func(): return client.local_pawn == null and late.local_pawn == null, "Host exit clears both clients")
	_check(status.any(func(message: String): return message.begins_with("Host left")), "Host exit is explained")


func _pick(host: PeerSession, client: PeerSession, kit: StringName) -> void:
	var slot := client.local_pawn.read_state().slot
	client.set_lobby_kit(kit)
	await _until(func(): return host.pawn_for_slot(slot).read_state().kit == kit, "Host accepts %s pick" % kit)
	await create_timer(0.1).timeout


func _cue(peer: PeerSession, name: String) -> bool:
	return peer.get_node("RoundEntities").has_node(NodePath(name))


func _place(host: PeerSession, slot: int, position: Vector3) -> void:
	var pawn := host.pawn_for_slot(slot)
	var state := pawn.read_state()
	state.position = position
	state.velocity = Vector3.ZERO
	state.yaw = 0.0
	pawn.apply_state(state)
	pawn.reset_physics_interpolation()


func _start(host: PeerSession, clients: Array[PeerSession]) -> void:
	host.set_lobby_uneven(true)
	host.set_lobby_ready(true)
	for client in clients:
		client.set_lobby_ready(true)
	await _until(func(): return host.match_view.can_start, "Fresh ready state reaches host")
	host.request_start()
	if host._rules.phase == Phase.COUNTDOWN:
		host._rules.seconds_left = 0.12
	await _until(func(): return clients.all(func(peer: PeerSession): return peer.match_view.phase == Phase.LIVE),
		"Clients enter live play")


func _world(label: String) -> PeerSession:
	var viewport := SubViewport.new()
	viewport.name = label
	viewport.own_world_3d = true
	root.add_child(viewport)
	set_multiplayer(MultiplayerAPI.create_default_interface(), viewport.get_path())
	var main := MAIN.instantiate()
	viewport.add_child(main)
	main.set_physics_process(false)
	worlds.append(viewport)
	return main.get_node("Session")


func _until(condition: Callable, message: String) -> bool:
	for tick in 240:
		if condition.call():
			return true
		await physics_frame
	_check(false, message)
	return false


func _check(passed: bool, message: String) -> void:
	if not passed:
		failures += 1
		push_error(message)
