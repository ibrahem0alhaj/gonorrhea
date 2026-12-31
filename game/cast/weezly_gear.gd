extends "res://cast/router_model.gd"
## A two-handed throw layered over movement. The same folded pouch, open tin
## and hinged lid are used on the hands, in flight and in the lobby.
const Kit := preload("res://combat/weezly_kit.gd")
const PARTS := preload("res://cast/weezly_parts.glb")
const Mix := preload("res://fx/game_mix.gd")
const SFX := Mix.Bank.SFX
const FLICKS := [&"flick1", &"flick2", &"flick3"]
const SPLATS := [&"stick1", &"stick2"]
const LID_OPEN := 1.98
static var _parts: Dictionary[StringName, Mesh] = {}
static var _paint: ShaderMaterial
var _aim: SkeletonModifier3D
var _avatar: Node3D
var _pouch: MeshInstance3D
var _tin: MeshInstance3D
var _hinge: Node3D
var _fx := preload("res://fx/pouch_effects.gd").new()
var _live := false
var _clock := 0.
var _reload := 0.
var _move: StringName
var _elapsed := 0.
var _dash := 0.
var _take := 0
var _wet := 0


func build(_kit: StringName, avatar: Node3D) -> void:
	_avatar = avatar
	_aim = avatar._aim
	_aim.dual_grip = true
	if _parts.is_empty():
		var template := PARTS.instantiate()
		for part: MeshInstance3D in template.find_children("*", "MeshInstance3D", true, false):
			_parts[part.name] = part.mesh
		template.free()
		_paint = preload("res://cast/ink_material.gd").new(&"weezly")
	# Work from the wrist, not the shared tool offset on the hand socket.
	var right: Marker3D = avatar.get_socket(&"HandR")
	var left: Marker3D = avatar.get_socket(&"HandL")
	_pouch = _piece(mounted(right, -right.position), &"Pouch", Vector3(.002,.036,-.073))
	_pouch.rotation = Vector3(.04,-.18,1.12)
	_tin = _piece(mounted(left, -left.position), &"Tin", Vector3(-.005,.015,-.092))
	_hinge = group(_tin, Vector3(-.115,.04,0.))
	_piece(_hinge, &"Lid", Vector3(.115,0.,0.))
	add_child(_fx)
	_fx.build(_parts, _paint)
	animate(0.)


func _piece(parent: Node3D, key: StringName, at: Vector3) -> MeshInstance3D:
	var prop := MeshInstance3D.new()
	prop.name = key
	prop.mesh = _parts[key]
	prop.material_override = _paint
	parent.add_child(prop)
	prop.position = at
	return prop


func sync(state: PawnState, live: bool) -> void:
	if _live and not live:
		_reset()
	_live = live
	_reload = state.cooldowns.get(&"reload", 0.) if live else 0.


func stop_sounds() -> void:
	for child in _fx.get_children():
		if child is AudioStreamPlayer3D:
			child.stop()
			child.queue_free()


func _reset() -> void:
	_move = &""
	_elapsed = 0.
	_dash = 0.
	_reload = 0.
	_fx.clear_all()
	stop_sounds()


func _sound(cue: StringName, point: Vector3, db := -5., personal := true) -> void:
	if not _avatar._muted:
		Mix.one_shot(_fx, SFX[cue], point, db, personal and _avatar._audio.local_player, 26., false)


func _begin(action: StringName) -> void:
	_move = action
	_elapsed = 0.


