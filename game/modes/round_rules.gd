extends RefCounted
## Host lifecycle. Unconfigured sessions retain the A1 duel fixture.

signal round_started
signal respawned(slot: int)

enum Phase { LOBBY, COUNTDOWN, LIVE, ROUND_END, SET_END }

const COUNTDOWN_SECONDS := 3.0
const RESPAWN_SECONDS := 3.0
const RESULT_SECONDS := 2.0
const ROUND_SECONDS := 45.0
const SCORE_LIMIT := 2
const REPICK_SECONDS := 12.0
const SUDDEN_DEATH_SECONDS := 30.0
const ROUND_COUNT := 3
const RECEIPTS := &"receipts"
const LEFT_ON_READ := &"left_on_read"
const HOTSPOT := &"hotspot"

var phase := Phase.LOBBY
var seconds_left := 0.0
var scores: Array[int] = [0, 0]
var respawn_left: Array[float] = [0.0, 0.0]
var eliminated_by: Array[int] = [-1, -1]
var alive: Array[bool] = [false, false]
var winner := -1
var mode: StringName = &""
var round_number := 0
var round_history: Array[Dictionary] = []
var team_wins: Array[int] = [0, 0]
var set_winners: Array[int] = []
var slot_kos: Array[int] = []
var slot_deaths: Array[int] = []
var total_kos: Array[int] = []
var total_deaths: Array[int] = []
var total_damage: Array[int] = []
var round_teams: Dictionary[int, int] = {}
var sudden_death := false
# Occupancy mask: 0 empty, 1 Blue, 2 Orange, 3 contested.
var hotspot_mask := 0
var hotspot_contested_seconds := 0.0
var hotspot_progress: Array[float] = [0.0, 0.0]

var _base_teams: Dictionary[int, int] = {0: 0, 1: 1}
var _rotate_extra := false
var _last_tick := -1
var _seen_events: Dictionary[int, bool] = {}


## Logical team assignments stay independent of the map's spawn banks.
func configure(selected_mode: StringName, teams: Dictionary, rotate_extra := false) -> bool:
	if phase != Phase.LOBBY or selected_mode not in [RECEIPTS, LEFT_ON_READ, HOTSPOT]:
		return false
	if teams.is_empty() or teams.size() > GameContract.MAX_PLAYERS:
		return false
	var proposed: Dictionary[int, int] = {}
	var counts := [0, 0]
	for slot in teams:
		var team = teams[slot]
		if not slot is int or slot < 0 or slot >= GameContract.MAX_PLAYERS or not team is int:
			return false
		if selected_mode != LEFT_ON_READ and team in [0, 1]:
			counts[team] += 1
		elif selected_mode != LEFT_ON_READ or team != GameContract.TEAM_FFA:
			return false
		proposed[slot] = team
	if selected_mode != LEFT_ON_READ and absi(counts[0] - counts[1]) > 1:
		return false
	mode = selected_mode
	_base_teams = proposed
	_rotate_extra = rotate_extra and selected_mode != LEFT_ON_READ
	return true


func is_practice() -> bool:
	return _base_teams.size() == 1


func score_limit() -> int:
	if is_practice():
		return 0
	match mode:
		RECEIPTS: return 16
		LEFT_ON_READ: return 8
		HOTSPOT: return 35
		_: return SCORE_LIMIT


func bank_for_slot(slot: int) -> int:
	var team := round_teams.get(slot, GameContract.TEAM_FFA) as int
	return team if team < 0 or round_number % 2 == 1 else 1 - team


func start_match() -> bool:
	if phase != Phase.LOBBY and phase != Phase.SET_END:
		return false
	round_number = 0
	round_history.clear()
	set_winners.clear()
	team_wins = [0, 0]
	var max_slot: int = _base_teams.keys().max()
	_zero_counts(total_kos, max_slot + 1)
	_zero_counts(total_deaths, max_slot + 1)
	_zero_counts(total_damage, max_slot + 1)
	_start_round()
	return true


