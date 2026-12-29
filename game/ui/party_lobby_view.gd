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
var _poster := Control.new()
var _figure := TextureRect.new()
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
var _character: Label
var _ability: Label
var _tip: Label
var _picked: StringName
var _photo := TextureRect.new()
var _arena_select: Button
var _time_select: Button
var _mode_select: Button
var _dropdowns: Dictionary[Button, Panel] = {}
var _open: Button
var _night := false
var _mode: StringName
var _rules: Label
var _maps: Dictionary[StringName, Button] = {}
var _map_arabic: Label
var _map_name: Label
var _lighting: Array[Button] = []
var _portrait := TextureRect.new()
var _inspect: Button
var _preview: Control
var _bindings := Control.new()
var _keys: Array[Label] = []
var _actions: Array[Label] = []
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
	_stage.draw.connect(_draw_stage)
	_title = UI.label(_stage,Rect2(88,5,865,65),"Party lobby",42,UI.PAPER,true)
	_title.uppercase = true
	_team = UI.label(_stage,Rect2(401,20,208,40),"",18,UI.AQUA,true)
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
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),UI.INK)
	var factor := _stage.scale.x
	for i in 9:
		var x := size.x*.44 + factor*(70*i-250)
		draw_line(Vector2(x,0),Vector2(x-size.y*.68,size.y),Color("191b40"),44.*factor)
	draw_rect(Rect2(0,0,size.x,_stage.position.y+74*factor),Color("0c0e26"))
	draw_rect(Rect2(0,_stage.position.y+614*factor,size.x,size.y),Color("0c0e26"))


func _draw_stage() -> void:
	UI.stripes(_stage,Vector2(32,27),UI.GOLD,26)
	UI.slash(_stage,Rect2(0,73,1280,2),UI.EDGE,1.)
	UI.slash(_stage,Rect2(29,72,217,4),UI.GOLD,1.)
	UI.slash(_stage,Rect2(844,72,165,4),UI.AQUA,1.)


func _toggle_party(open: bool) -> void:
	_list.visible = open
	_grid.visible = not open
	UI.style_button(_party_tab,UI.GOLD if open else UI.CARD,19)
	UI.style_button(_cast_tab,UI.CARD if open else UI.GOLD,19)


func _build_tabs() -> void:
	_cast_tab = UI.button(_selection,Rect2(32,95,200,41),"CHARACTERS",UI.GOLD)
	_party_tab = UI.button(_selection,Rect2(242,95,190,41),"PARTY")
	_cast_tab.pressed.connect(_toggle_party.bind(false))
	_party_tab.pressed.connect(_toggle_party.bind(true))
	UI.place(_selection,_grid,Rect2(32,153,400,448))


