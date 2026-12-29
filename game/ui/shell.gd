extends Control
## Renders a local match view and forwards player intents.

signal host_requested
signal join_requested(address: String)
signal reconnect_requested
signal leave_requested
signal rematch_requested
signal resume_requested
signal return_requested

const UI := preload("res://ui/match_theme.gd")
const HUD := preload("res://ui/match_hud.gd")
const Rules := preload("res://modes/round_rules.gd")

var instruments := HUD.new()
var menu := ColorRect.new()
var _menu_box: Panel
var _resume: Button
var _back: Button
var _leave: Button
var _end := Control.new()
var _end_back: Button
var _again: Button
var _shade := ColorRect.new()
var _previous_focus: Control

const AccessibilityPanel := preload("res://ui/accessibility_panel.gd")
var settings := AccessibilityPanel.new()

@onready var connect_panel = %Connect
@onready var updates = %Updates
@onready var match_panel: PanelContainer = %Match
@onready var party_lobby = $PartyLobby
@onready var party_scoreboard = $PartyScoreboard


func _ready() -> void:
	%Host.pressed.connect(func(): host_requested.emit())
	%Join.pressed.connect(_join)
	%Reconnect.pressed.connect(func(): reconnect_requested.emit())
	%Address.text_submitted.connect(func(_address: String): _join())
	%Leave.pressed.connect(func(): leave_requested.emit())
	%Cancel.pressed.connect(func(): leave_requested.emit())
	%Rematch.pressed.connect(func(): rematch_requested.emit())
	_build_match_tools()
	_setup_accessibility()
	resized.connect(_layout)
	_layout()
	show_connect()


func show_connect() -> void:
	settings.hide()
	settings.preview_kit = &""
	menu.hide()
	instruments.hide()
	_end.hide()
	connect_panel.show_home()
	match_panel.hide()
	party_lobby.hide()
	party_scoreboard.hide()


func render_match(status: String, score: String, players: String, can_rematch: bool) -> void:
	connect_panel.hide()
	match_panel.show()
	party_lobby.hide()
	%Status.text = status
	%Score.text = score
	%Players.text = players
	%Rematch.visible = can_rematch
	%Rematch.text = "Play again"
	%Status.add_theme_font_size_override("font_size", 32 if can_rematch else 20)
	%Score.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	%Players.visible = not can_rematch
	%MatchComplete.visible = can_rematch


func _join() -> void:
	if updates.busy:
		return
	var address: String = %Address.text.strip_edges()
	if address.is_empty():
		connect_panel.show_join()
		%ConnectError.show()
		return
	%ConnectError.hide()
	join_requested.emit(address)


func render_party_lobby(view: Dictionary, local_slot: int, is_host: bool, repick_title := "") -> void:
	connect_panel.hide()
	match_panel.hide()
	party_scoreboard.hide()
	menu.hide()
	instruments.hide()
	_end.hide()
	party_lobby.show()
	settings.preview_kit = view.players.get(local_slot, {}).get("kit", &"")
	party_lobby.render(view, local_slot, is_host, repick_title)


func _build_match_tools() -> void:
	match_panel.add_theme_stylebox_override("panel", UI.surface(UI.INK, UI.EDGE, 4, 2))
	for label: Label in [%MatchComplete, %Status, %Score, %Players]:
		label.add_theme_font_override("font", UI.BODY if label == %Players else UI.TITLE)
		label.add_theme_color_override("font_color", UI.PAPER)
	%MatchComplete.add_theme_color_override("font_color", UI.AQUA)
	%Score.add_theme_color_override("font_color", UI.GOLD)
	%Rematch.custom_minimum_size = Vector2(186,44)
	%Leave.custom_minimum_size = Vector2(135,44)
	UI.style_button(%Rematch, UI.GOLD, 21)
	UI.style_button(%Leave)
	add_child(instruments)
	move_child(instruments, party_scoreboard.get_index())
	instruments.hide()
	add_child(_end)
	_end.mouse_filter = MOUSE_FILTER_IGNORE
	_again = UI.button(_end, Rect2(517,636,246,56), "PLAY AGAIN", UI.GOLD, 24)
	_again.pressed.connect(rematch_requested.emit)
	_end_back = UI.button(_end, Rect2(288,636,208,56), "BACK TO LOBBY")
	_end_back.pressed.connect(return_requested.emit)
	UI.button(_end, Rect2(784,636,208,56), "LEAVE").pressed.connect(leave_requested.emit)
	add_child(menu)
	menu.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	menu.color = Color("0c0e26b8")
	_menu_box = UI.panel(menu, Rect2(0,0,374,356), UI.INK, UI.EDGE)
	_menu_box.draw.connect(_menu_art)
	UI.label(_menu_box, Rect2(77,8,263,56), "MATCH MENU", 36, UI.PAPER, true)
	_resume = UI.button(_menu_box, Rect2(28,84,318,50), "RESUME", UI.GOLD, 23)
	_resume.pressed.connect(resume_requested.emit)
	UI.button(_menu_box, Rect2(28,146,318,50), "SETTINGS").pressed.connect(settings.show)
	_back = UI.button(_menu_box, Rect2(28,208,318,50), "BACK TO LOBBY")
	_back.pressed.connect(return_requested.emit)
	_leave = UI.button(_menu_box, Rect2(28,270,318,50), "LEAVE MATCH")
	_leave.pressed.connect(leave_requested.emit)


