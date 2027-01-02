class_name PeerSession
extends Node3D
## A2 listen host. Only the host calls Pawn.step or creates authoritative states.

signal status_changed(message: String)
signal connection_error
signal local_pawn_changed(pawn: CharacterBody3D)
signal view_changed

const DEFAULT_PORT := 7000
const SERVER := 1
const PAWN := preload("res://combat/pawn.tscn")
const PawnController := preload("res://combat/pawn.gd")
const AVATAR := preload("res://cast/avatar.tscn")
const Combat := preload("res://combat/combat_rules.gd")
const Rules := preload("res://modes/round_rules.gd")
const Lobby := preload("res://net/lobby_state.gd")
const Arenas := preload("res://maps/arenas.gd")
const ContactShadow := preload("res://maps/contact_shadow.gd")
const PersonalScan := preload("res://fx/personal_scan.gd")
const WireTrack := preload("res://net/motion_track.gd")
const PlayCamera := preload("res://core/play_camera.gd")
const ShutterArt := preload("res://fx/adham_shutters.gd")
const FieldCue := preload("res://core/field_cue.gd")
signal local_impact(eliminated: bool, healed: bool)
signal kill_streak_changed(count: int)

const Bar := preload("res://ui/vital_bar.gd")
const OmerFX := preload("res://fx/omar_fx.gd")
const Mix := preload("res://fx/game_mix.gd")
const SFX := Mix.Bank.SFX
const FIELD_SOUNDS := {
	&"bajunaid": {&"windup": &"tape", &"burst": &"burst"},
	&"adham": {&"cast": &"skewer_spill"},
	&"osama": {&"cast": &"decoy", &"land": &"glitter"},
	&"abdulaziz": {&"windup": &"record", &"pulse": &"pulse"},
}
const PracticeTarget := preload("res://combat/practice_target.gd")
const WIRE_VERSION := 17
# Bump for incompatible gameplay builds, independently of the wire schema.
const BUILD_ID := "unread-street-24"
const HANDSHAKE_TICKS := 300
const MOVEMENT_ACTIONS := InputFrame.Action.JUMP | InputFrame.Action.DASH | InputFrame.Action.SLIDE
const PACE_FLAGS := InputFrame.Action.WALK | InputFrame.Action.SPRINT
const HELD_FLAGS := InputFrame.Action.AIM | PACE_FLAGS | InputFrame.Action.FIRE | InputFrame.Action.ULTIMATE | InputFrame.Action.CANCEL_CHARGE
const ACTIONS := MOVEMENT_ACTIONS | Combat.ACTIONS
const VIEW_FLAGS := HELD_FLAGS | InputFrame.Action.SHOULDER
const PITCH_LIMIT := deg_to_rad(75.0)
const INPUT_TIMEOUT_TICKS := 15
const MAX_PREDICTION_FRAMES := 30
const SNAP_DISTANCE := 2.0
const EFFECT_KINDS := [&"fire", &"melee", &"reload", &"dash", &"hit", &"ko", &"skill"]
const MOTION_TIMERS := [&"dash", &"reload", &"skill", &"dash_active", &"shove_active",
	&"shove_immunity", &"charge_windup", &"charge_active", &"credit_limit", &"ayran_slow", &"melee",
	&"outage", &"pinged", &"scorch", &"fire"]
const ROUTER_TIMERS := [&"battery", &"emp_boot", &"full_bars", &"no_signal", &"link", &"ult_lock"]
const ADHAM_TIMERS := [&"battery", &"ult_lock", &"grill", &"skewer_charge", &"shutters", &"toggle", &"door_open", &"target_blocked"]
const AKEEL_TIMERS := [&"battery", &"cashback", &"royal", &"ult_lock"]
const WEEZLY_TIMERS := [&"battery", &"stuck", &"ult_lock"]
const CHEF_TIMERS := [&"battery", &"hot", &"buffet", &"meal_lock", &"melee_windup", &"ult_lock"]
const Phase = Rules.Phase

@onready var arena: Node3D = $"../Arena"
var pawns: Dictionary[int, PawnController] = {}
var session_id := 0
var local_pawn: PawnController
var last_action_ack := 0
var match_view: Dictionary = {}
const SUPPORT_LABELS := {
	&"muath": "Rescue · Healed",
}

@onready var hotspot: Area3D = arena.get_node("Hotspot")
var play_camera: PlayCamera
var _scan: PersonalScan
var _tracks: Dictionary[int, WireTrack] = {}
var _prediction: Array[Dictionary] = []
var _authority: Dictionary = {}
var _applied_remote_actions: Dictionary[int, int] = {}
var _replay_edges := 0
var _rules: Rules
var _combat: Combat
var _events: Array[GameEvent] = []
var _round := 0
var _commit_tick := -1
var _needs_commit := false
var _rematch_pending := false
var _hosting := false
var _tick := 0
var _last_snapshot := -1
var _local_input := InputFrame.new()
var _action_seq := 0
var _pending_local_actions := 0
var _lobby := Lobby.new()
var _pending_peers: Dictionary[int, int] = {}
var _rejected_peers: Dictionary[int, int] = {}
var _client_build := BUILD_ID
var _client_wire := WIRE_VERSION


class RemoteInput:
	var frame := InputFrame.new()
	var last_tick := 0
	var motion_tokens := 4.0
	var action_tokens := 4.0
	var action_seq := 0
	var pending := 0
	var view := 0
	var action_view := 0
	var action_look := Vector2.ZERO
	var next_lobby_tick := 0
	var next_ready_tick := 0
	var next_name_tick := 0


var _inputs: Dictionary[int, RemoteInput] = {}
var _late_joins: Array[int] = []
var waiting_for_round := false
var last_address := ""
var last_port := DEFAULT_PORT
var _round_entities: Node3D
var _blink_epochs: Dictionary[int, int] = {}
var _dummy: PracticeTarget
var _feedback := preload("res://fx/hit_feedback.gd").new()
var _life_kills := 0


func _ready() -> void:
	add_child(_feedback)
	local_impact.connect(_confirm_impact)
	play_camera = PlayCamera.new()
	play_camera.near = 0.05
	add_child(play_camera)
	hotspot.hide()
	_round_entities = Node3D.new()
	_round_entities.name = "RoundEntities"
	add_child(_round_entities)
	_scan = PersonalScan.new()
	_scan.name = "PersonalScan"
	add_child(_scan)
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(_connection_failed)
	multiplayer.server_disconnected.connect(_server_disconnected)
	multiplayer.peer_connected.connect(_peer_connected)
	multiplayer.peer_disconnected.connect(_peer_disconnected)


func host(port: int = DEFAULT_PORT) -> Error:
	leave()
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(port, GameContract.MAX_PLAYERS, 3)
	if error != OK:
		connection_error.emit()
		status_changed.emit("Host failed: %s" % error_string(error))
		return error
	_hosting = true
	session_id = randi_range(1, 2147483647)
	multiplayer.multiplayer_peer = peer
	_combat = Combat.new()
	_combat.round_entities = _round_entities
	add_child(_combat)
	_combat.action_event.connect(_collect_event)
	_combat.private_action_event.connect(_route_private_event)
	_lobby.admit(SERVER)
	_select_arena(_lobby.model.arena_id)
	_reset_rules()
	_spawn_pawn(SERVER, _spawn_state(SERVER))
	status_changed.emit("Hosting on UDP %d" % port)
	_publish_lobby()
	return OK


func join(address: String, port: int = DEFAULT_PORT) -> Error:
	leave()
	last_address = address
	last_port = port
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, port, 3)
	if error != OK:
		connection_error.emit()
		status_changed.emit("Join failed: %s" % error_string(error))
		return error
	multiplayer.multiplayer_peer = peer
	status_changed.emit("Connecting to %s:%d" % [address, port])
	return OK


func reconnect() -> void:
	if not last_address.is_empty() and not local_pawn and not waiting_for_round:
		join(last_address, last_port)


