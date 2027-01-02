extends SceneTree
## Production main scene, real lobby controls and keyboard routes. No public
## network, profile or display changes are needed for this check.

const MAIN := preload("res://core/main.tscn")
const Rules := preload("res://modes/round_rules.gd")
const Lobby := preload("res://modes/party_lobby.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280,720)
	var main := MAIN.instantiate()
	var shell = main.get_node("HUD/Shell")
	var settings = shell.settings
	settings.config_path = "user://match-ui-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	await process_frame
	_check(root.disable_3d, "Home skips the arena")
	var panel = shell.party_lobby
	var session: PeerSession = main.get_node("Session")
	if session.host(17541) != OK:
		push_error("Could not start local practice")
		quit(1)
		return
	_check(panel.visible and panel._start.disabled, "Ready gates Start")
	_check(root.disable_3d, "The picker skips the arena")
	_check(panel._picks.size() == 10 and panel._modes.size() == 3, "All current choices available")
	_check(panel._picks[&"ibrahim"].chosen and not panel._start.visible,
			"Only Ready Up appears before the lineup")
	_click(panel._arena_select)
	_check(panel._maps[Lobby.COLLEGE].is_visible_in_tree() and not panel._lighting[1].is_visible_in_tree(),
			"Show one expanded menu at a time")
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	_check(not panel._maps[Lobby.COLLEGE].is_visible_in_tree() and panel._arena_select.has_focus(),
			"Cancel returns to the compact arena selector")
	_click(panel._time_select)
	_check(panel._lighting[1].is_visible_in_tree(), "Time dropdown opens")
	_click(panel._lighting[1])
	_check(session.match_view.lobby.night and panel._open == null, "Time selection applies and closes")
	_click(panel._time_select)
	_click(panel._lighting[0])
	var controls := settings.get_node("ControlsAudio") as Panel
	var sliders := controls.find_children("*", "HSlider", true, false)
	_check(sliders.any(func(slider: HSlider): return slider.accessibility_name == "Effects volume")
			and not sliders.any(func(slider: HSlider): return slider.accessibility_name == "Voice volume"),
			"Effects remain adjustable without a dialogue slider")
	panel._nickname.text = "Faris"
	panel._nickname.text_submitted.emit("Faris")
	_check(session.match_view.lobby.players[0].name == "Faris", "Local room nickname")
	_check(not Lobby.name_error(session.match_view.lobby.players, 1, "FARIS").is_empty(), "Duplicate name refused")
	_check(Lobby.name_error({}, 0, "عمر").is_empty(), "Arabic name")
	_check(not Lobby.name_error({}, 0, "Two\nlines").is_empty(), "No control characters")
	panel._ready_pick.pressed.emit()
	_check(not panel._start.disabled, "Solo player can start")
	_check(panel._bench != null and panel._bench.actors.size() == 1 and not panel._selection.visible,
			"Ready up opens a live lineup")
	var inspect: Button = panel._bench.kit_buttons[0]
	_click(inspect)
	await process_frame
	_check(panel._preview._actor._looks.arms.size() == 8, "Living character, same router")
	panel._preview._back.pressed.emit()
	panel._preview._zoom.pressed.emit()
	_check(panel._preview._reverse and panel._preview._full, "Full body and router views")
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	_check(panel._preview == null and inspect.has_focus() and session.match_view.lobby.players[0].ready,
			"Esc restores focus on the lineup without unreadying")
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	_check(panel._selection.visible and panel._bench == null and not session.match_view.lobby.players[0].ready,
			"Esc returns to the picker and clears ready")
	panel._ready_pick.pressed.emit()
	var arena := main.get_node("Arena")
	var port_font: Font = panel._map_arabic.get_theme_font("font")
	_check(port_font == preload("res://maps/lettering/ArefRuqaa-Bold.ttf")
			and port_font == session.hotspot.get_node("ObjectiveLabel").font, "Port lettering")
	var sky := main.get_node("WorldEnvironment") as WorldEnvironment
	var bright := sky.environment
	panel._lighting[1].pressed.emit()
	_check(session.match_view.lobby.night and panel._start.disabled and arena.night, "Night resets Ready")
	_check(panel._bench == null and panel._selection.visible, "Changed host settings restore character selection")
	_check(sky.environment != bright and sky.environment.glow_enabled, "Private night sky and glow")
	panel._lighting[0].pressed.emit()
	_check(sky.environment == bright and not arena.night, "Day restores original light")
	var sun: DirectionalLight3D = main.get_node("DirectionalLight3D")
	var angle := sun.rotation
	_check(sun.shadow_enabled and sun.light_angular_distance > 0., "Soft directional shadows")
	_check(bright.tonemap_mode == Environment.TONE_MAPPER_ACES and bright.ssao_enabled
			and bright.volumetric_fog_enabled and bright.glow_enabled, "Port daytime lighting")
	panel._ready_pick.pressed.emit()
	session.set_lobby_arena(&"invalid")
	_check(session.arena == arena and session.match_view.can_start, "Unknown map refused without unreadying")
	panel._ready_pick.pressed.emit()
	_click(panel._arena_select)
	_click(panel._maps[Lobby.COLLEGE])
	var college := session.arena
	_check(panel._start.disabled and college != arena and not arena.is_inside_tree(), "Map resets Ready and removes old collision")
	_check(session.hotspot == college.get_node("Hotspot") and panel._map_arabic.text == "فقيه", "College capture and title")
	var college_font: Font = panel._map_arabic.get_theme_font("font")
	_check(college_font == preload("res://maps/lettering/tajawal/Tajawal-Bold.ttf")
			and college_font == session.hotspot.get_node("ObjectiveLabel").font, "Fakeeh lettering")
	_check(panel._map_name.get_theme_font("font") == panel._maps[Lobby.COLLEGE].get_theme_font("font")
			and panel._map_name.get_theme_font("font") != panel._maps[Lobby.PORT].get_theme_font("font"),
			"Distinct English titles on the map buttons and selected card")
	_check(session.local_pawn.position == college.get_node("Spawns/Team0/Start1").position, "Move host before Start")
	var inside := sky.environment
	_check(inside != bright and inside.ssao_enabled and inside.glow_enabled and inside.volumetric_fog_enabled
			and inside.tonemap_mode == Environment.TONE_MAPPER_ACES, "Indoor daytime lighting")
	panel._lighting[1].pressed.emit()
	_check(session.arena == college and college.night and panel._photo.texture == panel.COLLEGE_NIGHT
			and sky.environment.volumetric_fog_density > inside.volumetric_fog_density * 2., "Indoor night and denser fog")
	panel._maps[Lobby.PORT].pressed.emit()
	_check(panel._map_arabic.get_theme_font("font") == port_font and panel._map_arabic.text == "بور صعيد"
			and panel._map_name.get_theme_font("font") == panel._maps[Lobby.PORT].get_theme_font("font"),
			"Port type restored at night")
	_check(session.arena.night and panel._photo.texture == panel.NIGHT_MAP
			and sky.environment.volumetric_fog_density > bright.volumetric_fog_density * 2., "Preserve night across maps")
	panel._lighting[0].pressed.emit()
	_check(sky.environment == bright and sun.rotation.is_equal_approx(angle), "Port lighting fully restored")
	panel._maps[Lobby.COLLEGE].pressed.emit()
	_check(panel._photo.texture == panel.COLLEGE_DAY and not session.arena.night, "College daytime card")
	_click(panel._picks[&"omar"])
	_check(panel._picks[&"omar"].chosen, "Omer portrait selects through the artwork")
	_click(panel._ready_pick)
	_click(panel._bench.kit_buttons[0])
	await process_frame
	_check(panel._preview.kit == &"omar" and panel._preview._actor._looks._pieces.size() == 8,
			"Omer's turntable displays the full bucket")
	panel.render(session.match_view.lobby,0,true)
	_check(panel._preview != null, "Refreshing the lobby preserves an open kit")
	panel._preview.closed.emit()
	# The picker is hidden when ready. The host can unready, edit, and start again.
	_click(panel._ready_pick)
	_click(panel._mode_select)
	_click(panel._modes[&"left_on_read"])
	_check(panel._start.disabled and session.match_view.mode == &"left_on_read", "Mode clears ready")
	panel._picks[&"akeel"].pressed.emit()
	panel._ready_pick.pressed.emit()
	_click(panel._bench.kit_buttons[0])
	_check(panel._preview.kit == &"akeel" and panel._preview._full and panel._preview._actor._looks._fan.size() == 3,
			"Full Akeel preview carries his three credit cards")
	panel._preview.closed.emit()
	_click(panel._start)
	await physics_frame
	_check(shell.instruments.visible and not panel.visible, "Match HUD replaces the roster")
	_check(not root.disable_3d, "Practice restores the world")
	_check(session.local_pawn.position.distance_to(session.arena.get_node("Spawns/FFA/Start1").position)<.05, "College FFA")
	session.set_lobby_arena(Lobby.PORT)
	_check(session.match_view.lobby.arena_id == Lobby.COLLEGE, "No map changes while playing")
	_check(shell.instruments._local.kit == &"akeel", "Selected character on HUD")
	_check(shell.instruments._face.visible and shell.instruments._portrait.get_shader_parameter(&"square_portrait"), "Akeel portrait on HUD")
	_check(shell.instruments._hint_left > 0., "Entry controls visible on join")
	shell.instruments._process(4.6)
	session.set_local_input(Vector2.ZERO, 0., 0., InputFrame.Action.SKILL | InputFrame.Action.FIRE)
	for i in 10:
		await physics_frame
	var state: PawnState = shell.instruments._local
	_check(state.cooldowns.get(&"credit_limit", 0.) > 0. and state.cooldowns.get(&"skill", 0.) > 0., "Live guard and skill timer")
	_check(state.shield == 0. and state.ammo == 18, "Guard blocks fire without granting Cashback")
	for i in 115:
		await physics_frame
	session.set_local_input(Vector2.ZERO, 0., 0., InputFrame.Action.FIRE)
	for i in 15:
		await physics_frame
	_check(shell.instruments._local.ammo < 18, "Fire updates ammunition")
	_check(shell.instruments._hint_left == 0., "Stats and menu hint expired across HUD refreshes")
	session.set_local_input(Vector2.ZERO, 0., 0., InputFrame.Action.RELOAD)
	for i in 4:
		await physics_frame
	var arc = shell.instruments._aim._brush
	# The headless renderer does not draw the canvas. Feed the HUD's live state.
	shell.instruments._reticle()
	_check(arc.get_shader_parameter("shape") == shell.instruments._aim.Shape.CARDS, "Hero crosshair uses Akeel’s fan")
	_check(arc.get_shader_parameter("progress") >= 0. and arc.get_shader_parameter("progress") < 1.,
			"Reload drives the reticle arc")
	session.set_local_input(Vector2.ZERO, 0., 0.)
	var accents := {}
	for kit in GameContract.KIT_IDS:
		var ink: Color = shell.instruments.Style.accent(kit)
		accents[ink] = true
	_check(accents.size() == 10 and shell.instruments.Style.accent(&"omar") == Color("ff424d")
			and shell.instruments.Style.accent(&"ibrahim") == Color("40baff")
			and shell.instruments._accent == shell.instruments.Style.accent(state.kit), "Personal HUD colours")
	_key(KEY_TAB, true)
	_check(shell.party_scoreboard.visible and shell.party_scoreboard.rows[0].name == "Faris"
			and shell.party_scoreboard._personal == shell.instruments._accent, "Press Tab for personal stats")
	_key(KEY_TAB, false)
	_check(not shell.party_scoreboard.visible and not main._show_stats, "A quick tap never pins stats")
	_key(KEY_TAB, true)
	await create_timer(.28).timeout
	_check(shell.party_scoreboard.visible, "Hold Tab for stats")
	_key(KEY_TAB, false)
	_check(not shell.party_scoreboard.visible, "Releasing Tab closes stats immediately")
	_key(KEY_TAB, true)
	_key(KEY_ESCAPE, true)
	_key(KEY_TAB, false)
	_key(KEY_ESCAPE, false)
	_check(shell.menu.visible and shell._back.visible and not shell.party_scoreboard.visible
			and not main._show_stats, "Esc clears held stats and opens the practice menu")
	settings.show()
	settings.sight_options.select(2)
	settings.sight_options.item_selected.emit(2)
	settings.sight_size.value = 1.2
	var saved := ConfigFile.new()
	_check(shell.instruments.crosshair == 2 and is_equal_approx(shell.instruments.crosshair_size, 1.2)
			and saved.load(settings.config_path) == OK and saved.get_value("accessibility","crosshair") == 2
			and is_equal_approx(saved.get_value("accessibility","crosshair_size"),1.2), "Crosshair settings apply and persist")
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	_check(not settings.visible and shell.menu.visible, "Settings close into the menu")
	_check(not root.disable_3d, "Transparent overlays keep the world")
	shell._resume.pressed.emit()
	_check(not shell.menu.visible and main.reticle.visible, "Resume play")
	main._open_menu()
	shell._back.pressed.emit()
	_check(panel.visible and not shell.instruments.visible and not shell.menu.visible, "Return to lobby")
	_check(root.disable_3d, "Leaving practice pauses the world again")
	panel.leave_requested.emit()
	_check(shell.connect_panel.visible and not shell.party_scoreboard.visible, "Leave cleanly")
	_check(session.host(17541) == OK and session.match_view.lobby.arena_id == Lobby.PORT
			and sky.environment == bright, "A fresh room starts on Port Said day")
	main.set_physics_process(false)
	await _check_adham(panel, shell.instruments, session)
	session.leave()
	_check_lineup()
	# Stop the menu and arena players before giving the mixer time to release them.
	main.queue_free()
	await create_timer(.3).timeout
	print("Match UI smoke failures ", failures)
	quit(int(failures > 0))


func _check_adham(panel, hud, session: PeerSession) -> void:
	var pick = panel._picks[&"adham"]
	_check(pick._art is TextureRect and pick.code in pick.PORTRAITS, "Adham has lobby and scoreboard art")
	pick.pressed.emit()
	panel._ready_pick.pressed.emit()
	panel._bench.kit_buttons[0].pressed.emit()
	var preview = panel._preview
	_check(preview.kit == &"adham" and preview._full and preview._actor._looks._skewer.mesh != null,
			"Adham carries a real skewer in the full kit preview")
	preview.closed.emit()
	panel._start.pressed.emit()
	await physics_frame
	_check(hud._local.kit == &"adham" and hud._accent == Color("ff812b") and hud._face.visible
			and hud._face.texture == pick.PORTRAITS[&"adham"], "Adham portrait and tangerine HUD")
	session.set_local_input(Vector2.ZERO, 0., 0., 0, true)
	for i in 8:
		await physics_frame
	# Feed real charge to the reticle even when the driver skips canvas drawing.
	var brush = hud._aim._brush
	hud._reticle()
	_check(brush.get_shader_parameter("shape") == hud._aim.Shape.DOT
			and brush.get_shader_parameter("charge") > 0., "Custom Dot keeps the skewer charge meter")
	hud.crosshair = hud._aim.Style.HERO
	hud._reticle()
	_check(brush.get_shader_parameter("shape") == hud._aim.Shape.SKEWER
			and brush.get_shader_parameter("progress") < 0., "Skewer sight has no reload arc while charging")
	session.set_local_input(Vector2.ZERO, 0., 0.)
	for i in 13:
		await physics_frame
	hud._reticle()
	_check(brush.get_shader_parameter("charge") < 0. and hud._local.ammo == 5
			and hud._local.cooldowns.get(&"grill", 0.) == 1., "Release consumes one skewer and advances the grill")


func _check_lineup() -> void:
	var panel := preload("res://ui/party_lobby_view.gd").new()
	root.add_child(panel)
	var room := Lobby.new()
	for slot in GameContract.KIT_IDS.size():
		room.add_player(slot, "Player %d" % (slot + 1))
		room.pick(slot, GameContract.KIT_IDS[slot])
	room.set_ready(0,true)
	panel.size = Vector2(1280,720)
	panel.render(room.view(),0,true)
	var stage := panel._bench
	_check(stage.kit_buttons.size() == 10, "One kit control for each occupied slot")
	for slot in stage.kit_buttons:
		var button: Button = stage.kit_buttons[slot]
		_check(button.is_visible_in_tree() and button.get_global_rect().end.y < 615., "Kit fits under player")
		for other in stage.kit_buttons:
			if other > slot:
				_check(not button.get_global_rect().intersects(stage.kit_buttons[other].get_global_rect()),
						"Adjacent players have separate kit controls")
	panel.size = Vector2(2560,1440)
	_check(stage._scene.size.y >= 1080, "Ready surface follows the displayed lineup on resize")
	stage.kit_buttons[3].pressed.emit()
	_check(panel._preview.kit == &"omar", "View Kit uses the requested player")
	room.set_ready(2,true)
	panel.render(room.view(),0,true)
	_check(panel._preview != null, "Other readiness changes keep the preview open")
	room.remove_player(3)
	room.set_ready(0,true)
	panel.render(room.view(),0,true)
	_check(panel._preview == null and not stage.kit_buttons.has(3) and panel._is_ready,
			"Removed player closes the old preview without a local input")
	panel.queue_free()


func _key(code: Key, pressed: bool) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = pressed
	Input.parse_input_event(key)
	Input.flush_buffered_events()


func _click(button: Control) -> void:
	var center := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = center
	root.push_input(motion, true)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = center
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
