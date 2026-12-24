extends "res://modes/round_rules.gd"
## Temporary D2 rules adapter for practice, party slots and free-for-all.

var practice := false
var mode: StringName
var teams: Dictionary[int, int] = {}


func configure(members: Dictionary, selected_mode: StringName) -> void:
	teams.clear()
	for member: Dictionary in members.values():
		teams[int(member.slot)] = int(member.team)
	practice = teams.size() == 1
	mode = selected_mode


func start_match() -> bool:
	if phase != Phase.LOBBY and phase != Phase.SET_END:
		return false
	var capacity := GameContract.MAX_PLAYERS
	scores.resize(capacity if mode == &"left_on_read" else 2)
	scores.fill(0)
	respawn_left.resize(capacity)
	respawn_left.fill(0.0)
	eliminated_by.resize(capacity)
	eliminated_by.fill(-1)
	alive.resize(capacity)
	alive.fill(false)
	for slot in teams:
		alive[slot] = true
	winner = -1
	_seen_events.clear()
	phase = Phase.LIVE if practice else Phase.COUNTDOWN
	seconds_left = 0.0 if practice else COUNTDOWN_SECONDS
	round_started.emit()
	return true


func _advance_live(tick: int, delta: float, events: Array[GameEvent]) -> void:
	if practice:
		return
	for slot in teams:
		if alive[slot]:
			continue
		respawn_left[slot] = maxf(0.0, respawn_left[slot] - delta)
		if is_zero_approx(respawn_left[slot]):
			alive[slot] = true
			eliminated_by[slot] = -1
			respawned.emit(slot)

	var alive_at_start := alive.duplicate()
	for event in events:
		if event == null or event.kind != &"ko" or event.host_tick != tick or event.event_id <= 0:
			continue
		if _seen_events.has(event.event_id) or not teams.has(event.target) or not alive[event.target]:
			continue
		_seen_events[event.event_id] = true
		var source := event.source
		var target := event.target
		var ffa := mode == &"left_on_read"
		if source != target and teams.has(source) and alive_at_start[source] and (ffa or teams[source] != teams[target]):
			scores[source if ffa else teams[source]] += 1
			eliminated_by[target] = source
		alive[target] = false
		respawn_left[target] = RESPAWN_SECONDS

	seconds_left = maxf(0.0, seconds_left - delta)
	var high: int = scores.max()
	if not is_zero_approx(seconds_left) and high < SCORE_LIMIT:
		return
	var eligible: Array = teams.keys() if mode == &"left_on_read" else [0, 1]
	var leaders := eligible.filter(func(index: int): return scores[index] == high)
	winner = leaders[0] if leaders.size() == 1 else -1
	phase = Phase.ROUND_END
	seconds_left = RESULT_SECONDS
