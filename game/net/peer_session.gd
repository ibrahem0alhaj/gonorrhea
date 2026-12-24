class_name PeerSession
extends Node3D
## A1 listen host. Only the host calls Pawn.step or creates authoritative states.

signal status_changed(message: String)
signal local_pawn_changed(pawn: CharacterBody3D)

const DEFAULT_PORT := 7000
const SERVER := 1
const PAWN := preload("res://combat/pawn.tscn")
const PawnController := preload("res://combat/pawn.gd")
const AVATAR := preload("res://cast/avatar.tscn")
const MOVEMENT_ACTIONS := InputFrame.Action.JUMP | InputFrame.Action.DASH
const PITCH_LIMIT := deg_to_rad(75.0)
const INPUT_TIMEOUT_TICKS := 15

@onready var arena: Node3D = $"../FoodCourt"
var pawns: Dictionary[int, PawnController] = {}
var session_id := 0
var local_pawn: PawnController
var last_action_ack := 0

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
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	for id in pawns.keys():
		_remove_pawn(id)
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


func _reset_remote_input() -> void:
	_remote_input = InputFrame.new()
	_last_remote_tick = _tick
	_motion_tokens = 4.0
	_action_tokens = 4.0
	_remote_action_seq = 0
	_pending_remote_actions = 0


func _connected() -> void:
	request_join.rpc_id(SERVER, GameContract.COMPATIBILITY_VERSION)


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
		status_changed.emit("Peer left | waiting for peer")


@rpc("any_peer", "call_remote", "reliable", 0)
func request_join(version: int) -> void:
	if not _hosting:
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender == _remote_id:
		return
	if version != GameContract.COMPATIBILITY_VERSION or _remote_id != 0:
		multiplayer.multiplayer_peer.disconnect_peer(sender)
		return
	_remote_id = sender
	_reset_remote_input()
	var state := _spawn_state(1)
	_remote_input.yaw = state.yaw
	_spawn_pawn(sender, state)
	receive_roster.rpc_id(sender, session_id, _snapshot())
	status_changed.emit("Two peers connected | host")


@rpc("authority", "call_remote", "reliable", 0)
func receive_roster(id: int, states: Dictionary) -> void:
	if _hosting or session_id != 0:
		return
	session_id = id
	for peer_id: int in states:
		_spawn_pawn(peer_id, _decode_state(states[peer_id]))
	status_changed.emit("Two peers connected | client")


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
	if id == multiplayer.get_unique_id():
		local_pawn = pawn
		_local_input.yaw = state.yaw
		pawn.set_local_camera(true)
		local_pawn_changed.emit(pawn)


func _remove_pawn(id: int) -> void:
	var pawn := pawns[id]
	pawns.erase(id)
	if pawn == local_pawn:
		local_pawn = null
		local_pawn_changed.emit(null)
	remove_child(pawn)
	pawn.queue_free()


## Local input is sampled on every physics tick; only movement/aim and
## the numbered jump/dash actions cross the network in A1.
func set_local_input(move: Vector2, yaw: float, pitch: float, pressed: int = 0) -> void:
	_local_input.move = move.limit_length()
	_local_input.yaw = wrapf(yaw, -PI, PI)
	_local_input.pitch = clampf(pitch, -PITCH_LIMIT, PITCH_LIMIT)
	_pending_local_actions |= pressed & MOVEMENT_ACTIONS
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
		local_pawn.camera_pivot.rotation.y = wrapf(_local_input.yaw - local_pawn.rotation.y, -PI, PI)
		local_pawn._update_camera(delta)


func _simulate(delta: float) -> void:
	_local_input.seq += 1
	_local_input.pressed = _pending_local_actions
	_pending_local_actions = 0
	local_pawn.step(_local_input, delta)
	if _remote_id != 0:
		_motion_tokens = minf(4.0, _motion_tokens + 30.0 * delta)
		_action_tokens = minf(4.0, _action_tokens + 10.0 * delta)
		if _tick - _last_remote_tick > INPUT_TIMEOUT_TICKS:
			_remote_input.move = Vector2.ZERO
		_remote_input.pressed = _pending_remote_actions
		_pending_remote_actions = 0
		pawns[_remote_id].step(_remote_input, delta)
	for pawn: PawnController in pawns.values():
		_update_avatar(pawn, pawn.is_on_floor(), pawn.aim_pitch)
	if _remote_id != 0 and _tick % 3 == 0:
		receive_snapshot.rpc_id(_remote_id, session_id, _tick, _snapshot())


func _send_input() -> void:
	if _tick % 2 == 0:
		_local_input.seq += 1
		submit_motion.rpc_id(SERVER, session_id, _local_input.seq,
			_local_input.move, _local_input.yaw, _local_input.pitch)
	if _pending_local_actions != 0:
		_action_seq += 1
		submit_action.rpc_id(SERVER, session_id, _action_seq, _pending_local_actions)
		_pending_local_actions = 0


func _valid_sender(id: int) -> bool:
	return _hosting and _remote_id != 0 and id == session_id \
		and multiplayer.get_remote_sender_id() == _remote_id


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func submit_motion(id: int, seq: int, move: Vector2, yaw: float, pitch: float) -> void:
	if not _valid_sender(id) or _motion_tokens < 1.0:
		return
	_motion_tokens -= 1.0
	if seq <= _remote_input.seq or seq > 2147483647 or not move.is_finite() \
			or move.length_squared() > 1.001 or not is_finite(yaw) or absf(yaw) > PI \
			or not is_finite(pitch) or absf(pitch) > PITCH_LIMIT:
		return
	_remote_input.seq = seq
	_remote_input.move = move
	_remote_input.yaw = yaw
	_remote_input.pitch = pitch
	_last_remote_tick = _tick


@rpc("any_peer", "call_remote", "reliable", 2)
func submit_action(id: int, seq: int, pressed: int) -> void:
	if not _valid_sender(id) or _action_tokens < 1.0:
		return
	_action_tokens -= 1.0
	if seq <= _remote_action_seq or seq > 2147483647 or pressed == 0 \
			or pressed & ~MOVEMENT_ACTIONS:
		return
	_remote_action_seq = seq
	_pending_remote_actions |= pressed
	ack_action.rpc_id(_remote_id, session_id, seq)


@rpc("authority", "call_remote", "reliable", 2)
func ack_action(id: int, seq: int) -> void:
	if id == session_id:
		last_action_ack = maxi(last_action_ack, seq)


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func receive_snapshot(id: int, tick: int, states: Dictionary) -> void:
	if id != session_id or session_id == 0 or tick <= _last_snapshot:
		return
	_last_snapshot = tick
	for peer_id: int in states:
		if not pawns.has(peer_id):
			continue
		var pawn := pawns[peer_id]
		var data: Dictionary = states[peer_id]
		pawn.apply_state(_decode_state(data))
		_update_avatar(pawn, data.grounded, data.pitch)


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
