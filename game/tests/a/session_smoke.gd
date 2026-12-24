extends SceneTree
## Session transitions through real loopback ENet, with a disposable round hazard.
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
	await _start(host, [client])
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
	await _start(host, [client, late])

	var fixture := Area3D.new()
	fixture.name = "HazardFixture"
	var collider := CollisionShape3D.new()
	collider.shape = SphereShape3D.new()
	fixture.add_child(collider)
	_check(host.add_round_entity(fixture), "Host attaches an active round hazard")
	var replica := Node3D.new()
	_check(late.add_round_entity(replica), "Replica attaches to the same round")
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

	var stale := Node3D.new()
	_check(host.add_round_entity(stale), "Register a rematch cleanup fixture")
	# Move to the real rematch entry phase without playing the whole set.
	host._rules.set_winners = [0]
	host._rules.phase = Phase.ROUND_END
	host._rules.seconds_left = 0.001
	host._needs_commit = true
	await _until(func(): return late.match_view.phase == Phase.SET_END, "Result reaches client")
	late.request_rematch()
	await _until(func(): return client.match_view.phase == Phase.COUNTDOWN, "Client rematch starts a fresh set")
	_check(host.get_node("RoundEntities").get_child_count() == 0 and client.match_view.history.is_empty(),
		"Rematch has no stale entities or history")
	var status: Array[String] = []
	client.status_changed.connect(func(message: String): status.append(message))
	host.leave()
	await _until(func(): return client.local_pawn == null and late.local_pawn == null, "Host exit clears both clients")
	_check(status.any(func(message: String): return message.begins_with("Host left")), "Host exit is explained")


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
