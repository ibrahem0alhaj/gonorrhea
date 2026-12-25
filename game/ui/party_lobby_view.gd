extends Control
## One snapshot for each seat. Controls only send requests. The host owns the lineup.

signal name_requested(value: String)
signal arena_requested(id: StringName)
signal night_requested(value: bool)
signal mode_requested(mode: StringName)
signal pick_requested(slot: int, kit: StringName)
signal ready_requested(slot: int, ready: bool)
signal uneven_requested(confirmed: bool)
signal rotation_requested(slot: int, consent: bool)
signal swap_requested(slot: int, other_slot: int)
signal start_requested
signal leave_requested
signal settings_requested

const Lobby := preload("res://modes/party_lobby.gd")
const UI := preload("res://ui/match_theme.gd")
const Symbol := preload("res://ui/symbols.gd")
const Info := preload("res://ui/roster.gd")
const HeroPreview := preload("res://ui/ibrahim_preview.gd")
const Pick := preload("res://ui/lobby_pick.gd")
const MAP := preload("res://ui/port_noor.jpg")
const NIGHT_MAP := preload("res://ui/port_night.jpg")
const COLLEGE_DAY := preload("res://ui/college_day.jpg")
const COLLEGE_NIGHT := preload("res://ui/college_night.jpg")
const PORT_FONT := preload("res://maps/lettering/ArefRuqaa-Bold.ttf")
const COLLEGE_FONT := preload("res://maps/lettering/tajawal/Tajawal-Bold.ttf")

var _stage := Control.new()
var _identity := Control.new()
var _nickname := LineEdit.new()
var _save: Button
var _players: Dictionary = {}
var _current_name := ""
var _title: Label
var _count: Label
var _prompt: Label
var _feedback: Label
var _ready_pick: Button
var _start: Button
var _swap := OptionButton.new()
var _uneven := CheckBox.new()
var _rotation := CheckBox.new()
var _settings: Button
var _character: Label
var _ability: Label
var _tip: Label
var _picked: StringName
var _photo := TextureRect.new()
var _maps: Dictionary[StringName, Button] = {}
var _map_arabic: Label
var _map_name: Label
var _lighting: Array[Button] = []
var _portrait := TextureRect.new()
var _inspect: Button
var _preview: Control
var _second: Label
var _cooldown: Label
var _permission: Label
var _progress: Label
var _team: Label
var _lineup: Array[Panel] = []
var _cells: Array[Label] = []
var _modes: Dictionary[StringName, Pick] = {}
var _picks: Dictionary[StringName, Pick] = {}
var _slot := -1
var _is_ready := false


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	_stage.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_stage)
	resized.connect(_layout)
	_layout()
	var mark := UI.panel(_stage, Rect2(41,23,49,45), UI.GOLD, Color.TRANSPARENT, 8)
	Symbol.add(mark, &"party", Vector2(24,23), 33, UI.INK)
	_title = UI.label(_stage, Rect2(103,10,802,64), "Party lobby", 45, UI.PAPER, true)
	_title.uppercase = true
	_team = UI.label(_stage, Rect2(389,25,220,41), "", 18, UI.AQUA, true)
	_settings = UI.button(_stage, Rect2(992,25,125,41), "SETTINGS")
	_settings.pressed.connect(settings_requested.emit)
	var leave := UI.button(_stage, Rect2(1130,25,110,41), "LEAVE")
	leave.pressed.connect(leave_requested.emit)
	_build_name()
	_build_roster()
	_build_match()
	_build_characters()
	_build_actions()
	visibility_changed.connect(func():
		if not visible:
			_close_preview()
			_current_name = "")


