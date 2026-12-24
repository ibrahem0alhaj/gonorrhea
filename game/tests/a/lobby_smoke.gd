extends SceneTree
## Production A/B/C/D paths using three ENet peers and isolated local worlds.

const PORT := 17123
const MAIN := preload("res://core/main.tscn")
const Lobby := preload("res://net/lobby_state.gd")
const Phase := PeerSession.Phase
const SKILL := InputFrame.Action.SKILL
const FIRE := InputFrame.Action.FIRE
var failures := 0
var worlds: Array[SubViewport] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_capacity()
	var host := _world("Host")
	check(host.host(PORT) == OK, "Host starts")
	host.set_lobby_ready(true)
	host.request_start()
	check(host.match_view.practice, "D2 solo practice")
	var origin := host.local_pawn.global_position
	host.set_local_input(Vector2.RIGHT, host.local_pawn.rotation.y, 0)
	await create_timer(0.35).timeout
	check(host.local_pawn.global_position.distance_to(origin) > 1.0, "Practice movement")
	host.request_lobby()

	var first := _world("First")
	var second := _world("Second")
	check(first.join("127.0.0.1", PORT) == OK and second.join("127.0.0.1", PORT) == OK, "Two clients connect")
	if not await until(func(): return first.pawns.size() == 3 and second.pawns.size() == 3, "Both clients receive the full roster"):
		await _finish()
		return
	var scanner := first if _slot(first) == 1 else second
	var charger := second if scanner == first else first
	check(_slot(scanner) == 1 and _slot(charger) == 2, "Unique client slots")
	check(_shell(scanner).party_lobby.visible, "D2 lobby is rendered on the client")
	await _receipts(host, scanner, charger)
	await _ffa(host, scanner, charger)
	await _finish()


