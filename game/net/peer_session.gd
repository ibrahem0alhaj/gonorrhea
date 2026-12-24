class_name PeerSession
extends Node3D
## A2 listen host. Only the host calls Pawn.step or creates authoritative states.

signal status_changed(message: String)
signal local_pawn_changed(pawn: CharacterBody3D)
signal view_changed
signal skill_requested(slot: int, kit: StringName, sequence: int, host_tick: int)

const DEFAULT_PORT := 7000
const SERVER := 1
const PAWN := preload("res://combat/pawn.tscn")
const PawnController := preload("res://combat/pawn.gd")
const AVATAR := preload("res://cast/avatar.tscn")
const Combat := preload("res://combat/combat_rules.gd")
const Rules := preload("res://modes/round_rules.gd")
const Lobby := preload("res://net/lobby_state.gd")
const PartyRules := preload("res://core/party_round_fixture.gd")
const WIRE_VERSION := 3
# Bump for incompatible gameplay builds, independently of the wire schema.
const BUILD_ID := "10-unread-a2.1"
const HANDSHAKE_TICKS := 300
const MOVEMENT_ACTIONS := InputFrame.Action.JUMP | InputFrame.Action.DASH
const ACTIONS := MOVEMENT_ACTIONS | Combat.ACTIONS | InputFrame.Action.SKILL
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


var _inputs: Dictionary[int, RemoteInput] = {}


func _ready() -> void:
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
		status_changed.emit("Host failed: %s" % error_string(error))
		return error
	_hosting = true
	session_id = randi_range(1, 2147483647)
	multiplayer.multiplayer_peer = peer
	_combat = Combat.new()
	add_child(_combat)
	_combat.action_event.connect(func(event: GameEvent): _events.append(event))
	_lobby.admit(SERVER)
	_reset_rules()
	_spawn_pawn(SERVER, _spawn_state(SERVER))
	status_changed.emit("Hosting on UDP %d" % port)
	_publish_lobby()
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
	_refresh_match_view()


func _peer_connected(id: int) -> void:
	if _hosting:
		_pending_peers[id] = _tick + HANDSHAKE_TICKS


func _connected() -> void:
	request_join.rpc_id(SERVER, GameContract.COMPATIBILITY_VERSION, _client_wire, _client_build)


func _connection_failed() -> void:
	leave()
	status_changed.emit("Connection failed")


func _server_disconnected() -> void:
	leave()
	status_changed.emit("Host disconnected")


func _peer_disconnected(id: int) -> void:
	_pending_peers.erase(id)
	_rejected_peers.erase(id)
	if not _hosting or not _lobby.members.has(id):
		return
	_remove_pawn(id)
	_inputs.erase(id)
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
		_reject(sender, "Incompatible multiplayer protocol.")
	elif build != BUILD_ID:
		_reject(sender, "Incompatible game build.")
	elif _rules.phase != Phase.LOBBY:
		_reject(sender, "A match is in progress. Join from the next lobby.")
	elif not _lobby.admit(sender):
		_reject(sender, "Room full (10 players).")
	else:
		var state := _spawn_state(sender)
		var remote := RemoteInput.new()
		remote.frame.yaw = state.yaw
		remote.last_tick = _tick
		_inputs[sender] = remote
		_spawn_pawn(sender, state)
		_publish_lobby()


func _reject(id: int, reason: String) -> void:
	# Give the reliable reason time to arrive; a denied peer owns no slot.
	_rejected_peers[id] = _tick + 120
	receive_rejection.rpc_id(id, reason)


@rpc("authority", "call_remote", "reliable", 0)
func receive_rejection(reason: String) -> void:
	leave()
	status_changed.emit(reason)


@rpc("authority", "call_remote", "reliable", 0)
func receive_roster(id: int, tick: int, states: Dictionary, view: Dictionary) -> void:
	if _hosting or (session_id != 0 and id != session_id):
		return
	var first := session_id == 0
	session_id = id
	_last_snapshot = maxi(_last_snapshot, tick)
	for peer_id in pawns.keys():
		if not states.has(peer_id):
			_remove_pawn(peer_id)
	for peer_id: int in states:
		if not pawns.has(peer_id):
			_spawn_pawn(peer_id, _decode_state(states[peer_id]))
	_apply_view(states, view)
	if first:
		status_changed.emit("Connected to lobby")


func is_host() -> bool:
	return _hosting


func set_lobby_kit(kit: StringName) -> void:
	_lobby_intent(&"kit", kit)


func set_lobby_ready(ready: bool) -> void:
	_lobby_intent(&"ready", ready)


