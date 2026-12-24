extends RefCounted
## Maps transport peers to D2's stable player slots.

const Model := preload("res://modes/party_lobby.gd")
const RECEIPTS := Model.RECEIPTS
const FFA := Model.LEFT_ON_READ
const HOST := 1

var slots: Dictionary[int, int] = {}
var model := Model.new()


func admit(peer_id: int) -> bool:
	if peer_id <= 0 or slots.has(peer_id) or slots.size() >= GameContract.MAX_PLAYERS:
		return false
	var slot := 0
	while model.players.has(slot):
		slot += 1
	if not model.add_player(slot, "Player %d" % (slot + 1)):
		return false
	slots[peer_id] = slot
	for kit in GameContract.KIT_IDS:
		if model.pick(slot, kit):
			break
	return true


func drop(peer_id: int) -> void:
	if slots.has(peer_id):
		model.remove_player(slots[peer_id])
		slots.erase(peer_id)


func set_kit(peer_id: int, kit: StringName) -> bool:
	return model.pick(slots.get(peer_id, -1), kit)


func set_ready(peer_id: int, ready: bool) -> bool:
	return model.set_ready(slots.get(peer_id, -1), ready)


func set_mode(peer_id: int, value: StringName) -> bool:
	return peer_id == HOST and slots.has(HOST) and model.set_mode(value)


func can_start() -> bool:
	return slots.has(HOST) and model.can_start()