func leave() -> void:
	_reset_feedback()
	_clear_round_entities()
	_late_joins.clear()
	_blink_epochs.clear()
	waiting_for_round = false
	_clear_prediction()
	hotspot.set_objective_state(0, 0.0)
	hotspot.hide()
	_tracks.clear()
	_applied_remote_actions.clear()
	_clear_scan()
	for id in pawns.keys():
		_remove_pawn(id)
	if _combat:
		_combat.queue_free()
		_combat = null
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	_rules = null
	match_view = {}
	_events.clear()
	_round = 0
	_commit_tick = -1
	_needs_commit = false
	_rematch_pending = false
	_hosting = false
	_inputs.clear()
	_pending_peers.clear()
	_rejected_peers.clear()
	_lobby = Lobby.new()
	session_id = 0
	_tick = 0
	_last_snapshot = -1
	_local_input = InputFrame.new()
	_action_seq = 0
	last_action_ack = 0
	_pending_local_actions = 0
	status_changed.emit("Offline")
	view_changed.emit()


func _reset_rules() -> void:
	_rules = Rules.new()
	_rules.respawned.connect(_respawn)
	_rules.round_started.connect(_reset_round)
	_refresh_match_view()


func _peer_connected(id: int) -> void:
	if _hosting:
		_pending_peers[id] = _tick + HANDSHAKE_TICKS


func _connected() -> void:
	request_join.rpc_id(SERVER, GameContract.COMPATIBILITY_VERSION, _client_wire, _client_build)


func _connection_failed() -> void:
	leave()
	connection_error.emit()
	status_changed.emit("Connection failed")


func _server_disconnected() -> void:
	leave()
	connection_error.emit()
	status_changed.emit("Host left or the connection was lost. Returned to the connection screen.")


func _peer_disconnected(id: int) -> void:
	_pending_peers.erase(id)
	_rejected_peers.erase(id)
	_late_joins.erase(id)
	if not _hosting or not _lobby.slots.has(id):
		return
	_remove_pawn(id)
	_inputs.erase(id)
	_applied_remote_actions.erase(id)
	_lobby.drop(id)
	_return_to_lobby()
	status_changed.emit("Player left | lobby open")


@rpc("any_peer", "call_remote", "reliable", 0)
func request_join(version: int, wire_version: int, build: String) -> void:
	if not _hosting:
		return
	var sender := multiplayer.get_remote_sender_id()
	if not _pending_peers.erase(sender):
		return
	if version != GameContract.COMPATIBILITY_VERSION or wire_version != WIRE_VERSION:
		_reject(sender, "Different multiplayer versions. Everyone should update Unread.")
	elif build != BUILD_ID:
		_reject(sender, "Different game builds. Everyone should update Unread.")
	elif _lobby.slots.size() + _late_joins.size() >= GameContract.MAX_PLAYERS:
		_reject(sender, "Room full (10 players).")
	elif _rules.phase != Phase.LOBBY:
		_late_joins.append(sender)
		receive_waiting.rpc_id(sender)
		status_changed.emit("%d waiting for the next round lobby" % _late_joins.size())
		if _rules.phase == Phase.SET_END or _rules.is_practice():
			_return_to_lobby()
	else:
		_admit_peer(sender)
		_publish_lobby()


func _admit_peer(id: int) -> void:
	if not _lobby.admit(id):
		_reject(id, "Room full (10 players).")
		return
	var state := _spawn_state(id)
	var remote := RemoteInput.new()
	remote.frame.yaw = state.yaw
	remote.last_tick = _tick
	_inputs[id] = remote
	_spawn_pawn(id, state)


@rpc("authority", "call_remote", "reliable", 0)
func receive_waiting() -> void:
	waiting_for_round = true
	status_changed.emit("Waiting for the next round lobby. You can leave the queue at any time.")
	view_changed.emit()


func _reject(id: int, reason: String) -> void:
	# Give the reliable reason time to arrive; a denied peer owns no slot.
	_rejected_peers[id] = _tick + 120
	receive_rejection.rpc_id(id, reason)


@rpc("authority", "call_remote", "reliable", 0)
func receive_rejection(reason: String) -> void:
	leave()
	connection_error.emit()
	status_changed.emit(reason)


@rpc("authority", "call_remote", "reliable", 0)
func receive_roster(id: int, tick: int, states: Dictionary, view: Dictionary) -> void:
	if _hosting or (session_id != 0 and id != session_id):
		return
	var first := session_id == 0
	waiting_for_round = false
	session_id = id
	_select_arena(view.lobby.arena_id)
	_last_snapshot = maxi(_last_snapshot, tick)
	for peer_id in pawns.keys():
		if not states.has(peer_id):
			_remove_pawn(peer_id)
	for peer_id: int in states:
		if not pawns.has(peer_id):
			_spawn_pawn(peer_id, _decode_state(states[peer_id]))
	_apply_view(states, view, tick)
	if first:
		status_changed.emit("Connected to lobby")


func is_host() -> bool:
	return _hosting


func set_lobby_name(value: String) -> void:
	_lobby_intent(&"name", value)


func set_lobby_kit(kit: StringName) -> void:
	_lobby_intent(&"kit", kit)


func set_lobby_ready(ready: bool) -> void:
	_lobby_intent(&"ready", ready)


func set_lobby_arena(id: StringName) -> void:
	_lobby_intent(&"arena", id)


func set_lobby_night(value: bool) -> void:
	_lobby_intent(&"night", value)


func set_lobby_mode(mode: StringName) -> void:
	_lobby_intent(&"mode", mode)


func set_lobby_uneven(confirmed: bool) -> void:
	_lobby_intent(&"uneven", confirmed)


func set_lobby_rotation(consent: bool) -> void:
	_lobby_intent(&"rotate", consent)


func swap_lobby_team(other_slot: int) -> void:
	_lobby_intent(&"swap", other_slot)


func _lobby_intent(command: StringName, value: Variant) -> void:
	if session_id == 0 or not _can_edit_lobby(match_view, command):
		return
	if _hosting:
		_apply_lobby_intent(SERVER, command, value)
	else:
		submit_lobby.rpc_id(SERVER, session_id, command, value, _round)


func _can_edit_lobby(view: Dictionary, command: StringName) -> bool:
	return view.get("phase") == Phase.LOBBY or (view.get("repick", false) and command == &"kit")


@rpc("any_peer", "call_remote", "reliable", 0)
func submit_lobby(id: int, command: StringName, value: Variant, round_id: int) -> void:
	if not _valid_sender(id) or round_id != _round or not _can_edit_lobby(match_view, command):
		return
	var peer_id := multiplayer.get_remote_sender_id()
	var remote := _inputs[peer_id]
	# Kit selection and Ready can arrive in the same ENet batch.
	if command == &"ready":
		if _tick < remote.next_ready_tick:
			return
		remote.next_ready_tick = _tick + 3
	elif command == &"name":
		if _tick < remote.next_name_tick:
			return
		remote.next_name_tick = _tick + 3
	else:
		if _tick < remote.next_lobby_tick:
			return
		remote.next_lobby_tick = _tick + 3
	_apply_lobby_intent(peer_id, command, value)


func _apply_lobby_intent(peer_id: int, command: StringName, value: Variant) -> void:
	var changed := false
	var slot: int = _lobby.slots[peer_id]
	match command:
		&"name":
			changed = value is String and _lobby.model.rename(slot, value)
		&"kit":
			changed = value is StringName and _lobby.set_kit(peer_id, value)
		&"ready":
			changed = value is bool and _lobby.set_ready(peer_id, value)
		&"arena":
			changed = peer_id == SERVER and value is StringName and _lobby.model.set_arena(value)
		&"night":
			changed = peer_id == SERVER and value is bool and _lobby.model.set_night(value)
		&"mode":
			changed = value is StringName and _lobby.set_mode(peer_id, value)
		&"uneven":
			if peer_id == SERVER and value is bool:
				_lobby.model.confirm_uneven(value)
				changed = true
		&"rotate":
			changed = value is bool and _lobby.model.set_rotation_consent(slot, value)
		&"swap":
			changed = value is int and _lobby.model.swap_teams(slot, value)
	if changed and _rules.phase == Phase.LOBBY:
		_publish_lobby()
	elif changed:
		_needs_commit = true


