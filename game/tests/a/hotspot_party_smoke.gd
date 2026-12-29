extends SceneTree
## Four independent ENet peers in isolated worlds on this machine.
const MAIN := preload("res://core/main.tscn")
const PORT := 17333
const Phase := PeerSession.Phase
const SKILL := InputFrame.Action.SKILL
const KITS := [&"akeel", &"omar", &"muath", &"weezly"]

var worlds: Array[SubViewport] = []
var party: Array[PeerSession] = []
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := _world("Host")
	_check(host.host(PORT) == OK, "Hotspot host starts")
	for index in range(1, 4):
		var peer := _world("Client%d" % index)
		_check(peer.join("127.0.0.1", PORT) == OK, "Client starts")
	if not await _until(func(): return party.all(func(peer: PeerSession): return peer.pawns.size() == 4), "Four live ENet seats"):
		await _finish()
		return

	party.sort_custom(func(a: PeerSession, b: PeerSession): return _slot(a) < _slot(b))
	host.set_lobby_mode(&"hotspot")
	# Release the auto-picked Omar and Akeel kits before moving those picks.
	for index in [3, 1, 0, 2]:
		party[index].set_lobby_kit(KITS[index])
		await _until(func(): return host.pawn_for_slot(index).read_state().kit == KITS[index],
			"Seat %d picks %s" % [index, KITS[index]])
	if not await _until(func(): return _correct_kits(host), "Each support kit assigned to its peer"):
		await _finish()
		return
	await create_timer(0.12).timeout
	for peer in party:
		peer.set_lobby_ready(true)
	await _until(func(): return host.match_view.can_start, "All four seats ready")
	host.request_start()
	host._rules.seconds_left = 0.17
	if not await _until(func(): return party.all(func(peer: PeerSession): return peer.match_view.phase == Phase.LIVE),
		"All peers live in Hotspot"):
		await _finish()
		return
	_check(host.match_view.mode == &"hotspot" and host.match_view.limit == 35, "D3 configured 35-point mode")
	await _objective(host)
	# Measure smoothing in the open zone. At spawn the wall can retract the arm.
	_settings(party[1])
	await _skills(host)
	host._rules.seconds_left = 0.001
	await _until(func(): return party[3].match_view.repick, "Hotspot round closes")
	_check(party[3].match_view.history[0].scores[0] >= 1, "Hotspot scoreboard receives host result")
	host._rules.seconds_left = 0.001
	await _until(func(): return party[3].match_view.number == 2, "Hotspot starts next round")
	_check(party[3].match_view.scores == [0, 0] and party[3].match_view.objective == Vector2.ZERO,
		"New round clears objective score and occupancy")
	await create_timer(2.6).timeout
	await _finish()


func _objective(host: PeerSession) -> void:
	_place(host, 0, Vector3(-1.5, 0, 0))
	_place(host, 1, Vector3(0, 0, -7))
	_place(host, 2, Vector3(5, 0, -7))
	_place(host, 3, Vector3(0, 0, -12))
	await _until(func(): return party[3].match_view.scores[0] == 1, "Uncontested Blue scores on clients")
	_check(party[3].match_view.objective.x == 1, "Blue hold replicated")
	_place(host, 1, Vector3(1.5, 0, 0))
	await _until(func(): return party[2].match_view.objective.x == 3 and party[2].match_view.objective.y >= 1.1,
		"Both teams contest and time replicates")
	_check(party.all(func(peer: PeerSession): return peer.match_view.scores == [1, 0]),
		"Contested zone awards neither team")
	var shell = _main(party[2]).get_node("HUD/Shell")
	var zone: Vector2 = shell.instruments._view.objective
	_check(shell.instruments.visible and shell.instruments.ZONES[int(zone.x)] == "CONTESTED"
			and "صراع على الشبكة" in party[2].hotspot.get_node("ObjectiveLabel").text,
		"Client HUD and world ring show contested")
	_place(host, 0, Vector3(-4, 0, -8))
	await _until(func(): return party[3].match_view.scores[1] == 1 and party[3].match_view.objective.x == 2,
		"Orange scores after Blue leaves")