func _menu_art() -> void:
	UI.stripes(_menu_box, Vector2(28,25), UI.GOLD)
	UI.slash(_menu_box, Rect2(23,65,328,2), UI.EDGE, 1.)
	UI.slash(_menu_box, Rect2(23,64,211,4), UI.GOLD, 2.)
	UI.slash(_menu_box, Rect2(306,64,45,4), UI.AQUA, 2.)


func show_menu(open: bool, practice: bool) -> void:
	menu.visible = open
	_back.visible = practice
	_leave.position.y = 270 if practice else 208
	_menu_box.size.y = 350 if practice else 288
	_layout()
	if open:
		_resume.grab_focus()


func present_game(view: Dictionary, state: PawnState, is_host: bool) -> void:
	connect_panel.hide()
	party_lobby.hide()
	match_panel.hide()
	var ended: bool = view.phase == Rules.Phase.SET_END
	instruments.visible = view.phase in [Rules.Phase.COUNTDOWN, Rules.Phase.LIVE]
	if instruments.visible:
		settings.preview_kit = state.kit
		instruments.present(view, state, settings.reduced_shake)
		if menu.visible and _back.visible != (view.practice and is_host):
			show_menu(true, view.practice and is_host)
	else:
		menu.hide()
	if ended and not _end.visible:
		_end_back.visible = is_host
		_end.show()
		if not settings.visible:
			_again.grab_focus()
	elif not ended:
		_end.hide()


func _layout() -> void:
	UI.fit(_end, size)
	var factor := maxf(.01, minf(size.x / 1280., size.y / 720.))
	_menu_box.scale = Vector2.ONE * factor
	_menu_box.position = ((size - _menu_box.size * factor) * .5).round()
	settings.scale = Vector2.ONE * factor
	settings.position = ((size - settings.size * factor) * .5).round()


func _set_crosshair(mode: int, factor: float) -> void:
	instruments.crosshair = mode
	instruments.crosshair_size = factor
	instruments.queue_redraw()


func _setup_accessibility() -> void:
	add_child(_shade)
	_shade.color = Color("#0c0823bb")
	_shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_shade.hide()
	settings.hide()
	add_child(settings)
	settings.crosshair_changed.connect(_set_crosshair)
	_set_crosshair(settings.crosshair, settings.crosshair_size)
	connect_panel.bind_settings(settings)
	party_lobby.settings_requested.connect(settings.show)
	settings.visibility_changed.connect(func():
		if settings.visible:
			_previous_focus = get_viewport().gui_get_focus_owner()
		_shade.visible = settings.visible
		for target: Control in [connect_panel, party_lobby, menu, _end]:
			target.focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED if settings.visible else FOCUS_BEHAVIOR_INHERITED
		if settings.visible:
			_layout()
			settings.display.modes.grab_focus()
		elif is_instance_valid(_previous_focus) and _previous_focus.is_visible_in_tree():
			_previous_focus.grab_focus()
		elif connect_panel.visible:
			%MenuSettings.grab_focus()
		elif menu.visible:
			_resume.grab_focus())
