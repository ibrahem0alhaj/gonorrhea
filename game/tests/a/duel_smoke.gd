extends SceneTree
## Run in two processes with -- --host and -- --client.

const MAIN := preload("res://core/main.tscn")
const PORT := 17122
const PHASE := PeerSession.Phase
const FIRE := InputFrame.Action.FIRE
const MELEE := InputFrame.Action.MELEE
const RELOAD := InputFrame.Action.RELOAD
const RANGE_START := Vector3(0, 0, -7)
const RANGE_TARGET := Vector3(0.72, 0, -13)

var session: PeerSession
var shell: Control
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host_side := "--host" in OS.get_cmdline_user_args()
	var main := MAIN.instantiate()
	root.add_child(main)
	main.set_physics_process(false)
	session = main.get_node("Session")
	shell = main.get_node("HUD/Shell")
	var error := session.host(PORT) if host_side else session.join("127.0.0.1", PORT)
	check(error == OK, "ENet launch")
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
	await until(func(): return phase() == PHASE.LIVE, "Countdown entered live play", 600)
	if phase() != PHASE.LIVE:
		quit(1)
		return
	if host_side:
		await host_duel()
	else:
		await client_duel()
	session.leave()
	await process_frame
	await process_frame
	print("A1 duel %s %s" % ["host" if host_side else "client", "passed" if failures == 0 else "failed"])
	quit(failures)


func host_duel() -> void:
	var melee_target := Vector3(0, 0, -8.5)
	place(1, RANGE_START)
	place(0, melee_target)
	await until(func(): return hp(0) == 76.0, "Host resolved client melee")
	await until(func(): return pawn(0).global_position.distance_to(melee_target) > 2.8, "Host resolved shove")
	place(0, RANGE_TARGET)
	await until(func(): return score(1) == 1, "Host awarded exactly one KO")
	check(hp(0) == 0.0 and pawn(0).collision_layer == 0, "KO disables pawn collision")
	await until(func(): return hp(0) == 100.0, "Host respawned eliminated player")
	await create_timer(0.3).timeout
	place(0, RANGE_TARGET)
	await until(func(): return score(1) == 2, "Host recorded the second KO", 600)
	session._rules.seconds_left = 0.001
	await until(func(): return session.match_view.repick, "Host entered D2 repick")
	await until(func(): return session.match_view.lobby.players[1].kit == &"meshari", "Client repick reaches host")
	session._rules.seconds_left = 0.001
	await until(func(): return session.match_view.number == 2, "Host entered the next round")
	check(score(0) == 0 and score(1) == 0 and hp(0) == 100.0 and hp(1) == 100.0, "Host reset round score and health")
	await until(func(): return phase() == PHASE.LIVE, "Next round entered live play")
	place(0, RANGE_START)
	place(1, RANGE_TARGET)
	session.set_local_input(Vector2.ZERO, 0, 0)
	await create_timer(0.35).timeout
	session.set_local_input(Vector2.ZERO, 0, 0, FIRE)
	await until(func(): return hp(1) == 80.0, "Host shot resolved in the next round")
	await until(func(): return session.pawns.size() == 1, "Host returned to waiting after client left")


func client_duel() -> void:
	await until(func(): return pawn(1).global_position.distance_to(RANGE_START) < 0.1, "Client received melee fixture")
	session.set_local_input(Vector2.ZERO, 0, 0, MELEE, true)
	await until(func(): return hp(0) == 76.0, "Client received melee damage")
	check(pawn(1).camera.fov < pawn(1).HIP_FOV, "Client aim zoom")
	check(pawn(1).get_node("VisualRoot/Avatar/AnimationPlayer").current_animation == &"melee",
		"Client received C1 melee animation")
	check(pawn(0).get_node_or_null("VisualRoot/Avatar/Cues/impact") != null, "Client received C1 impact cue")
	await until(func(): return pawn(0).global_position.distance_to(RANGE_TARGET) < 0.1, "Client received fire fixture")
	await create_timer(0.32).timeout
	await fire(4)
	await until(func(): return score(1) == 1 and hp(0) == 0.0, "Client received KO and score")
	check(shell.get_node("%Score").text == "Blue 0  —  1 Orange", "D1 HUD displays authoritative score")
	check("respawns" in shell.get_node("%Players").text, "D1 HUD displays respawn countdown")
	session.set_local_input(Vector2.ZERO, 0, 0, RELOAD, true)
	await until(func(): return pawn(1).read_state().ammo == 18, "Client received completed reload")
	await until(func(): return hp(0) == 100.0, "Client received respawn")
	await until(func(): return pawn(0).global_position.distance_to(RANGE_TARGET) < 0.1, "Client received second fire fixture")
	await fire(5)
	await until(func(): return session.match_view.repick, "Client received round result")
	check(score(1) == 2 and shell.party_scoreboard.visible, "D2 scoreboard displays the result")
	session.set_lobby_kit(&"meshari")
	await until(func(): return session.match_view.number == 2, "Client received the next round")
	check(score(1) == 0 and hp(0) == 100.0 and hp(1) == 100.0, "Client received fresh round and score")
	check(pawn(1).read_state().ammo == 18, "New round resets ammo")
	await until(func(): return hp(1) == 80.0, "Client received host shot in the next round", 360)
	# Let the last replicated impact sound finish before tearing down the audio server.
	await create_timer(0.4).timeout


func fire(count: int) -> void:
	for shot in count:
		var ammo := pawn(1).read_state().ammo
		session.set_local_input(Vector2.ZERO, 0, 0, FIRE, true)
		await until(func(): return pawn(1).read_state().ammo == ammo - 1, "Replicated shot %d" % (shot + 1), 60)
		await create_timer(0.22).timeout


func place(slot: int, position: Vector3) -> void:
	var state := pawn(slot).read_state()
	state.position = position
	state.velocity = Vector3.ZERO
	pawn(slot).apply_state(state)


func pawn(slot: int) -> PeerSession.PawnController:
	return session.pawn_for_slot(slot)


func hp(slot: int) -> float:
	var player := pawn(slot)
	return player.read_state().hp if player else -1.0


func phase() -> int:
	return session.match_view.get("phase", PHASE.LOBBY)


func score(slot: int) -> int:
	return session.match_view.scores[slot]


func until(condition: Callable, label: String, ticks: int = 300) -> void:
	for i in ticks:
		if condition.call():
			return
		await physics_frame
	check(false, label)


func check(condition: bool, label: String) -> void:
	if not condition:
		push_error(label)
		failures += 1