func _skills(host: PeerSession) -> void:
	_place(host, 0, Vector3(-4, 0, -8), 60)
	_place(host, 1, Vector3(0, 0, -12), 50)
	_place(host, 2, Vector3(-2, 0, -8))
	_place(host, 3, Vector3(0, 0, -10.5))
	for peer in party:
		peer.set_local_input(Vector2.ZERO, 0, 0)
	await create_timer(0.25).timeout
	_cast(party[2])
	await _until(func(): return _hp(party[3], 0) == 95.0, "Muath restores 35 HP to same-team Akeel")
	_check(_hp(party[3], 1) == 50.0, "Muath leaves enemy HP unchanged")
	var cue := _cue_text(party[3], 0)
	_check("Healed" in cue and "HP" not in cue, "Muath's recovery cue omits health numbers")
	_cast(party[0])
	await _until(func(): return party[2].pawn_for_slot(0).read_state().shield == 30.0, "Akeel shield replicates")
	_check("Shield" in _cue_text(party[2], 0), "Akeel has a readable shield tell")
	var effect := party[2].pawn_for_slot(0).get_node_or_null("VisualRoot/Avatar/Cues/shield")
	if effect:
		var voices := effect.find_children("*", "AudioStreamPlayer3D", true, false)
		_check(voices.size() == 1 and voices[0].bus == &"Effects", "Existing cue audio follows Effects bus")
	else:
		_check(false, "Akeel reuses the existing shield effect")
	_cast(party[1])
	await _until(func(): return party[2].pawn_for_slot(1)._state.cooldowns.get(&"hot",0.) > 0., "Omer's Hot Sauce replicates")
	_check(party[2].pawn_for_slot(1).get_node("VisualRoot/Avatar")._looks._hot, "Teammates see glazed drumsticks")
	_place(host, 2, Vector3(0, 0, -12))
	_place(host, 1, Vector3(4, 0, -8), 55)
	var start := host.pawn_for_slot(2).global_position
	party[2].set_local_input(Vector2.ZERO, PI, 0)
	await create_timer(.12).timeout
	_cast(party[3])
	await _until(func(): return party[2].local_pawn._state.cooldowns.get(&"blind", 0.) > 1.,
			"Remote victim receives the host's flash duration")
	_check(party[3].local_pawn._state.cooldowns.get(&"blind", 0.) == 0. and
			party[1].local_pawn._state.cooldowns.get(&"blind", 0.) == 0., "Weezly and his team keep vision")
	party[3].set_local_input(Vector2.ZERO, 0, 0, InputFrame.Action.MELEE)
	await _until(func(): return _hp(party[3], 2) == 76.0, "Host registers one high-top kick")
	await create_timer(0.3).timeout
	_check(absf(host.pawn_for_slot(2).global_position.distance_to(start) - 3.0) < 0.1, "Kick travels three metres once")
	_check(party[2].local_pawn.global_position.distance_to(host.pawn_for_slot(2).global_position) < 0.15,
		"Predicted victim converges after kick")
	var cd := host.pawn_for_slot(3)._state.cooldowns
	cd[&"battery"] = 100.
	cd[&"stride"] = 1.
	await _until(func(): return party[3].local_pawn._state.cooldowns.get(&"stride",0.) == 1.,
			"Charged shot replicates to its owner")
	party[3].set_local_input(Vector2.ZERO, 0, -.38, InputFrame.Action.ULTIMATE)
	await _until(func(): return party[0].pawn_for_slot(3).get_node("VisualRoot/Avatar")._looks._letter.visible,
			"Host sees Weezly's placement")
	await _until(func(): return party[1].pawn_for_slot(3).get_node("VisualRoot/Avatar")._looks._letter._falling,
			"Other clients see the rose shower")
	party[3].set_local_input(Vector2.ZERO, 0, 0, InputFrame.Action.FIRE)
	await _until(func(): return party[3].local_pawn._state.ammo == 5 and party[3].local_pawn._state.cooldowns.stride == 0.,
			"Host consumes a charged Heartbreaker shot")