func _receipts(host: PeerSession, scanner: PeerSession, charger: PeerSession) -> void:
	scanner.set_lobby_kit(&"omar")
	charger.set_lobby_kit(&"omar")
	await until(func(): return _kit_count(host, &"omar") == 1, "Concurrent pick has a single owner")
	await create_timer(0.12).timeout
	check(_kit_count(scanner, &"omar") == 1 and _kit_count(charger, &"omar") == 1, "Both clients agree on the locked pick")
	host.set_lobby_kit(&"osama")
	scanner.set_lobby_kit(&"ibrahim")
	charger.set_lobby_kit(&"meshari")
	await until(func(): return _player(host, 1).kit == &"ibrahim" and _player(host, 2).kit == &"meshari",
		"C2 selections are applied on host")
	await until(func(): return charger.local_pawn.read_state().kit == &"meshari" and scanner.local_pawn.read_state().kit == &"ibrahim",
		"C2 selections apply on owners")
	check(_avatar(scanner, 1).get_socket(&"Back").has_node("PacketLoss"), "Ibrahim’s keyboard follows his torso")
	check(_avatar(charger, 2).get_socket(&"HandR").get_child_count() > 0, "Meshari's prop is attached")
	check(_tint(scanner, 1) == Color("#f27a45") and _tint(charger, 2) == Color("#39b9e4"), "Orange and Blue match D2")

	await create_timer(0.1).timeout
	host.set_lobby_ready(true)
	scanner.set_lobby_ready(true)
	charger.set_lobby_ready(true)
	await until(func(): return _player(host, 0).ready and _player(host, 1).ready and _player(host, 2).ready,
		"All owners ready independently")
	host.request_start()
	check(host.match_view.phase == Phase.LOBBY, "Unconfirmed odd teams cannot start")
	scanner.set_lobby_uneven(true)
	await create_timer(0.1).timeout
	check(not host.match_view.lobby.uneven_confirmed, "Only the host can confirm uneven teams")
	host.set_lobby_uneven(true)
	host.set_lobby_rotation(true)
	scanner.set_lobby_rotation(true)
	charger.set_lobby_rotation(true)
	await until(func(): return host._lobby.model.rotate_extra(), "All peers consent to extra-seat rotation")
	host.request_start()
	await _live(host, scanner, charger)

	_place(host, 0, Vector3(4, 0, -11))
	_place(host, 1, Vector3(0, 0, -10), 26.0)
	_place(host, 2, Vector3(0, 0, -7))
	scanner.set_local_input(Vector2.ZERO, 0, 0, SKILL)
	await until(func(): return scanner.get_node("PersonalScan").get_child_count() == 1, "Ping reaches its owner with one target")
	check(host.get_node("PersonalScan").get_child_count() == 0 and charger.get_node("PersonalScan").get_child_count() == 0,
		"No scan markers on the host or the non-casting client")
	var hits: Array[GameEvent] = []
	host._combat.action_event.connect(func(event: GameEvent):
		if event.kind == &"hit" and event.source == 2:
			hits.append(event))
	charger.set_local_input(Vector2.ZERO, 0, 0, SKILL)
	await until(func(): return _tell(host) and _tell(scanner) and _tell(charger), "C2 windup tell reaches all views")
	await until(func(): return _score(host, 0) == 1 and _score(scanner, 0) == 1 and _score(charger, 0) == 1,
		"Charge KO and Receipts score synchronize")
	check(hits.size() == 1 and hits[0].target == 1 and hits[0].value == 26.0, "One contact with the intended victim")
	check(_hp(scanner, 1) == 0 and scanner.get_node("PersonalScan").get_child_count() == 0, "Caster KO clears personal markers")
	await until(func(): return _hp(scanner, 1) == 100.0, "D2 respawn is replicated")
	check(scanner.local_pawn.read_state().cooldowns.get(&"skill", 0.0) > 0.0, "Respawn retains scan cooldown")

	host._rules.seconds_left = 0.001
	await until(func(): return scanner.match_view.repick, "D2 opens repick after Receipts round")
	check(_shell(scanner).party_lobby.visible and not _shell(scanner).party_scoreboard.visible,
		"Character repick opens unobscured")
	var tab := InputEventAction.new()
	tab.action = &"scoreboard"
	tab.pressed = true
	scanner.get_parent()._input(tab)
	check(_shell(scanner).party_scoreboard.visible, "Tab still opens stats during repick")
	scanner.get_parent()._input(tab)
	check(not _shell(scanner).party_scoreboard.visible, "Back to repick")
	check(scanner.match_view.history[0].kos[2] == 1 and scanner.match_view.team_wins == [1, 0],
		"Round K/D and team win replicated")
	scanner.set_lobby_kit(&"omar" if _kit_count(host, &"omar") == 0 else &"muath")
	await until(func(): return _player(host, 1).kit not in [&"ibrahim", &""], "Repick reaches host before next round")
	host._rules.seconds_left = 0.001
	await until(func(): return scanner.match_view.number == 2, "D2 starts the next round")
	check(_score(scanner, 0) == 0 and scanner.local_pawn.read_state().cooldowns.get(&"skill", 0.0) == 0.0,
		"Fresh round resets score and skill cooldown")
	check(host.local_pawn.read_state().team == 1 and host._rules.bank_for_slot(0) == 0,
		"Consented rotation and alternating spawn banks apply")
	check(_tint(charger, 0) == Color("#f27a45"), "Rotated player receives the new color")