func reset_practice() -> bool:
	if not is_practice() or phase != Phase.LIVE:
		return false
	round_number = 0
	_start_round()
	return true


func _start_round() -> void:
	round_number += 1
	sudden_death = round_number > ROUND_COUNT
	round_teams = teams_for_round(round_number)
	var size := total_kos.size()
	_zero_counts(scores, size if mode == LEFT_ON_READ else 2)
	_zero_counts(slot_kos, size)
	_zero_counts(slot_deaths, size)
	respawn_left.resize(size)
	respawn_left.fill(0.0)
	eliminated_by.resize(size)
	eliminated_by.fill(-1)
	alive.resize(size)
	alive.fill(false)
	for slot in round_teams:
		alive[slot] = true
	winner = -1
	hotspot_mask = 0
	hotspot_contested_seconds = 0.0
	hotspot_progress = [0.0, 0.0]
	_seen_events.clear()
	phase = Phase.LIVE if is_practice() else Phase.COUNTDOWN
	seconds_left = 0.0 if is_practice() else COUNTDOWN_SECONDS
	round_started.emit()


func teams_for_round(number: int) -> Dictionary[int, int]:
	var teams := _base_teams.duplicate()
	if not _rotate_extra or number % 2 == 1:
		return teams
	var members := [[], []]
	for slot in _base_teams:
		members[_base_teams[slot]].append(slot)
	if members[0].size() == members[1].size():
		return teams
	var larger := 0 if members[0].size() > members[1].size() else 1
	members[larger].sort()
	var rotation_index := floori((number - 2) / 2.0)
	teams[members[larger][rotation_index % members[larger].size()]] = 1 - larger
	return teams

## Host tick with validated combat events and authoritative zone occupant slots.
func advance(host_tick: int, delta: float, events: Array[GameEvent] = [], occupants: Array[int] = []) -> void:
	if host_tick <= _last_tick or not is_finite(delta) or delta <= 0.0:
		return
	_last_tick = host_tick
	match phase:
		Phase.COUNTDOWN:
			if _elapse(delta):
				phase = Phase.LIVE
				seconds_left = _round_duration()
		Phase.LIVE:
			if not is_practice():
				_advance_live(host_tick, delta, events, occupants)
		Phase.ROUND_END:
			if _elapse(delta):
				if not set_winners.is_empty() or mode == &"":
					phase = Phase.SET_END
				else:
					_start_round()


func _round_duration() -> float:
	if sudden_death:
		return SUDDEN_DEATH_SECONDS
	match mode:
		RECEIPTS, HOTSPOT: return 120.0
		LEFT_ON_READ: return 90.0
		_: return ROUND_SECONDS


func _elapse(delta: float) -> bool:
	seconds_left = maxf(0.0, seconds_left - delta)
	if not is_zero_approx(seconds_left):
		return false
	seconds_left = 0.0
	return true


func _advance_live(host_tick: int, delta: float, events: Array[GameEvent], occupants: Array[int]) -> void:
	var eligible_occupants := alive.duplicate() if mode == HOTSPOT else []
	_advance_respawns(delta)
	var scoring_sides: Array[int] = []
	var alive_at_start := alive.duplicate()
	for event in events:
		if event == null or event.kind not in [&"ko", &"hit"] or event.host_tick != host_tick:
			continue
		if event.event_id <= 0 or _seen_events.has(event.event_id):
			continue
		_seen_events[event.event_id] = true
		var target := event.target
		if not round_teams.has(target) or not alive[target]:
			continue
		var source := event.source
		var enemy: bool = round_teams.has(source) and source != target and alive_at_start[source] \
			and (mode == LEFT_ON_READ or round_teams[source] != round_teams[target])
		if event.kind == &"hit":
			if enemy and (event.value is int or event.value is float) and is_finite(event.value) and event.value > 0:
				total_damage[source] += roundi(event.value)
			continue
		alive[target] = false
		respawn_left[target] = RESPAWN_SECONDS
		slot_deaths[target] += 1
		total_deaths[target] += 1
		if not enemy:
			continue
		eliminated_by[target] = source
		slot_kos[source] += 1
		total_kos[source] += 1
		if mode == HOTSPOT:
			continue
		var side := source if mode == LEFT_ON_READ else round_teams[source]
		scores[side] += 1
		if side not in scoring_sides:
			scoring_sides.append(side)
	if mode == HOTSPOT:
		var scoring_team := _advance_hotspot(minf(delta, seconds_left), occupants, eligible_occupants)
		if scoring_team >= 0:
			scoring_sides.append(scoring_team)
	var time_up := _elapse(delta)
	if sudden_death:
		if scoring_sides.size() == 1 or time_up:
			set_winners.assign(scoring_sides if scoring_sides.size() == 1 else [0, 1])
			winner = set_winners[0] if set_winners.size() == 1 else -1
			_end_round(RESULT_SECONDS)
	elif time_up or scores.max() >= score_limit():
		_finish_regulation()


