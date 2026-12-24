extends Control
## Renders a local match view and forwards player intents.

signal host_requested
signal join_requested(address: String)
signal leave_requested
signal rematch_requested

@onready var connect_panel: PanelContainer = %Connect
@onready var match_panel: PanelContainer = %Match
@onready var party_lobby = $PartyLobby
@onready var party_scoreboard = $PartyScoreboard


func _ready() -> void:
	%Host.pressed.connect(func(): host_requested.emit())
	%Join.pressed.connect(_join)
	%Address.text_submitted.connect(func(_address: String): _join())
	%Leave.pressed.connect(func(): leave_requested.emit())
	%Rematch.pressed.connect(func(): rematch_requested.emit())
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


func _join() -> void:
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
