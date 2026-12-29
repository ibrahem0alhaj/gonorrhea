extends "res://tests/a/prediction_smoke.gd"
## Three independent worlds. Omer connects through the jitter relay.
const Action := InputFrame.Action


func _run() -> void:
	Engine.max_fps = 144
	process_frame.connect(_relay_packets)
	var host := _world("Enemy")
	var client := _world("Omer")
	var ally := _world("Ally")
	_check(host.host(HOST_PORT) == OK and relay.bind(RELAY_PORT, "127.0.0.1") == OK, "Host and relay")
	host.set_lobby_kit(&"meshari")
	_check(client.join("127.0.0.1", RELAY_PORT) == OK, "Connect Omer via relay")
	if not await _until(func(): return client.local_pawn != null, "Guest spawns"):
		await _finish()
		return
	client.set_lobby_kit(&"omar")
	await _until(func(): return host.pawn_for_slot(1)._state.kit == &"omar", "Host accepts Omer")
	_check(ally.join("127.0.0.1", HOST_PORT) == OK, "Connect teammate")
	if not await _until(func(): return ally.local_pawn != null, "Teammate spawns"):
		await _finish()
		return
	host.swap_lobby_team(1)
	host.set_lobby_uneven(true)
	ally.set_lobby_kit(&"ibrahim")
	await _until(func(): return host.pawn_for_slot(2)._state.kit == &"ibrahim", "Teammate chooses Ibrahim")
	host.set_lobby_night(true)
	await _until(func(): return client.match_view.lobby.night and ally.match_view.lobby.night, "Shared lighting")
	client.set_lobby_night(false)
	await create_timer(.34).timeout
	for peer: PeerSession in [client, host, ally]:
		_check(peer.get_node("../Arena").night and peer.match_view.lobby.night, "Only host can change time of day")
	host.set_lobby_ready(true)
	ally.set_lobby_ready(true)
	client.set_lobby_ready(true)
	if not await _until(func(): return host.match_view.can_start, "Team of two vs one"):
		await _finish()
		return
	host.request_start()
	await _until(func(): return client.match_view.phase == Phase.LIVE, "Round live")
	var cook := host.pawn_for_slot(1)
	var friend := host.pawn_for_slot(2)
	var victim := host.local_pawn
	_check(cook._state.hp == 300. and friend._state.hp == 175., "Hero health at spawn")
	_place(victim, Vector3(4, 0, 3))
	_place(cook, Vector3(0, 0, 8))
	_place(friend, Vector3(.93, 0, -4))
	friend._state.hp = 141.
	client.set_local_input(Vector2.ZERO, 0., -.035, 0, true)
	await create_timer(.49).timeout
	_check(ally.pawn_for_slot(1).collider.shape.radius > .52 and
			client.local_pawn._state.hp == 300., "Remote and predicted heavy collision")
	_check(client.play_camera.target == client.play_camera.Target.HEAL and
			client.play_camera.arc.size() > 1, "Arc points at an injured friend")
	_check(client.pawn_for_slot(2).get_node("VisualRoot/Vitals").visible and
			not client.pawn_for_slot(0).get_node("VisualRoot/Vitals").visible, "Wounded ally bar only")
	client.set_local_input(Vector2.ZERO, 0., -.035, Action.FIRE, true)
	await create_timer(.32).timeout
	_check(friend._state.hp == 141. and ally._round_entities.has_node("Kitchen1"), "Travel before healing")
	await create_timer(.44).timeout
	_check(ally.local_pawn._state.hp == 148. and friend._state.hp == 148. and
			client.local_pawn._state.ammo == 7, "A small heal from one portion")
	_check(client._feedback.stream == PeerSession.SFX.heal and client._feedback.bus == &"Effects",
			"Omer receives the ally heal confirmation")
	_place(friend, Vector3(4, 0, 3))
	_place(victim, Vector3(.93, 0, -4))
	await create_timer(.35).timeout
	_check(client.play_camera.target == client.play_camera.Target.ENEMY, "Enemy reticle")
	client.set_local_input(Vector2.ZERO, 0., -.035, Action.SKILL, true)
	await create_timer(.33).timeout
	client.set_local_input(Vector2.ZERO, 0., -.035, Action.FIRE, true)
	await create_timer(.73).timeout
	_check(victim._state.hp == 66. and client.pawn_for_slot(0)._state.cooldowns.scorch > 0.,
			"Replicated direct hit and burn")
	_check(ally.pawn_for_slot(1)._state.cooldowns.hot > 4. and
			ally._round_entities.get_node("Kitchen1").get_child_count() >= 6, "Spill on spectator")
	await create_timer(.55).timeout
	_check(victim._state.hp == 63., "Spill and impact share one burn tick")
	_place(victim, Vector3(.18, 0, 6.5))
	await create_timer(.31).timeout
	client.set_local_input(Vector2.ZERO, 0., -.035, Action.MELEE)
	await create_timer(.31).timeout
	_check(ally.pawn_for_slot(1)._state.cooldowns.melee_windup > 0. and victim._state.hp > 0.,
			"Remote bucket windup")
	await create_timer(.57).timeout
	_check(client.pawn_for_slot(0)._state.hp == 0. and ally.pawn_for_slot(1)._state.ammo == 0
			and cook._state.cooldowns.reload > 0., "One KO and forced refill")
	cook._state.cooldowns.battery = 100.
	await create_timer(.32).timeout
	client.set_local_input(Vector2.ZERO, 0., -.035, Action.ULTIMATE)
	await create_timer(.56).timeout
	var samples := client._round_entities.find_children("*", "AudioStreamPlayer3D", true, false)
	_check(samples.any(func(player: AudioStreamPlayer3D):
		return player.stream == PeerSession.SFX.buffet and player.bus == &"Effects" and player.playing
	), "Caster hears Open Buffet on Effects")
	_check(ally.pawn_for_slot(1)._state.cooldowns.buffet > 5. and
			ally.pawn_for_slot(1)._state.cooldowns.ult_lock > 60., "Remote ultimate and lockout")
	client.set_local_input(Vector2.ZERO, 0., -.035, Action.FIRE, false, 0, true)
	await create_timer(.75).timeout
	_check(cook._state.ammo == 8 and ally._round_entities.get_node("Kitchen1").flying.size() >= 3,
			"Buffet fans on observer")
	client.set_local_input(Vector2.ZERO, 0., -.035)
	await create_timer(2.8).timeout
	_check(ally._round_entities.get_node("Kitchen1").flying.is_empty(), "Guest projectiles retire")
	host._respawn(1)
	_check(cook._state.hp == 300. and cook._state.cooldowns.get(&"melee",0.) > 8.
			and cook._state.cooldowns.get(&"ult_lock",0.) > 50., "Respawn retains long cooldowns")
	_check(packets > 50, "Real delayed traffic")
	print("B14 night, team throws, sauce, bucket, buffet and effects: ", failures, " failures")
	await _finish()
