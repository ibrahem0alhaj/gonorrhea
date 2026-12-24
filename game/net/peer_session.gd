class_name PeerSession
extends Node3D
## A1 listen host. Only the host calls Pawn.step or creates authoritative states.

signal status_changed(message: String)
signal local_pawn_changed(pawn: CharacterBody3D)
signal view_changed

const DEFAULT_PORT := 7000
const SERVER := 1
const PAWN := preload("res://combat/pawn.tscn")
const PawnController := preload("res://combat/pawn.gd")
const AVATAR := preload("res://cast/avatar.tscn")
const Combat := preload("res://combat/combat_rules.gd")
const Rules := preload("res://modes/round_rules.gd")
const WIRE_VERSION := 2
const MOVEMENT_ACTIONS := InputFrame.Action.JUMP | InputFrame.Action.DASH
const ACTIONS := MOVEMENT_ACTIONS | Combat.ACTIONS
const VIEW_FLAGS := InputFrame.Action.AIM | InputFrame.Action.SHOULDER
const PITCH_LIMIT := deg_to_rad(75.0)
const INPUT_TIMEOUT_TICKS := 15
const Phase = Rules.Phase

@onready var arena: Node3D = $"../FoodCourt"
var pawns: Dictionary[int, PawnController] = {}
var session_id := 0
var local_pawn: PawnController
var last_action_ack := 0
var match_view: Dictionary = {}
var _rules: Rules
var _combat: Combat
var _events: Array[GameEvent] = []
var _round := 0
var _commit_tick := -1
var _needs_commit := false
var _rematch_pending := false
var _remote_view := 0
var _action_view := 0
var _action_look := Vector2.ZERO

var _hosting := false
var _remote_id := 0
var _tick := 0
var _last_snapshot := -1
var _local_input := InputFrame.new()
var _remote_input := InputFrame.new()
var _last_remote_tick := 0
var _motion_tokens := 4.0
var _action_tokens := 4.0
var _action_seq := 0
var _remote_action_seq := 0
var _pending_remote_actions := 0
var _pending_local_actions := 0


func _ready() -> void:
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(_connection_failed)
	multiplayer.server_disconnected.connect(_server_disconnected)
	multiplayer.peer_disconnected.connect(_peer_disconnected)


func host(port: int = DEFAULT_PORT) -> Error:
	leave()
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(port, 1, 3)
	if error != OK:
		status_changed.emit("Host failed: %s" % error_string(error))
		return error
	_hosting = true
	session_id = randi_range(1, 2147483647)
	multiplayer.multiplayer_peer = peer
	_combat = Combat.new()
	add_child(_combat)
	_combat.action_event.connect(func(event: GameEvent): _events.append(event))
	_reset_rules()
	_spawn_pawn(SERVER, _spawn_state(0))
	status_changed.emit("Hosting on UDP %d | waiting for peer" % port)
	return OK


func join(address: String, port: int = DEFAULT_PORT) -> Error:
	leave()
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, port, 3)
	if error != OK:
		status_changed.emit("Join failed: %s" % error_string(error))
		return error
	multiplayer.multiplayer_peer = peer
	status_changed.emit("Connecting to %s:%d" % [address, port])
	return OK


func leave() -> void:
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
	_remote_id = 0
	session_id = 0
	_tick = 0
	_last_snapshot = -1
	_local_input = InputFrame.new()
	_reset_remote_input()
	_action_seq = 0
	last_action_ack = 0
	_pending_local_actions = 0
	status_changed.emit("Offline")
	view_changed.emit()


func _reset_rules() -> void:
	_rules = Rules.new()
	_rules.respawned.connect(_respawn)
	_refresh_match_view()


func _reset_remote_input() -> void:
	_remote_input = InputFrame.new()
	_last_remote_tick = _tick
	_motion_tokens = 4.0
	_action_tokens = 4.0
	_remote_action_seq = 0
	_pending_remote_actions = 0
	_remote_view = 0


func _connected() -> void:
	request_join.rpc_id(SERVER, GameContract.COMPATIBILITY_VERSION, WIRE_VERSION)


func _connection_failed() -> void:
	leave()
	status_changed.emit("Connection failed")


func _server_disconnected() -> void:
	leave()
	status_changed.emit("Host disconnected")


func _peer_disconnected(id: int) -> void:
	if _hosting and id == _remote_id:
		_remove_pawn(id)
		_remote_id = 0
		_reset_remote_input()
		_reset_rules()
		_respawn(0)
		_needs_commit = false
		_rematch_pending = false
		status_changed.emit("Peer left | waiting for peer")
		view_changed.emit()


