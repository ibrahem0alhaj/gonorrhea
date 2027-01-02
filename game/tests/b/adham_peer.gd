extends "res://tests/a/prediction_smoke.gd"
## A remote Adham through the existing two-world ENet latency and jitter relay.
const A := InputFrame.Action
const Aim := preload("res://combat/aim.gd")


func _run() -> void:
	Engine.max_fps = 144
	process_frame.connect(_relay_packets)
	var host := _world("Host")
	var guest := _world("Adham")
	_check(host.host(HOST_PORT) == OK and relay.bind(RELAY_PORT, "127.0.0.1") == OK, "Host and relay")
	host.set_lobby_kit(&"omar")
	_check(guest.join("127.0.0.1", RELAY_PORT) == OK, "Adham via relay")
	if not await _until(func(): return guest.local_pawn != null, "Client spawns"):
		await _finish()
		return
	guest.set_lobby_kit(&"adham")
	await _until(func(): return host.pawn_for_slot(1)._state.kit == &"adham", "Host accepts Adham")
	host.set_lobby_ready(true)
	guest.set_lobby_ready(true)
	if not await _until(func(): return host.match_view.can_start, "Seats ready"):
		await _finish()
		return
	host.request_start()
	host._rules.seconds_left = .6
	if not await _until(func(): return guest.match_view.phase == Phase.LIVE, "Live"):
		await _finish()
		return
	var cook := host.pawn_for_slot(1)
	var victim := host.local_pawn
	_place(cook, Vector3(0, 0, 8))
	_place(victim, Vector3(.72, 0, -4))
	await create_timer(.35).timeout
	_check(cook._state.hp == 200. and victim._state.hp == 300. and guest.local_pawn._state.ammo == 6, "Health and ammo replicate")
	guest.set_local_input(Vector2.ZERO, 0., -.035, 0, true)
	await _until(func(): return guest.local_pawn._state.cooldowns.get(&"skewer_charge",0.) == 1., "Charge held to full")
	_check(guest.local_pawn._state.cooldowns.get(&"skewer_charge",0.) == 1. and cook._state.ammo == 6, "Client sees charge without spending ammo")
	guest.set_local_input(Vector2.ZERO, 0., -.035)
	await create_timer(.8).timeout
	_check(victim._state.hp == 215. and guest.local_pawn._state.ammo == 5 and guest.local_pawn._state.cooldowns.grill == 1., "Charged release replicated")
	guest.set_local_input(Vector2.ZERO, 0., -.035, A.FIRE)
	await create_timer(.8).timeout
	_check(victim._state.hp == 176. and guest.local_pawn._state.cooldowns.grill == 2., "Second throw primes fire")
	guest.set_local_input(Vector2.ZERO, 0., -.035, A.FIRE)
	await create_timer(.8).timeout
	_check(victim._state.hp == 137. and guest.pawn_for_slot(0)._state.cooldowns.get(&"scorch", 0.) > 0., "Hot skewer damage and burn replicate")
	await create_timer(1.4).timeout
	_check(victim._state.hp == 128., "Burn deals 9")
	guest.set_local_input(Vector2.ZERO, 0., -.035, A.SKILL)
	await create_timer(.28).timeout
	_check(host._round_entities.has_node("Field_1_adham") and guest._round_entities.has_node("Field_1_adham"), "Ayran spill replicates")
	cook._state.cooldowns.battery = 100.
	guest.set_local_input(Vector2.ZERO, 0., -.035, A.ULTIMATE)
	await _until(func(): return guest._round_entities.has_node("ShutterArt1"), "Shutter visuals arrive")
	await create_timer(.2).timeout
	for peer: PeerSession in [host, guest]:
		var wall := peer._round_entities.get_node_or_null("Shutters1")
		_check(wall != null and peer._round_entities.has_node("ShutterArt1"), "Remote wall and panels")
		_check(Aim.trace(peer.pawn_for_slot(1), Vector3(0,1,8), Vector3(0,1,0)).get("collider") == wall and wall != null, "Center blocks both worlds")
	_check(guest.local_pawn._state.cooldowns.get(&"shutters",0.) > 8. and not guest.local_pawn._state.cooldowns.get(&"door_open",0.), "Initial shutter state and duration")
	guest.set_local_input(Vector2.ZERO, 0., -.035, A.FIRE)
	await create_timer(.7).timeout
	_check(victim._state.hp == 128., "Wall blocks skewer")
	guest.set_local_input(Vector2.ZERO, 0., -.035, A.ULTIMATE)
	await create_timer(.3).timeout
	_check(guest.local_pawn._state.cooldowns.get(&"door_open",0.) == 1., "Open status")
	for peer: PeerSession in [host, guest]:
		_check(not Aim.trace(peer.pawn_for_slot(1), Vector3(0,1,8), Vector3(0,1,0)), "Open center, both worlds")
		_check(Aim.trace(peer.pawn_for_slot(1), Vector3(-2.4,1,8), Vector3(-2.4,1,0)).get("collider") == peer._round_entities.get_node_or_null("Shutters1"), "Solid wings")
	guest.set_local_input(Vector2.ZERO, 0., -.035, A.FIRE)
	await create_timer(.7).timeout
	_check(victim._state.hp == 89., "Open panel passes projectile")
	guest.set_local_input(Vector2.ZERO, 0., -.035, A.ULTIMATE)
	await create_timer(.3).timeout
	_check(guest.local_pawn._state.cooldowns.get(&"door_open",0.) == 0., "Close status")
	guest.set_local_input(Vector2.UP, 0., -.035)
	await create_timer(1.25).timeout
	_check(cook.position.z > 3.43 and cook.position.z < 3.6 and cook.position.distance_to(guest.local_pawn.position) < .09, "Movement and prediction agree at shutter")
	guest.set_local_input(Vector2.ZERO,0.,0.)
	host._rules.seconds_left = .001
	await create_timer(.52).timeout
	for peer: PeerSession in [host,guest]:
		_check(not peer._round_entities.has_node("Shutters1") and not peer._round_entities.has_node("ShutterArt1"), "Round clears visuals and collision")
	print("Adham charge, burn, spill, shutters and predicted movement: ", failures, " failures")
	await _finish()
