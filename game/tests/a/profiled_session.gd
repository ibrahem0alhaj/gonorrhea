extends "res://net/peer_session.gd"
var measuring := false
var timings: Array[float] = []
var corrections: Array[float] = []
var gaps: Array[float] = []
var effects_seen := 0
var full_commits := 0
var previous_sample := 0
var dashes := {}


func _simulate(delta: float) -> void:
	var start := Time.get_ticks_usec()
	super(delta)
	if measuring:
		timings.append((Time.get_ticks_usec() - start) / 1000.0)


func _reconcile(delta: float) -> void:
	var sample := not _authority.is_empty()
	var before := local_pawn.global_position
	super(delta)
	if measuring and sample:
		corrections.append(before.distance_to(local_pawn.global_position))


func _accept_motion(id: int, state: PawnState, tick: int, grounded: bool, pitch: float,
		motion_ack: int, action_ack: int, reset := false) -> void:
	if measuring and pawns[id] == local_pawn and previous_sample != tick:
		if previous_sample > 0:
			gaps.append(float(tick - previous_sample))
		previous_sample = tick
	super(id, state, tick, grounded, pitch, motion_ack, action_ack, reset)


func _apply_view(states: Dictionary, view: Dictionary, tick: int, motion_ack := 0, action_ack := 0) -> void:
	if measuring:
		full_commits += 1
	super(states, view, tick, motion_ack, action_ack)


func _present_event(event: GameEvent) -> void:
	if measuring:
		effects_seen += 1
		if event.kind == &"dash":
			dashes[event.source] = dashes.get(event.source, 0) + 1
	# Measure authority/transport; visual/audio presentation is outside this headless benchmark.