func _build_name() -> void:
	UI.place(_selection, _identity, Rect2(630,17,338,41))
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
	var panel := UI.panel(_selection, Rect2(32,151,400,449), UI.PANEL)
	_list = panel
	UI.label(panel,Rect2(18,0,196,35),"PLAYERS",19,UI.PAPER,true)
	_count = UI.label(panel, Rect2(292,0,88,35), "", 20, UI.AQUA, true, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in GameContract.MAX_PLAYERS:
		var row := UI.panel(panel, Rect2(11,36 + i * 40,378,37), UI.CARD, Color.TRANSPARENT, 6)
		_lineup.append(row)
		_cells.append(UI.label(row, Rect2(4,0,33,39), "%02d" % (i + 1), 16, UI.DIM, true, HORIZONTAL_ALIGNMENT_CENTER))
		_cells.append(UI.label(row, Rect2(40,0,108,36), "", 17))
		_cells.append(UI.label(row, Rect2(130,0,40,36), "", 13, UI.AQUA, true))
		_cells.append(UI.label(row, Rect2(176,0,95,36), "", 16, UI.DIM))
		_cells.append(UI.label(row, Rect2(278,0,86,36), "", 15, UI.AQUA, true, HORIZONTAL_ALIGNMENT_RIGHT))
		if i == 0:
			Symbol.add(row, &"host", Vector2(20,19), 20, UI.GOLD)
		UI.panel(row, Rect2(0,6,3,27), UI.BLUE, Color.TRANSPARENT, 2).name = "Team"
	UI.style_option(_swap)
	_swap.accessibility_name = "Swap sides with another player"
	_swap.item_selected.connect(func(index: int): swap_requested.emit(_slot, _swap.get_item_id(index)))
	UI.place(panel, _swap, Rect2(12,404,376,37))
	_uneven.text = "Allow uneven"
	_rotation.text = "Rotate extra"
	_rotation.tooltip_text = "The extra player rotates each round if everyone agrees."
	for option in [_uneven, _rotation]:
		option.add_theme_font_override("font", UI.BODY)
		option.add_theme_font_size_override("font_size", 16)
		option.add_theme_color_override("checkbox_checked_color", UI.AQUA)
		option.add_theme_color_override("checkbox_unchecked_color", UI.DIM)
		option.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		UI.place(panel, option, Rect2(13 if option == _uneven else 205,404,185,37))
	_uneven.toggled.connect(func(value: bool): uneven_requested.emit(value))
	_rotation.toggled.connect(func(value: bool): rotation_requested.emit(_slot, value))


func _build_match() -> void:
	# The landscape is the selector. Only the chosen destination and rules
	# stay on screen. All three menus expand within the same right column.
	var panel := UI.panel(_selection,Rect2(847,94,399,503),UI.PANEL,Color.TRANSPARENT,0)
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_photo.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_photo.mouse_filter = MOUSE_FILTER_IGNORE
	UI.place(panel,_photo,Rect2(0,0,399,227))
	UI.panel(panel,Rect2(0,227,399,3),UI.GOLD,Color.TRANSPARENT,0)
	_permission = UI.label(panel,Rect2(190,240,190,25),"",16,UI.DIM,false,HORIZONTAL_ALIGNMENT_RIGHT)
	_arena_select = _selector(panel,Rect2(0,0,399,316),Rect2(0,320,399,157),UI.GOLD,Vector2(367,280))
	UI.label(_arena_select,Rect2(19,239,119,25),"ARENA",16,UI.GOLD,true)
	_map_name = UI.label(_arena_select,Rect2(18,259,181,47),"",34,UI.PAPER,true)
	_map_arabic = UI.label(_arena_select,Rect2(201,253,130,54),"",32,UI.GOLD,false,HORIZONTAL_ALIGNMENT_RIGHT)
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
	UI.panel(panel,Rect2(18,320,363,1),UI.EDGE,Color.TRANSPARENT,0)
	_mode_select = _selector(panel,Rect2(0,328,399,92),Rect2(0,126,399,198),UI.AQUA,Vector2(367,57))
	UI.label(_mode_select,Rect2(19,2,145,26),"GAME MODE",16,UI.AQUA,true)
	_mode_select.draw.connect(_draw_mode)
	_rules = UI.label(panel,Rect2(20,421,367,31),"",18,UI.PAPER)
	_goal = UI.label(panel,Rect2(20,453,358,33),"",18,UI.DIM)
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
	UI.slash(b,Rect2(17,34,53,47),UI.AQUA,6.)
	Symbol.paint(b,_mode,Vector2(44,57),30.,UI.INK)
	UI.text(b,Info.MODES[_mode][0].to_upper(),83,56,29,UI.PAPER,true)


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
		UI.place(_grid,card,Rect2((i%2)*205,floori(i/2.)*92,195,78))
	UI.place(_selection,_poster,Rect2(455,94,367,503))
	_poster.clip_contents = true
	_poster.mouse_filter = MOUSE_FILTER_IGNORE
	_poster.draw.connect(_draw_cover)
	UI.cover(_poster,Rect2(),false,_figure)
	var info := UI.panel(_poster,Rect2(0,319,367,184),UI.PANEL,Color.TRANSPARENT,0)
	var nameplate := UI.panel(_poster,Rect2(0,258,367,62),Color("0e1029f5"),Color.TRANSPARENT,0)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_portrait.mouse_filter = MOUSE_FILTER_IGNORE
	UI.place(nameplate,_portrait,Rect2(9,2,55,55))
	_character = UI.label(nameplate,Rect2(72,0,193,60),"",34,UI.PAPER,true)
	_inspect = UI.button(nameplate, Rect2(249,12,105,38),"VIEW KIT",UI.GOLD,17)
	_inspect.pressed.connect(_open_preview)
	_ability = UI.label(info,Rect2(15,7,246,39),"",24,UI.AQUA,true)
	_cooldown = UI.label(info,Rect2(242,11,110,32),"",16,UI.AQUA,false,HORIZONTAL_ALIGNMENT_RIGHT)
	_tip = UI.label(info,Rect2(16,45,334,52),"",17,UI.PAPER)
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	UI.panel(info,Rect2(16,100,335,1),UI.EDGE,Color.TRANSPARENT,0)
	UI.place(info,_bindings,Rect2(16,110,335,66))
	_bindings.mouse_filter = MOUSE_FILTER_IGNORE
	for i in 4:
		var x := 0 if i%2 == 0 else 170
		var y := 31 if i > 1 else 0
		var cap := UI.panel(_bindings,Rect2(x,y,37,24),UI.CARD,UI.EDGE,3)
		_keys.append(UI.label(cap,Rect2(0,-1,37,24),["LMB","C","F","V"][i],14,
				UI.PAPER,true,HORIZONTAL_ALIGNMENT_CENTER))
		_actions.append(UI.label(_bindings,Rect2(x+45,y-1,122,25),"",16,UI.DIM))


func _draw_cover() -> void:
	var p := _poster
	var color := Color("3f5ae2") if _picked == &"ibrahim" else Color("f85237") if _picked == &"omar" else UI.LIGHT
	if _picked in Info.CAST and not _figure.visible:
		color = Info.CAST[_picked][3].darkened(.28)
	p.draw_rect(Rect2(0,0,367,320),color)
	var at := Vector2(181,176)
	p.draw_circle(at,149.,UI.INK,true,-1.,true)
	p.draw_circle(at+Vector2(0,-5),146.,UI.GOLD,true,-1.,true)
	for x in 38:
		for y in 27:
			var dot := Vector2(x*10+5*(y%2),y*10)
			var d := at.distance_to(dot)
			if d < 143.:
				p.draw_circle(dot,2.45*smoothstep(41.,150.,d),Color("ffa826"))
			elif d > 160.:
				p.draw_circle(dot,2.,Color(UI.INK,.22))
	UI.stripes(p,Vector2(10,12),UI.PAPER,17)
	UI.star(p,Vector2(308,63),17.,UI.PAPER)
	UI.star(p,Vector2(52,141),11.,UI.PAPER)
	if not _figure.visible:
		Symbol.paint(p,_picked if _picked else &"party",Vector2(182,144),136,UI.INK)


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
	_mode = view.mode
	var mode: Array = Info.MODES[_mode]
	var locked := not is_host or repicking
	_permission.text = "Host chooses" if not is_host and not repicking else "Locked" if repicking else ""
	_goal.text = "First to %s    /    %s per round" % [mode[2],mode[3]]
	match _mode:
		&"receipts": _rules.text = "Score together by taking out the other team."
		&"left_on_read": _rules.text = "Every player for themselves."
		&"hotspot": _rules.text = "Hold the zone to score for your team."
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
		_prompt.text = "Open Party and confirm uneven teams to start." if is_host else "Waiting for the host to confirm uneven teams."
	elif not ready:
		_prompt.text = "Select a character, then ready up."
	elif not view.can_start:
		_prompt.text = "Waiting for the other players to ready up."
	else:
		_prompt.text = "Everyone is ready." if is_host else "Waiting for the host to start."
	_show_lineup(view,local_slot,ready and not repicking,is_host)
	if not get_viewport().gui_get_focus_owner() and is_visible_in_tree() and focus_behavior_recursive != FOCUS_BEHAVIOR_DISABLED:
		if not _start.disabled and _start.visible:
			_start.grab_focus()
		elif _picks.has(local.get("kit", &"")):
			_picks[local.kit].grab_focus()


func _show_lineup(view: Dictionary, local_slot: int, show_stage: bool, host: bool) -> void:
	_selection.visible = not show_stage
	_summary.visible = show_stage
	if show_stage:
		_close_menu(false)
		_close_preview()
		_title.text = "LINEUP"
		_team.hide()
		_summary.text = "%s     /     %s     /     %s" % [Info.MODES[_mode][0].to_upper(),
				_map_name.text,"NIGHT" if _night else "DAY"]
		if not _bench:
			_bench = Lineup.new()
			UI.place(_stage,_bench,Rect2(0,75,1280,540))
			if host and not _start.disabled:
				_start.grab_focus()
			else:
				_ready_pick.grab_focus()
		_bench.present(view.players,local_slot,_photo.texture)
		if view.needs_confirmation:
			_prompt.text = "Confirm uneven teams to start." if host and not view.uneven_confirmed else "Waiting for the host to start."
	elif _bench:
		_bench.hide()
		_bench.queue_free()
		_bench = null
		_ready_pick.grab_focus()
	# Keep the host's odd-team consent and the rotation vote available after
	# readying. Reuse the actual controls, so their state has only one owner.
	var parent: Control = _stage if show_stage else _list
	if _uneven.get_parent() != parent:
		_uneven.reparent(parent,false)
		_rotation.reparent(parent,false)
		_uneven.position = Vector2(374,648) if show_stage else Vector2(13,404)
		_rotation.position = Vector2(563,648) if show_stage else Vector2(205,404)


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
	_swap.position.y = 364 if _rotation.visible else 404


func _render_players(players: Dictionary, local_slot: int, repicking: bool) -> int:
	_count.text = "%d / %d" % [players.size(), GameContract.MAX_PLAYERS]
	var ready := 0
	var pitch := 32 if _rotation.visible else 36 if _swap.visible else 40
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
	_character.text = Info.name_for(pick).to_upper() if data else "CHOOSE A CHARACTER"
	_ability.text = "E   " + str(data[1]).to_upper() if data else "SIGNATURE ABILITY"
	_tip.text = data[2] if data else "Select an available character to see their kit."
	_cooldown.text = "%ds cooldown" % Info.cooldown(pick) if data else ""
	if pick != _picked:
		_close_preview()
	_picked = pick
	var hero := pick in [&"ibrahim",&"omar"]
	var heavy := pick == &"omar"
	_figure.visible = hero
	_figure.size = Vector2(371,445) if heavy else Vector2(431,517)
	_figure.position = Vector2(-2,-15) if heavy else Vector2(-32,-5)
	_figure.material.set_shader_parameter("side",1. if heavy else 0.)
	_portrait.visible = hero
	_portrait.texture = Pick.OMER if heavy else Pick.FACE
	_character.position.x = 72 if hero else 16
	_character.size.x = 177 if hero else 337
	_inspect.visible = hero
	_poster.queue_redraw()
	_bindings.visible = not data.is_empty()
	var actions := ["Fire","Dash","Shove","Reload"]
	if heavy:
		actions = ["Drumsticks","Belly Rush","Whole Bucket","Open Buffet"]
	elif hero:
		actions = ["Wi-Fi beam","Lag Spike","Keyboard slap","Network Outage"]
	_keys[3].text = "V" if hero else "R"
	for i in 4:
		_actions[i].text = actions[i]


func show_feedback(message: String) -> void:
	_feedback.text = message
	_feedback.visible = not message.is_empty()
	_prompt.visible = message.is_empty()


func set_title(title: String) -> void:
	_title.text = title
