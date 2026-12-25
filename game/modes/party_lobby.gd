extends RefCounted
## Authoritative lobby model for the party fixture and future session adapter.

const RECEIPTS := &"receipts"
const LEFT_ON_READ := &"left_on_read"
const PORT := &"port_said"
const COLLEGE := &"fakeeh"

var arena_id: StringName = PORT
var night := false
var mode: StringName = RECEIPTS
var players: Dictionary[int, Dictionary] = {}
var uneven_confirmed := false


func add_player(slot: int, display_name: String) -> bool:
	if slot < 0 or slot >= GameContract.MAX_PLAYERS or players.has(slot):
		return false
	players[slot] = {"name": display_name, "kit": &"", "ready": false, "team": -1, "rotate": false}
	_reset_lineup()
	return true


func remove_player(slot: int) -> bool:
	if not players.erase(slot):
		return false
	_reset_lineup()
	return true


## Names last for this room. The transport, never the text, identifies a seat.
static func name_error(lineup: Dictionary, slot: int, value: String) -> String:
	if value.length() > 12 or value.is_empty() or value != value.strip_edges():
		return "Use a name of 1 to 12 characters."
	var valid := RegEx.create_from_string("^[\\p{L}\\p{N}][\\p{L}\\p{N} _.-]*$")
	if not valid.search(value):
		return "Start with a letter or number. Spaces, underscores, dots and dashes are allowed."
	for i in GameContract.MAX_PLAYERS:
		if i == slot:
			continue
		if value.nocasecmp_to("Player %d" % (i + 1)) == 0 or (
				lineup.has(i) and value.nocasecmp_to(lineup[i].name) == 0):
			return "That name is taken. Pick another."
	return ""


func rename(slot: int, value: String) -> bool:
	if not players.has(slot) or not name_error(players, slot, value).is_empty():
		return false
	players[slot].name = value
	return true


func set_arena(choice: StringName) -> bool:
	if choice not in [PORT, COLLEGE] or choice == arena_id:
		return false
	arena_id = choice
	_clear_ready()
	return true


func set_night(value: bool) -> bool:
	if value == night:
		return false
	night = value
	_clear_ready()
	return true


func _clear_ready() -> void:
	for row in players.values():
		row.ready = false


func set_mode(choice: StringName) -> bool:
	if choice not in [RECEIPTS, LEFT_ON_READ, &"hotspot"]:
		return false
	if mode != choice:
		mode = choice
		_reset_lineup()
	return true


func _reset_lineup() -> void:
	uneven_confirmed = false
	var slots := players.keys()
	slots.sort()
	for index in slots.size():
		var row := players[slots[index]]
		row.team = index % 2 if mode != LEFT_ON_READ else GameContract.TEAM_FFA
		row.ready = false
		row.rotate = false


func needs_confirmation() -> bool:
	return mode != LEFT_ON_READ and players.size() > 1 and players.size() % 2 == 1


func confirm_uneven(confirmed: bool) -> void:
	uneven_confirmed = needs_confirmation() and confirmed


func set_rotation_consent(slot: int, consent: bool) -> bool:
	if not players.has(slot) or not needs_confirmation():
		return false
	players[slot].rotate = consent
	return true


func rotate_extra() -> bool:
	if not needs_confirmation() or not uneven_confirmed:
		return false
	for row in players.values():
		if not row.rotate:
			return false
	return true


func swap_teams(first: int, second: int) -> bool:
	if mode == LEFT_ON_READ or not players.has(first) or not players.has(second):
		return false
	if players[first].team == players[second].team:
		return false
	var team: int = players[first].team
	players[first].team = players[second].team
	players[second].team = team
	for row in players.values():
		row.ready = false
	return true


func pick(slot: int, kit: StringName) -> bool:
	if not players.has(slot) or kit not in GameContract.KIT_IDS:
		return false
	for other in players:
		if other != slot and players[other].kit == kit:
			return false
	if players[slot].kit != kit:
		players[slot].kit = kit
		players[slot].ready = false
	return true


func set_ready(slot: int, ready: bool) -> bool:
	if not players.has(slot) or (ready and players[slot].kit == &""):
		return false
	players[slot].ready = ready
	return true


func can_start() -> bool:
	if players.is_empty() or (needs_confirmation() and not uneven_confirmed):
		return false
	for row in players.values():
		if not row.ready:
			return false
	return true


func teams() -> Dictionary[int, int]:
	var result: Dictionary[int, int] = {}
	for slot in players:
		result[slot] = players[slot].team
	return result


func view() -> Dictionary:
	return {
		"players": players.duplicate(true),
		"mode": mode,
		"night": night,
		"arena_id": arena_id,
		"needs_confirmation": needs_confirmation(),
		"uneven_confirmed": uneven_confirmed,
		"can_start": can_start(),
	}