func request_start() -> void:
	if _hosting and _rules.phase == Phase.LOBBY and _lobby.can_start():
		_start_set()


func request_lobby() -> void:
	if _hosting and (_rules.phase == Phase.SET_END or (_rules.is_practice() and _rules.phase == Phase.LIVE)):
		_return_to_lobby()


## Roster changes take effect in a fresh lobby at the round boundary.
## D's current set rules keep fixed slot/team history for the lifetime of a set.
func _return_to_lobby() -> void:
	_reset_feedback()
	_clear_round_entities()
	_clear_round_cues()
	_clear_scan()
	_events.clear()
	_rematch_pending = false
	_pending_local_actions = 0
	for id in _lobby.slots:
		_lobby.set_ready(id, false)
		if _inputs.has(id):
			_inputs[id].pending = 0
	_reset_rules()
	for id in _late_joins:
		_admit_peer(id)
	_late_joins.clear()
	_publish_lobby()
	status_changed.emit("Lobby open")


func _select_arena(id: StringName) -> void:
	var next := Arenas.select(arena, id)
	if next != arena:
		arena = next
		hotspot = arena.get_node("Hotspot")
		hotspot.hide()


func _publish_lobby() -> void:
	_select_arena(_lobby.model.arena_id)
	for id in _lobby.slots:
		_reset_pawn(id)
	_refresh_match_view()
	_needs_commit = false
	var states := _snapshot()
	for id in _inputs:
		receive_roster.rpc_id(id, session_id, _tick, states, match_view)
	view_changed.emit()


func _spawn_state(peer_id: int) -> PawnState:
	var slot: int = _lobby.slots[peer_id]
	var active := _rules.phase != Phase.LOBBY
	var row: Dictionary = _lobby.model.players[slot]
	var team: int = _rules.round_teams.get(slot, row.team) if active else row.team
	var bank: int = _rules.bank_for_slot(slot) if active else team
	var index := 0
	for other: int in _lobby.model.players:
		var other_bank: int = _rules.bank_for_slot(other) if active else _lobby.model.players[other].team
		if other < slot and other_bank == bank:
			index += 1
	var bank_name := "FFA" if bank < 0 else "Team%d" % bank
	var marker := arena.get_node("Spawns/" + bank_name).get_child(index) as Marker3D
	var state := PawnState.new()
	state.slot = slot
	state.team = team
	state.kit = row.kit
	state.hp = GameContract.max_health(state.kit)
	state.ammo = Combat.capacity(state.kit)
	state.position = marker.global_position
	state.yaw = marker.global_rotation.y
	return state


func _spawn_pawn(id: int, state: PawnState) -> void:
	var pawn := PAWN.instantiate() as PawnController
	pawn.name = "Peer_%d" % id
	add_child(pawn)
	pawn.apply_state(state)
	var avatar := AVATAR.instantiate() as Node3D
	avatar.name = "Avatar"
	avatar.set_local_player(id == multiplayer.get_unique_id())
	pawn.get_node("VisualRoot").add_child(avatar)
	ContactShadow.attach(avatar)
	pawn.get_node("VisualRoot").add_child(Bar.new())
	if avatar.has_method("configure"):
		avatar.call("configure", state.kit, _cast_team(state.team))
	pawns[id] = pawn
	if _hosting:
		_combat.register_pawn(pawn)
	if id == multiplayer.get_unique_id():
		local_pawn = pawn
		_local_input.yaw = state.yaw
		local_pawn_changed.emit(pawn)
	elif not _hosting:
		var visual := pawn.get_node("VisualRoot") as Node3D
		visual.top_level = true
		visual.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		visual.global_transform = pawn.global_transform


func _remove_pawn(id: int) -> void:
	var pawn := pawns[id]
	if _combat:
		_combat.unregister_pawn(pawn.read_state().slot)
	_clear_field_cues(pawn.read_state().slot)
	_remove_field_cue("Shutters%d" % pawn._state.slot)
	_remove_field_cue("ShutterArt%d" % pawn._state.slot)
	var delivery := _round_entities.get_node_or_null("Kitchen%d" % pawn._state.slot)
	if delivery:
		delivery.queue_free()
	_blink_epochs.erase(id)
	pawns.erase(id)
	_tracks.erase(id)
	if pawn == local_pawn:
		_clear_prediction()
		local_pawn = null
		local_pawn_changed.emit(null)
	remove_child(pawn)
	pawn.queue_free()


## Sample local controls; send movement and numbered actions through separate channels.
func set_local_input(move: Vector2, yaw: float, pitch: float, pressed: int = 0,
		aiming: bool = false, pace: int = 0, firing: bool = false, holding_ultimate := false, cancel_charge := false) -> void:
	_local_input.move = move.limit_length()
	_local_input.yaw = wrapf(yaw, -PI, PI)
	_local_input.pitch = clampf(pitch, -PITCH_LIMIT, PITCH_LIMIT)
	_local_input.held = (InputFrame.Action.AIM if aiming else 0) | (pace & PACE_FLAGS)
	if cancel_charge:
		_local_input.held |= InputFrame.Action.CANCEL_CHARGE
	if firing:
		_local_input.held |= InputFrame.Action.FIRE
	if holding_ultimate:
		_local_input.held |= InputFrame.Action.ULTIMATE
	if match_view.get("phase") != Phase.LOBBY:
		_pending_local_actions |= pressed & ACTIONS
	if local_pawn and pressed & InputFrame.Action.SHOULDER:
		local_pawn.shoulder_sign *= -1.0


func _physics_process(delta: float) -> void:
	if not local_pawn:
		return
	_tick += 1
	if _hosting:
		for id in _pending_peers.keys():
			if _tick >= _pending_peers[id]:
				_pending_peers.erase(id)
				_reject(id, "Admission timed out.")
		for id in _rejected_peers.keys():
			if _tick >= _rejected_peers[id]:
				_rejected_peers.erase(id)
				multiplayer.multiplayer_peer.disconnect_peer(id)
		if _rules.phase != Phase.LOBBY:
			_simulate(delta)
	else:
		_reconcile(delta)
		if match_view.get("phase") != Phase.LOBBY:
			_predict_and_send(delta)
	if local_pawn and match_view.get("phase") == Phase.LIVE:
		play_camera.inspect(local_pawn)
		if local_pawn._state.cooldowns.get(&"royal",0.) > 0.:
			local_pawn.get_node("VisualRoot/Avatar").preview_royal(play_camera.royal_spot, play_camera.royal_normal)


func _process(delta: float) -> void:
	for id in _tracks:
		var visual := pawns[id].get_node("VisualRoot") as Node3D
		visual.global_transform = _tracks[id].advance(delta)


func present_local_camera(yaw: float, pitch: float, aiming: bool, delta: float, reduced_shake := false) -> void:
	if local_pawn and play_camera.current:
		play_camera.update_view(local_pawn, yaw, pitch, aiming, delta, reduced_shake)


func activate_play_camera(yaw: float, pitch: float) -> void:
	if local_pawn:
		play_camera.update_view(local_pawn, yaw, pitch, false, 0.0)
		play_camera.make_current()
		play_camera.listener.make_current()


func _clear_prediction() -> void:
	_prediction.clear()
	_authority.clear()
	_replay_edges = 0
	if play_camera:
		play_camera.correction = Vector3.ZERO


