extends SceneTree
## Run in real time with --headless, without --fixed-fps. Measure the master bus,
## including player gain, distance, panning, routing and the output limiter.
const A := InputFrame.Action
const Feet := preload("res://fx/motion_audio.gd")
const MAIN := preload("res://core/main.tscn")
var capture := AudioEffectCapture.new()
var failures := 0
var session: PeerSession
var steps: Feet


func _initialize() -> void:
	Engine.max_fps = 120
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _listen(label: String, seconds: float) -> Vector2:
	capture.clear_buffer()
	await create_timer(seconds).timeout
	var frames := capture.get_buffer(capture.get_frames_available())
	_check(not frames.is_empty() and capture.get_discarded_frames() == 0, "No missing mixer frames")
	var window := int(AudioServer.get_mix_rate() * .08)
	var power := Vector2.ZERO
	var peak := Vector2.ZERO
	for i in frames.size():
		power += frames[i] * frames[i]
		if i >= window:
			power -= frames[i-window] * frames[i-window]
		peak = peak.max(power)
	var rms := Vector2(sqrt(peak.x / window), sqrt(peak.y / window))
	var db := Vector2(linear_to_db(maxf(.000001, rms.x)), linear_to_db(maxf(.000001, rms.y)))
	print(label, " loudest 80 ms L/R ", db.snapped(Vector2.ONE * .1), " dBFS")
	return db


func _remote(at: float) -> Vector2:
	await physics_frame
	steps.global_position = session.local_pawn.global_position + Vector3.RIGHT * at
	# Hold the random pitch and gain still while comparing positions.
	steps._random.seed = 11
	steps._play(Feet.RUN[0], Feet.LEVEL[PawnState.Gait.RUN], Feet.RANGE[PawnState.Gait.RUN], 1.)
	return await _listen("Remote %s m" % at, .48)


func _run() -> void:
	var main := MAIN.instantiate()
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	session = main.get_node("Session")
	var controls = main.get_node("HUD/Shell").settings
	controls.config_path = "user://sound-test-%d.cfg" % OS.get_process_id()
	# Isolate positional effects from the continuously playing background buses.
	controls.set_volume(0., &"Music")
	controls.set_volume(0., &"Ambience")
	controls.set_volume(0., &"Voice")
	controls.set_volume(1., &"Effects")
	controls.set_volume(1., &"Own steps")
	capture.buffer_length = 2.
	AudioServer.add_bus_effect(0, capture)
	if session.host(17358) != OK:
		push_error("Cannot start audio fixture")
		quit(1)
		return
	session.set_lobby_kit(&"ibrahim")
	session.set_lobby_ready(true)
	session.request_start()
	var pawn := session.local_pawn
	var state := pawn.read_state()
	state.position = Vector3(0., 0., 10.)
	state.velocity = Vector3.ZERO
	state.yaw = 0.
	pawn.apply_state(state)
	pawn.reset_physics_interpolation()
	session.activate_play_camera(0., 0.)
	var own := pawn.get_node("VisualRoot/Avatar/MotionAudio") as Feet
	_check(own.local_player and own._steps[0].bus == &"Own steps", "Personal route")
	for bank: Array in [Feet.STONE, Feet.RUN, Feet.SPRINT, Feet.WOOD]:
		var last := -1
		for cycle in 2:
			var used := {}
			for i in bank.size():
				var next := own._draw(bank)
				_check(next != last and not used.has(next), "Each step once per shuffle, no adjacent repeats")
				used[next] = true
				last = next
	# Let the real join and start cues finish before measuring footsteps.
	await create_timer(.85).timeout
	session.set_local_input(Vector2.UP, 0., 0., 0, false, A.WALK)
	var walk := await _listen("Walk", 1.)
	_check(walk.x > -31. and walk.x < -23. and absf(walk.x - walk.y) < .5, "Clear centered walk")
	session.set_local_input(Vector2.UP, 0., 0., 0, false, A.SPRINT)
	var sprint := await _listen("Sprint", .7)
	_check(sprint.x > walk.x + 2. and sprint.x < -18., "Sprint level")
	session.set_local_input(Vector2.ZERO, 0., 0.)
	await create_timer(.45).timeout
	session.set_local_input(Vector2.ZERO, 0., 0., A.JUMP)
	var lift := await _listen("Jump", .47)
	var land := await _listen("Land", .65)
	_check(lift.x > -29. and lift.x < -18. and land.x > -27. and land.x < -16., "Jump and land levels")
	session.set_local_input(Vector2.ZERO, 0., 0., A.DASH)
	var blink := await _listen("Blink", .68)
	_check(blink.x > -26. and blink.x - walk.x < 11., "Blink does not drown out movement")
	session.present_local_camera(0., 0., false, .016)
	controls.set_volume(0., &"Own steps")
	own._play(Feet.STONE[0], -9., 12., 1.)
	var silent := await _listen("Own footsteps off", .5)
	_check(silent.x < -75., "Own footsteps slider mutes only the local movement")
	steps = Feet.new()
	main.add_child(steps)
	var left := await _remote(-4.)
	var right := await _remote(4.)
	var far := await _remote(17.)
	var outside := await _remote(25.)
	_check(left.x > left.y + 5. and right.y > right.x + 5., "Left/right location")
	_check(left.x > -30. and absf(left.x - right.y) < 3., "Nearby remote footsteps remain audible")
	_check(far.y < right.y - 6. and far.y > -42. and outside.y < -75., "Run falls off to silence")
	var wall := StaticBody3D.new()
	wall.collision_layer = GameContract.WORLD_LAYER
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(.3, 6., 4.)
	shape.shape = box
	wall.add_child(shape)
	main.add_child(wall)
	wall.global_position = pawn.global_position + Vector3.RIGHT * 2.
	await physics_frame
	var blocked := await _remote(4.)
	_check(blocked.y < right.y - 1. and blocked.y > -38., "A wall softens a nearby step")
	wall.queue_free()
	controls.set_volume(1.35, &"Own steps")
	controls.set_volume(0., &"Effects")
	controls.load_preferences()
	_check(is_equal_approx(controls.volume[&"Own steps"], 1.35), "Footstep preference persists")
	own._play(Feet.STONE[0], -9., 12., 1.)
	var muted := await _remote(4.)
	_check(muted.x < -75. and muted.y < -75., "Effects mute includes both routes")
	DirAccess.remove_absolute(controls.config_path)
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	session.leave()
	main.queue_free()
	await create_timer(.28).timeout
	print("B14 audio output failures ", failures)
	quit(failures)
