extends SceneTree
## Real-time mixer check. Run with --headless, without --fixed-fps.
const Director := preload("res://audio/audio_manager.gd")
const Bank := Director.Bank
const Mix := Director.Mix
const Phase := Director.Phase
const Settings := preload("res://ui/accessibility_panel.gd")
var failures := 0
var samples := {}
var director := Director.new()
var stage := Node3D.new()
var ear := AudioListener3D.new()


func _initialize() -> void:
	Engine.max_fps = 120
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1


func _check_bank(clips: Array, loops := false) -> void:
	for clip: AudioStreamWAV in clips:
		var path := clip.resource_path
		_check(path.begins_with("res://assets/audio/") and not samples.has(path), "Unique " + path)
		_check(not path.contains("/voice/"), "No character dialogue in the sound bank")
		samples[path] = true
		_check(clip.stereo and clip.mix_rate == 48000 and clip.format == AudioStreamWAV.FORMAT_16_BITS,
				"48 kHz stereo PCM " + path)
		var loop := loops or clip == Bank.SFX[&"beam"]
		_check(clip.get_length() > .02 and clip.loop_mode == (
				AudioStreamWAV.LOOP_FORWARD if loop else AudioStreamWAV.LOOP_DISABLED), "Import " + path)
		if loop:
			# The WAV importer resolves -1 to the last zero-based frame index.
			_check(clip.loop_begin == 0 and clip.loop_end == roundi(clip.get_length() * clip.mix_rate) - 1,
					"Full sample range " + path)


func _check_files(folder: String) -> void:
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".wav"):
			_check(samples.has(folder.path_join(file)), "Missing preload " + file)
	for child in DirAccess.get_directories_at(folder):
		_check_files(folder.path_join(child))


func _settings() -> void:
	var settings := Settings.new()
	settings.config_path = "user://audio-check-%d.cfg" % OS.get_process_id()
	var old_config := ConfigFile.new()
	old_config.set_value("volume", "Voice", 1.)
	old_config.set_value("volume", "Effects", .63)
	_check(old_config.save(settings.config_path) == OK, "Create legacy audio settings")
	root.add_child(settings)
	_check(AudioServer.get_bus_index(&"Voice") == -1 and not settings.volume.has(&"Voice")
			and is_equal_approx(settings.volume[&"Effects"], .63), "Legacy voice setting leaves effects intact")
	for bus in Settings.AUDIO_BUSES:
		settings.set_volume(1., bus)
	settings.set_volume(.38, &"Ambience")
	settings.set_volume(0., &"Music")
	settings.load_preferences()
	var index := AudioServer.get_bus_index(&"Ambience")
	_check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(index)), .38)
			and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music"))
			and not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Effects")),
			"Ambience preference persists independently of music and effects")
	settings.set_volume(1., &"Music")
	settings.set_volume(1., &"Ambience")
	DirAccess.remove_absolute(settings.config_path)
	settings.queue_free()