func _reconcile(delta: float) -> void:
	if _authority.is_empty():
		return
	var previous := local_pawn.global_position
	var baseline: PawnState = _authority.state
	var action_ack: int = _authority.action
	var motion_ack: int = _authority.motion
	_apply_pawn_state(local_pawn, baseline)
	# Motion and actions use separate channels. A covered movement sample
	# can still carry an action the host has not simulated yet.
	var retained: Array[Dictionary] = []
	var pending_edges := 0
	for entry: Dictionary in _prediction:
		var frame: InputFrame = entry.frame
		var pending_action: bool = entry.action > action_ack and frame.pressed != 0
		if frame.seq <= motion_ack:
			if pending_action:
				retained.append(entry)
				pending_edges |= frame.pressed
			continue
		retained.append(entry)
		var pressed := frame.pressed
		frame.pressed = (pressed if pending_action else 0) | pending_edges
		pending_edges = 0
		_step_prediction(frame, delta)
		frame.pressed = pressed
	_prediction = retained
	_replay_edges = pending_edges
	_authority.clear()
	_update_alive(local_pawn)
	var error := previous - local_pawn.global_position
	if error.length() >= SNAP_DISTANCE:
		play_camera.correction = Vector3.ZERO
		local_pawn.reset_physics_interpolation()
	elif error.length() > 0.015:
		play_camera.correction = (play_camera.correction + error).limit_length(0.6)
	view_changed.emit()


func _simulate(delta: float) -> void:
	if not _late_joins.is_empty() and _rules.phase == Phase.ROUND_END and _rules.seconds_left <= delta + 0.000001:
		_return_to_lobby()
		return
	_events.clear()
	if _rematch_pending:
		_rematch_pending = false
		_start_set()
	var live := _rules.phase == Phase.LIVE
	_local_input.seq += 1
	var local_actions := _pending_local_actions
	_pending_local_actions = 0
	_step_pawn(local_pawn, _local_input, local_actions, _local_input.seq, live, delta)
	for id in _inputs:
		_step_remote(id, live, delta)
	if live:
		_combat.practice = _rules.is_practice()
		if _dummy:
			_dummy.advance(delta)
		_combat.step(_tick, delta)
	var phase_before := _rules.phase
	var prior_score := 0
	var prior_mask := _rules.hotspot_mask
	var occupants: Array[int] = []
	if live and _rules.mode == Rules.HOTSPOT and not _rules.is_practice():
		prior_score = _rules.scores[0] + _rules.scores[1]
		occupants = _hotspot_occupants()
	_rules.advance(_tick, delta, _events, occupants)
	if _rules.mode == Rules.HOTSPOT and live and not _rules.is_practice():
		_needs_commit = _needs_commit or prior_mask != _rules.hotspot_mask \
			or prior_score != _rules.scores[0] + _rules.scores[1]
	if _rules.phase != phase_before and _rules.phase != Phase.LIVE:
		_clear_scan()
		_clear_round_entities()
	_needs_commit = _needs_commit or _rules.phase != phase_before
	_refresh_match_view()
	for pawn: PawnController in pawns.values():
		_update_alive(pawn)
		_update_avatar(pawn, pawn.is_on_floor(), pawn.aim_pitch)
	# Hit cues are reliable, but ordinary HP changes ride the replaceable motion
	# stream. A KO or lifecycle transition still commits the complete state.
	var state_commit := _needs_commit or _events.any(func(event: GameEvent): return event.kind == &"ko")
	if state_commit or not _events.is_empty():
		if state_commit and not _inputs.is_empty():
			var states := _snapshot()
			for id in _inputs:
				receive_commit.rpc_id(id, session_id, _tick, states, match_view,
					_inputs[id].frame.seq, _applied_remote_actions.get(id, 0))
		for event in _events:
			_present_event(event)
		if not _events.is_empty() and not _inputs.is_empty():
			var effects := _encode_effects()
			for id in _inputs:
				receive_effects.rpc_id(id, session_id, _round, effects)
		_needs_commit = false
	if _tick % 3 == 0 and not state_commit:
		if not _inputs.is_empty():
			var states := _motion_snapshot()
			var respawns := PackedFloat32Array(_rules.respawn_left)
			for id in _inputs:
				var motion := _inputs[id].frame.seq
				var action: int = _applied_remote_actions.get(id, 0)
				# Only the owner replays inputs. Avoid duplicating every player's
				# button buffers and slide timers in the shared ten-player rows.
				var prediction := PackedFloat32Array()
				for timer in PawnController.MOTION_TIMERS:
					prediction.append(pawns[id]._state.cooldowns.get(timer, 0.))
				receive_snapshot.rpc_id(id, session_id, _tick, _round, _rules.phase,
					_rules.seconds_left, respawns, states, motion, action, _objective_state(), prediction)
	if state_commit or not _events.is_empty() or _tick % 3 == 0:
		view_changed.emit()


func _hotspot_occupants() -> Array[int]:
	var slots: Array[int] = []
	for body in hotspot.get_overlapping_bodies():
		var pawn := body as PawnController
		if pawn and pawn in pawns.values():
			var state := pawn.read_state()
			if state.hp > 0.0:
				slots.append(state.slot)
	return slots


func _objective_state() -> Vector2:
	return Vector2(_rules.hotspot_mask, _rules.hotspot_contested_seconds) if _rules.phase == Phase.LIVE else Vector2.ZERO


func _present_objective() -> void:
	hotspot.visible = match_view.get("mode") == Rules.HOTSPOT
	var value: Vector2 = match_view.get("objective", Vector2.ZERO)
	hotspot.set_objective_state(int(value.x), value.y)


func _step_remote(id: int, live: bool, delta: float) -> void:
	var remote := _inputs[id]
	remote.motion_tokens = minf(4.0, remote.motion_tokens + 30.0 * delta)
	remote.action_tokens = minf(4.0, remote.action_tokens + 10.0 * delta)
	if _tick - remote.last_tick > INPUT_TIMEOUT_TICKS:
		remote.frame.move = Vector2.ZERO
		remote.view &= ~(InputFrame.Action.FIRE | InputFrame.Action.AIM | InputFrame.Action.ULTIMATE)
		remote.view |= InputFrame.Action.CANCEL_CHARGE
	var actions := remote.pending
	remote.pending = 0
	var frame := remote.frame
	var look := Vector2(frame.yaw, frame.pitch)
	var view := remote.action_view if actions else remote.view
	if actions:
		frame.yaw = remote.action_look.x
		frame.pitch = remote.action_look.y
	frame.held = view & HELD_FLAGS
	var pawn := pawns[id]
	pawn.shoulder_sign = -1.0 if view & InputFrame.Action.SHOULDER else 1.0
	_step_pawn(pawn, frame, actions, remote.action_seq, live, delta)
	if actions:
		_applied_remote_actions[id] = remote.action_seq
	frame.yaw = look.x
	frame.pitch = look.y


func _step_pawn(pawn: PawnController, input: InputFrame, actions: int, sequence: int, live: bool, delta: float) -> void:
	var move := input.move
	var state := pawn.read_state()
	input.pressed = (actions & MOVEMENT_ACTIONS) if live else 0
	if not live:
		input.move = Vector2.ZERO
	pawn.step(input, delta)
	input.move = move
	if live:
		_combat.hold_fire(state.slot, bool(input.held & InputFrame.Action.FIRE),
				bool(input.held & InputFrame.Action.AIM), bool(input.held & InputFrame.Action.ULTIMATE),
				bool(input.held & InputFrame.Action.CANCEL_CHARGE))
		_combat.submit_actions(state.slot, sequence, actions)
	if state.cooldowns.get(&"dash", 0.0) <= 0.0 and pawn.read_state().cooldowns.get(&"dash", 0.0) > 0.0:
		var event := GameEvent.new()
		event.host_tick = _tick
		event.kind = &"dash"
		event.source = state.slot
		event.position = pawn.global_position
		if state.kit == &"ibrahim":
			event.value = {"from": state.position, "to": pawn.global_position}
			_blink_epochs[pawns.find_key(pawn)] = _tick
			if pawn == local_pawn:
				play_camera.correction = Vector3.ZERO
		_events.append(event)


