extends SceneTree
const MAIN := preload("res://core/main.tscn")
const Session := preload("res://tests/a/profiled_session.gd")
const HOST := 17530
const COUNT := 9
const TICKS := 540

class Link:
	var socket := PacketPeerUDP.new()
	var client := 0
	var sent := 0
	var received := 0
	var largest := 0
	var packets := [0, 0]
	var dropped := 0
	var queue: Array[Dictionary] = []

var links: Array[Link] = []
var sessions: Array[Session] = []
var impaired := false
var measuring := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	impaired = "--impaired" in OS.get_cmdline_user_args()
	Engine.max_fps = 120
	process_frame.connect(_pump)
	var host := _world("Host")
	if host.host(HOST) != OK:
		quit(1)
		return
	for index in COUNT:
		var link := Link.new()
		if link.socket.bind(HOST + 1 + index, "127.0.0.1") != OK:
			quit(1)
			return
		links.append(link)
		_world("Client%d" % index).join("127.0.0.1", HOST + 1 + index)
	if not await _until(func(): return sessions.all(func(peer: Session): return peer.pawns.size() == 10)):
		push_error("Ten slots did not connect")
		quit(1)
		return
	for peer in sessions:
		peer.set_lobby_ready(true)
	if not await _until(func(): return host.match_view.can_start):
		push_error("Readiness failed")
		quit(1)
		return
	host.request_start()
	host._rules.seconds_left = 0.2
	if not await _until(func(): return sessions.all(func(peer: Session): return peer.match_view.phase == PeerSession.Phase.LIVE)):
		push_error("Round did not start")
		quit(1)
		return
	# Five shooting pairs in the north lane. Freeze damage only by restoring HP
	# after each confirmed hit, so live hit traffic stays comparable.
	host._combat.action_event.connect(func(event: GameEvent):
		if event.kind == &"hit":
			host.pawn_for_slot(event.target)._state.hp = 100.0)
	for slot in 10:
		var pawn := host.pawn_for_slot(slot)
		var state := pawn.read_state()
		state.position = Vector3(-4 + (slot / 2) * 2, 0, -7 if slot % 2 == 0 else -11)
		if slot % 2:
			state.position.x += 0.72
		pawn.apply_state(state)
	await create_timer(0.6).timeout
	for peer in sessions:
		peer.measuring = true
	measuring = true
	var begin := Time.get_ticks_msec()
	for tick in TICKS:
		for peer in sessions:
			var slot := peer.local_pawn.read_state().slot
			var action := 0
			var move := Vector2.ZERO
			if slot % 2 == 0 and tick % 25 == slot:
				action = InputFrame.Action.FIRE
			if slot % 2 == 1 and tick in [40, 390]:
				action = InputFrame.Action.DASH
			if slot % 2 == 1 and tick >= 80 and tick < 130:
				move = Vector2.RIGHT
			peer.set_local_input(move, 0.0 if slot % 2 == 0 else PI - 0.001, 0, action)
		await physics_frame
	var duration := (Time.get_ticks_msec() - begin) / 1000.0
	measuring = false
	for peer in sessions:
		peer.measuring = false
	var corrections: Array[float] = []
	var gaps: Array[float] = []
	var largest := 0
	for peer in sessions.slice(1):
		corrections.append_array(peer.corrections)
		gaps.append_array(peer.gaps)
	for index in links.size():
		var link := links[index]
		largest = maxi(largest, link.largest)
		print("peer%d down=%.0f B/s up=%.0f B/s dropped=%d commits=%d effects=%d" % [
			index + 1, link.sent / duration, link.received / duration, link.dropped,
			sessions[index + 1].full_commits, sessions[index + 1].effects_seen])
	print("A5 %s ticks=%d host_ms p50=%.3f p95=%.3f max=%.3f datagram_max=%d sample_gap_ms p95=%.1f max=%.1f correction_m p95=%.3f max=%.3f dashes=%s" % [
		"impaired" if impaired else "clean", host.timings.size(), _pct(host.timings, 0.5), _pct(host.timings, 0.95),
		_pct(host.timings, 1.0), largest, _pct(gaps, 0.95) * 1000 / 60, _pct(gaps, 1.0) * 1000 / 60,
		_pct(corrections, 0.95), _pct(corrections, 1.0), host.dashes])
	var valid := host.dashes.size() == 5 and host.dashes.values().all(func(count: int): return count == 2)
	valid = valid and sessions.slice(1).all(func(peer: Session): return peer.dashes == host.dashes)
	for peer in sessions:
		peer.leave()
	await process_frame
	await process_frame
	quit(0 if valid else 1)


func _pump() -> void:
	var now := Time.get_ticks_msec()
	for link in links:
		while link.socket.get_available_packet_count() > 0:
			var data := link.socket.get_packet()
			var port := link.socket.get_packet_port()
			var from_host := port == HOST
			if not from_host:
				link.client = port
			var direction := 0 if from_host else 1
			link.packets[direction] += 1
			if measuring:
				if from_host:
					link.sent += data.size()
				else:
					link.received += data.size()
				link.largest = maxi(link.largest, data.size())
			if impaired and measuring and link.packets[direction] % 20 == 0:
				link.dropped += 1
				continue
			link.queue.append({
				"due": now + (60 + (link.packets[direction] % 3) * 5 if impaired else 0),
				"port": link.client if from_host else HOST, "data": data,
			})
		while not link.queue.is_empty() and link.queue.front().due <= now:
			var item: Dictionary = link.queue.pop_front()
			link.socket.set_dest_address("127.0.0.1", item.port)
			link.socket.put_packet(item.data)


func _world(label: String) -> Session:
	var viewport := SubViewport.new()
	viewport.name = label
	viewport.own_world_3d = true
	root.add_child(viewport)
	set_multiplayer(MultiplayerAPI.create_default_interface(), viewport.get_path())
	var main := MAIN.instantiate()
	var peer := main.get_node("Session")
	peer.set_script(Session)
	viewport.add_child(main)
	main.set_physics_process(false)
	sessions.append(peer)
	return peer


func _pct(values: Array[float], fraction: float) -> float:
	if values.is_empty():
		return 0.0
	values.sort()
	return values[ceili((values.size() - 1) * fraction)]


func _until(predicate: Callable) -> bool:
	for tick in 600:
		if predicate.call():
			return true
		await physics_frame
	return false
