extends SceneTree
## Real ENet through a UDP relay with 65 ms one-way delay and deterministic jitter.
const MAIN := preload("res://core/main.tscn")
const Track := preload("res://net/motion_track.gd")
const Phase := PeerSession.Phase
const HOST_PORT := 17331
const RELAY_PORT := 17332

var failures := 0
var relay := PacketPeerUDP.new()
var queue: Array[Dictionary] = []
var client_port := 0
var packets := 0
var worlds: Array[SubViewport] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	Engine.max_fps = 144
	process_frame.connect(_relay_packets)
	var host := _world("Host")
	var client := _world("Client")
	_check(host.host(HOST_PORT) == OK and relay.bind(RELAY_PORT, "127.0.0.1") == OK, "UDP host and relay")
	host.set_lobby_ready(true)
	host.request_start()
	_check(host.match_view.practice, "Solo practice")
	await physics_frame
	_place(host.local_pawn, Vector3(0, 0, -8))
	await physics_frame
	var start := host.local_pawn.global_position
	host.set_local_input(Vector2.RIGHT, 0, 0)
	var same_tick_motion := 0
	var previous_tick := -1
	var previous_x := host.play_camera.global_position.x
	for frame in 38:
		await process_frame
		var tick := Engine.get_physics_frames()
		host.present_local_camera(0, 0, false, 1.0 / 144.0)
		var x := host.play_camera.global_position.x
		if tick == previous_tick and x > previous_x + 0.001:
			same_tick_motion += 1
		previous_tick = tick
		previous_x = x
	_check(host.local_pawn.global_position.distance_to(start) > 1.0, "Solo moves at the expected cadence")
	_check(same_tick_motion > 3, "Solo camera advances between 60 Hz physics ticks")
	print("Solo presentation: %d rendered advances within the same physics tick" % same_tick_motion)
	_check(ProjectSettings.get_setting("physics/common/physics_interpolation"), "Interpolation enabled")
	host.present_local_camera(0.4, -0.2, true, 0.001)
	var view := host.play_camera.global_basis
	var first_fov := host.play_camera.fov
	host.present_local_camera(0.6, -0.2, true, 0.001)
	_check(view.z.distance_to(host.play_camera.global_basis.z) > 0.15 and host.play_camera.fov < first_fov,
		"Render camera turns immediately and zooms toward the current aim between ticks")
	_check(host.play_camera.listener.global_basis.is_equal_approx(Basis(Vector3.UP, .6)),
		"Spatial audio follows view yaw without camera pitch")
	host.present_local_camera(0.6, -0.2, true, 0.)
	_check(is_equal_approx(host.play_camera.fov, PeerSession.PawnController.AIM_FOV), "Full aim on snap")
	_check(host.local_pawn.rotation.y == 0.0, "Render aim leaves the simulation transform alone")
	host.request_lobby()
	if not await _until(func(): return host.match_view.phase == Phase.LOBBY, "Return to lobby"):
		await _finish()
		return
	_check(client.join("127.0.0.1", RELAY_PORT) == OK, "Client starts")
	if not await _until(func(): return client.local_pawn != null, "Relay connects both peers"):
		await _finish()
		return
	client.set_lobby_kit(&"meshari")
	await _until(func(): return host.pawn_for_slot(1).read_state().kit == &"meshari", "Meshari assigned")
	host.set_lobby_ready(true)
	client.set_lobby_ready(true)
	await _until(func(): return host.match_view.can_start, "Ready states synchronized")
	host.request_start()
	await _until(func(): return client.match_view.phase == Phase.LIVE, "Round live")
	_place(host.local_pawn, Vector3(0, 0, -12))
	_place(host.pawn_for_slot(1), Vector3(0, 0, -6))
	host.set_local_input(Vector2.ZERO, 0, 0)
	client.set_local_input(Vector2.ZERO, 0, 0)
	await create_timer(0.45).timeout

	var client_start := client.local_pawn.global_position
	var host_start := host.pawn_for_slot(1).global_position
	client.set_local_input(Vector2.RIGHT, 0, 0)
	for tick in 3:
		await physics_frame
	# The first frames now accelerate from rest. Verify the guest is already
	# following that curve before the delayed packet reaches the host.
	var early := client.local_pawn.global_position.x - client_start.x
	print("Predicted first three frames: ", early, " m at ", client.local_pawn.velocity.x, " m/s")
	_check(early >= .049 and early < .145 and client.local_pawn.velocity.x >= 1.99,
		"Guest predicts the first accelerating steps before host input")
	_check(absf(host.pawn_for_slot(1).global_position.x - host_start.x) < 0.05, "Server has not received early movement")
	await create_timer(0.38).timeout
	client.set_local_input(Vector2.ZERO, 0, 0)
	await create_timer(0.45).timeout
	_check(client.local_pawn.global_position.distance_to(host.pawn_for_slot(1).global_position) < 0.1,
		"Prediction reconciles at rest")
	var remote_visual := client.pawn_for_slot(0).get_node("VisualRoot") as Node3D
	_check(remote_visual.top_level and client._tracks.has(1), "Remote visual runs on the snapshot buffer")
	_check_interpolation()
	await _movement_pair(host, client)

	_place(host.local_pawn, Vector3(0, 0, -12))
	_place(host.pawn_for_slot(1), Vector3(0, 0, -6))
	await create_timer(0.4).timeout
	var dash_start := host.pawn_for_slot(1).global_position
	client.set_local_input(Vector2.ZERO, 0, 0, InputFrame.Action.DASH)
	await _until(func(): return host.pawn_for_slot(1).read_state().cooldowns.get(&"dash", 0.0) > 0.0, "Host accepts dash")
	await create_timer(0.6).timeout
	var dash_end := host.pawn_for_slot(1).global_position
	_check(absf(dash_end.distance_to(dash_start) - 4.0) < 0.15, "Authoritative dash travels once")
	_check(client.local_pawn.global_position.distance_to(dash_end) < 0.1, "Predicted dash converges")

	_place(host.pawn_for_slot(1), Vector3(0, 0, -7))
	_place(host.local_pawn, Vector3(0, 0, -14))
	await create_timer(0.4).timeout
	await physics_frame
	var victim := host.pawn_for_slot(1)
	var shove_start := victim.global_position
	victim.apply_shove(Vector3.RIGHT)
	var client_max := 0.0
	for tick in 45:
		await physics_frame
		client_max = maxf(client_max, client.local_pawn.global_position.x - shove_start.x)
	_check(absf(victim.global_position.x - shove_start.x - 3.0) < 0.15, "Host applies one 3 m shove")
	_check(client_max <= 3.2 and client.local_pawn.global_position.distance_to(victim.global_position) < 0.1,
		"Delayed shove never stacks on the owner")

	_check(victim.read_state().cooldowns.get(&"shove_active", 0.0) == 0.0, "Merged fix clears the shove timer")
	_place(host.local_pawn, Vector3(0, 0, -12))
	_place(host.pawn_for_slot(1), Vector3(0, 0, -7))
	await create_timer(0.4).timeout
	var hits: Array[GameEvent] = []
	var after_charge := GameContract.max_health(host.local_pawn.read_state().kit) - 26.
	host._combat.action_event.connect(func(event: GameEvent):
		if event.kind == &"hit":
			hits.append(event))
	client.set_local_input(Vector2.ZERO, 0, 0, InputFrame.Action.SKILL)
	await _until(func(): return client.local_pawn.get_node_or_null("VisualRoot/Avatar/Cues/charge_tell") != null,
		"Delayed owner receives the compact charge tell")
	var tell := client.local_pawn.get_node_or_null("VisualRoot/Avatar/Cues/charge_tell")
	_check(tell != null and tell._voice.playing and tell._voice.stream == PeerSession.SFX.charge_tell,
		"Charge warning plays on the delayed owner")
	await _until(func(): return host.local_pawn.read_state().hp == after_charge, "Server resolves charge hit")
	await create_timer(0.6).timeout
	_check(hits.size() == 1 and hits[0].value == 26. and client.pawn_for_slot(0).read_state().hp == after_charge,
		"Charge damage applies once across peers")
	_check(client.local_pawn.global_position.distance_to(host.pawn_for_slot(1).global_position) < 0.1, "Charge ends at same position")
	_check(packets > 50, "Real ENet traffic passed through delay relay")
	await _finish()