func _transitions() -> void:
	var local := PawnState.new()
	local.team = 0
	local.slot = 0
	var view := {"lobby": {"players": {0: {}}, "arena_id": &"port_said", "night": false},
			"phase": Phase.LOBBY, "seconds": 3., "mode": &"hotspot",
			"practice": false, "scores": [0, 0], "sudden_death": false, "objective": Vector2.ZERO,
			"winner": 0, "repick": true, "history": [], "set_winners": [0]}
	_check(director.music._current == Bank.MUSIC.menu, "Menu music")
	director.present(view, local)
	_check(director.music._current == Bank.MUSIC.lobby and not director.ambience._current, "Lobby")
	view.phase = Phase.COUNTDOWN
	director.present(view, local)
	_check(director.ambience._current == Bank.AMBIENCE.port_day, "Port day")
	var port := preload("res://maps/port_noor.tscn").instantiate()
	root.add_child(port)
	for sample in [[Vector3.ZERO, &"souk"], [Vector3(15, 5.4, -35), &"citadel"],
			[Vector3(0, 0, -27), &"arcade"], [Vector3(21.8, 0, -10.04), &"arcade"]]:
		local.position = sample[0]
		director.present(view, local, port)
		_check(director.detail._current == Bank.AMBIENCE[sample[1]], "Port zone " + str(sample))
	local.position = Vector3(12., 0., 35.)
	director.present(view, local, port)
	_check(not director.detail._current and director._quay.playing and director._quay.global_position.x == 12.,
			"Quay follows the nearest point on the waterfront")
	port.queue_free()
	view.lobby.night = true
	director.present(view, local)
	_check(director.ambience._current == Bank.AMBIENCE.port_night, "Port night")
	view.phase = Phase.LIVE
	view.seconds = 60.
	director.present(view, local)
	_check(director.music._current == Bank.MUSIC.match, "Live match")
	_check(director._next_allowed.has(&"join") and director._next_allowed.has(&"countdown")
			and director._next_allowed.has(&"go"), "Join, countdown, round start")
	var fade := director.music._fade
	for i in 10:
		director.present(view, local)
	_check(fade == director.music._fade, "Snapshots do not restart a loop")
	await create_timer(.76).timeout
	local.ammo = 0
	director.controls(local, InputFrame.Action.FIRE | InputFrame.Action.SHOULDER, true)
	_check(director._next_allowed.has(&"aim") and director._next_allowed.has(&"dry")
			and director._next_allowed.has(&"shoulder"), "Aim, empty trigger and shoulder")
	view.seconds = 10.
	view.scores[0] += 1
	for state in [1, 2, 0]:
		view.objective = Vector2(state, 0)
		director.present(view, local)
	_check(director._next_allowed.has(&"clock") and director._next_allowed.has(&"score")
			and director._next_allowed.has(&"zone_own") and director._next_allowed.has(&"zone_enemy")
			and director._next_allowed.has(&"zone_open"), "Clock, point and objective changes")
	await create_timer(.8).timeout
	view.sudden_death = true
	view.objective = Vector2(3, .1)
	local.hp = 19.
	director.present(view, local)
	_check(director.music._current == Bank.MUSIC.overtime and director._next_allowed.has(&"zone_contest")
			and director._next_allowed.has(&"danger"), "Sudden death, contest and low health")
	local.hp = 0.
	director.present(view, local)
	local.hp = 100.
	director.present(view, local)
	_check(director._next_allowed.has(&"down") and director._next_allowed.has(&"respawn"), "KO and respawn")
	await create_timer(.8).timeout
	local.shield = 20.
	local.cooldowns[&"skill"] = 1.
	local.cooldowns[&"pinged"] = 1.
	local.cooldowns[&"hot"] = 1.
	director.present(view, local)
	var mark_time: int = director._next_allowed.get(&"marked", -1)
	local.shield = 0.
	local.cooldowns[&"skill"] = 0.
	local.cooldowns[&"hot"] = 0.
	local.cooldowns[&"battery"] = 100.
	director.present(view, local)
	_check(mark_time > 0 and director._next_allowed.has(&"ready_skill") and director._next_allowed.has(&"ready_ult")
			and director._next_allowed.has(&"shield_end") and director._next_allowed.has(&"ability_end"),
			"Skill, ultimate, mark, shield and timed buff alerts")
	await create_timer(.9).timeout
	director.present(view, local)
	_check(director._next_allowed.get(&"marked", -1) == mark_time, "Ongoing status stays quiet after cooldown")
	view.lobby.arena_id = &"fakeeh"
	for sample in [[0., &"atrium_night"], [-14., &"library"], [-12., &"library"], [14., &"simulation"]]:
		local.position.z = sample[0]
		director.present(view, local)
		_check(director.ambience._current == Bank.AMBIENCE[sample[1]], "Wing transition " + str(sample))
	view.lobby.night = false
	local.position.z = 0.
	director.present(view, local)
	_check(director.ambience._current == Bank.AMBIENCE.atrium, "Day atrium")
	view.phase = Phase.ROUND_END
	director.present(view, local)
	_check(director.music._current == Bank.MUSIC.lobby, "Repick")
	_check(director._next_allowed.has(&"win_round"), "Winner uses the team at round end")
	view.phase = Phase.SET_END
	view.repick = false
	director.present(view, local)
	_check(director.music._current == Bank.MUSIC.results, "Results")
	director._result(view, local, 1)
	director._result(view, local, -1)
	_check(director._next_allowed.has(&"lose_round") and director._next_allowed.has(&"draw"), "Loss and draw")
	view.phase = Phase.LIVE
	view.practice = true
	view.sudden_death = false
	director.present(view, local)
	_check(director.music._current == Bank.MUSIC.practice, "Practice")
	await create_timer(.8).timeout
	_check(not director._quay.playing, "No shoreline after arena change")
	for pair in [director.ambience, director.music]:
		var playing := 0
		for player: AudioStreamPlayer in pair._voices:
			if player.playing:
				playing += 1
		_check(playing == 1, "Only current loop after repeated transitions")


