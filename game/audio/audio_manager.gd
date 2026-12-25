extends Node
## One director per game view. Nothing here sends an event, reads another
## player's private state or advances the simulation.
const Mix := preload("res://fx/game_mix.gd")
const Bank := Mix.Bank
const LoopPair := preload("res://audio/loop_pair.gd")
const Rules := preload("res://modes/round_rules.gd")
const Phase := Rules.Phase
const Lobby := preload("res://modes/party_lobby.gd")
const STATUS := {
	&"no_signal": &"no_signal", &"target_blocked": &"ui_error",
	&"scorch": &"scorch", &"pinged": &"marked", &"outage": &"disrupted",
	&"ayran_slow": &"slow",
}
const MUSIC_DB := {
	&"menu": -7., &"lobby": -9., &"practice": -13.,
	&"match": -16., &"overtime": -15., &"results": -9.,
}

var music := LoopPair.new(&"Music")
var ambience := LoopPair.new(&"Ambience")
var detail := LoopPair.new(&"Ambience")
var _quay := AudioStreamPlayer3D.new()
var _shore_fade: Tween
var _shore_db := -80.
var interface := preload("res://audio/interface_audio.gd").new()
var _pool: Array[AudioStreamPlayer] = []
var _next_allowed: Dictionary[StringName, int] = {}
var _phase := -1
var _count := -1
var _population := 0
var _zone := -1
var _score := 0
var _time_left := 0
var _overtime := false
var _last_hp := 0.
var _shield := false
var _skill_busy := false
var _ultimate_ready := false
var _statuses: Dictionary = {}
var _aim := false
var _wing := 0


func _ready() -> void:
	add_child(music)
	add_child(ambience)
	add_child(detail)
	_quay.stream = Bank.AMBIENCE.quay
	_quay.bus = &"Ambience"
	Mix.position_voice(_quay, 27., false)
	_quay.panning_strength = .55
	_quay.volume_linear = 0.
	add_child(_quay)
	add_child(interface)
	interface.cue.connect(play)
	for i in 8:
		var player := AudioStreamPlayer.new()
		player.bus = &"Effects"
		add_child(player)
		_pool.append(player)
	_track(&"menu")


func play(key: StringName, db := -8., cooldown := 120) -> void:
	var now := Time.get_ticks_msec()
	if now < _next_allowed.get(key, 0):
		return
	# A single voice per source. Leave two slots for critical game alerts.
	var quiet := db <= -10.
	for i in range(6 if quiet else 8):
		var player := _pool[i]
		if player.playing:
			continue
		_next_allowed[key] = now + cooldown
		player.stream = Bank.SFX[key]
		var vary := key in [&"ui_focus", &"ui_press", &"ui_slider", &"dry", &"score", &"board"]
		player.pitch_scale = Mix.pitch() if vary else 1.
		player.volume_db = Mix.gain(db) if vary else db
		player.play()
		return


func _track(key: StringName) -> void:
	music.switch_to(Bank.MUSIC[key], MUSIC_DB[key])


func offline() -> void:
	if _phase != -1:
		play(&"leave")
	_phase = -1
	_population = 0
	_wing = 0
	_track(&"menu")
	_quiet_environment()


func _quiet_environment() -> void:
	ambience.switch_to(null)
	detail.switch_to(null)
	_shore(-80.)


func present(view: Dictionary, local: PawnState, arena: Node3D = null) -> void:
	var phase: int = view.phase
	var players: int = view.lobby.players.size()
	if players != _population:
		play(&"join" if players > _population else &"leave", -10.)
		_population = players
	if phase != _phase:
		_enter(phase, view, local)
		_phase = phase
	if phase == Phase.LIVE or phase == Phase.COUNTDOWN:
		_environment(view.lobby, local.position, arena)
	if phase == Phase.COUNTDOWN:
		var seconds := ceili(view.seconds)
		if seconds != _count and seconds > 0:
			play(&"countdown", -6., 160)
			_count = seconds
	elif phase == Phase.LIVE:
		_live(view, local)


func _enter(phase: int, view: Dictionary, local: PawnState) -> void:
	_count = -1
	_aim = false
	_wing = 0
	if phase not in [Phase.LIVE, Phase.COUNTDOWN]:
		_quiet_environment()
	match phase:
		Phase.LOBBY:
			_track(&"lobby")
		Phase.COUNTDOWN:
			_track(&"match")
		Phase.LIVE:
			_overtime = false
			_time_left = ceili(view.seconds)
			_zone = 0
			_score = 0
			_reset_life(local)
			_track(&"practice" if view.practice else &"match")
			play(&"go", -6.)
		Phase.ROUND_END, Phase.SET_END:
			_track(&"lobby" if view.repick else &"results")
			# ROUND_END shows the result for two seconds before SET_END.
			if phase == Phase.ROUND_END and view.repick:
				_result(view, local, view.winner)
			elif phase == Phase.SET_END:
				var winner: int = view.set_winners[0] if view.set_winners.size() == 1 else -1
				_result(view, local, winner)


func _result(view: Dictionary, local: PawnState, winner: int) -> void:
	var side := local.slot
	if view.mode != Rules.LEFT_ON_READ:
		# The lobby may already show next round's rotated team.
		side = local.team if view.history.is_empty() else view.history.back().teams.get(local.slot, local.team)
	play(&"draw" if winner < 0 else &"win_round" if side == winner else &"lose_round", -5.)


