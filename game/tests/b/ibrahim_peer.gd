extends "res://tests/a/prediction_smoke.gd"
## Three independent worlds. Ibrahim connects through the jitter relay.
const Action := InputFrame.Action


func _run() -> void:
	Engine.max_fps = 144
	process_frame.connect(_relay_packets)
	var host := _world("Enemy")
	var client := _world("Ibrahim")
	var ally := _world("Ally")
	_check(host.host(HOST_PORT) == OK and relay.bind(RELAY_PORT, "127.0.0.1") == OK, "Host and relay")
	host.set_lobby_kit(&"meshari")
	_check(client.join("127.0.0.1", RELAY_PORT) == OK, "Connect Ibrahim via relay")
	if not await _until(func(): return client.local_pawn != null, "Guest spawns"):
		await _finish()
		return
	client.set_lobby_kit(&"ibrahim")
	await _until(func(): return host.pawn_for_slot(1)._state.kit == &"ibrahim", "Host accepts Ibrahim")
	_check(ally.join("127.0.0.1", HOST_PORT) == OK, "Connect teammate")
	if not await _until(func(): return ally.local_pawn != null, "Teammate spawns"):
		await _finish()
		return
	host.swap_lobby_team(1)
	host.set_lobby_uneven(true)
	host.set_lobby_ready(true)
	ally.set_lobby_ready(true)
	client.set_lobby_ready(true)
	if not await _until(func(): return host.match_view.can_start, "Team of two vs one"):
		await _finish()
		return
	host.request_start()
	await _until(func(): return client.match_view.phase == Phase.LIVE, "Round live")
	var guest := host.pawn_for_slot(1)
	var enemy := host.local_pawn
	_place(enemy, Vector3(.72, 0, -4))
	_place(guest, Vector3(0, 0, 8))
	_place(host.pawn_for_slot(2), Vector3(4, 0, 3))
	client.set_local_input(Vector2.ZERO, 0., -.035)
	await create_timer(.42).timeout
	client.set_local_input(Vector2.ZERO, 0., -.035, Action.SKILL)
	await create_timer(.4).timeout
	for viewer: PeerSession in [ally, client]:
		_check(viewer._scan.get_child_count() == 1, "Teammate receives one ping")
		if viewer._scan.get_child_count():
			var marker := viewer._scan.get_child(0) as Node3D
			_check(marker.global_position.distance_to(enemy.position) < .1 and
					marker.get_child(0) is AudioStreamPlayer3D, "Positional sonar at the target")
	_check(host._scan.get_child_count() == 0 and enemy._state.cooldowns.pinged > 0., "Victim only sees warning")
	client.set_local_input(Vector2.ZERO, 0., -.035, Action.DASH)
	await physics_frame
	var worst_error := 0.
	for i in 20:
		await physics_frame
		worst_error = maxf(worst_error, absf(client.local_pawn.position.z - 3.))
	print("Blink worst deviation after prediction ", worst_error, " m")
	_check(worst_error < .12 and absf(guest.position.z - 3.) < .1, "No blink rubber band or double step")
	client.set_local_input(Vector2.ZERO, 0., -.035, Action.FIRE, false, 0, true)
	await create_timer(.46).timeout
	_check(ally.pawn_for_slot(1)._state.transmitting and client.local_pawn._state.transmitting, "Beam on both clients")
	client.set_local_input(Vector2.ZERO, 0., -.035)
	await create_timer(.3).timeout
	_check(enemy._state.hp < 80. and enemy._state.hp == client.pawn_for_slot(0)._state.hp and
			guest._state.cooldowns.get(&"full_bars", 0.) > 0., "Host damage and mark refund")
	_check(not ally.pawn_for_slot(1)._state.transmitting and not guest._state.transmitting, "Beam stops")
	client.set_local_input(Vector2.ZERO, 0., -.035, Action.RELOAD)
	await create_timer(.38).timeout
	var sounds := ally.pawn_for_slot(1).get_node("VisualRoot/Avatar/MotionAudio")
	_check(sounds._reload.playing and sounds._remaining > 0., "Teammate hears remote reload")
	guest._state.cooldowns.battery = 100.
	await create_timer(.22).timeout
	client.set_local_input(Vector2.ZERO, 0., -.035, Action.ULTIMATE)
	await create_timer(.39).timeout
	_check(ally.pawn_for_slot(1)._state.cooldowns.get(&"emp_boot", 0.) > 0. and
			enemy._state.cooldowns.outage == 0., "EMP windup before disruption")
	_check(not sounds._reload.playing, "EMP interrupts remote reload")
	var samples := client.local_pawn.find_children("*", "AudioStreamPlayer3D", true, false)
	_check(samples.any(func(player: AudioStreamPlayer3D):
		return player.stream == PeerSession.SFX.boot and player.bus == &"Effects" and player.playing
	), "Caster hears EMP windup on Effects")
	await create_timer(.92).timeout
	_check(enemy._state.cooldowns.outage > 3. and client.pawn_for_slot(0)._state.cooldowns.outage > 3.
			and ally.local_pawn._state.cooldowns.outage == 0., "Replicated outage affects enemies only")
	client.set_local_input(Vector2.LEFT, 0., -.035, 0, false, Action.WALK)
	await create_timer(.52).timeout
	client.set_local_input(Vector2.ZERO, 0., -.035)
	_check(sounds._last_index >= 0, "Teammate hears remote footsteps")
	_check(packets > 50, "Real delayed traffic")
	# The test ends during the EMP. Allow audio playback to finish before teardown.
	await create_timer(2.).timeout
	print("B13 team sonar, blink, beam, EMP and audio: ", failures, " failures")
	await _finish()