func _movement_pair(host: PeerSession, client: PeerSession) -> void:
	var guest := host.pawn_for_slot(1)
	_place(host.local_pawn, Vector3(8., 0., 3.))
	_place(guest, Vector3(0., 0., 9.))
	await create_timer(.35).timeout
	client.set_local_input(Vector2.UP, 0., 0., 0, false, InputFrame.Action.WALK)
	await create_timer(.28).timeout
	_check(guest._state.gait == PawnState.Gait.WALK and absf(guest.velocity.z + 3.15) < .02,
			"Server simulates guest walk speed")
	client.set_local_input(Vector2.UP, 0., 0., 0, false, InputFrame.Action.SPRINT)
	await create_timer(.32).timeout
	_check(guest._state.gait == PawnState.Gait.SPRINT and absf(guest.velocity.z + 9.45) < .02,
			"Server simulates guest sprint")
	client.set_local_input(Vector2.UP, 0., 0., InputFrame.Action.SLIDE, false, InputFrame.Action.SPRINT)
	for i in 2:
		await physics_frame
	_check(client.local_pawn._state.gait == PawnState.Gait.SLIDE and guest._state.gait != PawnState.Gait.SLIDE,
			"Guest predicts slide ahead of host")
	await create_timer(.19).timeout
	_check(guest._state.gait == PawnState.Gait.SLIDE and client.local_pawn._state.gait == PawnState.Gait.SLIDE,
			"Slide survives prediction replay")
	_check(guest.collider.shape.height == client.local_pawn.collider.shape.height
			and guest.collider.shape.height < 1.2, "Low hitbox on both peers")
	client.set_local_input(Vector2.UP, 0., 0., InputFrame.Action.JUMP)
	await create_timer(.24).timeout
	_check(guest.position.y > .6 and client.local_pawn.position.y > .6,
			"Jump out of slide reaches both peers")
	client.set_local_input(Vector2.ZERO, 0., 0.)
	await create_timer(.86).timeout
	_check(guest.is_on_floor() and guest.collider.shape.height > 1.79 and
			guest.global_position.distance_to(client.local_pawn.global_position) < .1,
			"After landing both peers converge at standing height")
	print("Walk, sprint, slide and jump positions: ", guest.position, " vs ", client.local_pawn.position)


