extends SceneTree
## Production arena, movement and audio routing. Exercise the same sources used by guests.
const A := InputFrame.Action
const Sound := preload("res://fx/motion_audio.gd")
const MAIN := preload("res://core/main.tscn")
var failures := 0
var session: PeerSession
var feet: Sound
var heard: Array[AudioStream] = []


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _ticks(count: int) -> void:
	heard.clear()
	for i in count:
		var voice := feet._next
		await physics_frame
		if voice != feet._next:
			heard.append(feet._steps[voice].stream)


func _place(where: Vector3) -> void:
	session.set_local_input(Vector2.ZERO, 0., 0.)
	var pawn := session.local_pawn
	var state := pawn.read_state()
	state.position = where
	state.velocity = Vector3.ZERO
	state.yaw = 0.
	pawn.apply_state(state)
	pawn.reset_physics_interpolation()
	await _ticks(12)


func _run() -> void:
	var main := MAIN.instantiate()
	root.add_child(main)
	main.set_physics_process(false)
	session = main.get_node("Session")
	if session.host(17357) != OK:
		quit(1)
		return
	session.set_lobby_kit(&"ibrahim")
	var avatar := session.local_pawn.get_node("VisualRoot/Avatar")
	feet = avatar.get_node("MotionAudio")
	_check(not feet.is_physics_processing(), "Silent in lobby")
	session.set_lobby_ready(true)
	session.request_start()
	await _place(Vector3(0,0,10))
	_check(session.local_pawn._state.ammo == 50 and not feet._on_wood(), "Starts on stone with 50 cells")
	session.set_local_input(Vector2.UP, 0., 0., 0, false, A.WALK)
	await _ticks(60)
	var walking := heard.size()
	_check(walking >= 2 and walking <= 3 and heard[0] in Sound.STONE and heard[0] != heard[1],
			"Different stone recordings while walking")
	session.set_local_input(Vector2.UP, 0., 0.)
	await _ticks(60)
	var running := heard.size()
	_check(running > walking and running <= 5 and heard[0] in Sound.RUN, "Run cadence")
	session.set_local_input(Vector2.UP, 0., 0., 0, false, A.SPRINT)
	await _ticks(42)
	_check(heard.size() >= 3 and heard[0] in Sound.SPRINT and feet._steps[0].bus == &"Own steps"
			and feet._steps[0].max_distance == 0., "Local sprint stays independent of camera distance")
	session.set_local_input(Vector2.UP,0.,0., A.SLIDE, false, A.SPRINT)
	await _ticks(9)
	_check(feet._sliding and feet._scrape.playing and heard.is_empty(), "Slide takes over from steps")
	session.set_local_input(Vector2.ZERO, 0., 0., A.JUMP)
	await _ticks(28)
	_check(not feet._sliding and not feet._scrape.playing and heard.size() == 1
			and heard[0] in Sound.JUMP, "Jump cuts slide without airborne steps")
	await _ticks(24)
	_check(heard.size() == 1 and heard[0] in Sound.LAND, "Single landing")
	await _ticks(18)
	_check(heard.is_empty(), "Standing still")
	await _place(Vector3(-14,0,23))
	session.set_local_input(Vector2.UP, 0., 0., 0, false, A.WALK)
	await _ticks(36)
	_check(feet._on_wood() and not heard.is_empty() and heard[0] in Sound.WOOD, "Wooden jetty uses its own material")
	session.set_local_input(Vector2.ZERO, 0., 0., A.DASH)
	await _ticks(8)
	_check(heard.is_empty(), "Blink has no footsteps")
	session.set_local_input(Vector2.ZERO, 0., 0., A.FIRE, false, 0, true)
	await _ticks(15)
	var effects = avatar._looks.effects
	_check(effects._stream.playing and effects._stream.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD,
			"Beam loop starts")
	var seated_x: float = avatar._looks._plug.position.x
	session.set_local_input(Vector2.ZERO, 0., 0., A.RELOAD)
	await _ticks(14)
	_check(not effects._stream.playing and feet._reload.playing and feet._reload.bus == &"Effects",
			"Reload silences beam and starts cartridge track")
	await _ticks(38)
	_check(seated_x - avatar._looks._plug.position.x > .13, "USB plug fully extended")
	await _ticks(28)
	_check(absf(avatar._looks._plug.position.x - seated_x) < .005, "USB plug back in after locking sound")
	await _ticks(13)
	_check(session.local_pawn._state.ammo == 50, "Full keyboard after 1.5 seconds")
	session.request_lobby()
	await _ticks(4)
	_check(not feet._live and not feet._reload.playing, "Lobby cuts trailing sounds")
	session.set_lobby_kit(&"weezly")
	session.set_lobby_ready(true)
	session.request_start()
	feet = session.local_pawn.get_node("VisualRoot/Avatar/MotionAudio")
	await _place(Vector3(0,0,10))
	for pace in [A.WALK, 0, A.SPRINT]:
		session.set_local_input(Vector2.UP, 0., 0., 0, false, pace)
		await _ticks(54)
		_check(heard.size() >= 2 and heard[0] != heard[1] and heard.all(
				func(clip): return clip in Sound.Bank.SNEAKERS), "Weezly has distinct sneaker steps at pace %d" % pace)
	_check(feet._steps[0].bus == &"Own steps" and feet._steps[0].max_distance == 0.
			and feet._steps[0].volume_db > -4., "Local sneakers use the footstep slider with a clear sprint level")
	session.local_pawn.get_node("VisualRoot/Avatar").set_cues_muted(true)
	await _ticks(12)
	_check(heard.is_empty() and not feet._live, "Weezly still respects mute")
	session.leave()
	main.queue_free()
	# Wait for the mixer to release the active crossfade after the scene exits.
	await create_timer(.25).timeout
	print("B13 motion audio failures ", failures, ", walk/run in 1 s ", walking, "/", running)
	quit(failures)