func _layout() -> void:
	UI.fit(_stage, size)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UI.INK)
	var scale_x := _stage.scale.x
	for i in 3:
		var x := size.x * .56 + (i * 44 - 115) * scale_x
		var end := Vector2(x - size.y * .57, size.y)
		draw_line(Vector2(x,0), end, Color("#201936"), (110 if i == 0 else 25) * scale_x)
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x * .57,0),
			Vector2(maxf(size.x * .04, size.x * .57 - size.y * .66), size.y), Vector2(0,size.y)]), Color("#1e1837"))
	for i in 25:
		for j in 13:
			var radius := (1. - (i + j) / 39.) * scale_x * 2.9
			draw_circle(Vector2(size.x - (i * 11 + 5 * (j % 2)) * scale_x, j * 11 * scale_x),
					radius, Color("#41305b"))
	draw_rect(Rect2(0, 0, size.x, 4 * scale_x), UI.GOLD)


func _build_name() -> void:
	UI.place(_stage, _identity, Rect2(630,25,338,41))
	UI.label(_identity, Rect2(0,0,88,41), "Your name", 17, UI.DIM)
	_nickname.max_length = 12
	_nickname.select_all_on_focus = true
	_nickname.accessibility_name = "Your room nickname"
	_nickname.tooltip_text = "Optional nickname for this room only"
	_nickname.add_theme_font_override("font", UI.BODY)
	_nickname.add_theme_font_size_override("font_size", 18)
	for state in ["normal", "focus"]:
		var style := UI.surface(UI.PANEL, UI.AQUA if state == "focus" else UI.EDGE, 7)
		style.content_margin_left = 11
		style.content_margin_right = 8
		_nickname.add_theme_stylebox_override(state, style)
	UI.place(_identity, _nickname, Rect2(84,0,166,41))
	_save = UI.button(_identity, Rect2(259,0,79,41), "SAVE", UI.CARD, 17)
	_save.pressed.connect(_submit_name)
	_nickname.text_changed.connect(func(value: String):
		_save.disabled = value.strip_edges() == _current_name
		show_feedback(""))
	_nickname.text_submitted.connect(func(_text: String): _submit_name())


func _submit_name() -> void:
	var value := _nickname.text.strip_edges()
	var error := Lobby.name_error(_players, _slot, value)
	if error:
		show_feedback(error)
		return
	_nickname.release_focus()
	if value != _current_name:
		name_requested.emit(value)