func set_lobby_mode(mode: StringName) -> void:
	_lobby_intent(&"mode", mode)


func _lobby_intent(command: StringName, value: Variant) -> void:
	if session_id == 0 or match_view.get("phase") != Phase.LOBBY:
		return
	if _hosting:
		_apply_lobby_intent(SERVER, command, value)
	else:
		submit_lobby.rpc_id(SERVER, session_id, command, value)


@rpc("any_peer", "call_remote", "reliable", 0)
func submit_lobby(id: int, command: StringName, value: Variant) -> void:
	if not _valid_sender(id) or _rules.phase != Phase.LOBBY:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	var remote := _inputs[peer_id]
	if _tick < remote.next_lobby_tick:
		return
	remote.next_lobby_tick = _tick + 3
	_apply_lobby_intent(peer_id, command, value)


func _apply_lobby_intent(peer_id: int, command: StringName, value: Variant) -> void:
	var changed := false
	match command:
		&"kit":
			changed = value is StringName and _lobby.set_kit(peer_id, value)
		&"ready":
			changed = value is bool and _lobby.set_ready(peer_id, value)
		&"mode":
			changed = value is StringName and _lobby.set_mode(peer_id, value)
	if changed:
		_publish_lobby()


func request_start() -> void:
	if _hosting and _rules.phase == Phase.LOBBY and _lobby.can_start():
		_start_round()


func request_lobby() -> void:
	if _hosting and _lobby.members.size() == 1 and _rules.phase == Phase.LIVE:
		_return_to_lobby()


func _return_to_lobby() -> void:
	_rematch_pending = false
	_pending_local_actions = 0
	for id in _lobby.members:
		_lobby.set_ready(id, false)
		if _inputs.has(id):
			_inputs[id].pending = 0
	_reset_rules()
	_publish_lobby()


func _publish_lobby() -> void:
	for id in _lobby.members:
		_reset_pawn(id)
	_refresh_match_view()
	_needs_commit = false
	var states := _snapshot()
	for id in _inputs:
		receive_roster.rpc_id(id, session_id, _tick, states, match_view)
	view_changed.emit()


func _spawn_state(peer_id: int) -> PawnState:
	var member := _lobby.members[peer_id]
	var marker_path := "Spawns/FFA/Start%02d" % member.spawn if member.team == GameContract.TEAM_FFA \
		else "Spawns/Team%d/Start%d" % [member.team, member.spawn]
	var marker := arena.get_node(marker_path) as Marker3D
	var state := PawnState.new()
	state.slot = member.slot
	state.team = member.team
	state.kit = member.kit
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
	elif match_view.get("phase") != Phase.LOBBY:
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
	for id in _inputs:
		_step_remote(id, live, delta)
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
		if not _inputs.is_empty():
			var states := _snapshot()
			var batch := _encode_events()
			for id in _inputs:
				receive_commit.rpc_id(id, session_id, _tick, states, match_view, batch)
		_needs_commit = false
		view_changed.emit()
	elif _tick % 3 == 0:
		if not _inputs.is_empty():
			var states := _motion_snapshot()
			var respawns := PackedFloat32Array(_rules.respawn_left)
			for id in _inputs:
				receive_snapshot.rpc_id(id, session_id, _tick, _round, _rules.phase, _rules.seconds_left, respawns, states)
		view_changed.emit()


func _step_remote(id: int, live: bool, delta: float) -> void:
	var remote := _inputs[id]
	remote.motion_tokens = minf(4.0, remote.motion_tokens + 30.0 * delta)
	remote.action_tokens = minf(4.0, remote.action_tokens + 10.0 * delta)
	if _tick - remote.last_tick > INPUT_TIMEOUT_TICKS:
		remote.frame.move = Vector2.ZERO
	var actions := remote.pending
	remote.pending = 0
	var frame := remote.frame
	var look := Vector2(frame.yaw, frame.pitch)
	var view := remote.action_view if actions else remote.view
	if actions:
		frame.yaw = remote.action_look.x
		frame.pitch = remote.action_look.y
	frame.held = view & InputFrame.Action.AIM
	var pawn := pawns[id]
	pawn.shoulder_sign = -1.0 if view & InputFrame.Action.SHOULDER else 1.0
	_step_pawn(pawn, frame, actions, remote.action_seq, live, delta)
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
		_combat.submit_actions(state.slot, sequence, actions)
		if state.hp > 0.0 and actions & InputFrame.Action.SKILL:
			skill_requested.emit(state.slot, state.kit, sequence, _tick)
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


