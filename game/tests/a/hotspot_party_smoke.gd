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
	await _footsteps(host)
	host._rules.seconds_left = 0.001
	await _until(func(): return party[3].match_view.repick, "Hotspot round closes")
	_check(party[3].match_view.history[0].scores[0] >= 1, "Hotspot scoreboard receives host result")
	host.set_lobby_kit(&"bajunaid")
	party[3].set_lobby_kit(&"akeel")
	await _until(func(): return host._lobby.model.players[3].kit == &"akeel", "Guest repicks Akeel")
	host._rules.seconds_left = 0.001
	await _until(func(): return party[3].match_view.number == 2, "Hotspot starts next round")
	_check(party[3].match_view.scores == [0, 0] and party[3].match_view.objective == Vector2.ZERO,
		"New round clears objective score and occupancy")
	host._rules.seconds_left = .17
	if await _until(func(): return party[3].match_view.phase == Phase.LIVE and party[3].local_pawn._state.kit == &"akeel",
			"Remote Akeel enters round two"):
		await _guest_dealer(host)
		await _streak(host)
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
	var dealer := party[2].pawn_for_slot(0)
	var cards: Node3D = dealer.get_node("VisualRoot/Avatar")._looks
	await _until(func(): return dealer._state.cooldowns.get(&"credit_limit",0.) > 0. and cards._guard.visible,
			"Teammate sees the gold guard")
	_check(dealer._state.shield == 0., "Credit Limit leaves personal Cashback independent")
	_cast(party[1])
	await _until(func(): return party[2].pawn_for_slot(1)._state.cooldowns.get(&"hot",0.) > 0., "Omer's Hot Sauce replicates")
	_check(party[2].pawn_for_slot(1).get_node("VisualRoot/Avatar")._looks._hot, "Teammates see glazed drumsticks")
	_place(host, 2, Vector3(0, 0, -12))
	_place(host, 1, Vector3(4, 0, -8), 55)
	party[2].set_local_input(Vector2.ZERO, PI, 0)
	await create_timer(.12).timeout
	var caster := party[3].local_pawn
	var remote := party[1].pawn_for_slot(3).get_node("VisualRoot/Avatar")
	party[3].set_local_input(Vector2.ZERO, 0, 0, InputFrame.Action.MELEE)
	await _until(func(): return _hp(party[3],2) == 80. and caster._state.cooldowns.get(&"stuck",0.) == 2.,
			"Slap replicates 20 damage and two stuck pouches")
	await _until(func(): return remote._looks._fx._tags.has(2), "Observer attaches pouches to the victim")
	await create_timer(.36).timeout
	_cast(party[3])
	await _until(func(): return _hp(party[2],2) == 48. and not remote._looks._fx._tags.has(2),
			"Pop removes the observer's pouches and damages only the tagged opponent")
	_place(host, 2, Vector3(preload("res://combat/pawn.gd").SHOULDER_OFFSET,0,-14))
	await create_timer(.14).timeout
	party[3].set_local_input(Vector2.ZERO, 0, 0, InputFrame.Action.FIRE)
	await _until(func(): return caster._state.ammo == 5 and _hp(party[3],2) == 74.,
			"Remote pouch hits on the host and consumes one slot")
	party[3].set_local_input(Vector2.RIGHT, 0, 0, InputFrame.Action.DASH)
	await _until(func(): return caster._state.ammo == 6, "Dash refills on the owner")
	party[3].set_local_input(Vector2.ZERO,0,0)
	await create_timer(.35).timeout
	host.pawn_for_slot(3)._state.cooldowns[&"battery"] = 100.
	party[3].set_local_input(Vector2.ZERO, 0, -.38, InputFrame.Action.ULTIMATE)
	await _until(func(): return party[0].pawn_for_slot(3).get_node("VisualRoot/Avatar")._looks._fx._fuse > 0.,
			"Host sees the can warning")
	await _until(func(): return remote._looks._fx._spray != null and remote._looks._fx._spray.visible,
			"Other clients see the burst")


func _footsteps(host: PeerSession) -> void:
	var owner := party[3].local_pawn.get_node("VisualRoot/Avatar/MotionAudio")
	var observer := party[1].pawn_for_slot(3).get_node("VisualRoot/Avatar/MotionAudio")
	_place(host, 3, Vector3(0,0,10))
	await create_timer(.19).timeout
	var a: int = owner._next
	var b: int = observer._next
	party[3].set_local_input(Vector2.UP, 0., 0., 0, false, InputFrame.Action.SPRINT)
	await _until(func(): return owner._next != a and observer._next != b, "Guest and observer both trigger Weezly's steps")
	party[3].set_local_input(Vector2.ZERO, 0., 0.)
	var sneakers := preload("res://audio/sound_bank.gd").SNEAKERS
	_check(owner._steps[a].stream in sneakers and owner._steps[a].bus == &"Own steps"
			and observer._steps[b].stream in sneakers and observer._steps[b].bus == &"Effects"
			and observer._steps[b].max_distance > 0., "Local volume control and spatial enemy footsteps")