@rpc("any_peer", "call_remote", "reliable", 0)
func request_join(version: int, wire_version: int) -> void:
	if not _hosting:
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender == _remote_id:
		return
	if version != GameContract.COMPATIBILITY_VERSION or wire_version != WIRE_VERSION or _remote_id != 0:
		multiplayer.multiplayer_peer.disconnect_peer(sender)
		return
	_remote_id = sender
	_reset_remote_input()
	var state := _spawn_state(1)
	_remote_input.yaw = state.yaw
	_spawn_pawn(sender, state)
	_start_round()
	receive_roster.rpc_id(sender, session_id, _snapshot(), match_view)
	status_changed.emit("Two peers connected | host")
	view_changed.emit()


@rpc("authority", "call_remote", "reliable", 0)
func receive_roster(id: int, states: Dictionary, view: Dictionary) -> void:
	if _hosting or session_id != 0:
		return
	session_id = id
	match_view = view
	_round = int(view.get("round", 0))
	for peer_id: int in states:
		_spawn_pawn(peer_id, _decode_state(states[peer_id]))
	status_changed.emit("Two peers connected | client")
	view_changed.emit()


func _spawn_state(slot: int) -> PawnState:
	var marker := arena.get_node("Spawns/Team%d/Start1" % slot) as Marker3D
	var state := PawnState.new()
	state.slot = slot
	state.team = slot
	state.kit = GameContract.KIT_IDS[slot]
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
	pawn.get_node("VisualRoot").add_child(avatar)
	if avatar.has_method("configure"):
		avatar.call("configure", state.kit, state.team)
	pawns[id] = pawn
	if _hosting:
		_combat.register_pawn(pawn)
	if id == multiplayer.get_unique_id():
		local_pawn = pawn
		_local_input.yaw = state.yaw
		pawn.set_local_camera(true)
		local_pawn_changed.emit(pawn)


func _remove_pawn(id: int) -> void:
	var pawn := pawns[id]
	if _combat:
		_combat.unregister_pawn(pawn.read_state().slot)
	pawns.erase(id)
	if pawn == local_pawn:
		local_pawn = null
		local_pawn_changed.emit(null)
	remove_child(pawn)
	pawn.queue_free()


## Sample local controls; send movement and numbered actions through separate channels.
func set_local_input(move: Vector2, yaw: float, pitch: float, pressed: int = 0, aiming: bool = false) -> void:
	_local_input.move = move.limit_length()
	_local_input.yaw = wrapf(yaw, -PI, PI)
	_local_input.pitch = clampf(pitch, -PITCH_LIMIT, PITCH_LIMIT)
	_local_input.held = InputFrame.Action.AIM if aiming else 0
	_pending_local_actions |= pressed & ACTIONS
	if local_pawn and pressed & InputFrame.Action.SHOULDER:
		local_pawn.shoulder_sign *= -1.0


func _physics_process(delta: float) -> void:
	if not local_pawn:
		return
	_tick += 1
	if _hosting:
		_simulate(delta)
	else:
		_send_input()
		# B0 exposes camera enablement and a camera-only update, but step()
		# also moves the body. Refresh the local rig without simulating here.
		local_pawn.aim_pitch = _local_input.pitch
		local_pawn.aiming = (_local_input.held & InputFrame.Action.AIM) != 0
		local_pawn.camera_pivot.rotation.y = wrapf(_local_input.yaw - local_pawn.rotation.y, -PI, PI)
		local_pawn._update_camera(delta)