## B2 supplies the validated effect. The session forwards it to C/D through the existing batch.
func route_skill_event(event: GameEvent) -> bool:
	if not _hosting or _rules.phase != Phase.LIVE or event == null or event.host_tick != _tick:
		return false
	if not pawn_for_slot(event.source):
		return false
	_events.append(event)
	return true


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
		states[id] = PackedFloat32Array([
			pos.x, pos.y, pos.z, vel.x, vel.y, vel.z, state.yaw, pawn.aim_pitch,
			1.0 if pawn.is_on_floor() else 0.0, state.hp, state.shield, state.ammo,
			state.cooldowns.get(&"dash", 0.0), state.cooldowns.get(&"reload", 0.0),
		])
	return states


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func receive_snapshot(id: int, tick: int, round_id: int, phase: int, seconds: float,
		respawns: PackedFloat32Array, states: Dictionary) -> void:
	if id != session_id or session_id == 0 or tick <= _last_snapshot \
			or round_id != _round or phase != match_view.get("phase"):
		return
	_last_snapshot = tick
	match_view.seconds = seconds
	match_view.respawn = respawns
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
		state.cooldowns[&"dash"] = data[12]
		state.cooldowns[&"reload"] = data[13]
		pawn.apply_state(state)
		_update_alive(pawn)
		_update_avatar(pawn, data[8] > 0.0, data[7])
	view_changed.emit()


@rpc("authority", "call_remote", "reliable", 0)
func receive_commit(id: int, tick: int, states: Dictionary, view: Dictionary, events: Array) -> void:
	if id != session_id or session_id == 0 or tick <= _commit_tick:
		return
	_commit_tick = tick
	if tick > _last_snapshot:
		_last_snapshot = tick
		_apply_view(states, view)
	else:
		# A newer motion frame can overtake the reliable score/event commit.
		view.seconds = match_view.seconds
		view.respawn = match_view.respawn
		match_view = view
		view_changed.emit()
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
		_apply_pawn_state(pawn, _decode_state(data))
		_update_alive(pawn)
		_update_avatar(pawn, data.grounded, data.pitch)
	view_changed.emit()


func _apply_pawn_state(pawn: PawnController, state: PawnState) -> void:
	var old := pawn.read_state()
	pawn.apply_state(state)
	if old.kit != state.kit or old.team != state.team:
		pawn.get_node("VisualRoot/Avatar").configure(state.kit, state.team)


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
	var visual := pawn.get_node("VisualRoot") as Node3D
	var mannequin := visual.get_node_or_null("Avatar/Mannequin") as Node3D
	if mannequin:
		mannequin.visible = alive
	else:
		visual.visible = alive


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
	var phase := _rules.phase
	if phase != Phase.LOBBY and phase != Phase.SET_END:
		return
	if _lobby.members.size() == 2 and _lobby.mode == Lobby.RECEIPTS \
			and _lobby.members.values().any(func(member: Dictionary): return member.slot == 1):
		_rules = Rules.new()
	else:
		var party := PartyRules.new()
		party.configure(_lobby.members, _lobby.mode)
		_rules = party
	_rules.respawned.connect(_respawn)
	_rules.start_match()
	_round += 1
	_pending_local_actions = 0
	for id in _lobby.members:
		if _inputs.has(id):
			_inputs[id].pending = 0
		_reset_pawn(id)
	_refresh_match_view()
	_needs_commit = true
	view_changed.emit()


func _respawn(slot: int) -> void:
	for id in _lobby.members:
		if _lobby.members[id].slot == slot:
			_reset_pawn(id, true)
			_needs_commit = true
			return


func _reset_pawn(id: int, preserve_yaw: bool = false) -> void:
	var pawn := pawns[id]
	var state := _spawn_state(id)
	if preserve_yaw:
		state.yaw = pawn.rotation.y
	else:
		if id == SERVER:
			_local_input.yaw = state.yaw
		else:
			_inputs[id].frame.yaw = state.yaw
			_inputs[id].frame.move = Vector2.ZERO
	_combat.unregister_pawn(state.slot)
	_apply_pawn_state(pawn, state)
	_combat.register_pawn(pawn)
	_update_alive(pawn)


func _refresh_match_view() -> void:
	match_view = {
		"phase": _rules.phase, "seconds": _rules.seconds_left, "round": _round,
		"scores": _rules.scores.duplicate(), "respawn": _rules.respawn_left.duplicate(),
		"winner": _rules.winner, "limit": _rules.SCORE_LIMIT,
		"mode": _lobby.mode, "members": _lobby.members.duplicate(true),
		"can_start": _rules.phase == Phase.LOBBY and _lobby.can_start(),
		"practice": _lobby.members.size() == 1 and _rules.phase == Phase.LIVE,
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
