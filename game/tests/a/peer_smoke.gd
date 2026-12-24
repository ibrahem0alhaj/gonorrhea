extends SceneTree
## Run twice in separate processes with -- --host and -- --client.

const PORT := 17121
const MAIN := preload("res://core/main.tscn")
var session: PeerSession
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host_side := "--host" in OS.get_cmdline_user_args()
	var main := MAIN.instantiate()
	root.add_child(main)
	main.set_physics_process(false)
	session = main.get_node("Session")
	var error := session.host(PORT) if host_side else session.join("127.0.0.1", PORT)
	check(error == OK, "ENet startup")
	for i in range(600):
		if session.pawns.size() == 2:
			break
		await physics_frame
	if session.pawns.size() != 2:
		push_error("Timed out waiting for two pawns")
		quit(1)
		return

	for tick in range(240):
		if session.match_view.get("lobby", {}).get("players", {}).size() == 2:
			break
		await physics_frame
	session.set_lobby_ready(true)
	if host_side:
		for tick in range(240):
			if session.match_view.get("can_start", false):
				break
			await physics_frame
		session.request_start()
	var remote_input = session._inputs.values().front() if host_side else null
	var local := session.local_pawn
	var remote
	for pawn in session.pawns.values():
		check(pawn.get_node_or_null("VisualRoot/Avatar") != null, "Merged avatar attached")
		check(not pawn.camera.current or pawn == local, "Remote camera stays disabled")
		if pawn != local:
			remote = pawn
	check(local.read_state().slot == (0 if host_side else 1), "Assigned local slot")
	check(remote.read_state().slot == (1 if host_side else 0), "Assigned remote slot")
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	Input.flush_buffered_events()
	await process_frame
	check(not main.get_node("HUD/Reticle").visible, "Escape releases play controls")
	for i in range(240):
		if session.match_view.get("phase") == PeerSession.Phase.LIVE:
			break
		await physics_frame
	check(session.match_view.get("phase") == PeerSession.Phase.LIVE, "Duel reaches live play")
	var yaw := local.rotation.y
	var look := Vector2(yaw, 0.0)
	var start: Vector3 = local.global_position
	var remote_start: Vector3 = remote.global_position

	if not host_side:
		# A high sequence with invalid input or session must not poison
		# the subsequent valid motion sequence.
		session.submit_motion.rpc_id(1, session.session_id, 900000, Vector2(2, 0), look, 0)
		session.submit_motion.rpc_id(1, session.session_id + 1, 900001, Vector2.UP, look, 0)
		session.submit_motion.rpc_id(1, session.session_id, 0, Vector2.UP, look, 0)
	await create_timer(0.2).timeout
	check(local.global_position.distance_to(start) < 0.1, "Rejected inputs did not move local pawn")
	check(remote.global_position.distance_to(remote_start) < 0.1, "Other pawn stayed still")
	await create_timer(0.15).timeout

	session.set_local_input(Vector2.RIGHT, yaw, 0.0)
	await create_timer(0.7).timeout
	session.set_local_input(Vector2.ZERO, yaw, 0.0)
	await create_timer(0.35).timeout
	check(local.global_position.distance_to(start) > 2.0, "Own movement replicated")
	check(remote.global_position.distance_to(remote_start) > 2.0, "Other peer movement replicated")

	if not host_side:
		session.set_local_input(Vector2.ZERO, yaw, 0.0, InputFrame.Action.JUMP)
		await create_timer(0.2).timeout
		check(local.global_position.y > 0.4, "Client jump simulated by host")
		check(session.last_action_ack == 1, "Jump action acknowledged")
		session.submit_action.rpc_id(1, session.session_id, 1, InputFrame.Action.DASH, look, 0, 1)
		await create_timer(0.2).timeout
		check(local.read_state().cooldowns.get(&"dash", 0.0) == 0.0, "Duplicate action rejected")
		session.set_local_input(Vector2.ZERO, yaw, 0.0, InputFrame.Action.DASH)
		await create_timer(0.35).timeout
		check(session.last_action_ack == 2, "Dash action acknowledged")
		check(local.read_state().cooldowns.get(&"dash", 0.0) > 3.0, "Dash state replicated")
	await create_timer(1.3 if host_side else 0.55).timeout
	var host_pawn = session.pawns[1]
	var client_pawn = remote if host_side else local
	var host_state: PawnState = host_pawn.read_state()
	var client_state: PawnState = client_pawn.read_state()
	print("FINAL host=%s client=%s" % [host_state.position, client_state.position])
	check(host_state.hp == 100.0 and client_state.hp == 100.0, "State HP remains authoritative")
	check(client_state.cooldowns.get(&"dash", 0.0) > 2.0, "Host/client dash cooldown synced")
	if host_side:
		check(remote_input.frame.seq > 0 and remote_input.frame.seq < 900000, "Invalid sequence and session rejected")
		for i in range(300):
			if session.pawns.size() == 1:
				break
			await physics_frame
		check(session.pawns.size() == 1, "Host removed disconnected peer")
	else:
		await create_timer(0.3).timeout
	session.leave()
	check(session.pawns.is_empty() and session.local_pawn == null, "Session cleaned up")
	print("A1 %s smoke %s" % ["host" if host_side else "client", "passed" if failures == 0 else "failed"])
	quit(failures)


func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1