func react(event: GameEvent, tagged: Node3D = null) -> void:
	match event.kind:
		&"melee":
			_begin(&"slap")
		&"dash":
			_dash = .34
		&"ko":
			_reset()
		&"skill":
			var data: Dictionary = event.value
			match data.phase:
				&"draw":
					_begin(&"draw")
					_take = (_take + randi_range(1,2)) % FLICKS.size()
					_sound(FLICKS[_take], _pouch.global_position, -3.)
				&"heave":
					_begin(&"heave")
					_sound(&"heave", _tin.global_position, -3.)
				&"launch":
					# Match the release frame even after a late packet.
					_elapsed = Kit.HEAVE if data.large else Kit.RELEASE
					_move = &"heave" if data.large else &"draw"
					_fx.launch(data, _tin.global_position if data.large else _pouch.global_position)
				&"splat":
					_fx.land(data.id)
					_fx.splash(data.point, data.normal, .45)
					_wet = 1 - _wet
					_sound(SPLATS[_wet], data.point, -4., false)
				&"miss":
					_fx.land(data.id)
				&"slap":
					_fx.splash(data.point, Vector3.UP, .66)
					_sound(&"slap", data.point, -3.)
				&"stick":
					_fx.stick(event.target, tagged, data.count)
				&"clear":
					_fx.unstick(event.target)
				&"squeeze":
					_begin(&"squeeze")
					_sound(&"squeeze", _pouch.global_position, -4.)
				&"pop":
					_fx.unstick(event.target)
					_fx.splash(data.point, Vector3.UP, .6+.22*data.count)
					_sound(&"pop_off", data.point, -6., false)
				&"arm":
					_fx.land(data.id)
					_fx.arm(data.point, data.normal)
					if data.landed:
						_sound(&"tin_land", data.point, -4., false)
				&"burst":
					_fx.burst(data.point)
					_sound(&"spillout", data.point, -3., false)
				&"cancel":
					_reset()


# A smooth attack with a separate recovery. The peaks line up with the
# host's release and contact times, independently of the render frame rate.
static func _beat(t: float, start: float, peak: float, end: float) -> float:
	return smoothstep(start,peak,t) * (1.-smoothstep(peak,end,t))