func _stress() -> void:
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 2.
	AudioServer.add_bus_effect(0, capture)
	var pitches := {}
	var levels := {}
	var count := 0
	for i in 100:
		var clip: AudioStream = Bank.SFX[[&"foam1", &"foam2", &"foam3", &"impact", &"shove"][i % 5]]
		var player := Mix.one_shot(stage, clip, Vector3.FORWARD, -5., i % 2 == 0)
		if player:
			count += 1
			_check(player.pitch_scale >= .92999 and player.pitch_scale <= 1.07001, "Pitch bounds")
			_check(player.volume_db >= -5.851 and player.volume_db <= -4.349, "Gain bounds")
			pitches[player.pitch_scale] = true
			levels[player.volume_db] = true
		director.play(&"ui_press")
	var presses := 0
	for player in director._pool:
		if player.playing and player.stream == Bank.SFX.ui_press:
			presses += 1
	_check(presses == 1, "One UI press under repeated input")
	_check(count == Mix.MAX_LOCAL + Mix.MAX_WORLD and pitches.size() > 1 and levels.size() > 1,
			"Spatial voice budgets and variation")
	await create_timer(.7).timeout
	var peak := 0.
	var frames := capture.get_buffer(capture.get_frames_available())
	for frame in frames:
		peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	print("100 simultaneous requests: ", count, " voices, peak ", snappedf(linear_to_db(peak), .01), " dBFS")
	_check(peak > .03 and peak < .9 and capture.get_discarded_frames() == 0, "Unclipped output after limiter")
	_check(stage.get_child_count() == 1, "All one-shots reclaimed")
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)


func _run() -> void:
	_check_bank(Bank.MUSIC.values(), true)
	_check_bank(Bank.AMBIENCE.values(), true)
	_check_bank(Bank.SFX.values())
	for bank in [Bank.SNEAKERS, Bank.STONE, Bank.RUN, Bank.SPRINT, Bank.WOOD, Bank.TILE, Bank.SLIDE, Bank.JUMP, Bank.LAND, Bank.DECK_LAND]:
		_check_bank(bank)
	_check_files("res://assets/audio")
	_settings()
	root.add_child(stage)
	stage.add_child(ear)
	ear.make_current()
	root.add_child(director)
	await _transitions()
	await _stress()
	director.offline()
	await create_timer(.65).timeout
	for player in director.ambience._voices:
		_check(not player.playing, "No room audio after leaving")
	stage.queue_free()
	director.queue_free()
	await create_timer(.25).timeout
	print("Audio bank: ", samples.size(), " files, ", failures, " failures")
	quit(1 if failures else 0)