func _predict_and_send(delta: float) -> void:
	var look := Vector2(_local_input.yaw, _local_input.pitch)
	var view := _local_input.held
	if local_pawn.shoulder_sign < 0.0:
		view |= InputFrame.Action.SHOULDER
	_local_input.seq += 1
	if _tick % 2 == 0:
		submit_motion.rpc_id(SERVER, session_id, _local_input.seq, _local_input.move, look, view)

	var actions := _pending_local_actions
	_pending_local_actions = 0
	if match_view.get("phase") != Phase.LIVE:
		return
	var action_id := 0
	if actions:
		_action_seq += 1
		action_id = _action_seq
		submit_action.rpc_id(SERVER, session_id, action_id, actions, look, view, _round)
	var frame := InputFrame.new()
	frame.seq = _local_input.seq
	frame.move = _local_input.move
	frame.yaw = look.x
	frame.pitch = look.y
	frame.held = _local_input.held
	frame.pressed = actions & MOVEMENT_ACTIONS
	if _prediction.size() == MAX_PREDICTION_FRAMES:
		_prediction.pop_front()
	_prediction.append({"frame": frame, "action": action_id})
	var pressed := frame.pressed
	frame.pressed |= _replay_edges
	_replay_edges = 0
	_step_prediction(frame, delta)
	frame.pressed = pressed
	local_pawn._update_camera(delta)
	_update_avatar(local_pawn, local_pawn.is_on_floor(), look.y)


func _step_prediction(frame: InputFrame, delta: float) -> void:
	local_pawn.step(frame, delta)
	if local_pawn.dashed_this_step:
		local_pawn._state.cooldowns.erase(&"ayran_slow")
	# Only age the movement multiplier. B owns skill casts, healing and kick contacts.


# Reliable, host-confirmed events include practice KOs. Never count predicted
# hits, round score changes, or a burn that finished after the owner died.
func _confirm_impact(eliminated: bool, healed: bool) -> void:
	if eliminated and local_pawn and local_pawn._state.hp > 0.:
		_life_kills += 1
		kill_streak_changed.emit(_life_kills)
	_feedback.confirm(eliminated, healed, _life_kills)


func _reset_feedback() -> void:
	_feedback.reset()
	if _life_kills:
		_life_kills = 0
		kill_streak_changed.emit(0)


func _collect_event(event: GameEvent) -> void:
	# B may queue a cancellation as an old combatant is unregistered.
	if event.host_tick == _tick:
		if _dummy and is_instance_valid(_dummy.pawn) and event.target == _dummy.pawn._state.slot and event.kind in [&"hit", &"ko"]:
			_dummy.impact(event)
			local_impact.emit(event.kind == &"ko",false)
			return
		_events.append(event)
		if event.kind == &"skill" and event.value.kit == &"osama" and event.value.phase == &"land":
			var pawn := pawn_for_slot(event.source)
			if pawn:
				var id: int = pawns.find_key(pawn)
				_blink_epochs[id] = _tick
				pawn.reset_physics_interpolation()
				if pawn == local_pawn:
					play_camera.correction = Vector3.ZERO
				_needs_commit = true


func _route_private_event(recipient_slot: int, event: GameEvent) -> void:
	if event.host_tick != _tick:
		return
	for id in _lobby.slots:
		if _lobby.slots[id] != recipient_slot:
			continue
		if id == SERVER:
			_present_private_event(event)
		else:
			receive_private_event.rpc_id(id, session_id, _round, _encode_event(event))
		return


@rpc("authority", "call_remote", "reliable", 0)
func receive_private_event(id: int, round_id: int, data: Array) -> void:
	if id == session_id and id != 0 and round_id == _round:
		_present_private_event(_decode_event(data))


func _present_private_event(event: GameEvent) -> void:
	if not local_pawn:
		return
	var source := pawn_for_slot(event.source)
	if not source or (source != local_pawn and (source._state.team == GameContract.TEAM_FFA \
			or source._state.team != local_pawn._state.team)):
		return
	match event.kind:
		&"scan_marker":
			if local_pawn.read_state().hp > 0.0:
				_scan.show_snapshot(event.position)
		&"scan_clear":
			_clear_scan()


func _clear_scan() -> void:
	for marker: Node in _scan.get_children():
		_scan.remove_child(marker)
		marker.queue_free()


func _valid_sender(id: int) -> bool:
	return _hosting and id == session_id and _inputs.has(multiplayer.get_remote_sender_id())


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func submit_motion(id: int, seq: int, move: Vector2, look: Vector2, view: int) -> void:
	if not _valid_sender(id) or _rules.phase == Phase.LOBBY:
		return
	var remote := _inputs[multiplayer.get_remote_sender_id()]
	if remote.motion_tokens < 1.0:
		return
	remote.motion_tokens -= 1.0
	if seq <= remote.frame.seq or seq > 2147483647 or not move.is_finite() \
			or move.length_squared() > 1.001 or not _valid_view(look, view):
		return
	remote.frame.seq = seq
	remote.frame.move = move
	remote.frame.yaw = look.x
	remote.frame.pitch = look.y
	remote.view = view
	remote.last_tick = _tick


@rpc("any_peer", "call_remote", "reliable", 2)
func submit_action(id: int, seq: int, pressed: int, look: Vector2, view: int, round_id: int) -> void:
	if not _valid_sender(id) or _rules.phase != Phase.LIVE:
		return
	var sender := multiplayer.get_remote_sender_id()
	var remote := _inputs[sender]
	if remote.action_tokens < 1.0:
		return
	remote.action_tokens -= 1.0
	if seq <= remote.action_seq or seq > 2147483647 or pressed == 0 \
			or pressed & ~ACTIONS or not _valid_view(look, view) or round_id != _round:
		return
	remote.action_seq = seq
	remote.pending |= pressed
	remote.action_look = look
	remote.action_view = view
	ack_action.rpc_id(sender, session_id, seq)


func _valid_view(look: Vector2, view: int) -> bool:
	return look.is_finite() and absf(look.x) <= PI + 0.00001 \
		and absf(look.y) <= PITCH_LIMIT + 0.00001 and (view & ~VIEW_FLAGS) == 0


@rpc("authority", "call_remote", "reliable", 2)
func ack_action(id: int, seq: int) -> void:
	if id == session_id:
		last_action_ack = maxi(last_action_ack, seq)


