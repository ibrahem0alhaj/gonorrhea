extends SceneTree
## Three ENet peers over loopback and a pure ten-slot capacity simulation.

const PORT := 17120
const MAIN := preload("res://core/main.tscn")
const Lobby := preload("res://net/lobby_state.gd")
const PartyRules := preload("res://core/party_round_fixture.gd")
const Phase := PeerSession.Phase
var failures := 0
var worlds: Array[SubViewport] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_capacity_and_rules()
	var host := _world("Host")
	check(host.host(PORT) == OK, "Host starts")
	host.request_start()
	check(host.match_view.practice, "Solo practice starts without remote players")
	var origin: Vector3 = host.local_pawn.global_position
	host.set_local_input(Vector2.RIGHT, host.local_pawn.rotation.y, 0.0)
	await create_timer(0.4).timeout
	check(host.local_pawn.global_position.distance_to(origin) > 1.0, "Solo movement runs")
	host.request_lobby()

	var rejected := _world("Rejected")
	var statuses: Array[String] = []
	rejected.status_changed.connect(func(message: String): statuses.append(message))
	rejected._client_wire = PeerSession.WIRE_VERSION - 1
	check(rejected.join("127.0.0.1", PORT) == OK, "Old wire attempts admission")
	await until(func(): return "Incompatible multiplayer protocol." in statuses, "Old protocol receives rejection")
	rejected._client_wire = PeerSession.WIRE_VERSION
	rejected._client_build = "old-build"
	check(rejected.join("127.0.0.1", PORT) == OK, "Old build attempts admission")
	await until(func(): return "Incompatible game build." in statuses, "Old build receives rejection")
	check(host.pawns.size() == 1 and rejected.local_pawn == null, "Rejected peers own no pawns")

	var first := _world("First")
	var second := _world("Second")
	check(first.join("127.0.0.1", PORT) == OK and second.join("127.0.0.1", PORT) == OK, "Two clients connect")
	var joined := await until(func(): return first.pawns.size() == 3 and second.pawns.size() == 3, "Roster replicated to both clients")
	if not joined:
		_finish()
		return
	var first_slot := first.local_pawn.read_state().slot
	var second_slot := second.local_pawn.read_state().slot
	check(first_slot != second_slot and first_slot in [1, 2] and second_slot in [1, 2], "Distinct stable client slots")
	check(host.match_view.phase == Phase.LOBBY and not host.match_view.can_start, "Joins do not start a match")
	host.request_start()
	check(host.match_view.phase == Phase.LOBBY, "Host cannot bypass readiness")
	first.submit_lobby.rpc_id(1, host.session_id, &"mode", Lobby.FFA)
	await create_timer(0.12).timeout
	first.set_lobby_kit(&"omar")
	second.set_lobby_kit(&"omar")
	await until(func(): return _count_kit(host, &"omar") == 1, "Exactly one peer wins concurrent kit claim")
	await create_timer(0.12).timeout
	check(_count_kit(first, &"omar") == 1 and _count_kit(second, &"omar") == 1, "Clients agree on kit ownership")
	check(first.local_pawn.read_state().kit != second.local_pawn.read_state().kit,
		"Simultaneous kit claims keep both picks unique")
	check(host.match_view.mode == Lobby.RECEIPTS, "Client cannot switch lobby mode")

	host.set_lobby_mode(Lobby.FFA)
	await until(func(): return first.match_view.mode == Lobby.FFA and second.match_view.mode == Lobby.FFA, "Host mode and roster replicate")
	check(host.pawn_for_slot(0).read_state().team == GameContract.TEAM_FFA, "Host enters FFA team")
	check(first.local_pawn.read_state().team == GameContract.TEAM_FFA, "Client avatar receives FFA team")
	host.set_lobby_ready(true)
	first.set_lobby_ready(true)
	second.set_lobby_ready(true)
	await until(func(): return host.match_view.can_start, "All peer ready states replicate")

	var skill_slots: Array[int] = []
	host.skill_requested.connect(func(slot: int, kit: StringName, _seq: int, tick: int):
		if host.pawn_for_slot(slot).read_state().kit == kit:
			skill_slots.append(slot)
		var event := GameEvent.new()
		event.host_tick = tick
		event.kind = &"shield"
		event.source = slot
		host.route_skill_event(event))
	host.request_start()
	await until(func(): return first.match_view.phase == Phase.LIVE and second.match_view.phase == Phase.LIVE,
		"Party round fixture reaches live on both clients")
	first.set_local_input(Vector2.ZERO, first.local_pawn.rotation.y, 0, InputFrame.Action.SKILL)
	second.set_local_input(Vector2.ZERO, second.local_pawn.rotation.y, 0, InputFrame.Action.SKILL)
	await until(func(): return first_slot in skill_slots and second_slot in skill_slots, "B2 fixture receives owned skill intents")
	await until(func(): return first.pawn_for_slot(second_slot).get_node_or_null("VisualRoot/Avatar/Cues/shield") != null,
		"C cue fixture routes remote skill event")
	await create_timer(0.65).timeout
	check(skill_slots.size() == 2, "Each reliable intent triggers once")
	second.leave()
	await until(func(): return first.match_view.phase == Phase.LOBBY and first.pawns.size() == 2, "Departure resets lobby and roster")
	check(first.local_pawn.read_state().slot == first_slot, "Remaining client retains its slot")
	rejected._client_build = PeerSession.BUILD_ID
	check(rejected.join("127.0.0.1", PORT) == OK, "Compatible replacement connects")
	await until(func(): return rejected.local_pawn != null and first.pawns.size() == 3, "Slot is available after disconnect")
	if rejected.local_pawn:
		check(rejected.local_pawn.read_state().slot == second_slot, "Replacement gets only the vacated slot")
	# Reserve seven simulated slots to exercise the actual full-room rejection RPC.
	for id in range(100, 107):
		check(host._lobby.admit(id), "Reserve test capacity")
	var full_status: Array[String] = []
	second.status_changed.connect(func(message: String): full_status.append(message))
	check(second.join("127.0.0.1", PORT) == OK, "Overflow client attempts admission")
	await until(func(): return "Room full (10 players)." in full_status, "Overflow client receives full-room reason")
	check(host.pawns.size() == 3 and second.local_pawn == null, "Overflow client gets no pawn")
	for id in range(100, 107):
		host._lobby.drop(id)
	_finish()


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


