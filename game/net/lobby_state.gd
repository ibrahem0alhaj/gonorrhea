extends RefCounted
## Host-owned admission and lobby preferences. Keys are ENet peer IDs.

const RECEIPTS := &"receipts"
const FFA := &"left_on_read"
const HOST := 1

var members: Dictionary[int, Dictionary] = {}
var mode: StringName = RECEIPTS


func admit(peer_id: int) -> bool:
	if peer_id <= 0 or members.has(peer_id) or members.size() >= GameContract.MAX_PLAYERS:
		return false
	var slot := 0
	while _slot_taken(slot):
		slot += 1
	for kit: StringName in GameContract.KIT_IDS:
		if kit_available(peer_id, kit):
			members[peer_id] = {"slot": slot, "kit": kit, "ready": false, "team": 0, "spawn": 1}
			_reset_ready()
			_assign_teams()
			return true
	return false


func drop(peer_id: int) -> void:
	if members.erase(peer_id):
		_reset_ready()
		_assign_teams()


func set_kit(peer_id: int, kit: StringName) -> bool:
	if not members.has(peer_id) or not kit_available(peer_id, kit):
		return false
	var member := members[peer_id]
	if member.kit == kit:
		return false
	member.kit = kit
	member.ready = false
	return true


func set_ready(peer_id: int, ready: bool) -> bool:
	if not members.has(peer_id) or members[peer_id].ready == ready:
		return false
	members[peer_id].ready = ready
	return true


func set_mode(peer_id: int, value: StringName) -> bool:
	if peer_id != HOST or not members.has(peer_id) or value == mode or value not in [RECEIPTS, FFA]:
		return false
	mode = value
	_reset_ready()
	_assign_teams()
	return true


func can_start() -> bool:
	if not members.has(HOST):
		return false
	if members.size() == 1:
		return true
	for member: Dictionary in members.values():
		if not member.ready:
			return false
	return true


func kit_available(peer_id: int, kit: StringName) -> bool:
	if kit not in GameContract.KIT_IDS:
		return false
	for other: int in members:
		if other != peer_id and members[other].kit == kit:
			return false
	return true


func _slot_taken(slot: int) -> bool:
	for member: Dictionary in members.values():
		if member.slot == slot:
			return true
	return false


func _reset_ready() -> void:
	for member: Dictionary in members.values():
		member.ready = false


func _assign_teams() -> void:
	var ordered := members.values()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary): return a.slot < b.slot)
	for i in ordered.size():
		ordered[i].team = GameContract.TEAM_FFA if mode == FFA else i % 2
		ordered[i].spawn = i + 1 if mode == FFA else i / 2 + 1