func _simulate(delta: float) -> void:
	_events.clear()
	if _rematch_pending:
		_rematch_pending = false
		_start_round()
	var live := _rules.phase == Phase.LIVE
	_local_input.seq += 1
	var local_actions := _pending_local_actions
	_pending_local_actions = 0
	_step_pawn(local_pawn, _local_input, local_actions, _local_input.seq, live, delta)
	if _remote_id != 0:
		_motion_tokens = minf(4.0, _motion_tokens + 30.0 * delta)
		_action_tokens = minf(4.0, _action_tokens + 10.0 * delta)
		if _tick - _last_remote_tick > INPUT_TIMEOUT_TICKS:
			_remote_input.move = Vector2.ZERO
		var remote_actions := _pending_remote_actions
		_pending_remote_actions = 0
		var remote := pawns[_remote_id]
		var view := _action_view if remote_actions else _remote_view
		var look := Vector2(_remote_input.yaw, _remote_input.pitch)
		if remote_actions:
			_remote_input.yaw = _action_look.x
			_remote_input.pitch = _action_look.y
		_remote_input.held = view & InputFrame.Action.AIM
		remote.shoulder_sign = -1.0 if view & InputFrame.Action.SHOULDER else 1.0
		_step_pawn(remote, _remote_input, remote_actions, _remote_action_seq, live, delta)
		_remote_input.yaw = look.x
		_remote_input.pitch = look.y
	if live:
		_combat.step(_tick, delta)
	var phase_before := _rules.phase
	_rules.advance(_tick, delta, _events)
	_needs_commit = _needs_commit or _rules.phase != phase_before
	_refresh_match_view()
	for pawn: PawnController in pawns.values():
		_update_alive(pawn)
		_update_avatar(pawn, pawn.is_on_floor(), pawn.aim_pitch)
	if not _events.is_empty() or _needs_commit:
		for event in _events:
			_present_event(event)
		if _remote_id != 0:
			receive_commit.rpc_id(_remote_id, session_id, _tick, _snapshot(), match_view, _encode_events())
		_needs_commit = false
		view_changed.emit()
	elif _tick % 3 == 0:
		if _remote_id != 0:
			receive_snapshot.rpc_id(_remote_id, session_id, _tick, _snapshot(), match_view)
		view_changed.emit()


func _step_pawn(pawn: PawnController, input: InputFrame, actions: int, sequence: int, live: bool, delta: float) -> void:
	var move := input.move
	var state := pawn.read_state()
	input.pressed = (actions & MOVEMENT_ACTIONS) if live else 0
	if not live:
		input.move = Vector2.ZERO
	pawn.step(input, delta)
	input.move = move
	if live:
		_combat.submit_actions(state.slot, sequence, actions)
	if state.cooldowns.get(&"dash", 0.0) <= 0.0 and pawn.read_state().cooldowns.get(&"dash", 0.0) > 0.0:
		var event := GameEvent.new()
		event.host_tick = _tick
		event.kind = &"dash"
		event.source = state.slot
		event.position = pawn.global_position
		_events.append(event)


func _send_input() -> void:
	var look := Vector2(_local_input.yaw, _local_input.pitch)
	var view := _local_input.held
	if local_pawn.shoulder_sign < 0.0:
		view |= InputFrame.Action.SHOULDER
	if _tick % 2 == 0:
		_local_input.seq += 1
		submit_motion.rpc_id(SERVER, session_id, _local_input.seq, _local_input.move, look, view)
	if _pending_local_actions != 0:
		_action_seq += 1
		submit_action.rpc_id(SERVER, session_id, _action_seq, _pending_local_actions, look, view, _round)
		_pending_local_actions = 0


func _valid_sender(id: int) -> bool:
	return _hosting and _remote_id != 0 and id == session_id \
		and multiplayer.get_remote_sender_id() == _remote_id


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func submit_motion(id: int, seq: int, move: Vector2, look: Vector2, view: int) -> void:
	if not _valid_sender(id) or _motion_tokens < 1.0:
		return
	_motion_tokens -= 1.0
	if seq <= _remote_input.seq or seq > 2147483647 or not move.is_finite() \
			or move.length_squared() > 1.001 or not _valid_view(look, view):
		return
	_remote_input.seq = seq
	_remote_input.move = move
	_remote_input.yaw = look.x
	_remote_input.pitch = look.y
	_remote_view = view
	_last_remote_tick = _tick


@rpc("any_peer", "call_remote", "reliable", 2)
func submit_action(id: int, seq: int, pressed: int, look: Vector2, view: int, round_id: int) -> void:
	if not _valid_sender(id) or _action_tokens < 1.0:
		return
	_action_tokens -= 1.0
	if seq <= _remote_action_seq or seq > 2147483647 or pressed == 0 \
			or pressed & ~ACTIONS or not _valid_view(look, view) or round_id != _round:
		return
	_remote_action_seq = seq
	_pending_remote_actions |= pressed
	_action_look = look
	_action_view = view
	ack_action.rpc_id(_remote_id, session_id, seq)


func _valid_view(look: Vector2, view: int) -> bool:
	return look.is_finite() and absf(look.x) <= PI + 0.00001 \
		and absf(look.y) <= PITCH_LIMIT + 0.00001 and (view & ~VIEW_FLAGS) == 0