func _motion_snapshot() -> Dictionary:
	var states := {}
	for id in pawns:
		var pawn := pawns[id]
		var state := pawn.read_state()
		var pos := state.position
		var vel := state.velocity
		var pose := (int(state.gait) << 1) | int(pawn.is_on_floor())
		var row := PackedFloat32Array([
			pos.x, pos.y, pos.z, vel.x, vel.y, vel.z, state.yaw, pawn.aim_pitch,
			pose, state.hp, state.shield, state.ammo,
		])
		for timer in MOTION_TIMERS:
			row.append(state.cooldowns.get(timer, 0.0))
		row.append(_blink_epochs.get(id, 0))
		# Absolute totals survive missed snapshots without reliable traffic per hit.
		row.append(_rules.total_damage[state.slot])
		if state.kit == &"ibrahim":
			for key in ROUTER_TIMERS:
				row.append(state.cooldowns.get(key, 0.))
			if state.transmitting:
				row.append_array(PackedFloat32Array([state.beam_end.x, state.beam_end.y, state.beam_end.z]))
		elif state.kit == &"omar":
			for key in CHEF_TIMERS:
				row.append(state.cooldowns.get(key, 0.))
		elif state.kit == &"adham":
			for key in ADHAM_TIMERS:
				row.append(state.cooldowns.get(key, 0.))
		elif state.kit == &"akeel":
			for key in AKEEL_TIMERS:
				row.append(state.cooldowns.get(key, 0.))
		elif state.kit == &"weezly":
			for key in WEEZLY_TIMERS:
				row.append(state.cooldowns.get(key, 0.))
		states[id] = row
	return states


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func receive_snapshot(id: int, tick: int, round_id: int, phase: int, seconds: float,
		respawns: PackedFloat32Array, states: Dictionary, motion_ack: int, action_ack: int,
		objective: Vector2, prediction: PackedFloat32Array) -> void:
	if id != session_id or session_id == 0 or tick <= _last_snapshot \
			or round_id != _round or phase != match_view.get("phase"):
		return
	_last_snapshot = tick
	match_view.seconds = seconds
	match_view.respawn = respawns
	match_view.objective = objective
	_present_objective()
	for peer_id: int in states:
		if not pawns.has(peer_id):
			continue
		var pawn := pawns[peer_id]
		var data: PackedFloat32Array = states[peer_id]
		var state := pawn.read_state()
		state.position = Vector3(data[0], data[1], data[2])
		state.velocity = Vector3(data[3], data[4], data[5])
		state.yaw = data[6]
		state.hp = data[9]
		state.shield = data[10]
		state.ammo = int(data[11])
		for index in MOTION_TIMERS.size():
			state.cooldowns[MOTION_TIMERS[index]] = data[12 + index]
		match_view.damage[state.slot] = int(data[13 + MOTION_TIMERS.size()])
		if state.kit == &"ibrahim":
			var offset := 14 + MOTION_TIMERS.size()
			for key in ROUTER_TIMERS:
				state.cooldowns[key] = data[offset]
				offset += 1
			state.transmitting = data.size() == offset + 3
			if state.transmitting:
				state.beam_end = Vector3(data[offset], data[offset+1], data[offset+2])
		elif state.kit == &"omar":
			for i in CHEF_TIMERS.size():
				state.cooldowns[CHEF_TIMERS[i]] = data[14 + MOTION_TIMERS.size() + i]
		elif state.kit == &"adham":
			for i in ADHAM_TIMERS.size():
				state.cooldowns[ADHAM_TIMERS[i]] = data[14 + MOTION_TIMERS.size() + i]
		elif state.kit == &"akeel":
			for i in AKEEL_TIMERS.size():
				state.cooldowns[AKEEL_TIMERS[i]] = data[14 + MOTION_TIMERS.size() + i]
		elif state.kit == &"weezly":
			for i in WEEZLY_TIMERS.size():
				state.cooldowns[WEEZLY_TIMERS[i]] = data[14 + MOTION_TIMERS.size() + i]
		var pose := int(data[8])
		state.gait = (pose >> 1) as PawnState.Gait
		if pawn == local_pawn:
			for i in PawnController.MOTION_TIMERS.size():
				state.cooldowns[PawnController.MOTION_TIMERS[i]] = prediction[i]
		_accept_motion(peer_id, state, tick, bool(pose & 1), data[7], motion_ack, action_ack,
			_accept_blink_epoch(peer_id, int(data[12 + MOTION_TIMERS.size()])))
	view_changed.emit()


@rpc("authority", "call_remote", "reliable", 0)
func receive_commit(id: int, tick: int, states: Dictionary, view: Dictionary,
		motion_ack: int, action_ack: int) -> void:
	if id != session_id or session_id == 0 or tick <= _commit_tick:
		return
	_commit_tick = tick
	if tick > _last_snapshot:
		_last_snapshot = tick
		_apply_view(states, view, tick, motion_ack, action_ack)
	else:
		view.seconds = match_view.seconds
		view.respawn = match_view.respawn
		view.objective = match_view.objective
		view.damage = match_view.damage
		match_view = view
		view_changed.emit()


func _apply_view(states: Dictionary, view: Dictionary, tick: int, motion_ack := 0, action_ack := 0) -> void:
	var reset: bool = view.get("round") != _round or view.get("phase") == Phase.LOBBY
	if reset or view.get("phase") != Phase.LIVE:
		_clear_scan()
		_clear_round_entities()
	if reset:
		_reset_feedback()
		_clear_prediction()
		_clear_round_cues()
		_clear_round_entities()
	match_view = view
	_present_objective()
	_round = int(view.get("round", 0))
	for peer_id: int in states:
		if not pawns.has(peer_id):
			continue
		var data: Dictionary = states[peer_id]
		_accept_motion(peer_id, _decode_state(data), tick, data.grounded, data.pitch, motion_ack, action_ack,
			_accept_blink_epoch(peer_id, data.blink) or reset)
	view_changed.emit()


func _accept_blink_epoch(id: int, epoch: int) -> bool:
	if epoch <= _blink_epochs.get(id, 0):
		return false
	_blink_epochs[id] = epoch
	return true


func _accept_motion(id: int, state: PawnState, tick: int, grounded: bool, pitch: float,
		motion_ack: int, action_ack: int, reset := false) -> void:
	var pawn := pawns[id]
	var old := pawn.read_state()
	# A predicted blink is longer than the teleport threshold. Replaying pending
	# inputs over a pre-blink snapshot keeps the owner at the destination.
	# Acknowledgement removes that input while preserving later movement.
	if pawn == local_pawn and state.kit == &"ibrahim" and old.hp > 0. and state.hp > 0. \
			and match_view.get("phase") == Phase.LIVE and old.cooldowns.get(&"dash", 0.) > 0.:
		_authority = {"state": state, "motion": motion_ack, "action": action_ack}
		return
	reset = reset or (old.hp <= 0.0 and state.hp > 0.0) or old.position.distance_to(state.position) > 3.5
	if pawn == local_pawn and match_view.get("phase") == Phase.LIVE:
		if reset or old.hp <= 0.0 or state.hp <= 0.0:
			_clear_prediction()
			_apply_pawn_state(pawn, state)
			_update_alive(pawn)
			if reset:
				pawn.reset_physics_interpolation()
			return
		_authority = {"state": state, "motion": motion_ack, "action": action_ack}
		return
	_apply_pawn_state(pawn, state)
	_update_alive(pawn)
	_update_avatar(pawn, grounded, pitch)
	if reset:
		pawn.reset_physics_interpolation()
	if pawn != local_pawn:
		if not _tracks.has(id):
			_tracks[id] = WireTrack.new()
		_tracks[id].push(tick, state.position, state.yaw, reset)
		if reset:
			pawn.get_node("VisualRoot").global_transform = pawn.global_transform


func _apply_pawn_state(pawn: PawnController, state: PawnState) -> void:
	var old := pawn.read_state()
	pawn.apply_state(state)
	if old.kit != state.kit or old.team != state.team:
		pawn.get_node("VisualRoot/Avatar").configure(state.kit, _cast_team(state.team))


func _cast_team(team: int) -> int:
	# D names its sides Blue, Orange; C2's palette is ordered Orange, Blue.
	return 1 - team if team >= 0 else team


func _encode_effects() -> Array:
	var batch := []
	for event in _events:
		var kind := EFFECT_KINDS.find(event.kind)
		if kind < 0:
			continue
		var row := [kind, event.source, event.target]
		if event.kind == &"hit":
			row.append(event.position)
		elif event.kind in [&"skill", &"dash"]:
			row.append(event.value)
		batch.append(row)
	return batch


@rpc("authority", "call_remote", "reliable", 0)
func receive_effects(id: int, round_id: int, effects: Array) -> void:
	if id != session_id or id == 0 or round_id != _round:
		return
	for row: Array in effects:
		var event := GameEvent.new()
		event.kind = EFFECT_KINDS[row[0]]
		event.source = row[1]
		event.target = row[2]
		if event.kind == &"hit":
			event.position = row[3]
		elif event.kind in [&"skill", &"dash"]:
			event.value = row[3]
		_present_event(event)


func _encode_event(event: GameEvent) -> Array:
	return [event.event_id, event.host_tick, event.kind, event.source, event.target, event.position, event.value]


func _decode_event(data: Array) -> GameEvent:
	var event := GameEvent.new()
	event.event_id = data[0]
	event.host_tick = data[1]
	event.kind = data[2]
	event.source = data[3]
	event.target = data[4]
	event.position = data[5]
	event.value = data[6]
	return event


