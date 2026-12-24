extends SceneTree

const Preview := preload("res://tests/d/party_preview.tscn")
const Rules := preload("res://modes/round_rules.gd")

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var preview = Preview.instantiate()
	preview.get_node("Overlay/Shell").settings.config_path = ProjectSettings.globalize_path("res://../local/d3-test-settings.cfg")
	root.add_child(preview)
	preview.set_physics_process(false)
	var shell = preview.shell
	preview.get_node("%Count").value = 4
	shell.party_lobby.mode_requested.emit(&"hotspot")
	preview.get_node("%AutoReady").pressed.emit()
	shell.party_lobby.start_requested.emit()
	var rules: Rules = preview.rules
	check(rules.mode == Rules.HOTSPOT and rules.score_limit() == 35, "Hotspot starts through lobby")
	preview.step_match(3.0)
	check(rules.seconds_left == 120.0, "120-second regulation")
	preview._select_zone(1)
	preview.step_match(0.75)
	check(rules.scores == [0, 0], "Multiple friendly bodies do not accelerate progress")
	preview._select_zone(3)
	preview.step_match(3.0)
	check(rules.hotspot_contested_seconds == 3.0 and rules.scores == [0, 0], "Contested timer runs while points freeze")
	var sign: Label3D = preview.get_node("Arena/Hotspot/ObjectiveLabel")
	check(sign.language == "ar" and "صراع على الشبكة" in sign.text and "٣" in sign.text
			and sign.text in shell.get_node("%Players").text, "Arabic contested state and elapsed seconds")
	preview._select_zone(0)
	preview.step_match(2.0)
	check(rules.hotspot_mask == 0 and rules.hotspot_contested_seconds == 0 and rules.scores == [0, 0], "Empty zone freezes score and clears contested timer")
	preview._select_zone(1)
	preview.step_match(0.25)
	check(rules.scores == [1, 0], "Previously earned uncontested progress resumes")
	preview._select_zone(0)
	preview._add_ko(0, 1)
	preview.step_match(1.0)
	check(rules.scores == [1, 0] and rules.slot_kos[0] == 1 and not rules.alive[1], "KO affects stats and respawn, not capture score")
	preview.zone_slots.assign([1, 9])
	preview.step_match(0.5)
	check(rules.hotspot_mask == 0, "Eliminated and unknown slots do not capture")
	preview._select_zone(1)
	preview.step_match(50.0)
	check(rules.scores == [35, 0] and rules.team_wins == [1, 0], "Score clamps to 35 and awards round win")
	preview.step_match(12.0)
	check(rules.scores == [0, 0] and rules.hotspot_progress == [0.0, 0.0] and rules.hotspot_mask == 0, "Next round clears capture state")
	preview.step_match(3.0)
	preview._select_zone(1)
	preview.step_match(35.0)
	check(rules.set_winners == [0], "Two round wins clinch Hotspot")
	preview.step_match(2.0)
	shell.rematch_requested.emit()
	check(rules.team_wins == [0, 0] and rules.round_history.is_empty(), "Rematch clears the set")
	_check_sudden_death()

	var settings = shell.settings
	settings.set_captions(true)
	preview.get_node("%CaptionSample").pressed.emit()
	check(shell.caption.visible and shell.caption.text_direction == Control.TEXT_DIRECTION_AUTO
			and shell.caption.text == "Hotspot — الشبكة تحت السيطرة (Blue)", "Caption displays the mixed Arabic/English string in automatic direction")
	if DisplayServer.get_name() != "headless" and "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		check(image.save_png(ProjectSettings.globalize_path("res://../local/d3-caption.png")) == OK, "Capture rendered subtitle")
	settings.set_captions(false)
	check(not shell.caption.visible, "Disabling captions hides the active subtitle")
	settings.set_volume(0.0, &"Music")
	settings.set_volume(0.5, &"Voice")
	settings.set_volume(1.0, &"Effects")
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music"))
			and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Effects"))
			and is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Voice")), linear_to_db(0.5)), "Volume controls are independent")
	settings.set_sensitivity(0.004)
	settings.set_reduced_shake(true)
	settings.load_preferences()
	check(not settings.captions_enabled and settings.reduced_shake and is_equal_approx(settings.sensitivity, 0.004), "Settings round-trip")
	DirAccess.remove_absolute(settings.config_path)
	print("D3 Hotspot smoke: %d failures" % failures)
	quit(1 if failures else 0)


func _check_sudden_death() -> void:
	var rules := Rules.new()
	rules.configure(Rules.HOTSPOT, {0: 0, 1: 1})
	rules.start_match()
	var tick := 0
	for round_index in 3:
		rules.advance(tick + 1, 3.0)
		rules.advance(tick + 2, 120.0, [], [0, 1])
		rules.advance(tick + 3, 12.0)
		tick += 3
	rules.advance(tick + 1, 3.0)
	check(rules.sudden_death and rules.seconds_left == 30.0, "Three drawn rounds start sudden death")
	rules.advance(tick + 2, 2.0, [], [0, 1])
	rules.advance(tick + 3, 1.0, [], [1])
	check(rules.set_winners == [1], "First uncontested objective point wins sudden death")


func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