func _check_interpolation() -> void:
	var track := Track.new()
	track.push(10, Vector3.ZERO, deg_to_rad(179), true)
	track.push(13, Vector3(3, 0, 0), deg_to_rad(-179), false)
	var sampled := false
	for frame in 30:
		var pose := track.advance(1.0 / 144.0)
		if pose.origin.x > 0.0 and pose.origin.x < 3.0:
			sampled = true
			_check(pose.basis.z.z < -0.98, "Remote yaw follows the short arc")
	_check(sampled, "Remote renders intermediate positions at 144 Hz")
	_check(is_equal_approx(track.advance(0.2).origin.x, 3.0), "Remote holds newest pose during a gap")
	track.push(30, Vector3(7, 0, 0), 0.0, true)
	_check(is_equal_approx(track.advance(0).origin.x, 7.0), "Teleports reset the visual buffer")


func _relay_packets() -> void:
	var now := Time.get_ticks_msec()
	while relay.get_available_packet_count() > 0:
		var packet := relay.get_packet()
		var source := relay.get_packet_port()
		if source != HOST_PORT:
			client_port = source
		packets += 1
		queue.append({"time": now + 65 + (packets % 3) * 5, "data": packet,
			"port": client_port if source == HOST_PORT else HOST_PORT})
	while not queue.is_empty() and queue[0].time <= now:
		var message := queue.pop_front() as Dictionary
		if message.port > 0:
			relay.set_dest_address("127.0.0.1", message.port)
			relay.put_packet(message.data)


func _place(pawn: PeerSession.PawnController, position: Vector3) -> void:
	var state := pawn.read_state()
	state.position = position
	state.velocity = Vector3.ZERO
	state.yaw = 0.0
	pawn.apply_state(state)
	pawn.reset_physics_interpolation()


func _world(label: String) -> PeerSession:
	var viewport := SubViewport.new()
	viewport.name = label
	viewport.own_world_3d = true
	root.add_child(viewport)
	set_multiplayer(MultiplayerAPI.create_default_interface(), viewport.get_path())
	var main := MAIN.instantiate()
	viewport.add_child(main)
	main.set_physics_process(false)
	var session := main.get_node("Session") as PeerSession
	# The three-world audio checks have one direct local observer. ENet can
	# otherwise throttle this leg to zero when all viewports share a thread.
	# Keep the player's real delay relay and the default test path untouched.
	if worlds.is_empty() and OS.get_cmdline_user_args().has("--steady-observer"):
		session.multiplayer.peer_connected.connect(func(id: int):
			var peer: ENetPacketPeer = session.multiplayer.multiplayer_peer.get_peer(id)
			if peer.get_remote_address() == "127.0.0.1" and peer.get_remote_port() != RELAY_PORT:
				peer.throttle_configure(5000, 2, 0)
				print("Steady local observer, delayed player still on the jitter relay")
		)
	worlds.append(viewport)
	return session


func _until(condition: Callable, message: String) -> bool:
	for tick in 480:
		if condition.call():
			return true
		await physics_frame
	_check(false, message)
	return false


func _check(passed: bool, message: String) -> void:
	if not passed:
		failures += 1
		push_error(message)


func _finish() -> void:
	process_frame.disconnect(_relay_packets)
	relay.close()
	for viewport in worlds:
		viewport.get_node("Main/Session").leave()
		viewport.queue_free()
	# Allow the audio mixer to release the final loop playbacks after the viewports exit.
	await create_timer(.25).timeout
	print("A3 prediction smoke %s (%d relayed datagrams)" % ["passed" if failures == 0 else "failed", packets])
	quit(failures)
