extends "res://cast/router_model.gd"
## A dealer's two wrists, a foil guard and the nine-card crown. Only the host's
## deal events put cards in flight, including the free fan on a side slide.
const Kit := preload("res://combat/akeel_kit.gd")
const PARTS := preload("res://cast/akeel_parts.glb")
const Mix := preload("res://fx/game_mix.gd")
const DEAL := [&"card_deal1", &"card_deal2", &"card_deal3"]
static var _parts: Dictionary[StringName, Mesh] = {}
static var _paint: ShaderMaterial
var _aim: SkeletonModifier3D
var _avatar: Node3D
var _hand: Node3D
var _thumb: MeshInstance3D
var _index: MeshInstance3D
var _fan: Array[MeshInstance3D] = []
var _metal: MeshInstance3D
var _guard: MeshInstance3D
var _crown: Node3D
var _fx := preload("res://fx/card_effects.gd").new()
var _live := false
var _clock := 0.
var _elapsed := 0.
var _move: StringName
var _spent := 0
var _guard_time := 0.
var _royal := 0.
var _reload := 0.
var _impact_gate := 0.
var _deflect := 0.


func build(_kit: StringName, avatar: Node3D) -> void:
	_avatar = avatar
	_aim = avatar._aim
	_aim.dual_grip = true
	if _parts.is_empty():
		var template := PARTS.instantiate()
		for part: MeshInstance3D in template.find_children("*", "MeshInstance3D", true, false):
			_parts[part.name] = part.mesh
		template.free()
		_paint = preload("res://cast/ink_material.gd").new(&"akeel")
	var right: Marker3D = avatar.get_socket(&"HandR")
	var left: Marker3D = avatar.get_socket(&"HandL")
	var wrist := mounted(right, -right.position)
	_thumb = _piece(wrist, &"Thumb")
	_thumb.position = Vector3(-.022,-.011,-.014)
	_index = _piece(wrist, &"Index")
	_index.position = Vector3(.029,.025,-.024)
	_hand = group(wrist,Vector3(.028,-.016,-.083))
	for i in Kit.COST:
		_fan.append(_piece(_hand, &"Black" if i == 1 else &"Gold"))
	_metal = _piece(mounted(left, -left.position), &"Black")
	_metal.position = Vector3(-.035,.036,-.083)
	_guard = _piece(self, &"Gold")
	_guard.position = Vector3(0.,1.02,-.58)
	_crown = group(self, Vector3(0.,1.34,.12))
	for i in Kit.ROYAL_COUNT:
		var card := _piece(_crown, &"Black" if i % 2 else &"Gold")
		var angle := (float(i) / (Kit.ROYAL_COUNT - 1) - .5) * 2.62
		card.rotation.z = angle
		card.position = Vector3.UP.rotated(Vector3.BACK,angle) * .94
		card.scale = Vector3(1.65,1.65,.47)
	add_child(_fx)
	_fx.build(_parts, _paint)
	animate(0.)


func _piece(parent: Node3D, key: StringName) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = _parts[key]
	piece.material_override = _paint
	parent.add_child(piece)
	return piece


func sync(state: PawnState, live: bool) -> void:
	if _live and not live:
		_reset()
	_live = live
	if live:
		_reload = state.cooldowns.get(&"reload", 0.)
		_guard_time = state.cooldowns.get(&"credit_limit", 0.)
		_royal = state.cooldowns.get(&"royal", 0.)
		if _royal <= 0.:
			_fx.end_preview()


func stop_sounds() -> void:
	for child in _fx.get_children():
		if child is AudioStreamPlayer3D:
			child.stop()
			child.queue_free()


func _reset() -> void:
	_move = &""
	_spent = 0
	_guard_time = 0.
	_royal = 0.
	_reload = 0.
	_deflect = 0.
	_impact_gate = 0.
	_guard.hide()
	_crown.hide()
	_fx.clear_all()
	stop_sounds()


func _sound(cue: StringName, point: Vector3, db := -5., personal := true) -> void:
	if not _avatar._muted:
		Mix.one_shot(_fx, Mix.Bank.SFX[cue], point, db, personal and _avatar._audio.local_player, 26., false)


func _begin(action: StringName) -> void:
	_move = action
	_elapsed = 0.