func _settings(peer: PeerSession) -> void:
	var main = _main(peer)
	var shell = main.get_node("HUD/Shell")
	var settings = shell.settings
	var before := Vector2(main._yaw, main._pitch)
	settings.set_sensitivity(0.005)
	main._apply_mouse_look(Vector2(10, 10))
	_check(Vector2(main._yaw, main._pitch).is_equal_approx(before - Vector2(0.05, 0.05)), "Sensitivity applies to both axes")
	settings.set_reduced_shake(true)
	peer.play_camera.correction = Vector3.RIGHT
	main._process(0.05)
	var soft := peer.play_camera.correction.x
	settings.set_reduced_shake(false)
	peer.play_camera.correction = Vector3.RIGHT
	main._process(.05)
	_check(soft > peer.play_camera.correction.x and soft < 1., "Reduced shake softens correction decay")
	settings.set_reduced_shake(true)
	settings.show()
	_check(not main.get_node("HUD/Reticle").visible, "Settings releases game input")
	settings.hide()
	settings.set_volume(0.0, &"Effects")
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Effects")), "Effects slider controls existing audio")
	settings.set_volume(1.0, &"Effects")
	var saved := ConfigFile.new()
	_check(saved.load(settings.config_path) == OK and saved.get_value("accessibility", "reduced_shake", false),
		"Settings persist inside the test worktree")


func _world(label: String) -> PeerSession:
	var viewport := SubViewport.new()
	viewport.name = label
	viewport.own_world_3d = true
	root.add_child(viewport)
	set_multiplayer(MultiplayerAPI.create_default_interface(), viewport.get_path())
	var main := MAIN.instantiate()
	main.get_node("HUD/Shell").settings.config_path = "res://../local/a3-hotspot-%s.cfg" % label
	viewport.add_child(main)
	main.set_physics_process(false)
	worlds.append(viewport)
	var session: PeerSession = main.get_node("Session")
	party.append(session)
	return session


func _main(peer: PeerSession) -> Node:
	return peer.get_parent()


func _slot(peer: PeerSession) -> int:
	return peer.local_pawn.read_state().slot


func _correct_kits(host: PeerSession) -> bool:
	for seat in party.size():
		if host.pawn_for_slot(seat).read_state().kit != KITS[seat]:
			return false
	return true


func _place(host: PeerSession, slot: int, position: Vector3, hp := 100.0) -> void:
	var pawn := host.pawn_for_slot(slot)
	var state := pawn.read_state()
	state.position = position
	state.velocity = Vector3.ZERO
	state.yaw = 0.0
	state.hp = hp
	pawn.apply_state(state)
	pawn.reset_physics_interpolation()


func _cast(peer: PeerSession) -> void:
	peer.set_local_input(Vector2.ZERO, 0, 0, SKILL)


func _hp(peer: PeerSession, slot: int) -> float:
	return peer.pawn_for_slot(slot).read_state().hp


func _cue_text(peer: PeerSession, slot: int) -> String:
	var label := peer.pawn_for_slot(slot).get_node_or_null("VisualRoot/Avatar/Cues/SupportStatus") as Label3D
	return label.text if label else ""


func _until(condition: Callable, message: String) -> bool:
	for tick in 300:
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
	for viewport in worlds:
		viewport.get_node("Main/Session").leave()
		viewport.queue_free()
	# Allow the audio mixer to release the final loop playbacks after the viewports exit.
	await create_timer(.25).timeout
	print("A3 integrated Hotspot %s" % ["passed" if failures == 0 else "failed"])
	quit(failures)
