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
const Lineup := preload("res://ui/ready_lineup.gd")
const Pick := preload("res://ui/lobby_pick.gd")
const MAP := preload("res://ui/port_noor.jpg")
const NIGHT_MAP := preload("res://ui/port_night.jpg")
const COLLEGE_DAY := preload("res://ui/college_day.jpg")
const COLLEGE_NIGHT := preload("res://ui/college_night.jpg")
const PORT_FONT := preload("res://maps/lettering/ArefRuqaa-Bold.ttf")
const COLLEGE_FONT := preload("res://maps/lettering/tajawal/Tajawal-Bold.ttf")

var _stage := Control.new()
var _selection := Control.new()
var _bench: Lineup
var _summary: Label
var _identity := Control.new()
var _nickname := LineEdit.new()
var _save: Button
var _players: Dictionary = {}
var _current_name := ""
var _title: Label
var _cast_tab: Button
var _party_tab: Button
var _grid := Control.new()
var _list: Panel
var _goal: Label
var _cards: Dictionary = {}
var _count: Label
var _prompt: Label
var _feedback: Label
var _ready_pick: Button
var _start: Button
var _swap := OptionButton.new()
var _uneven := CheckBox.new()
var _rotation := CheckBox.new()
var _settings: Button
var _photo := TextureRect.new()
var _arena_select: Button
var _time_select: Button
var _mode_select: Button
var _dropdowns: Dictionary[Button, Panel] = {}
var _open: Button
var _night := false
var _mode: StringName
var _maps: Dictionary[StringName, Button] = {}
var _map_arabic: Label
var _map_name: Label
var _lighting: Array[Button] = []
var _preview: HeroPreview
var _preview_slot := -1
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
	_stage.draw.connect(_draw_stage)
	_title = UI.label(_stage,Rect2(88,5,885,65),"Party lobby",42,UI.PAPER,true)
	_title.uppercase = true
	_team = UI.label(_stage,Rect2(360,20,208,40),"",18,UI.AQUA,true)
	_settings = UI.button(_stage, Rect2(992,17,125,41), "SETTINGS")
	_settings.pressed.connect(settings_requested.emit)
	var leave := UI.button(_stage, Rect2(1130,17,110,41), "LEAVE")
	leave.pressed.connect(leave_requested.emit)
	_selection.mouse_filter = MOUSE_FILTER_IGNORE
	UI.place(_stage,_selection,Rect2(0,0,1280,720))
	_summary = UI.label(_stage,Rect2(310,17,664,42),"",22,UI.AQUA,true,HORIZONTAL_ALIGNMENT_RIGHT)
	_build_name()
	_build_tabs()
	_build_roster()
	_toggle_party(false)
	_build_match()
	_size_arabic()
	_build_characters()
	_build_actions()
	visibility_changed.connect(func():
		if not visible:
			_close_menu(false)
			_close_preview()
			if _bench:
				_bench.hide()
				_bench.queue_free()
				_bench = null
			_toggle_party(false)
			_current_name = "")


func _layout() -> void:
	UI.fit(_stage, size)
	if _bench:
		_bench.fit()
	if _map_arabic:
		_size_arabic()
	queue_redraw()


func _size_arabic() -> void:
	# These two Arabic faces are raster fonts. Request glyphs at their actual
	# display size instead of enlarging a 720p glyph along with the controls.
	_native_label(_map_arabic,32,Vector2(131,59))
	for id in _cards:
		_native_label(_cards[id].arabic,25 if id == Lobby.PORT else 27,Vector2(109,53))


func _native_label(label: Label, pixels: int, box: Vector2) -> void:
	var factor := _stage.scale.x
	label.add_theme_font_size_override("font_size",maxi(1,roundi(pixels*factor)))
	label.scale = Vector2.ONE / factor
	label.size = (box*factor).round()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("10122b"))
	var factor := _stage.scale.x
	draw_rect(Rect2(0,0,size.x,_stage.position.y+74*factor),Color("0c0e26"))
	draw_rect(Rect2(0,_stage.position.y+614*factor,size.x,size.y),Color("0c0e26"))


