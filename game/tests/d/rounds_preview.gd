extends Node3D

const Rules := preload("res://modes/round_rules.gd")
const TEAM_NAMES := ["Blue", "Orange"]

@onready var shell = $Overlay/Shell
@onready var controls: HBoxContainer = $Overlay/FixtureControls
@onready var tokens: Array[MeshInstance3D] = [$Blue, $Orange]
@onready var spawns: Array[Marker3D] = [$FoodCourt/Spawns/Team0/Start3, $FoodCourt/Spawns/Team1/Start3]

var rules: Rules
var players: Array[PawnState] = []
var _events: Array[GameEvent] = []
var _tick := 0
var _event_id := 0
var _session_label := ""


func _ready() -> void:
	shell.host_requested.connect(_open_match.bind("Simulated host"))
	shell.join_requested.connect(func(_address: String): _open_match("Simulated join"))
	shell.leave_requested.connect(_leave)
	shell.rematch_requested.connect(func(): rules.start_match())
	controls.get_node("BlueKO").pressed.connect(queue_ko.bind(0))
	controls.get_node("OrangeKO").pressed.connect(queue_ko.bind(1))
	_leave()


func _leave() -> void:
	rules = Rules.new()
	rules.round_started.connect(_reset_players)
	rules.respawned.connect(_spawn)
	players.clear()
	_events.clear()
	for token in tokens:
		token.hide()
	controls.hide()
	shell.show_connect()


func _open_match(session_label: String) -> void:
	_session_label = session_label
	rules.start_match()


func _reset_players() -> void:
	_events.clear()
	players = [PawnState.new(), PawnState.new()]
	for slot in 2:
		players[slot].slot = slot
		players[slot].team = slot
		_spawn(slot)
	_render()


func _spawn(slot: int) -> void:
	var player := players[slot]
	player.position = spawns[slot].global_position
	player.yaw = spawns[slot].global_rotation.y
	player.hp = 100.0
	player.shield = 0.0
	player.velocity = Vector3.ZERO
	tokens[slot].global_position = player.position + Vector3.UP * 0.9


func queue_ko(source: int) -> void:
	if rules.phase != Rules.Phase.LIVE or not (rules.alive[0] and rules.alive[1]):
		return
	_event_id += 1
	var event := GameEvent.new()
	event.event_id = _event_id
	event.host_tick = _tick + 1
	event.kind = &"ko"
	event.source = source
	event.target = 1 - source
	_events.append(event)


func _physics_process(delta: float) -> void:
	if rules.phase == Rules.Phase.LOBBY:
		return
	_tick += 1
	rules.advance(_tick, delta, _events)
	_events.clear()
	for slot in 2:
		if not rules.alive[slot]:
			players[slot].hp = 0.0
	_render()


func _render() -> void:
	var status := ""
	match rules.phase:
		Rules.Phase.COUNTDOWN:
			status = "Round starts in %d" % ceili(rules.seconds_left)
		Rules.Phase.LIVE:
			status = "%ds left • First to %d" % [ceili(rules.seconds_left), Rules.SCORE_LIMIT]
		Rules.Phase.ROUND_END, Rules.Phase.SET_END:
			status = "Draw" if rules.winner < 0 else "%s wins" % TEAM_NAMES[rules.winner]
	var score := "Blue %d   —   %d Orange" % rules.scores
	shell.render_match("%s • %s" % [_session_label, status], score,
			"%s   |   %s" % [_player_label(0), _player_label(1)], rules.phase == Rules.Phase.SET_END)
	controls.visible = rules.phase == Rules.Phase.LIVE
	var can_ko := rules.alive[0] and rules.alive[1]
	for button in controls.get_children():
		button.disabled = not can_ko
	for slot in 2:
		tokens[slot].visible = rules.alive[slot]


func _player_label(slot: int) -> String:
	if rules.alive[slot]:
		return "%s %d HP" % [TEAM_NAMES[slot], roundi(players[slot].hp)]
	if rules.phase != Rules.Phase.LIVE:
		return "%s eliminated" % TEAM_NAMES[slot]
	var source: int = rules.eliminated_by[slot]
	if source >= 0:
		return "%s KO by %s • %ds" % [TEAM_NAMES[slot], TEAM_NAMES[source], ceili(rules.respawn_left[slot])]
	return "%s respawns in %ds" % [TEAM_NAMES[slot], ceili(rules.respawn_left[slot])]