func react(event: GameEvent) -> void:
	match event.kind:
		&"melee":
			_begin(&"swipe")
			_sound(&"card_decline", _metal.global_position, -3.)
		&"ko":
			_reset()
		&"skill":
			var data: Dictionary = event.value
			if data.get(&"kit") != &"akeel":
				return
			match data.phase:
				&"draw":
					_spent = 0
					_begin(data.mode)
				&"guard":
					_guard_time = Kit.GUARD_TIME
					_sound(&"card_guard", _guard.global_position)
				&"blocked":
					_deflect = .15
					_fx.impact(data.at, 1.4)
					_sound(&"card_deflect", data.at)
				&"leap":
					_royal = Kit.AIM_TIME
					_sound(&"card_royal", _hand.global_position, -3.)
				&"cashback":
					_sound(&"card_cashback", _hand.global_position, -4.)
				&"deal":
					_deal(data)
				&"impact":
					_fx.retire(data.id)
					_fx.impact(data.at)
					if _impact_gate <= 0.:
						_impact_gate = .11
						_sound(&"card_strike", data.at, -6., false)
				&"cancel":
					_reset()


func _deal(data: Dictionary) -> void:
	_begin(data.mode)
	var starts: Array[Transform3D] = []
	match _move:
		&"single":
			# Peel the outer gold card first. Advance one continuous sweep even
			# when two packets arrive together on a slower connection.
			_spent = int(data.index) + 1
			_elapsed = Kit.RELEASE + data.index * Kit.GAP
			starts.append(_fan[Kit.COST-_spent].global_transform)
			_sound(DEAL[data.index], starts[0].origin, -4.)
		&"fan", &"slide":
			_spent = Kit.COST
			_elapsed = Kit.RELEASE
			for i in Kit.COST:
				starts.append(_fan[Kit.COST-1-i].global_transform)
			_sound(&"card_fan", _hand.global_position, -3.)
		&"counter":
			starts.append(_guard.global_transform)
			_guard_time = 0.
			_sound(&"card_counter", starts[0].origin, -3.)
		&"royal":
			for i in Kit.ROYAL_COUNT:
				starts.append(_crown.get_child(Kit.ROYAL_COUNT-1-i).global_transform)
			_royal = 0.
			_sound(&"card_fan", _hand.global_position, -2.)
	_fx.launch(data, starts)


func _pulse(t: float, peak: float, end: float) -> float:
	return smoothstep(0.,peak,t) * (1.-smoothstep(peak,end,t))