func _present_event(event: GameEvent) -> void:
	var slot := event.target if event.kind == &"hit" or event.kind == &"ko" else event.source
	var pawn := pawn_for_slot(slot)
	if not pawn:
		return
	var avatar := pawn.get_node("VisualRoot/Avatar")
	if local_pawn and pawn != local_pawn and event.source == local_pawn._state.slot and event.kind in [&"hit",&"ko"]:
		local_impact.emit(event.kind == &"ko",false)
	if event.kind != &"skill":
		if event.kind == &"ko":
			_clear_field_cues(event.target)
		avatar.play_event(event)
	elif event.value.kit == &"adham":
		if match_view.get("phase") != Phase.LIVE:
			return
		var phase: StringName = event.value.phase
		if phase in [&"cast", &"end"]:
			_present_field_cue(event, avatar._muted)
		if phase in [&"shutters", &"toggle", &"retract"]:
			_present_shutters(event, avatar._muted)
		avatar.play_event(event)
	elif event.value.kit == &"akeel":
		if match_view.get("phase") == Phase.LIVE:
			avatar.play_event(event)
	elif event.value.kit == &"weezly":
		if match_view.get("phase") == Phase.LIVE:
			var tagged: PawnController
			if event.value.phase == &"stick":
				tagged = pawn_for_slot(event.target)
				if not tagged and _dummy and is_instance_valid(_dummy.pawn) and event.target == PracticeTarget.SLOT:
					tagged = _dummy.pawn
			avatar.play_event(event, tagged)
	elif event.value.kit == &"ibrahim":
		avatar.play_event(event)
	elif event.value.kit == &"omar":
		if match_view.get("phase") != Phase.LIVE:
			return
		avatar.play_event(event)
		var key := "Kitchen%d" % event.source
		var effects := _round_entities.get_node_or_null(key) as OmerFX
		if not effects:
			effects = OmerFX.new()
			effects.name = key
			effects.local_player = pawn == local_pawn
			_round_entities.add_child(effects)
		effects.react(event.value, pawn)
		if local_pawn == pawn and event.value.phase == &"splat" and event.value.heal:
			local_impact.emit(false, true)
	elif FieldCue.LABELS.has(event.value.kit):
		_present_field_cue(event)
	elif event.value.kit == &"meshari":
		if event.value.phase == &"windup":
			var tell := GameEvent.new()
			tell.kind = &"charge_tell"
			tell.source = event.source
			tell.position = event.position
			avatar.play_event(tell)
			var cue := avatar.get_node_or_null("Cues/charge_tell") as Node3D
			var direction: Vector3 = event.value.direction
			if cue and not direction.is_zero_approx():
				cue.global_basis = Basis.looking_at(direction)
		elif event.value.phase == &"rush":
			Mix.one_shot(_round_entities, SFX[&"charge_rush"], pawn.global_position, -5., pawn == local_pawn)
		elif event.value.phase == &"end":
			if event.value.get("reason") in [&"hit", &"blocked"]:
				Mix.one_shot(_round_entities, SFX[&"charge_stop"], pawn.global_position, -6., pawn == local_pawn)
			var cue := avatar.get_node_or_null("Cues/charge_tell")
			if cue:
				cue.queue_free()
	elif event.value.kit in SUPPORT_LABELS:
		_present_support(event, avatar)


func _present_shutters(event: GameEvent, muted: bool) -> void:
	var data: Dictionary = event.value
	# Reliable events only. The host already created the collision body during
	# its simulation step, guests mirror it so their movement prediction agrees.
	if not _hosting:
		var wall_key := "Shutters%d" % event.source
		if data.phase == &"shutters":
			_remove_field_cue(wall_key)
			Combat.Adham.Shutters.new().deploy(_round_entities, event.source, data.at, data.yaw)
		else:
			var wall := _round_entities.get_node_or_null(wall_key)
			if wall:
				if data.phase == &"toggle":
					wall.set_open(data.open)
				else:
					wall.retract()
	var key := "ShutterArt%d" % event.source
	var art := _round_entities.get_node_or_null(key) as ShutterArt
	if data.phase == &"shutters":
		_remove_field_cue(key)
		art = ShutterArt.new()
		art.name = key
		_round_entities.add_child(art)
		art.global_transform = Transform3D(Basis(Vector3.UP, data.yaw), data.at)
		art.reset_physics_interpolation()
	if art:
		art.set_muted(muted)
		art.react(data)


func _present_field_cue(event: GameEvent, muted := false) -> void:
	var phase: StringName = event.value.phase
	var kit: StringName = event.value.kit
	var key := "Field_%d_%s" % [event.source, kit]
	if phase == &"end":
		_remove_field_cue(key)
		return
	if match_view.get("phase") != Phase.LIVE:
		return
	if phase in [&"land", &"pulse", &"burst"]:
		key += "_" + String(phase)
	_remove_field_cue(key)
	var cue := FieldCue.new()
	cue.name = key
	if add_round_entity(cue):
		cue.show_event(event)
		if not muted and FIELD_SOUNDS[kit].has(phase):
			Mix.one_shot(cue, SFX[FIELD_SOUNDS[kit][phase]], cue.global_position, -7.)
	else:
		cue.free()


func _remove_field_cue(key: String) -> void:
	var cue := _round_entities.get_node_or_null(NodePath(key))
	if cue:
		_round_entities.remove_child(cue)
		cue.queue_free()


func _clear_field_cues(slot: int) -> void:
	for child in _round_entities.get_children():
		if String(child.name).begins_with("Field_%d_" % slot):
			_remove_field_cue(String(child.name))


## B4/D4 can attach a local hazard or its replica to the current round.
func add_round_entity(entity: Node3D) -> bool:
	if entity.get_parent() or match_view.get("phase") != Phase.LIVE:
		return false
	_round_entities.add_child(entity)
	return true


func _clear_round_entities() -> void:
	if _dummy:
		_dummy.clear()
		_dummy = null
	for entity in _round_entities.get_children():
		_round_entities.remove_child(entity)
		entity.queue_free()


func _clear_round_cues() -> void:
	for pawn in pawns.values():
		var cues: Node = pawn.get_node("VisualRoot/Avatar/Cues")
		for effect in cues.get_children():
			cues.remove_child(effect)
			effect.queue_free()


func _present_support(event: GameEvent, avatar: Node3D) -> void:
	var kit: StringName = event.value.kit
	var phase: StringName = event.value.phase
	var label := avatar.get_node_or_null("Cues/SupportStatus") as Label3D
	if phase == &"end":
		if label:
			label.queue_free()
		return
	if phase != &"cast":
		return
	if kit == &"muath":
		Mix.one_shot(_round_entities, SFX[&"rescue"], avatar.global_position + Vector3.UP, -6.,
				pawn_for_slot(event.source) == local_pawn)
	var target := pawn_for_slot(event.target)
	if label:
		label.queue_free()
	label = Label3D.new()
	label.name = "SupportStatus"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 42
	label.outline_size = 9
	label.pixel_size = 0.006
	label.position.y = 2.25
	label.text = SUPPORT_LABELS[kit]
	var destination := avatar
	if kit == &"muath" and target:
		destination = target.get_node("VisualRoot/Avatar")
		label.modulate = Color("#69f7d3")
	var cues := destination.get_node("Cues")
	var old := cues.get_node_or_null("SupportStatus")
	if old and old != label:
		cues.remove_child(old)
		old.queue_free()
	cues.add_child(label)
	var duration: float = event.value.get("duration", 0.9)
	var timer := label.create_tween()
	timer.tween_interval(duration)
	timer.tween_callback(label.queue_free)


func pawn_for_slot(slot: int) -> PawnController:
	for pawn: PawnController in pawns.values():
		if pawn.read_state().slot == slot:
			return pawn
	return null