func _shore(db: float) -> void:
	if db == _shore_db:
		return
	_shore_db = db
	if _shore_fade:
		_shore_fade.kill()
	_shore_fade = create_tween()
	if db > -80.:
		if not _quay.playing:
			_quay.play()
		_shore_fade.tween_property(_quay, "volume_linear", db_to_linear(db), .5)
	else:
		_shore_fade.tween_property(_quay, "volume_linear", 0., .5)
		_shore_fade.tween_callback(_quay.stop)


func _environment(lobby: Dictionary, at: Vector3, arena: Node3D) -> void:
	var night: bool = lobby.get("night", false)
	var key := &"port_night" if night else &"port_day"
	var bed_db := -17.
	if lobby.get("arena_id") == Lobby.COLLEGE:
		_shore(-80.)
		detail.switch_to(null)
		var z := at.z
		# The doors sit at z = +/-12.27. A small dead band avoids flutter.
		if absf(z) < 11.85:
			_wing = 0
		elif absf(z) > 12.65:
			_wing = -1 if z < 0. else 1
		if _wing == 0:
			key = &"atrium_night" if night else &"atrium"
		else:
			key = &"library" if _wing < 0 else &"simulation"
	else:
		var zone: StringName = arena.sound_zone(at) if arena and arena.has_method("sound_zone") else &""
		# Follow the nearest point along the shoreline. The 3D source falls
		# silent outside 27 m and fades out with the rest of the arena.
		_quay.global_position = Vector3(at.x, -2.46, 40.)
		_shore(-19. if zone == &"arcade" else -9.)
		if zone == &"arcade":
			bed_db = -26.
		var gain := -17. if zone == &"arcade" else -21.
		detail.switch_to(Bank.AMBIENCE.get(zone), gain, .65)
	ambience.switch_to(Bank.AMBIENCE[key], bed_db, .7)


func _live(view: Dictionary, local: PawnState) -> void:
	if view.sudden_death and not _overtime:
		play(&"sudden", -6.)
		_track(&"overtime")
		_overtime = true
	var remaining := ceili(view.seconds)
	if not view.practice and remaining <= 10 and _time_left > 10:
		play(&"clock")
	_time_left = remaining
	var side := local.slot if view.mode == Rules.LEFT_ON_READ else local.team
	if view.mode == Rules.HOTSPOT:
		var state := int(view.objective.x)
		if state != _zone:
			var key := &"zone_open" if state == 0 else &"zone_contest"
			if state in [1, 2]:
				key = &"zone_own" if state == side + 1 else &"zone_enemy"
			play(key, -8., 500)
			_zone = state
	if not view.practice and side >= 0 and side < view.scores.size():
		var points: int = view.scores[side]
		if points > _score:
			play(&"score", -12., 950)
		_score = points
	if local.hp <= 0.:
		if _last_hp > 0.:
			play(&"down", -5.)
		_last_hp = 0.
		return
	if _last_hp <= 0.:
		_reset_life(local)
		play(&"respawn", -6.)
	if _last_hp > 25. and local.hp <= 25.:
		play(&"danger", -6., 2500)
	_last_hp = local.hp
	_abilities(local)


func _reset_life(local: PawnState) -> void:
	_last_hp = local.hp
	_shield = false
	_skill_busy = false
	_ultimate_ready = _charged(local.cooldowns)
	_statuses.clear()


func _charged(cd: Dictionary) -> bool:
	return cd.get(&"battery", 0.) >= 100. and cd.get(&"ult_lock", 0.) <= 0. and cd.get(&"outage", 0.) <= 0.


func _abilities(local: PawnState) -> void:
	var cd := local.cooldowns
	for timer: StringName in STATUS:
		var active: bool = cd.get(timer, 0.) > 0.
		if active and not _statuses.get(timer, false):
			play(STATUS[timer], -9., 850)
		_statuses[timer] = active
	var shield := local.shield > 0.
	if _shield and not shield:
		play(&"shield_end")
	_shield = shield
	var busy: bool = cd.get(&"skill", 0.) > 0.
	if _skill_busy and not busy:
		play(&"ready_skill", -11.)
	_skill_busy = busy
	var ready := _charged(cd)
	if ready and not _ultimate_ready:
		play(&"ready_ult", -7.)
	_ultimate_ready = ready
	for timer: StringName in [&"buffet", &"hot", &"sole_mate"]:
		var active: bool = cd.get(timer, 0.) > 0.
		if not active and _statuses.get(timer, false):
			play(&"ability_end", -10.)
		_statuses[timer] = active


func controls(state: PawnState, pressed: int, aiming: bool) -> void:
	if _phase != Phase.LIVE or state.hp <= 0.:
		return
	if aiming != _aim:
		play(&"aim", -13., 100)
		_aim = aiming
	if pressed & InputFrame.Action.SHOULDER:
		play(&"shoulder", -11.)
	if pressed & InputFrame.Action.FIRE and state.ammo == 0 \
			and state.cooldowns.get(&"reload", 0.) <= 0. and state.cooldowns.get(&"buffet", 0.) <= 0.:
		play(&"dry", -7., 210)
