extends SceneTree
## Two processes with -- --host and -- --client. Exercise real lobby intents,
## nonlethal motion updates and a reliable KO using the production session.

const PORT := 17539
const MAIN := preload("res://core/main.tscn")
const Lobby := preload("res://modes/party_lobby.gd")
var failures := 0
var session: PeerSession


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := "--host" in OS.get_cmdline_user_args()
	var college := "--college" in OS.get_cmdline_user_args()
	var main := MAIN.instantiate()
	main.get_node("HUD/Shell").settings.config_path = "user://score-peer-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	main.set_physics_process(false)
	session = main.get_node("Session")
	var panel = main.get_node("HUD/Shell/PartyLobby")
	var error := session.host(PORT) if host else session.join("127.0.0.1", PORT)
	if error != OK or not await _wait_for(func(): return session.pawns.size() == 2):
		_fail("Lobby connection")
		return
	_check(panel.visible and panel._start.visible == host, "Host alone can start")
	if host:
		if college:
			panel._maps[Lobby.COLLEGE].pressed.emit()
			panel._lighting[1].pressed.emit()
		panel._modes[&"hotspot"].pressed.emit()
	if not await _wait_for(func(): return session.match_view.lobby.mode == &"hotspot"):
		_fail("Mode did not replicate")
		return
	if college:
		_check(session.match_view.lobby.arena_id == Lobby.COLLEGE and session.arena.night,
				"Host and guest share Fakeeh Night")
		_check(session.hotspot == session.arena.get_node("Hotspot") and session.hotspot.visible,
				"Objective uses the active map")
		_check(session.local_pawn.position.distance_to(session.arena.get_node(
				"Spawns/Team%d/Start1" % (0 if host else 1)).position) < .04, "Correct spawn bank")
		if not host:
			_check(panel._maps[Lobby.PORT].disabled and panel._lighting[0].disabled, "Guest selectors locked")
			session.set_lobby_arena(Lobby.PORT)
			await create_timer(.18).timeout
			_check(session.match_view.lobby.arena_id == Lobby.COLLEGE, "Guest map request refused")
	if not host:
		panel._nickname.text = "Guest"
		panel._nickname.text_submitted.emit("Guest")
		_check(panel._modes[&"receipts"].disabled, "Guests cannot edit rules")
		panel._picks[&"adham"].pressed.emit()
		if not await _wait_for(func(): return session.match_view.lobby.players[1].kit == &"adham"):
			_fail("Guest could not pick")
			return
	panel._ready_pick.pressed.emit()
	if host:
		if not await _wait_for(func(): return session.match_view.can_start):
			_fail("Players did not ready")
			return
		_check(session.match_view.lobby.players[1].name == "Guest", "Nickname reaches host")
		_check(panel._bench != null and panel._bench.actors.size() == 2
				and panel._bench._snapshot[1].ready and panel._bench._snapshot[1].kit == &"adham",
				"Host lineup receives guest model and ready state")
		_check(panel._picks[&"adham"].disabled, "Remote pick locked on host")
		panel._start.pressed.emit()
	if not await _wait_for(func(): return session.match_view.phase == PeerSession.Phase.LIVE):
		_fail("Match never started")
		return
	if college:
		_check(session.match_view.lobby.arena_id == Lobby.COLLEGE and session.arena.night,
				"Map and time persist through countdown")
	var attacker := session.pawn_for_slot(0)
	var target := session.pawn_for_slot(1)
	if host:
		# Two 24-damage shoves against 26 HP and 10 shield should total 36.
		attacker.global_position = Vector3(0, 0, 1)
		target.global_position = Vector3(0, 0, -.55)
		target._state.hp = 26.
		target._state.shield = 10.
		session.set_local_input(Vector2.ZERO, 0., 0., InputFrame.Action.MELEE)
	if not await _wait_for(func(): return session.match_view.damage[0] == 24):
		_fail("Initial hit did not replicate")
		return
	_check(attacker.read_state().cooldowns.get(&"melee", 0.) > 0., "Shove cooldown reaches both peers")
	main._show_stats = true
	main._render()
	var board = main.get_node("HUD/Shell/PartyScoreboard")
	_check(board.visible and board.rows[0].damage == 24, "Live damage on scoreboard")
	if host:
		await create_timer(1.35).timeout
		target.global_position = Vector3(0, 0, -.55)
		session.set_local_input(Vector2.ZERO, 0., 0., InputFrame.Action.MELEE)
	if not await _wait_for(func(): return session.match_view.kos[0] == 1):
		_fail("Final KO did not replicate")
		return
	_check(board.rows[1].name == "Guest", "Guest keeps nickname on Tab")
	_check(board.rows[0].damage == 36 and board.rows[1].deaths == 1, "No overkill in totals")
	_check(board.rows[0].kills == 1 and session.match_view.scores == [0,0], "Hotspot counts kills separately")
	print("Score peer ", "host" if host else "client", " · ", board.rows[0].kills,
			" kill, ", board.rows[1].deaths, " death, ", board.rows[0].damage, " damage. Failures ", failures)
	await create_timer(.65 if host else .35).timeout
	session.leave()
	# Drain the last combat sound in the dummy audio mixer before exiting.
	await create_timer(.45).timeout
	quit(int(failures > 0))


func _wait_for(condition: Callable) -> bool:
	for i in 480:
		if condition.call():
			return true
		await physics_frame
	return false


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