@rpc("authority", "call_remote", "reliable", 2)
func ack_action(id: int, seq: int) -> void:
	if id == session_id:
		last_action_ack = maxi(last_action_ack, seq)


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func receive_snapshot(id: int, tick: int, states: Dictionary, view: Dictionary) -> void:
	if id != session_id or session_id == 0 or tick <= _last_snapshot:
		return
	_last_snapshot = tick
	_apply_view(states, view)


@rpc("authority", "call_remote", "reliable", 0)
func receive_commit(id: int, tick: int, states: Dictionary, view: Dictionary, events: Array) -> void:
	if id != session_id or session_id == 0 or tick <= _commit_tick:
		return
	_commit_tick = tick
	if tick > _last_snapshot:
		_last_snapshot = tick
		_apply_view(states, view)
	for data: Array in events:
		var event := GameEvent.new()
		event.event_id = data[0]
		event.host_tick = data[1]
		event.kind = data[2]
		event.source = data[3]
		event.target = data[4]
		event.position = data[5]
		event.value = data[6]
		_present_event(event)


func _apply_view(states: Dictionary, view: Dictionary) -> void:
	match_view = view
	_round = int(view.get("round", 0))
	for peer_id: int in states:
		if not pawns.has(peer_id):
			continue
		var pawn := pawns[peer_id]
		var data: Dictionary = states[peer_id]
		pawn.apply_state(_decode_state(data))
		_update_alive(pawn)
		_update_avatar(pawn, data.grounded, data.pitch)
	view_changed.emit()


func _encode_events() -> Array:
	var batch := []
	for event in _events:
		batch.append([event.event_id, event.host_tick, event.kind, event.source, event.target, event.position, event.value])
	return batch


func _present_event(event: GameEvent) -> void:
	var slot := event.target if event.kind == &"hit" or event.kind == &"ko" else event.source
	var pawn := pawn_for_slot(slot)
	if pawn:
		pawn.get_node("VisualRoot/Avatar").play_event(event)


func pawn_for_slot(slot: int) -> PawnController:
	for pawn: PawnController in pawns.values():
		if pawn.read_state().slot == slot:
			return pawn
	return null


func _update_alive(pawn: PawnController) -> void:
	var alive := pawn.read_state().hp > 0.0
	pawn.collision_layer = GameContract.PAWN_LAYER if alive else 0
	pawn.get_node("VisualRoot/Avatar/Mannequin").visible = alive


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


func _start_round() -> void:
	if _remote_id == 0 or not _rules.start_match():
		return
	_round += 1
	_pending_local_actions = 0
	_pending_remote_actions = 0
	_respawn(0)
	_respawn(1)
	_refresh_match_view()


func _respawn(slot: int) -> void:
	var pawn := pawn_for_slot(slot)
	if not pawn:
		return
	_combat.unregister_pawn(slot)
	var state := _spawn_state(slot)
	state.yaw = pawn.rotation.y
	pawn.apply_state(state)
	_combat.register_pawn(pawn)
	_update_alive(pawn)
	_needs_commit = true


func _refresh_match_view() -> void:
	match_view = {
		"phase": _rules.phase, "seconds": _rules.seconds_left, "round": _round,
		"scores": _rules.scores.duplicate(), "respawn": _rules.respawn_left.duplicate(),
		"winner": _rules.winner, "limit": _rules.SCORE_LIMIT,
	}


## Encode only values; do not send objects or trust a client-reported PawnState.
func _snapshot() -> Dictionary:
	var states := {}
	for id: int in pawns:
		var pawn := pawns[id]
		var state: PawnState = pawn.read_state()
		states[id] = {
			"slot": state.slot, "kit": state.kit, "team": state.team,
			"position": state.position, "velocity": state.velocity, "yaw": state.yaw,
			"hp": state.hp, "shield": state.shield, "ammo": state.ammo,
			"cooldowns": state.cooldowns, "pitch": pawn.aim_pitch, "grounded": pawn.is_on_floor(),
		}
	return states


func _decode_state(data: Dictionary) -> PawnState:
	var state := PawnState.new()
	state.slot = data.slot
	state.kit = data.kit
	state.team = data.team
	state.position = data.position
	state.velocity = data.velocity
	state.yaw = data.yaw
	state.hp = data.hp
	state.shield = data.shield
	state.ammo = data.ammo
	state.cooldowns.assign(data.cooldowns)
	return state


func _update_avatar(pawn: PawnController, grounded: bool, pitch: float) -> void:
	var avatar := pawn.get_node("VisualRoot/Avatar")
	if avatar.has_method("set_motion"):
		avatar.call("set_motion", Vector2(pawn.velocity.x, pawn.velocity.z).length(), grounded, pitch)