func _ffa(host: PeerSession, scanner: PeerSession, charger: PeerSession) -> void:
	charger.leave()
	await until(func(): return scanner.match_view.phase == Phase.LOBBY and scanner.pawns.size() == 2, "Departure resets the lobby")
	check(_slot(scanner) == 1, "Remaining client keeps its slot")
	check(charger.join("127.0.0.1", PORT) == OK, "Replacement connects")
	await until(func(): return charger.pawns.size() == 3, "Replacement receives roster")
	check(_slot(charger) == 2, "Replacement gets the vacated slot")
	host.set_lobby_mode(Lobby.FFA)
	await until(func(): return scanner.match_view.mode == Lobby.FFA and charger.match_view.mode == Lobby.FFA, "Left on Read replicates")
	check(scanner.local_pawn.read_state().team == -1 and _tint(charger, 1) == Color.TRANSPARENT, "FFA has no team tint")
	host.set_lobby_ready(true)
	scanner.set_lobby_ready(true)
	charger.set_lobby_ready(true)
	await until(func(): return host.match_view.can_start, "FFA roster ready")
	host.request_start()
	await _live(host, scanner, charger)

	_place(host, 0, Vector3(0, 0, -7))
	_place(host, 1, Vector3(0.72, 0, -13), 20.0)
	_place(host, 2, Vector3(6, 0, -10))
	host.set_local_input(Vector2.ZERO, 0, 0)
	await create_timer(0.35).timeout
	host.set_local_input(Vector2.ZERO, 0, 0, FIRE)
	await until(func(): return _score(scanner, 0) == 1 and _score(charger, 0) == 1, "FFA KO scores the originating slot")
	for number in [1, 2, 3]:
		host._rules.seconds_left = 0.001
		if number < 3:
			await until(func(): return scanner.match_view.repick, "FFA repick")
			host._rules.seconds_left = 0.001
			await until(func(): return scanner.match_view.number == number + 1, "FFA round advances")
			await _live(host, scanner, charger)
	await until(func(): return charger.match_view.phase == Phase.SET_END, "D2 ends the FFA set")
	check(charger.match_view.set_winners == [0] and charger.match_view.kos[0] == 1
		and charger.match_view.history.size() == 3, "FFA winner and three-round scoreboard agree")
	_shell(charger).get_node("%Rematch").pressed.emit()
	await until(func(): return scanner.match_view.number == 1 and scanner.match_view.phase == Phase.COUNTDOWN,
		"Client rematch resets the host and all views")
	check(scanner.match_view.history.is_empty() and scanner.match_view.kos[0] == 0
		and scanner.local_pawn.read_state().ammo == 18 and _hp(scanner, 1) == 100.0, "Rematch clears history, score, ammo and HP")
	await create_timer(0.4).timeout


func _capacity() -> void:
	var lobby := Lobby.new()
	for peer in range(1, 11):
		check(lobby.admit(peer), "Allocate slot")
		var teams := [0, 0]
		var kits := {}
		for player: Dictionary in lobby.model.players.values():
			teams[player.team] += 1
			kits[player.kit] = true
		check(absi(teams[0] - teams[1]) <= 1 and kits.size() == peer, "Unique pick and balanced lineup at %d players" % peer)
	check(not lobby.admit(11) and not lobby.admit(1), "Reject overflow and repeat admission")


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


func _place(host: PeerSession, slot: int, position: Vector3, hp := 100.0) -> void:
	var pawn := host.pawn_for_slot(slot)
	var state := pawn.read_state()
	state.position = position
	state.velocity = Vector3.ZERO
	state.yaw = 0.0
	state.hp = hp
	pawn.apply_state(state)


func _live(host: PeerSession, first: PeerSession, second: PeerSession) -> void:
	if host._rules.phase == Phase.COUNTDOWN:
		host._rules.seconds_left = 0.15
	await until(func(): return first.match_view.phase == Phase.LIVE and second.match_view.phase == Phase.LIVE,
		"Both clients reach live play")


func _shell(session: PeerSession):
	return session.get_parent().get_node("HUD/Shell")


func _avatar(session: PeerSession, slot: int):
	return session.pawn_for_slot(slot).get_node("VisualRoot/Avatar")


func _tell(session: PeerSession) -> bool:
	return _avatar(session, 2).get_node_or_null("Cues/charge_tell") != null


func _tint(session: PeerSession, slot: int) -> Color:
	var avatar = _avatar(session, slot)
	return avatar._meshes[0].get_instance_shader_parameter(&"team_tint")


func _slot(session: PeerSession) -> int:
	return session.local_pawn.read_state().slot


func _player(session: PeerSession, slot: int) -> Dictionary:
	return session.match_view.lobby.players[slot]


func _kit_count(session: PeerSession, kit: StringName) -> int:
	return session.match_view.lobby.players.values().filter(func(row: Dictionary): return row.kit == kit).size()


func _score(session: PeerSession, side: int) -> int:
	return session.match_view.scores[side]


func _hp(session: PeerSession, slot: int) -> float:
	return session.pawn_for_slot(slot).read_state().hp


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
	print("A2 integrated party %s" % ["passed" if failures == 0 else "failed"])
	quit(failures)