func _draw_stage() -> void:
	UI.stripes(_stage,Vector2(39,25),UI.GOLD,25)
	_stage.draw_rect(Rect2(0,73,1280,1),Color("343854"))


func _toggle_party(open: bool) -> void:
	_list.visible = open
	_grid.visible = not open
	for tab in [_cast_tab,_party_tab]:
		var selected: bool = (tab == _party_tab) == open
		tab.add_theme_color_override("font_color",UI.GOLD if selected else UI.DIM)
		var style := UI.surface(Color.TRANSPARENT)
		if selected:
			style.border_width_bottom = 3
			style.border_color = UI.GOLD
		tab.add_theme_stylebox_override("normal",style)
		tab.add_theme_stylebox_override("hover",style)
		tab.add_theme_stylebox_override("pressed",style)


func _build_tabs() -> void:
	_cast_tab = UI.button(_selection,Rect2(40,92,148,44),"CHARACTERS",UI.CARD,23)
	_party_tab = UI.button(_selection,Rect2(202,92,146,44),"PARTY",UI.CARD,21)
	_cast_tab.pressed.connect(_toggle_party.bind(false))
	_party_tab.pressed.connect(_toggle_party.bind(true))
	UI.place(_selection,_grid,Rect2(40,155,763,430))


func _build_name() -> void:
	UI.place(_selection, _identity, Rect2(640,17,338,41))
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
		_save.visible = value.strip_edges() != _current_name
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
	var panel := UI.panel(_selection, Rect2(40,155,763,430), UI.PANEL)
	_list = panel
	UI.label(panel,Rect2(57,0,196,35),"PLAYER",15,UI.DIM,true)
	UI.label(panel,Rect2(369,0,170,35),"CHARACTER",15,UI.DIM,true)
	_count = UI.label(panel, Rect2(638,0,101,35), "", 20, UI.AQUA, true, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in GameContract.MAX_PLAYERS:
		var row := UI.panel(panel, Rect2(11,36 + i * 38,741,35), UI.CARD, Color.TRANSPARENT, 6)
		_lineup.append(row)
		_cells.append(UI.label(row, Rect2(4,0,33,39), "%02d" % (i + 1), 16, UI.DIM, true, HORIZONTAL_ALIGNMENT_CENTER))
		_cells.append(UI.label(row, Rect2(46,0,213,36), "", 17))
		_cells.append(UI.label(row, Rect2(264,0,65,36), "", 13, UI.AQUA, true))
		_cells.append(UI.label(row, Rect2(358,0,225,36), "", 16, UI.DIM))
		_cells.append(UI.label(row, Rect2(611,0,112,36), "", 15, UI.AQUA, true, HORIZONTAL_ALIGNMENT_RIGHT))
		if i == 0:
			Symbol.add(row, &"host", Vector2(20,19), 20, UI.GOLD)
		UI.panel(row, Rect2(0,6,3,27), UI.BLUE, Color.TRANSPARENT, 2).name = "Team"
	UI.style_option(_swap)
	_swap.accessibility_name = "Swap sides with another player"
	_swap.item_selected.connect(func(index: int): swap_requested.emit(_slot, _swap.get_item_id(index)))
	UI.place(panel, _swap, Rect2(12,382,342,38))
	_uneven.text = "Allow uneven"
	_rotation.text = "Rotate extra"
	_rotation.tooltip_text = "The extra player rotates each round if everyone agrees."
	for option in [_uneven, _rotation]:
		option.add_theme_font_override("font", UI.BODY)
		option.add_theme_font_size_override("font_size", 16)
		option.add_theme_color_override("checkbox_checked_color", UI.AQUA)
		option.add_theme_color_override("checkbox_unchecked_color", UI.DIM)
		option.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		UI.place(panel, option, Rect2(386 if option == _uneven else 575,382,174,38))
	_uneven.toggled.connect(func(value: bool): uneven_requested.emit(value))
	_rotation.toggled.connect(func(value: bool): rotation_requested.emit(_slot, value))


func _build_match() -> void:
	# The landscape is the selector. Only the chosen destination and rules
	# stay on screen. All three menus expand within the same right column.
	UI.label(_selection,Rect2(841,92,209,44),"MATCH SETUP",22,UI.PAPER,true)
	_permission = UI.label(_selection,Rect2(1050,92,190,44),"",16,UI.DIM,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var panel := UI.panel(_selection,Rect2(841,155,399,430),UI.PANEL,Color.TRANSPARENT,0)
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_photo.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_photo.mouse_filter = MOUSE_FILTER_IGNORE
	UI.place(panel,_photo,Rect2(0,0,399,265))
	# Keep the map name readable over both skies without a second card.
	var shade := GradientTexture2D.new()
	shade.width = 2
	shade.height = 128
	shade.fill_to = Vector2(0,1)
	shade.gradient = Gradient.new()
	shade.gradient.offsets = PackedFloat32Array([0.,.57,1.])
	shade.gradient.colors = PackedColorArray([Color("0a0e2600"),Color("0a0e26bb"),Color("0a0e26fc")])
	var overlay := TextureRect.new()
	overlay.texture = shade
	overlay.mouse_filter = MOUSE_FILTER_IGNORE
	UI.place(panel,overlay,Rect2(0,124,399,141))
	_arena_select = _selector(panel,Rect2(0,0,399,265),Rect2(0,270,399,157),UI.GOLD,Vector2(369,222))
	_map_name = UI.label(_arena_select,Rect2(19,191,191,56),"",37,UI.PAPER,true)
	_map_arabic = UI.label(_arena_select,Rect2(206,187,131,59),"",32,UI.GOLD,false,HORIZONTAL_ALIGNMENT_RIGHT)
	_map_arabic.language = "ar"
	_map_arabic.text_direction = Control.TEXT_DIRECTION_RTL
	for id: StringName in [Lobby.PORT, Lobby.COLLEGE]:
		var port := id == Lobby.PORT
		var parent: Panel = _dropdowns[_arena_select]
		var button := UI.button(parent,Rect2(10,10 if port else 82,379,65),"")
		button.accessibility_name = "Port Said" if port else "Fakeeh"
		button.add_theme_font_override("font",UI.TITLE if port else UI.BODY)
		button.pressed.connect(_select_arena.bind(id))
		_maps[id] = button
		var photo := TextureRect.new()
		photo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		photo.mouse_filter = MOUSE_FILTER_IGNORE
		UI.place(button,photo,Rect2(5,5,99,55))
		UI.label(button,Rect2(122,6,141,52),button.accessibility_name.to_upper(),23,UI.PAPER,port)
		var arabic := UI.label(button,Rect2(249,4,109,53),"بور صعيد" if port else "فقيه",
				25 if port else 27,UI.GOLD,false,HORIZONTAL_ALIGNMENT_RIGHT)
		arabic.language = "ar"
		arabic.text_direction = Control.TEXT_DIRECTION_RTL
		arabic.add_theme_font_override("font", PORT_FONT if port else COLLEGE_FONT)
		_cards[id] = {"image":photo,"arabic":arabic}
	_time_select = _selector(panel,Rect2(257,14,128,42),Rect2(225,62,160,114),UI.GOLD,Vector2(106,21),true)
	_time_select.draw.connect(_draw_time)
	for i in 2:
		var option := UI.button(_dropdowns[_time_select],Rect2(10,10+i*50,140,44),"     DAY" if i==0 else "     NIGHT",UI.CARD,18)
		option.accessibility_name = "Day" if i == 0 else "Night"
		option.pressed.connect(_select_time.bind(i == 1))
		Symbol.add(option,&"sun" if i==0 else &"moon",Vector2(36,22),19,UI.GOLD)
		_lighting.append(option)
	UI.panel(panel,Rect2(0,265,399,2),UI.GOLD,Color.TRANSPARENT,0)
	_mode_select = _selector(panel,Rect2(0,267,399,163),Rect2(0,65,399,198),UI.AQUA,Vector2(369,81))
	UI.label(_mode_select,Rect2(21,17,145,26),"GAME MODE",16,UI.AQUA,true)
	_mode_select.draw.connect(_draw_mode)
	_goal = UI.label(_mode_select,Rect2(79,108,300,32),"",17,UI.DIM)
	for i in GameContract.MODE_IDS.size():
		var id := GameContract.MODE_IDS[i]
		var choice := Pick.new()
		choice.code = id
		choice.is_mode = true
		_modes[id] = choice
		choice.pressed.connect(_choose_mode.bind(id))
		UI.place(_dropdowns[_mode_select], choice, Rect2(10,10 + i * 61,379,55))


func _selector(parent: Control, rect: Rect2, popup: Rect2, accent: Color, arrow: Vector2, time := false) -> Button:
	var button := Button.new()
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for state in ["normal","disabled","focus","hover","pressed"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	UI.place(parent,button,rect)
	var menu := UI.panel(parent,popup,UI.INK,UI.EDGE,4)
	var border := UI.surface(UI.INK,accent,4,2)
	border.shadow_size = 9
	border.shadow_color = Color("07071dbd")
	border.shadow_offset = Vector2(0,4)
	menu.add_theme_stylebox_override("panel",border)
	menu.mouse_filter = MOUSE_FILTER_STOP
	menu.z_index = 2
	menu.hide()
	_dropdowns[button] = menu
	button.pressed.connect(_toggle_menu.bind(button))
	if not time:
		button.draw.connect(_draw_selector.bind(button,accent,arrow))
	button.focus_entered.connect(button.queue_redraw)
	button.focus_exited.connect(button.queue_redraw)
	return button


func _draw_selector(button: Button, accent: Color, at: Vector2) -> void:
	if button.disabled:
		return
	var menu: Panel = _dropdowns[button]
	var active := button.is_hovered() or button.has_focus() or menu.visible
	if active and button != _time_select:
		var box := Rect2(Vector2.ZERO,button.size)
		button.draw_rect(box,Color(accent,.07))
		button.draw_rect(box.grow(-1.),accent,false,2.)
	var flip := -1. if menu.visible else 1.
	var chevron := PackedVector2Array([at+Vector2(-7,-3*flip),at+Vector2(0,4*flip),at+Vector2(7,-3*flip)])
	button.draw_polyline(chevron,accent if active else UI.PAPER,3.,true)


func _draw_time() -> void:
	var b := _time_select
	UI.slash(b,Rect2(0,0,128,42),Color("0c0d28f7"),5.)
	var on := not b.disabled and (b.is_hovered() or b.has_focus() or _dropdowns[b].visible)
	if on:
		UI.slash(b,Rect2(1,39,122,3),UI.GOLD,1.)
	Symbol.paint(b,&"moon" if _night else &"sun",Vector2(25,21),21,UI.GOLD)
	UI.text(b,"NIGHT" if _night else "DAY",66,20,18,UI.PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
	if not b.disabled:
		_draw_selector(b,UI.GOLD,Vector2(106,21))


func _draw_mode() -> void:
	if _mode not in Info.MODES:
		return
	var b := _mode_select
	UI.slash(b,Rect2(20,58,49,44),UI.AQUA,5.)
	Symbol.paint(b,_mode,Vector2(44,80),27.,UI.INK)
	UI.text(b,Info.MODES[_mode][0].to_upper(),79,78,28,UI.PAPER,true)


func _toggle_menu(button: Button) -> void:
	var closing := _open == button
	_close_menu(false)
	if closing or button.disabled:
		return
	_open = button
	var menu: Panel = _dropdowns[button]
	# Keep drawing and hit-testing in the same order over the other fields.
	menu.move_to_front()
	menu.show()
	button.queue_redraw()
	var items: Array[Button] = []
	for item: Button in menu.get_children():
		if not item.disabled:
			items.append(item)
	for i in items.size():
		var prev := items[i].get_path_to(items[i-1])
		var next := items[i].get_path_to(items[(i+1)%items.size()])
		items[i].focus_previous = prev
		items[i].focus_next = next
		items[i].focus_neighbor_top = prev
		items[i].focus_neighbor_bottom = next
		items[i].focus_neighbor_left = prev
		items[i].focus_neighbor_right = next
	if not items.is_empty():
		items[0].grab_focus()


func _close_menu(restore := true) -> void:
	if not _open:
		return
	var button := _open
	_open = null
	_dropdowns[button].hide()
	button.queue_redraw()
	if restore and button.is_visible_in_tree() and not button.disabled:
		button.grab_focus()


func _input(event: InputEvent) -> void:
	if _preview:
		return
	if _bench and is_visible_in_tree() and event.is_action_pressed(&"ui_cancel") and focus_behavior_recursive != FOCUS_BEHAVIOR_DISABLED:
		ready_requested.emit(_slot,false)
		get_viewport().set_input_as_handled()
		return
	if not _open:
		return
	if event.is_action_pressed(&"ui_cancel"):
		_close_menu()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		var popup: Panel = _dropdowns[_open]
		if not popup.get_global_rect().has_point(event.position) and not _open.get_global_rect().has_point(event.position):
			_close_menu(false)


func _select_arena(id: StringName) -> void:
	_close_menu()
	if not _maps[id].disabled:
		arena_requested.emit(id)


func _select_time(night: bool) -> void:
	_close_menu()
	if night != _night and not _time_select.disabled:
		night_requested.emit(night)


func _show_choice(option: Button, active: bool, locked: bool) -> void:
	option.disabled = locked or active
	option.add_theme_stylebox_override("disabled",UI.surface(UI.CARD,UI.GOLD if active else UI.EDGE,3,2 if active else 1))
	option.add_theme_color_override("font_disabled_color", UI.GOLD if active else UI.DIM)


func _choose_mode(id: StringName) -> void:
	_close_menu()
	if not _modes[id].chosen and not _modes[id].disabled:
		mode_requested.emit(id)


func _build_characters() -> void:
	for i in GameContract.KIT_IDS.size():
		var id := GameContract.KIT_IDS[i]
		var card := Pick.new()
		card.code = id
		_picks[id] = card
		card.pressed.connect(_choose_kit.bind(id))
		card.size = Vector2(143,207)
		card.position = Vector2((i%5)*155,floori(i/5.)*223)
		_grid.add_child(card)


func _open_preview(slot: int) -> void:
	if _preview or not _bench or slot not in _players:
		return
	var kit: StringName = _players[slot].kit
	if kit not in Info.CAST:
		return
	_preview_slot = slot
	_preview = HeroPreview.new()
	_preview.kit = kit
	_preview.closed.connect(_close_preview)
	# Hide the lineup's viewport while the user is inspecting the kit.
	_stage.hide()
	add_child(_preview)
	_preview.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _close_preview() -> void:
	if not _preview:
		return
	_preview.hide()
	_preview.queue_free()
	_preview = null
	_stage.show()
	if is_visible_in_tree() and _bench:
		var button: Button = _bench.kit_buttons.get(_preview_slot)
		if button and button.is_visible_in_tree():
			button.grab_focus()
		elif _ready_pick.is_visible_in_tree():
			_ready_pick.grab_focus()
	_preview_slot = -1


func _choose_kit(code: StringName) -> void:
	if not _picks[code].chosen:
		pick_requested.emit(_slot, code)


func _build_actions() -> void:
	UI.panel(_stage, Rect2(40,614,1200,1), Color("343854"), Color.TRANSPARENT, 0)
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
	_save.visible = _nickname.text.strip_edges() != _current_name
	_title.text = repick_title if repicking else ("Solo practice" if players.size() == 1 else "Party lobby")
	_title.add_theme_font_size_override("font_size", 33 if repicking else 45)
	_team.visible = players.size() > 1 and not repicking
	var side: int = local.get("team", -1)
	_team.text = "FREE-FOR-ALL" if side < 0 else "BLUE TEAM" if side == 0 else "ORANGE TEAM"
	_team.add_theme_color_override("font_color", UI.team_color(side))
	_mode = view.mode
	var mode: Array = Info.MODES[_mode]
	var locked := not is_host or repicking
	_permission.text = "Host chooses" if not is_host and not repicking else "Locked" if repicking else ""
	_goal.text = "%s    ·    %s per round" % [mode[2],mode[3]]
	match _mode:
		&"receipts": _mode_select.tooltip_text = "Score together by taking out the other team."
		&"left_on_read": _mode_select.tooltip_text = "Every player for themselves."
		&"hotspot": _mode_select.tooltip_text = "Hold the zone to score for your team."
	_night = view.get("night",false)
	var arena: StringName = view.get("arena_id", Lobby.PORT)
	_cards[Lobby.PORT].image.texture = NIGHT_MAP if _night else MAP
	_cards[Lobby.COLLEGE].image.texture = COLLEGE_NIGHT if _night else COLLEGE_DAY
	_photo.texture = _cards[arena].image.texture
	_map_name.text = _maps[arena].accessibility_name.to_upper()
	_map_arabic.text = _cards[arena].arabic.text
	_map_name.add_theme_font_override("font",_maps[arena].get_theme_font("font"))
	_map_arabic.add_theme_font_override("font",_cards[arena].arabic.get_theme_font("font"))
	_arena_select.accessibility_name = "Arena, " + _maps[arena].accessibility_name
	_mode_select.accessibility_name = "Game mode, " + mode[0]
	_time_select.accessibility_name = "Time, Night" if _night else "Time, Day"
	if locked:
		_close_menu(false)
	for selector in _dropdowns:
		selector.disabled = locked
		selector.mouse_default_cursor_shape = CURSOR_ARROW if locked else CURSOR_POINTING_HAND
		selector.queue_redraw()
	for id in _maps:
		_show_choice(_maps[id],id == arena,locked)
	for i in 2:
		_show_choice(_lighting[i],_night == (i == 1),locked)
	for id in _modes:
		_modes[id].refresh(id == view.mode,locked)
	_render_options(view, local, is_host, repicking)
	var count_ready := _render_players(players, local_slot, repicking)
	_party_tab.text = "PARTY   %d / %d" % [players.size(),GameContract.MAX_PLAYERS]
	_render_picks(players, local)
	var ready: bool = local.get("ready", false)
	_ready_pick.visible = not repicking
	_ready_pick.position.x = 754 if is_host and ready else 1029
	_ready_pick.disabled = local.get("kit", &"") == &""
	_is_ready = ready
	_ready_pick.text = "UNREADY" if ready else "READY UP"
	_start.text = "START PRACTICE" if players.size() == 1 else "START GAME"
	_start.visible = is_host and ready and not repicking
	_start.disabled = not view.can_start
	if _start.disabled and _start.has_focus() and _ready_pick.is_visible_in_tree():
		_ready_pick.grab_focus()
	show_feedback("")
	_progress.text = "%d / %d READY" % [count_ready, players.size()]
	if repicking:
		_progress.text = "BETWEEN ROUNDS"
		_prompt.text = "Keep your pick or choose another character before the countdown ends."
	elif view.needs_confirmation and not view.uneven_confirmed:
		_prompt.text = "Open Party and confirm uneven teams to start." if is_host else "Waiting for the host to confirm uneven teams."
	elif not ready:
		_prompt.text = "Choose a character." if _ready_pick.disabled else "Selected   /   " + Info.name_for(local.kit)
	elif not view.can_start:
		_prompt.text = "Waiting for the other players to ready up."
	elif players.size() == 1:
		_prompt.text = "Start when you’re ready."
	else:
		_prompt.text = "Everyone is ready." if is_host else "Waiting for the host to start."
	_show_lineup(view,local_slot,ready and not repicking,is_host)
	if not _preview and not get_viewport().gui_get_focus_owner() and is_visible_in_tree() and focus_behavior_recursive != FOCUS_BEHAVIOR_DISABLED:
		if not _start.disabled and _start.visible:
			_start.grab_focus()
		elif ready and _ready_pick.visible:
			_ready_pick.grab_focus()
		elif _picks.has(local.get("kit", &"")):
			_picks[local.kit].grab_focus()


func _show_lineup(view: Dictionary, local_slot: int, show_stage: bool, host: bool) -> void:
	_selection.visible = not show_stage
	_summary.visible = show_stage
	if show_stage:
		_close_menu(false)
		_title.text = "LINEUP"
		_team.hide()
		_summary.text = "%s     /     %s     /     %s" % [Info.MODES[_mode][0].to_upper(),
				_map_name.text,"NIGHT" if _night else "DAY"]
		if not _bench:
			_bench = Lineup.new()
			_bench.kit_requested.connect(_open_preview)
			UI.place(_stage,_bench,Rect2(0,75,1280,540))
			if host and not _start.disabled:
				_start.grab_focus()
			else:
				_ready_pick.grab_focus()
		_bench.present(view.players,local_slot,_photo.texture)
		if _preview and _players.get(_preview_slot,{}).get("kit",&"") != _preview.kit:
			_close_preview()
		if view.needs_confirmation and not view.uneven_confirmed and host:
			_prompt.text = "Confirm uneven teams to start."
	elif _bench:
		_close_preview()
		_bench.hide()
		_bench.queue_free()
		_bench = null
		if _ready_pick.visible:
			_ready_pick.grab_focus()
	# Keep the host's odd-team consent and the rotation vote available after
	# readying. Reuse the actual controls, so their state has only one owner.
	var parent: Control = _stage if show_stage else _list
	if _uneven.get_parent() != parent:
		_uneven.reparent(parent,false)
		_rotation.reparent(parent,false)
		_uneven.position = Vector2(374,648) if show_stage else Vector2(386,382)
		_rotation.position = Vector2(563,648) if show_stage else Vector2(575,382)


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
	_swap.position.y = 382


func _render_players(players: Dictionary, local_slot: int, repicking: bool) -> int:
	_count.text = "%d / %d" % [players.size(), GameContract.MAX_PLAYERS]
	var ready := 0
	var pitch := 34 if _rotation.visible or _swap.visible else 38
	for slot in GameContract.MAX_PLAYERS:
		var row := _lineup[slot]
		var player: Dictionary = players.get(slot, {})
		var empty := player.is_empty()
		var you := slot == local_slot
		row.mouse_filter = MOUSE_FILTER_PASS
		row.position.y = 36 + slot * pitch
		row.size.y = pitch - 3
		var team: int = player.get("team", -1) if players.size() > 1 else -1
		var accent := UI.team_color(team)
		var bg := Color("#1f1a39") if empty else Color("#37325a") if you else UI.CARD
		row.add_theme_stylebox_override("panel", UI.surface(bg, UI.AQUA if you else Color.TRANSPARENT, 6))
		if slot == 0:
			row.get_child(5).position.y = (row.size.y - 20)*.5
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
			cell.text = UI.short_name(content[col], 207, 17) if col == 1 else content[col]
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


func show_feedback(message: String) -> void:
	_feedback.text = message
	_feedback.visible = not message.is_empty()
	_prompt.visible = message.is_empty()


func set_title(title: String) -> void:
	_title.text = title