func animate(dt: float) -> void:
	_clock += dt
	_elapsed += dt
	_impact_gate = maxf(0., _impact_gate - dt)
	_deflect = maxf(0., _deflect - dt)
	var run := clampf(_aim.heavy_speed/8., 0., 1.) if _live else 0.
	var bob := sin(_clock*2.6)*.009 + run*sin(_clock*13.)*.018
	var r := Vector3(.399,.034+bob,-.264)
	var l := Vector3(-.382,-.205-bob,-.222)
	var palm := Vector3(.045,-.12,-.09)
	var grip := Vector3(-.25,.33,.21)
	var turn := Vector3(-.04,-.07,-.015)
	var spread := 1.
	var metal_scale := 1.
	var t := _elapsed
	var dealing := _move in [&"single", &"fan", &"slide"] and t < Kit.INTERVAL
	var open := 0.
	var draw := 1.
	_guard.visible = _guard_time > 0.
	_crown.visible = _royal > 0.
	if _guard.visible:
		var brace := smoothstep(0.,.14,Kit.GUARD_TIME - _guard_time + .03)
		_guard.scale = Vector3(8.6,7.1,3.) * lerpf(.14,1.,brace)
		_guard.rotation.z = -.54*(1.-brace)
		_guard.position.z = -.58 + _deflect*.4
		r = r.lerp(Vector3(.27,.014,-.436),brace)
		l = l.lerp(Vector3(-.26,-.105,-.435),brace)
		turn += Vector3(.086,.12,-.07)*brace
	elif _crown.visible:
		var lift := smoothstep(0.,.18,Kit.AIM_TIME - _royal + .03)
		_crown.scale = Vector3.ONE * lerpf(.15,1.,lift)
		_crown.rotation.z = .08*sin(_clock*5.)
		r = r.lerp(Vector3(.494,.29,-.186),lift)
		l = l.lerp(Vector3(-.494,.29,-.186),lift)
		turn += Vector3(.14,.07,.0)*lift
		open = lift
	elif _move == &"swipe" and t < .5:
		# Across the opponent at the host's 120 ms melee contact.
		var wind := _pulse(t,.058,.12)
		var cut := _pulse(t,.167,.48)
		l = l.lerp(Vector3(-.54,.12,-.087),wind)
		l = l.lerp(Vector3(.092,-.02,-.398),cut)
		r += Vector3(.088,-.12,.136)*cut
		grip += Vector3(1.35,-1.56*cut,-.6) * _pulse(t,.08,.395)
		turn.y += .35*wind - .48*cut
		metal_scale += 1.28*_pulse(t,.088,.35)
	elif dealing:
		var single := _move == &"single"
		var last := Kit.RELEASE + (2.*Kit.GAP if single else 0.)
		var wind := _pulse(t,.032,.103)
		var extend := smoothstep(.023,last+.025,t) * (1.-smoothstep(last+.042,last+.242,t))
		var follow := _pulse(t,last+.097,last+.288)
		var flick := 0.
		for i in (Kit.COST if single else 1):
			var since := t - (Kit.RELEASE + i*Kit.GAP)
			flick += _pulse(since+.022,.042,.105)
		var sweep := .12 if single else .28
		r += Vector3(.044,.05,.065)*wind
		r = r.lerp(Vector3(.266,.055,-.452),extend)
		r += Vector3(-sweep,-.092,.023)*follow + Vector3(-.018,.023,-.043)*flick
		palm += Vector3(.39,-.36,.51)*wind
		palm += Vector3(-.49,.46,-.35)*extend + Vector3(-.49,.24,-.18)*flick
		palm += Vector3(-.115,.41,-.59)*follow
		turn.y += .124*wind + (.27 if single else .37)*extend + .114*follow
		turn.x -= .103*extend
		l += Vector3(-.062,.041,.157)*extend
		if _move == &"slide":
			turn.x -= .21*_pulse(t,.102,.32)
			turn.z += .16*extend
		# The next hand reopens from a closed stack at the pinch point.
		open = .23*flick + .77*_pulse(t-last+.022,.07,.238)
		draw = smoothstep(last+.122,last+.226,t)
		spread = 1. - .8*_pulse(t-last+.02,.139,.287)
	elif _move in [&"royal", &"counter"] and t < .42:
		var toss := _pulse(t,.062,.406)
		var cast := 1.-smoothstep(0.,.10,t)
		var wide := _move == &"royal"
		r = r.lerp(Vector3(.157,-.04,-.466),toss)
		l = l.lerp(Vector3(-.157,-.04,-.466),toss)
		r = r.lerp(Vector3(.494,.29,-.186) if wide else Vector3(.27,.014,-.436),cast)
		l = l.lerp(Vector3(-.494,.29,-.186) if wide else Vector3(-.26,-.105,-.435),cast)
		open = 1. - smoothstep(.09,.31,t)
		turn.x -= .22*toss
	elif _reload > 0.:
		var phase := 1. - _reload/Kit.RELOAD
		var shuffle := smoothstep(0.,.29,phase)*(1.-smoothstep(.77,1.,phase))
		var riffle := sin(phase*PI*7.)*.042
		r = r.lerp(Vector3(.086,.015+riffle,-.349),shuffle)
		l = l.lerp(Vector3(-.086,-.087-riffle,-.347),shuffle)
		palm.z += .77*shuffle
		grip.z -= .81*shuffle
		spread -= shuffle*.935
		turn.x -= shuffle*.079
	# As the outer cards peel away the pad follows the remaining stack.
	var tighten := 0.
	if dealing and _spent < Kit.COST:
		tighten = .0065*_spent
	_thumb.position.z = -.014 + tighten
	_thumb.rotation.y = open*.37
	_index.rotation.z = -open*.67
	_index.rotation.x = -open*.15
	_aim.throw_turn = turn
	_aim.right_hand = Transform3D(Basis.from_euler(palm),r)
	_aim.left_hand = Transform3D(Basis.from_euler(grip),l)
	_metal.visible = not _guard.visible and not _crown.visible and not (_move in [&"counter",&"royal"] and t < .25)
	# Grow the swipe from the pinch point instead of through his fingers.
	_metal.scale = Vector3(.92*metal_scale,.92*metal_scale,.215)
	_metal.position.x = -.035 - .0578*(metal_scale-1.)
	_metal.position.y = -.056 + .0917*metal_scale
	_hand.visible = _metal.visible
	for i in _fan.size():
		var card := _fan[i]
		var angle := (i-1)*deg_to_rad(36.)*spread
		card.rotation.z = angle
		var returning := dealing and i >= Kit.COST - _spent
		var drawn := draw if returning else 1.
		card.visible = drawn > .01
		var length := .0917 * maxf(.01,drawn)
		card.position = Vector3.UP.rotated(Vector3.BACK,angle)*length + Vector3.FORWARD*.007*i
		card.scale = Vector3(.92,.92,.215) * maxf(.01,drawn)
