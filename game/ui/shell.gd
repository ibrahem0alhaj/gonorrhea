extends Control
## Renders a local match view and forwards player intents.

signal host_requested
signal join_requested(address: String)
signal leave_requested
signal rematch_requested

const AccessibilityPanel := preload("res://ui/accessibility_panel.gd")
var settings := AccessibilityPanel.new()
var caption := Label.new()
var _caption_timer := Timer.new()

@onready var connect_panel: PanelContainer = %Connect
@onready var updates = %Updates
@onready var match_panel: PanelContainer = %Match
@onready var party_lobby = $PartyLobby
@onready var party_scoreboard = $PartyScoreboard


func _ready() -> void:
	updates.busy_changed.connect(func(busy: bool):
		%Host.disabled = busy
		%Join.disabled = busy
		%Address.editable = not busy
		%ConnectError.hide())
	%Host.pressed.connect(func(): host_requested.emit())
	%Join.pressed.connect(_join)
	%Address.text_submitted.connect(func(_address: String): _join())
	%Leave.pressed.connect(func(): leave_requested.emit())
	%Rematch.pressed.connect(func(): rematch_requested.emit())
	_setup_accessibility()
	show_connect()


func show_connect() -> void:
	connect_panel.show()
	match_panel.hide()
	party_lobby.hide()
	party_scoreboard.hide()
	%ConnectError.hide()
	%Host.grab_focus()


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
		%ConnectError.show()
		%Address.grab_focus()
		return
	%ConnectError.hide()
	join_requested.emit(address)


func render_party_lobby(view: Dictionary, local_slot: int, is_host: bool, repick_title := "") -> void:
	connect_panel.hide()
	match_panel.hide()
	party_scoreboard.hide()
	party_lobby.show()
	party_lobby.render(view, local_slot, is_host, repick_title)


func _setup_accessibility() -> void:
	var button := Button.new()
	button.text = "Settings"
	add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_KEEP_SIZE)
	button.offset_left = -112
	button.offset_top = -52
	button.offset_right = -16
	button.offset_bottom = -16
	add_child(settings)
	settings.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_KEEP_SIZE)
	settings.offset_left = -300
	settings.offset_top = -380
	settings.offset_right = -16
	settings.offset_bottom = -62
	settings.hide()
	button.pressed.connect(func(): settings.visible = not settings.visible)
	settings.caption_enabled_changed.connect(func(enabled: bool):
		if not enabled:
			caption.hide()
			_caption_timer.stop())
	add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_KEEP_SIZE)
	caption.offset_left = -380
	caption.offset_right = 380
	caption.offset_top = -148
	caption.offset_bottom = -104
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.text_direction = Control.TEXT_DIRECTION_AUTO
	caption.add_theme_font_size_override("font_size", 26)
	caption.add_theme_constant_override("outline_size", 10)
	caption.add_theme_color_override("font_outline_color", Color.BLACK)
	caption.hide()
	add_child(_caption_timer)
	_caption_timer.one_shot = true
	_caption_timer.timeout.connect(caption.hide)


func show_caption(message: String, duration := 3.0) -> void:
	if not settings.captions_enabled or message.is_empty():
		return
	caption.text = message
	caption.show()
	_caption_timer.start(maxf(0.1, duration))