func _build_roster() -> void:
	var panel := UI.panel(_stage, Rect2(40,90,352,512), UI.PANEL)
	UI.label(panel, Rect2(18,4,190,45), "PLAYERS", 24, UI.PAPER, true)
	_count = UI.label(panel, Rect2(245,4,88,45), "", 20, UI.AQUA, true, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in GameContract.MAX_PLAYERS:
		var row := UI.panel(panel, Rect2(11,50 + i * 45,330,41), UI.CARD, Color.TRANSPARENT, 6)
		_lineup.append(row)
		_cells.append(UI.label(row, Rect2(4,0,33,39), "%02d" % (i + 1), 16, UI.DIM, true, HORIZONTAL_ALIGNMENT_CENTER))
		_cells.append(UI.label(row, Rect2(40,0,95,39), "", 17))
		_cells.append(UI.label(row, Rect2(114,0,40,39), "", 13, UI.AQUA, true))
		_cells.append(UI.label(row, Rect2(150,0,95,39), "", 16, UI.DIM))
		_cells.append(UI.label(row, Rect2(232,0,86,39), "", 15, UI.AQUA, true, HORIZONTAL_ALIGNMENT_RIGHT))
		if i == 0:
			Symbol.add(row, &"host", Vector2(20,19), 20, UI.GOLD)
		UI.panel(row, Rect2(0,6,3,27), UI.BLUE, Color.TRANSPARENT, 2).name = "Team"
	UI.style_option(_swap)
	_swap.accessibility_name = "Swap sides with another player"
	_swap.item_selected.connect(func(index: int): swap_requested.emit(_slot, _swap.get_item_id(index)))
	UI.place(panel, _swap, Rect2(12,461,328,37))
	_uneven.text = "Allow uneven"
	_rotation.text = "Rotate extra"
	_rotation.tooltip_text = "The extra player rotates each round if everyone agrees."
	for option in [_uneven, _rotation]:
		option.add_theme_font_override("font", UI.BODY)
		option.add_theme_font_size_override("font_size", 16)
		option.add_theme_color_override("checkbox_checked_color", UI.AQUA)
		option.add_theme_color_override("checkbox_unchecked_color", UI.DIM)
		option.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		UI.place(panel, option, Rect2(13 if option == _uneven else 178,461,162,37))
	_uneven.toggled.connect(func(value: bool): uneven_requested.emit(value))
	_rotation.toggled.connect(func(value: bool): rotation_requested.emit(_slot, value))


func _build_match() -> void:
	var frame := UI.panel(_stage, Rect2(414,90,408,183), UI.INK, UI.EDGE, 10)
	frame.clip_children = CLIP_CHILDREN_AND_DRAW
	var photo := _photo
	photo.texture = MAP
	photo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	photo.mouse_filter = MOUSE_FILTER_IGNORE
	UI.place(frame, photo, Rect2(0,0,408,183))
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color("#120f2700"), Color("#110d27f2")])
	fade.fill_from = Vector2(.5,.39)
	fade.fill_to = Vector2(.5,1)
	var shade := TextureRect.new()
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	shade.texture = fade
	UI.place(frame, shade, Rect2(0,0,408,183))
	for id: StringName in [Lobby.PORT, Lobby.COLLEGE]:
		var port := id == Lobby.PORT
		var rect := Rect2(12,10,100,35) if port else Rect2(118,10,92,35)
		var map_button := UI.button(frame, rect, "PORT SAID" if port else "FAKEEH", UI.INK, 18)
		map_button.add_theme_font_override("font", UI.TITLE if port else UI.BODY)
		map_button.pressed.connect(arena_requested.emit.bind(id))
		_maps[id] = map_button
	_map_arabic = UI.label(frame, Rect2(17,83,176,50), "", 30, Color("ffe29a"))
	_map_arabic.language = "ar"
	_map_arabic.text_direction = Control.TEXT_DIRECTION_RTL
	_map_arabic.add_theme_constant_override("outline_size", 4)
	_map_arabic.add_theme_color_override("font_outline_color", Color("17122cb3"))
	_map_name = UI.label(frame, Rect2(15,117,185,56), "", 40, UI.PAPER, true)
	for i in 2:
		var option := UI.button(frame, Rect2(206+i*95,129,90,39), "     DAY" if i == 0 else "     NIGHT", UI.INK, 17)
		option.accessibility_name = "Day" if i == 0 else "Night"
		option.pressed.connect(night_requested.emit.bind(i == 1))
		Symbol.add(option, &"sun" if i == 0 else &"moon", Vector2(19,19), 18, UI.GOLD)
		_lighting.append(option)
	UI.label(_stage, Rect2(844,85,160,36), "GAME MODE", 24, UI.PAPER, true)
	_permission = UI.label(_stage, Rect2(1016,85,220,36), "", 16, UI.DIM, false, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in GameContract.MODE_IDS.size():
		var id := GameContract.MODE_IDS[i]
		var choice := Pick.new()
		choice.code = id
		choice.is_mode = true
		_modes[id] = choice
		choice.pressed.connect(_choose_mode.bind(id))
		UI.place(_stage, choice, Rect2(844,126 + i * 51,396,45))


func _show_choice(option: Button, active: bool, locked: bool, hint: String) -> void:
	option.disabled = locked or active
	option.tooltip_text = hint if locked else ""
	option.add_theme_stylebox_override("disabled", UI.surface(Color("#28274a"), UI.GOLD if active else UI.EDGE, 7, 2))
	option.add_theme_color_override("font_disabled_color", UI.GOLD if active else UI.DIM)


func _choose_mode(id: StringName) -> void:
	if not _modes[id].chosen:
		mode_requested.emit(id)


func _build_characters() -> void:
	UI.label(_stage, Rect2(415,285,355,45), "CHOOSE A CHARACTER", 26, UI.PAPER, true)
	_character = UI.label(_stage, Rect2(781,287,455,42), "", 17, UI.DIM, false, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in GameContract.KIT_IDS.size():
		var id := GameContract.KIT_IDS[i]
		var card := Pick.new()
		card.code = id
		_picks[id] = card
		card.pressed.connect(_choose_kit.bind(id))
		UI.place(_stage, card, Rect2(414 + (i % 5) * 167,337 + floori(i / 5.) * 80,158,71))
	var detail := UI.panel(_stage, Rect2(414,502,826,100), UI.PANEL, UI.EDGE)
	var emblem := UI.panel(detail, Rect2(16,16,68,68), UI.INK, UI.LIGHT, 10)
	Symbol.add(emblem, &"skill", Vector2(34,29), 34, UI.AQUA)
	UI.label(emblem, Rect2(0,42,68,23), "E", 17, UI.PAPER, true, HORIZONTAL_ALIGNMENT_CENTER)
	_portrait.texture = Pick.FACE
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(detail,_portrait,Rect2(10,10,80,80))
	_second = UI.label(detail, Rect2(102,65,542,29), "", 16, UI.AQUA)
	_inspect = UI.button(detail, Rect2(665,50,141,36), "VIEW KIT", UI.CARD, 17)
	_inspect.pressed.connect(_open_preview)
	_ability = UI.label(detail, Rect2(102,10,555,41), "", 27, UI.PAPER, true)
	_tip = UI.label(detail, Rect2(102,48,700,39), "", 18, UI.DIM)
	Symbol.add(detail, &"time", Vector2(685,31), 18, UI.AQUA)
	_cooldown = UI.label(detail, Rect2(702,11,120,39), "", 17, UI.AQUA)


func _open_preview() -> void:
	if is_instance_valid(_preview) or not _inspect.visible:
		return
	_stage.focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED
	var viewer := HeroPreview.new()
	viewer.kit = _picked
	_preview = viewer
	viewer.closed.connect(_close_preview)
	add_child(viewer)
	viewer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _close_preview() -> void:
	if not is_instance_valid(_preview):
		return
	_preview.hide()
	_preview.queue_free()
	_preview = null
	_stage.focus_behavior_recursive = FOCUS_BEHAVIOR_INHERITED
	if is_visible_in_tree() and _inspect.visible:
		_inspect.grab_focus()


func _choose_kit(code: StringName) -> void:
	if not _picks[code].chosen:
		pick_requested.emit(_slot, code)


func _build_actions() -> void:
	UI.panel(_stage, Rect2(40,620,1200,2), UI.EDGE, Color.TRANSPARENT, 0)
	_progress = UI.label(_stage, Rect2(42,631,301,36), "", 22, UI.AQUA, true)
	_prompt = UI.label(_stage, Rect2(42,660,660,36), "", 17, UI.DIM)
	_feedback = UI.label(_stage, Rect2(42,660,660,36), "", 17, UI.GOLD)
	_ready_pick = UI.button(_stage, Rect2(754,637,211,57), "READY UP", UI.AQUA, 24)
	_ready_pick.pressed.connect(func(): ready_requested.emit(_slot, not _is_ready))
	_start = UI.button(_stage, Rect2(981,637,259,57), "Start game", UI.GOLD, 25)
	_start.pressed.connect(start_requested.emit)


func render(view: Dictionary, local_slot: int, is_host: bool, repick_title := "") -> void:
	var players: Dictionary = view.players
	_slot = local_slot
	_players = players
	var local: Dictionary = players.get(_slot, {})
	var repicking := not repick_title.is_empty()
	_identity.visible = not repicking
	var nickname: String = local.get("name", "")
	if nickname != _current_name or not is_visible_in_tree():
		_nickname.text = nickname
		_current_name = nickname
	_save.disabled = _nickname.text.strip_edges() == _current_name
	_title.text = repick_title if repicking else ("Solo practice" if players.size() == 1 else "Party lobby")
	_title.add_theme_font_size_override("font_size", 33 if repicking else 45)
	_team.visible = players.size() > 1 and not repicking
	var side: int = local.get("team", -1)
	_team.text = "FREE-FOR-ALL" if side < 0 else "BLUE TEAM" if side == 0 else "ORANGE TEAM"
	_team.add_theme_color_override("font_color", UI.team_color(side))
	var mode: Array = Info.MODES[view.mode]
	_permission.text = ("First to " + mode[2]) if is_host else "Host chooses"
	var night: bool = view.get("night", false)
	var arena: StringName = view.get("arena_id", Lobby.PORT)
	var college := arena == Lobby.COLLEGE
	_photo.texture = (COLLEGE_NIGHT if night else COLLEGE_DAY) if college else (NIGHT_MAP if night else MAP)
	var lettering := COLLEGE_FONT if college else PORT_FONT
	if _map_arabic.get_theme_font("font") != lettering:
		_map_arabic.add_theme_font_override("font", lettering)
		_map_arabic.add_theme_font_size_override("font_size", 36 if college else 30)
		_map_name.add_theme_font_override("font", UI.BODY if college else UI.TITLE)
	_map_name.text = "FAKEEH" if college else "PORT SAID"
	_map_arabic.text = "فقيه" if college else "بور صعيد"
	for id in _maps:
		_show_choice(_maps[id], id == arena, not is_host or repicking, "Host chooses the map in the lobby")
	for i in 2:
		_show_choice(_lighting[i], night == (i == 1), not is_host or repicking, "Host chooses the time of day in the lobby")
	for id in _modes:
		_modes[id].refresh(id == view.mode, not is_host or repicking)
	_render_options(view, local, is_host, repicking)
	var count_ready := _render_players(players, local_slot, repicking)
	_render_picks(players, local)
	var ready: bool = local.get("ready", false)
	_ready_pick.visible = not repicking
	_ready_pick.position.x = 754 if is_host else 1029
	_ready_pick.disabled = local.get("kit", &"") == &""
	_is_ready = ready
	_ready_pick.text = "UNREADY" if ready else "READY UP"
	_start.text = "START PRACTICE" if players.size() == 1 else "START GAME"
	_start.visible = is_host and not repicking
	_start.disabled = not view.can_start
	show_feedback("")
	_progress.text = "%d / %d READY" % [count_ready, players.size()]
	if repicking:
		_progress.text = "BETWEEN ROUNDS"
		_prompt.text = "Keep your pick or choose another character before the countdown ends."
	elif view.needs_confirmation and not view.uneven_confirmed:
		_prompt.text = "Confirm uneven teams to start." if is_host else "Waiting for the host to confirm uneven teams."
	elif not ready:
		_prompt.text = "Ready up when you’re happy with your pick."
	elif not view.can_start:
		_prompt.text = "Waiting for the other players to ready up."
	else:
		_prompt.text = "Everyone is ready." if is_host else "Waiting for the host to start."
	if not get_viewport().gui_get_focus_owner() and is_visible_in_tree() and focus_behavior_recursive != FOCUS_BEHAVIOR_DISABLED:
		if not _start.disabled and _start.visible:
			_start.grab_focus()
		elif _picks.has(local.get("kit", &"")):
			_picks[local.kit].grab_focus()


func _render_options(view: Dictionary, local: Dictionary, is_host: bool, repicking: bool) -> void:
	_uneven.visible = is_host and view.needs_confirmation and not repicking
	_uneven.set_pressed_no_signal(view.uneven_confirmed)
	_rotation.visible = view.needs_confirmation and not local.is_empty() and not repicking
	_rotation.set_pressed_no_signal(local.get("rotate", false))
	_swap.clear()
	_swap.add_item("Swap sides with…")
	_swap.set_item_disabled(0, true)
	if view.mode != &"left_on_read" and not local.is_empty() and not repicking:
		for slot in view.players:
			var other: Dictionary = view.players[slot]
			if other.team != local.team:
				_swap.add_item(other.name, slot)
	_swap.select(0)
	_swap.visible = _swap.item_count > 1
	_swap.position.y = 420 if _rotation.visible else 461


func _render_players(players: Dictionary, local_slot: int, repicking: bool) -> int:
	_count.text = "%d / %d" % [players.size(), GameContract.MAX_PLAYERS]
	var ready := 0
	var pitch := 37 if _rotation.visible else 41 if _swap.visible else 45
	for slot in GameContract.MAX_PLAYERS:
		var row := _lineup[slot]
		var player: Dictionary = players.get(slot, {})
		var empty := player.is_empty()
		var you := slot == local_slot
		row.mouse_filter = MOUSE_FILTER_PASS
		row.position.y = 50 + slot * pitch
		row.size.y = pitch - 4
		var team: int = player.get("team", -1) if players.size() > 1 else -1
		var accent := UI.team_color(team)
		var bg := Color("#1f1a39") if empty else Color("#37325a") if you else UI.CARD
		row.add_theme_stylebox_override("panel", UI.surface(bg, UI.AQUA if you else Color.TRANSPARENT, 6))
		row.get_node("Team").visible = not empty and team >= 0
		row.get_node("Team").add_theme_stylebox_override("panel", UI.surface(accent, Color.TRANSPARENT, 2))
		row.get_node("Team").size.y = row.size.y - 12
		var state := ""
		if not empty:
			if player.ready:
				ready += 1
			state = "READY" if player.ready else "PICKING"
			if repicking:
				state = "REPICK"
		var content := ["" if slot == 0 else "%02d" % (slot + 1), player.get("name", "Open slot"),
			"YOU" if you else "", Info.name_for(player.get("kit", &"")), state]
		var colors := [accent, UI.PAPER, UI.AQUA, UI.DIM, UI.AQUA if state == "READY" else UI.GOLD]
		for col in 5:
			var cell := _cells[slot * 5 + col]
			cell.text = UI.short_name(content[col], 70 if you else 100, 17) if col == 1 else content[col]
			cell.size.y = row.size.y
			cell.add_theme_color_override("font_color", Color("#867da7") if empty else colors[col])
		row.tooltip_text = "" if empty else player.name + " · " + ("Host · " if slot == 0 else "") + (
			"Blue team" if team == 0 else "Orange team" if team == 1 else "Free-for-all" if players.size() > 1 else "Solo practice")
	return ready


func _render_picks(players: Dictionary, local: Dictionary) -> void:
	var owners := {}
	for id in players:
		owners[players[id].kit] = id
	var pick: StringName = local.get("kit", &"")
	for kit in _picks:
		var owner: int = owners.get(kit, -1)
		var locked := owner >= 0 and owner != _slot
		_picks[kit].refresh(kit == pick, locked or local.is_empty(), players[owner].name if locked else "")
	var data: Array = Info.CAST.get(pick, [])
	_character.text = "Playing as " + Info.name_for(pick) if data else "Choose an open character"
	_ability.text = str(data[1]).to_upper() if data else "SIGNATURE ABILITY"
	_tip.text = data[2] if data else "Select a character to see their ability."
	_cooldown.text = "%ds cooldown" % Info.cooldown(pick) if data else ""
	if pick != _picked:
		_close_preview()
	_picked = pick
	_portrait.visible = pick in [&"ibrahim", &"omar"]
	_portrait.texture = Pick.OMER if pick == &"omar" else Pick.FACE
	_second.visible = _portrait.visible
	_inspect.visible = _portrait.visible
	if not _portrait.visible:
		_close_preview()
	_tip.position.y = 35 if _portrait.visible else 48
	_tip.size.x = 554 if _portrait.visible else 700
	if pick == &"omar":
		_ability.text = "E    HOT SAUCE"
		_second.text = "LMB    Drumsticks        C    Belly Rush        F    Whole Bucket        V    Open Buffet"
	elif pick == &"ibrahim":
		_ability.text = "E    PING"
		_second.text = "HOLD LMB    Wi-Fi beam        C    Blink        F    Keyboard slap        V    Network Outage"


func show_feedback(message: String) -> void:
	_feedback.text = message
	_feedback.visible = not message.is_empty()
	_prompt.visible = message.is_empty()


func set_title(title: String) -> void:
	_title.text = title