func _advance_hotspot(delta: float, occupants: Array[int], alive_at_start: Array[bool]) -> int:
	var mask := 0
	for slot in occupants:
		if round_teams.has(slot) and alive_at_start[slot] and alive[slot]:
			mask |= 1 << round_teams[slot]
	hotspot_mask = mask
	hotspot_contested_seconds = hotspot_contested_seconds + delta if mask == 3 else 0.0
	if mask != 1 and mask != 2:
		return -1
	var team := mask - 1
	var progress := hotspot_progress[team] + delta
	var points := floori(progress + 0.000001)
	hotspot_progress[team] = maxf(0.0, progress - points)
	if not sudden_death:
		points = mini(points, score_limit() - scores[team])
	scores[team] += points
	return team if points > 0 else -1


func _advance_respawns(delta: float) -> void:
	for slot in round_teams:
		if alive[slot]:
			continue
		respawn_left[slot] = maxf(0.0, respawn_left[slot] - delta)
		if is_zero_approx(respawn_left[slot]):
			respawn_left[slot] = 0.0
			alive[slot] = true
			eliminated_by[slot] = -1
			respawned.emit(slot)


func _finish_regulation() -> void:
	var sides: Array[int] = [0, 1]
	if mode == LEFT_ON_READ:
		sides.assign(round_teams.keys())
	var leaders := _leaders(scores, sides)
	winner = leaders[0] if leaders.size() == 1 else -1
	round_history.append({
		"scores": scores.duplicate(),
		"kos": slot_kos.duplicate(),
		"deaths": slot_deaths.duplicate(),
		"teams": round_teams.duplicate(),
		"winner": winner,
	})
	match mode:
		RECEIPTS, HOTSPOT:
			if winner >= 0:
				team_wins[winner] += 1
			if team_wins.max() == 2 or (round_number == ROUND_COUNT and team_wins[0] != team_wins[1]):
				set_winners = _leaders(team_wins, sides)
		LEFT_ON_READ:
			if round_number == ROUND_COUNT:
				set_winners = _leaders(total_kos, sides)
				var fewest_deaths: Array[int] = []
				for death_count in total_deaths:
					fewest_deaths.append(-death_count)
				set_winners = _leaders(fewest_deaths, set_winners)
	_end_round(REPICK_SECONDS if mode != &"" and set_winners.is_empty() else RESULT_SECONDS)


func _end_round(result_duration: float) -> void:
	phase = Phase.ROUND_END
	seconds_left = result_duration


func _leaders(values: Array[int], sides: Array[int]) -> Array[int]:
	var leaders: Array[int] = []
	var best := values[sides[0]]
	for side in sides:
		if values[side] > best:
			leaders.clear()
			best = values[side]
		if values[side] == best:
			leaders.append(side)
	return leaders


func _zero_counts(counts: Array[int], size: int) -> void:
	counts.resize(size)
	counts.fill(0)