func _count_kit(session: PeerSession, kit: StringName) -> int:
	var members: Dictionary = session.match_view.members
	return members.values().filter(func(member: Dictionary): return member.kit == kit).size()


func _capacity_and_rules() -> void:
	var lobby := Lobby.new()
	for peer in range(1, 11):
		check(lobby.admit(peer), "Admit slot %d" % peer)
		var balance := [0, 0]
		var picks := {}
		var slots := {}
		for member: Dictionary in lobby.members.values():
			balance[member.team] += 1
			picks[member.kit] = true
			slots[member.slot] = true
		check(abs(balance[0] - balance[1]) <= 1, "Balanced teams at %d players" % peer)
		check(picks.size() == peer and slots.size() == peer, "Unique slots and kits at %d players" % peer)
	check(not lobby.admit(11) and not lobby.admit(1), "Reject overflow and repeat admission")
	check(not lobby.set_mode(2, Lobby.FFA), "Only host controls mode")
	lobby.drop(5)
	check(lobby.admit(11) and lobby.members[11].slot == 4, "Reclaim only freed capacity")
	for peer in lobby.members:
		lobby.set_ready(peer, true)
	check(lobby.can_start(), "Full ready room can start")
	var rules := PartyRules.new()
	rules.configure(lobby.members, lobby.mode)
	rules.start_match()
	rules.advance(1, 3.0)
	var ko := GameEvent.new()
	ko.kind = &"ko"
	ko.event_id = 1
	ko.host_tick = 2
	ko.source = 0
	ko.target = 1
	rules.advance(2, 0.1, [ko, ko])
	check(rules.scores == [1, 0], "D2 team fixture scores one authoritative KO")
	check(lobby.set_mode(1, Lobby.FFA) and not lobby.can_start(), "Mode change clears ready state")
	for member: Dictionary in lobby.members.values():
		check(member.team == GameContract.TEAM_FFA, "Every FFA slot has independent identity")
	var free_for_all := PartyRules.new()
	free_for_all.configure(lobby.members, Lobby.FFA)
	free_for_all.start_match()
	free_for_all.advance(1, 3.0)
	free_for_all.advance(2, 0.1, [ko])
	check(free_for_all.scores[0] == 1 and free_for_all.scores[1] == 0, "D2 FFA fixture scores the originating slot")


func until(condition: Callable, label: String, ticks: int = 360) -> bool:
	for i in ticks:
		if condition.call():
			return true
		await physics_frame
	check(false, label)
	return false


func check(condition: bool, label: String) -> void:
	if not condition:
		push_error(label)
		failures += 1


func _finish() -> void:
	for viewport in worlds:
		viewport.get_node("Main/Session").leave()
		viewport.queue_free()
	await process_frame
	await process_frame
	print("A2 lobby smoke %s" % ["passed" if failures == 0 else "failed"])
	quit(failures)
