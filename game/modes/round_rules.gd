extends RefCounted
## Host-side lifecycle for the D1 two-player, single-round test match.

signal round_started
signal respawned(slot: int)

enum Phase { LOBBY, COUNTDOWN, LIVE, ROUND_END, SET_END }

const COUNTDOWN_SECONDS := 3.0
const RESPAWN_SECONDS := 3.0
const RESULT_SECONDS := 2.0
const ROUND_SECONDS := 45.0
const SCORE_LIMIT := 2

var phase := Phase.LOBBY
var seconds_left := 0.0
var scores: Array[int] = [0, 0]
var respawn_left: Array[float] = [0.0, 0.0]
var eliminated_by: Array[int] = [-1, -1]
var alive: Array[bool] = [false, false]
var winner := -1
var _last_tick := -1
var _seen_events: Dictionary[int, bool] = {}


func start_match() -> bool:
	if phase != Phase.LOBBY and phase != Phase.SET_END:
		return false
	scores = [0, 0]
	respawn_left = [0.0, 0.0]
	eliminated_by = [-1, -1]
	alive = [true, true]
	winner = -1
	_seen_events.clear()
	phase = Phase.COUNTDOWN
	seconds_left = COUNTDOWN_SECONDS
	round_started.emit()
	return true


## Call once per host tick with the complete batch of validated combat events.
func advance(host_tick: int, delta: float, events: Array[GameEvent] = []) -> void:
	if host_tick <= _last_tick or not is_finite(delta) or delta <= 0.0:
		return
	_last_tick = host_tick
	match phase:
		Phase.COUNTDOWN:
			seconds_left = maxf(0.0, seconds_left - delta)
			if is_zero_approx(seconds_left):
				phase = Phase.LIVE
				seconds_left = ROUND_SECONDS
		Phase.LIVE:
			_advance_live(host_tick, delta, events)
		Phase.ROUND_END:
			seconds_left = maxf(0.0, seconds_left - delta)
			if is_zero_approx(seconds_left):
				seconds_left = 0.0
				phase = Phase.SET_END


func _advance_live(host_tick: int, delta: float, events: Array[GameEvent]) -> void:
	for slot in 2:
		if alive[slot]:
			continue
		respawn_left[slot] = maxf(0.0, respawn_left[slot] - delta)
		if is_zero_approx(respawn_left[slot]):
			respawn_left[slot] = 0.0
			alive[slot] = true
			eliminated_by[slot] = -1
			respawned.emit(slot)

	var alive_at_start := alive.duplicate()
	for event in events:
		if event == null or event.kind != &"ko" or event.host_tick != host_tick:
			continue
		if event.event_id <= 0 or _seen_events.has(event.event_id):
			continue
		var target := event.target
		if target < 0 or target >= alive.size() or not alive[target]:
			continue
		_seen_events[event.event_id] = true
		var opponent := 1 - target
		if event.source == opponent and alive_at_start[opponent]:
			scores[opponent] += 1
			eliminated_by[target] = opponent
		alive[target] = false
		respawn_left[target] = RESPAWN_SECONDS

	seconds_left = maxf(0.0, seconds_left - delta)
	if is_zero_approx(seconds_left) or maxi(scores[0], scores[1]) >= SCORE_LIMIT:
		if scores[0] != scores[1]:
			winner = 0 if scores[0] > scores[1] else 1
		phase = Phase.ROUND_END
		seconds_left = RESULT_SECONDS