func _update_alive(pawn: PawnController) -> void:
	var alive := pawn._state.hp > 0.0
	var bar := pawn.get_node("VisualRoot/Vitals") as Bar
	if alive and local_pawn and pawn != local_pawn and local_pawn._state.kit == &"omar" \
			and local_pawn._state.hp > 0. and match_view.get("phase") == Phase.LIVE \
			and pawn._state.team != GameContract.TEAM_FFA and local_pawn._state.team == pawn._state.team \
			and pawn.global_position.distance_squared_to(local_pawn.global_position) < 32.*32.:
		bar.present(pawn._state, true)
	else:
		bar.hide()
	pawn.collision_layer = GameContract.PAWN_LAYER if alive else 0
	if not alive:
		if pawn == local_pawn and _life_kills:
			_reset_feedback()
		_clear_field_cues(pawn.read_state().slot)
	pawn.get_node("VisualRoot/Avatar").sync_presentation(pawn._state,
			alive and match_view.get("phase") == Phase.LIVE)
	for part: Node in pawn.get_node("VisualRoot/Avatar").get_children():
		if part is Node3D and part.name != &"Cues":
			part.visible = alive
	if not alive and pawn == local_pawn and _scan.get_child_count() > 0:
		_clear_scan()


func request_rematch() -> void:
	if match_view.get("phase") != Phase.SET_END:
		return
	if _hosting:
		_rematch_pending = true
	else:
		submit_rematch.rpc_id(SERVER, session_id, _round)


@rpc("any_peer", "call_remote", "reliable", 0)
func submit_rematch(id: int, round_id: int) -> void:
	if _valid_sender(id) and round_id == _round and _rules.phase == Phase.SET_END:
		_rematch_pending = true


func _start_set() -> void:
	if _rules.phase == Phase.LOBBY:
		if not _rules.configure(_lobby.model.mode, _lobby.model.teams(), _lobby.model.rotate_extra()):
			return
	_rules.start_match()
	_refresh_match_view()
	view_changed.emit()


func _reset_round() -> void:
	_round += 1
	_reset_feedback()
	_clear_round_entities()
	_clear_round_cues()
	_clear_scan()
	_pending_local_actions = 0
	for id in _lobby.slots:
		if _inputs.has(id):
			_inputs[id].pending = 0
		_reset_pawn(id)
	_needs_commit = true


func _respawn(slot: int) -> void:
	for id in _lobby.slots:
		if _lobby.slots[id] == slot:
			_reset_pawn(id, true)
			_needs_commit = true
			return


func _reset_pawn(id: int, respawning: bool = false) -> void:
	var pawn := pawns[id]
	var state := _spawn_state(id)
	if respawning:
		state.yaw = pawn.rotation.y
		state.cooldowns[&"skill"] = pawn.read_state().cooldowns.get(&"skill", 0.0)
		if state.kit in [&"omar", &"weezly", &"akeel", &"adham"]:
			state.cooldowns[&"melee"] = pawn._state.cooldowns.get(&"melee", 0.)
		if state.kit in [&"ibrahim", &"omar", &"weezly", &"akeel", &"adham"]:
			for timer in [&"battery", &"ult_lock", &"meal_lock"]:
				state.cooldowns[timer] = pawn._state.cooldowns.get(timer, 0.)
	elif id == SERVER:
		_local_input.yaw = state.yaw
	else:
		_inputs[id].frame.yaw = state.yaw
		_inputs[id].frame.move = Vector2.ZERO
	if state.kit in [&"ibrahim", &"omar", &"weezly", &"akeel", &"adham"] and _rules.is_practice() and _rules.phase == Phase.LIVE:
		state.cooldowns[&"battery"] = 100.
	_combat.unregister_pawn(state.slot)
	_apply_pawn_state(pawn, state)
	_combat.register_pawn(pawn)
	# Registration clears ordinary melee timers. Preserve special cooldowns.
	if respawning and state.kit in [&"omar", &"weezly", &"akeel", &"adham"]:
		pawn._state.cooldowns[&"melee"] = state.cooldowns[&"melee"]
	_update_alive(pawn)
	pawn.reset_physics_interpolation()
	if pawn == local_pawn:
		play_camera.correction = Vector3.ZERO


func _refresh_match_view() -> void:
	var lobby := _lobby.model.view()
	var repick := _rules.phase == Phase.ROUND_END and _rules.set_winners.is_empty()
	if _rules.phase != Phase.LOBBY:
		var teams := _rules.teams_for_round(_rules.round_number + 1) if repick else _rules.round_teams
		for slot in teams:
			if lobby.players.has(slot):
				lobby.players[slot].team = teams[slot]
	match_view = {
		"phase": _rules.phase, "seconds": _rules.seconds_left, "round": _round,
		"number": _rules.round_number, "repick": repick, "sudden_death": _rules.sudden_death,
		"scores": _rules.scores.duplicate(), "respawn": _rules.respawn_left.duplicate(),
		"winner": _rules.winner, "limit": _rules.score_limit(), "mode": _lobby.model.mode,
		"lobby": lobby, "can_start": _rules.phase == Phase.LOBBY and _lobby.can_start(),
		"practice": _rules.phase == Phase.LIVE and _rules.is_practice(),
		"set_winners": _rules.set_winners.duplicate(), "history": _rules.round_history.duplicate(true),
		"team_wins": _rules.team_wins.duplicate(), "kos": _rules.total_kos.duplicate(),
		"deaths": _rules.total_deaths.duplicate(), "damage": _rules.total_damage.duplicate(),
		"objective": _objective_state(),
	}
	_present_objective()


## Encode only values; do not send objects or trust a client-reported PawnState.
func _snapshot() -> Dictionary:
	var states := {}
	for id: int in pawns:
		var pawn := pawns[id]
		var state: PawnState = pawn.read_state()
		states[id] = {
			"slot": state.slot, "kit": state.kit, "team": state.team,
			"position": state.position, "velocity": state.velocity, "yaw": state.yaw, "gait": state.gait,
			"hp": state.hp, "shield": state.shield, "ammo": state.ammo,
			"cooldowns": state.cooldowns, "pitch": pawn.aim_pitch, "grounded": pawn.is_on_floor(),
			"beam": state.beam_end if state.transmitting else null,
			"blink": _blink_epochs.get(id, 0),
		}
	return states


func _decode_state(data: Dictionary) -> PawnState:
	var state := PawnState.new()
	state.slot = data.slot
	state.kit = data.kit
	state.team = data.team
	state.position = data.position
	state.velocity = data.velocity
	state.gait = data.gait
	state.yaw = data.yaw
	state.hp = data.hp
	state.shield = data.shield
	state.ammo = data.ammo
	state.cooldowns.assign(data.cooldowns)
	state.transmitting = data.get("beam") is Vector3
	if state.transmitting:
		state.beam_end = data.beam
	return state


func _update_avatar(pawn: PawnController, grounded: bool, pitch: float) -> void:
	var avatar := pawn.get_node("VisualRoot/Avatar")
	if avatar.has_method("set_motion"):
		var local_speed := pawn.basis.inverse() * pawn.velocity
		var floor_up := Vector3.UP
		if pawn._state.gait == PawnState.Gait.SLIDE and grounded:
			if _hosting or pawn == local_pawn:
				floor_up = pawn.get_floor_normal()
			else:
				# Interpolated guests never call move_and_slide here. Recover the
				# surface locally without adding a normal to every network packet.
				var at := pawn.global_position
				var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * .3,
						at + Vector3.DOWN * .3, GameContract.WORLD_LAYER)
				var floor_hit := pawn.get_world_3d().direct_space_state.intersect_ray(query)
				if not floor_hit.is_empty():
					floor_up = floor_hit.normal
		avatar.call("set_motion", Vector2(local_speed.x, local_speed.z).length(),
				grounded, pitch, pawn._state.gait, local_speed, pawn.basis.inverse() * floor_up)


func place_target() -> void:
	if not _hosting or not local_pawn or not match_view.get("practice", false) or _inputs.size() > 0:
		return
	if not _dummy:
		_dummy = PracticeTarget.new()
	if not _dummy.place(_round_entities, _combat, local_pawn):
		local_pawn._state.cooldowns[&"target_blocked"] = .95
	else:
		Mix.one_shot(_round_entities, SFX[&"target"], _dummy.pawn.global_position, -6.)