func animate(dt: float) -> void:
	_clock += dt
	_elapsed += dt
	_dash = maxf(0., _dash-dt)
	var run := clampf(_aim.heavy_speed/8.,0.,1.) if _live else 0.
	var bob := sin(_clock * 3.1) * .009 + run * sin(_clock * 13.) * .017
	var r := Vector3(.31, .02+bob, -.282)
	var l := Vector3(-.31,-.114-bob,-.295)
	var palm := Vector3(.04, .17, -.06)
	var bowl := Vector3(-.29, .04, .07)
	var turn := Vector3(-.045, .04, -.025)
	var lid := LID_OPEN + sin(_clock*3.1)*.024
	var holding := true
	var can_scale := 1.
	var t := _elapsed
	if not _live:
		r = Vector3(.39,.053+bob,-.256)
		l = Vector3(-.39,-.10-bob,-.237)
		turn = Vector3(-.05,.12,-.05)
		bowl.x = -.37
	elif _move == &"draw" and t < .38:
		var pull := _beat(t,0.,.045,Kit.RELEASE)
		var snap := _beat(t,.045,Kit.RELEASE,.215)
		var follow := _beat(t,Kit.RELEASE,.165,.265)
		var scoop := _beat(t,.16,.285,.38)
		r += Vector3(.096,.19,.224)*pull + Vector3(-.094,.051,-.185)*snap
		r += Vector3(-.235,-.074,-.066)*follow + Vector3(-.36,-.081,-.012)*scoop
		l += Vector3(.21,.012,.016)*scoop + Vector3(-.048,-.033,.07)*snap
		palm += Vector3(.87,-.48,-.34)*pull + Vector3(-.53,.55,.12)*snap
		palm += Vector3(-.48,-.4,.42)*scoop
		turn += Vector3(.09,-.32,-.10)*pull + Vector3(-.16,.35,.09)*snap
		turn.y += .29*follow
		bowl.z -= .23*scoop
		holding = t < Kit.RELEASE or t >= .286
	elif _move == &"slap" and t < .43:
		var wind := _beat(t,0.,.06,.12)
		var palm_hit := _beat(t,.055,.12,.222)
		var sweep := _beat(t,.12,.20,.43)
		r += Vector3(.188,.08,.175)*wind + Vector3(-.18,-.05,-.183)*palm_hit
		r += Vector3(-.35,-.17,.011)*sweep
		l += Vector3(-.045,-.09,.12)*palm_hit
		palm.z += .77*palm_hit - .45*wind
		turn += Vector3(.07,-.32,-.13)*wind + Vector3(-.18,.53,.13)*palm_hit
		turn.y += .42*sweep
		holding = t < .12 or t > .35
	elif _move == &"squeeze" and t < .34:
		var close := _beat(t,0.,.065,.30)
		var flick := _beat(t,.05,.132,.34)
		r += Vector3(-.21,.12,-.08)*close + Vector3(.1,.14,.112)*flick
		palm.z += close*.89 - flick*.58
		turn.y -= .19*flick
		holding = t > .28
	elif _move == &"heave" and t < .81:
		var meet := _beat(t,0.,.092,.27)
		var lift := _beat(t,.075,.215,.303)
		var push := _beat(t,.211,Kit.HEAVE,.49)
		var recover := _beat(t,.3,.446,.81)
		r += Vector3(-.32,-.063,0.)*meet + Vector3(-.246,.27,.105)*lift
		r += Vector3(-.235,.092,-.14)*push + Vector3(.035,-.154,-.01)*recover
		l += Vector3(.2,.015,.027)*meet + Vector3(.143,.427,.094)*lift
		l += Vector3(.169,.211,-.133)*push + Vector3(-.06,-.103,.04)*recover
		turn += Vector3(.29,.23,.075)*lift + Vector3(-.32,-.24,-.07)*push
		bowl.x += .72*lift - .65*push
		lid *= 1.-smoothstep(0.,.106,t)+smoothstep(.60,.81,t)
		can_scale = 1.+.65*smoothstep(.10,.285,t) if t < Kit.HEAVE else smoothstep(.48,.76,t)
		holding = t > .68
	elif _reload > 0.:
		var f := clampf(1.-_reload/Kit.RELOAD,0.,1.)
		var seal := _beat(f,0.,.13,.29)
		var reach := _beat(f,.13,.47,.83)
		var pick := _beat(f,.64,.86,1.)
		r += Vector3(-.34,-.078,.02)*(seal+pick) + Vector3(.13,.02,.186)*reach
		l += Vector3(.184,0.,0.)*(seal+pick) + Vector3(-.084,.185,.46)*reach
		turn += Vector3(-.108,.40,-.145)*reach
		bowl.y += 1.43*reach
		lid *= 1.-smoothstep(.016,.102,f)+smoothstep(.72,.884,f)
		holding = f >= .862
	# Keep the hands outside the body's silhouette in the shoulder camera.
	# Blend back to the same contact positions when reaching into the tin.
	if _live:
		var ready := 1.
		match _move:
			&"draw": ready -= smoothstep(0.,.07,t)*(1.-smoothstep(.29,.38,t))
			&"slap": ready -= smoothstep(0.,.07,t)*(1.-smoothstep(.29,.43,t))
			&"squeeze": ready -= smoothstep(0.,.06,t)*(1.-smoothstep(.21,.34,t))
			&"heave": ready -= smoothstep(0.,.08,t)*(1.-smoothstep(.57,.81,t))
		if _reload > 0.:
			ready *= 1. - _beat(1.-_reload/Kit.RELOAD,0.,.12,1.)
		r += Vector3(.097,.073,.048)*ready
		l += Vector3(-.094,.015,.041)*ready
	var dash := sin(PI * _dash / .34)
	turn.x -= .19*dash
	l += Vector3(.114,.038,.055)*dash
	r += Vector3(.115,-.054,.072)*dash
	_aim.throw_turn = turn
	_aim.right_hand = Transform3D(Basis.from_euler(palm),r)
	_aim.left_hand = Transform3D(Basis.from_euler(bowl),l)
	_hinge.rotation.z = lid
	_tin.visible = can_scale > .01
	_tin.scale = Vector3.ONE * maxf(.01,can_scale)
	_pouch.visible = holding