func _guest_dealer(host: PeerSession) -> void:
	var guest := party[3]
	var dealer := host.pawn_for_slot(3)
	var cards: Node3D = party[1].pawn_for_slot(3).get_node("VisualRoot/Avatar")._looks
	_place(host, 3, Vector3(0,0,10), 175.)
	await create_timer(.2).timeout
	guest.set_local_input(Vector2.ZERO, 0., 0., InputFrame.Action.FIRE, true)
	await _until(func(): return cards._move == &"fan" and guest.local_pawn._state.ammo == 15, "Guest fires one instant fan")
	guest.set_local_input(Vector2.ZERO, 0., 0.)
	await create_timer(.58).timeout
	guest.set_local_input(Vector2.ZERO, 0., 0., InputFrame.Action.FIRE)
	await _until(func(): return cards._move == &"single" and cards._spent == 3 and dealer._state.ammo == 12,
			"All three straight throws reach the other client")
	dealer._state.cooldowns[&"battery"] = 100.
	guest.set_local_input(Vector2.ZERO, 0., -.39, InputFrame.Action.ULTIMATE, false, 0, false, true)
	await _until(func(): return cards._crown.visible, "Observer sees Royal Flush aiming")
	await create_timer(.41).timeout
	_check(dealer._state.cooldowns.get(&"royal",0.) > .4, "Guest holds past tap window without auto-release")
	guest.set_local_input(Vector2.ZERO, 0., -.45)
	await _until(func(): return cards._fx._fuse > 0. and dealer._state.cooldowns.get(&"royal",0.) == 0.,
			"Guest release sends the converging cards and mark")
	await create_timer(.86).timeout
	_check(cards._fx._active.is_empty() and not cards._fx._mark.visible, "Royal Flush flights and marker cleared")


func _streak(host: PeerSession) -> void:
	# Use real damage, events and owner feedback, only shortening the respawn clock.
	var guest := party[3]
	var hud: Control = _main(guest).get_node("HUD/Shell").instruments
	var shoulder := preload("res://combat/pawn.gd").SHOULDER_OFFSET
	var feedback := guest._feedback
	var pitch := 0.
	_place(host, 3, Vector3(0,0,10), 175.)
	guest.set_local_input(Vector2.ZERO,0.,0.,InputFrame.Action.RELOAD)
	if not await _until(func(): return guest.local_pawn._state.ammo == 18, "Guest shuffles six fresh hands"):
		return
	for count in range(1,7):
		_place(host, 0, Vector3(shoulder,0,4), 10.)
		await create_timer(.1).timeout
		guest.set_local_input(Vector2.ZERO,0.,0.,InputFrame.Action.FIRE)
		if not await _until(func(): return guest._life_kills == count, "Guest gets kill %d exactly once" % count):
			return
		_check(hud._medal.visible and hud._medal.streak == count, "Medal follows confirmed KO %d" % count)
		_check(feedback.stream == feedback.FINISH and feedback.bus == &"Effects" and
				(feedback.pitch_scale > pitch if count <= 5 else feedback.pitch_scale == 1.), "Pitch rises to Ace only")
		_check(not host._life_kills and not party[1]._life_kills, "Observers do not inherit the local streak")
		pitch = feedback.pitch_scale
		host._rules.respawn_left[0] = .05
		await create_timer(.56).timeout
	_place(host, 3, Vector3(shoulder,0,4), 1.)
	host.set_local_input(Vector2.ZERO,0.,0.)
	await physics_frame
	_place(host, 0, Vector3(0,0,10))
	# A respawn can restore the host's camera a tick after placement.
	await create_timer(.42).timeout
	var aim := preload("res://combat/aim.gd")
	await _until(func(): return aim.solution(host.local_pawn, 40.).target == host.pawn_for_slot(3),
			"Return shot has a clear line to the guest")
	host.set_local_input(Vector2.ZERO,0.,0.,InputFrame.Action.FIRE)
	await _until(func(): return host._life_kills == 1 and guest._life_kills == 0 and not hud._medal.visible,
			"Death clears the guest's streak and awards the host")
	host._rules.seconds_left = .001
	await _until(func(): return guest.match_view.repick, "Second round closes")
	host._rules.seconds_left = .001
	await _until(func(): return guest.match_view.number == 3 and host._life_kills == 0, "Round resets the surviving streak")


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
