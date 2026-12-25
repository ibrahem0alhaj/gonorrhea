extends "res://cast/router_model.gd"
## The hands follow the grip on the pail and the throwing wrist. The prop count
## in the open bucket follows the actual clip, including an empty reload.
const Kit := preload("res://combat/omar_kit.gd")
const Food := preload("res://cast/bucket_model.gd")
var _aim: SkeletonModifier3D
var _bag: Node3D
var _lid: Node3D
var _jar: Node3D
var _pail: Node3D
var _drum: MeshInstance3D
var _pieces: Array[MeshInstance3D] = []
var _lights: Array[MeshInstance3D] = []
var _hot := false
var _buffet := false
var _ammo := Kit.PORTIONS
var _reload := 0.
var _wind := 0.
var _dash := false
var _low := false
var _flying := 0.
var _toss := 0.
var _time := 0.
var _bounce := 0.
var _tilt := 0.
var _pour := 0.


func _food(parent: Node3D, kind: StringName, at: Vector3) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = Food.mesh(kind)
	parent.add_child(item)
	item.position = at
	return item


func build(_kit: StringName, avatar: Node3D) -> void:
	_aim = avatar._aim
	_aim.heavy = true
	_bag = mounted(avatar.get_socket(&"Back"), Vector3(0.,-.165,.19))
	_bag.name = "Delivery"
	_food(_bag, &"pack", Vector3.ZERO)
	_lid = group(_bag, Vector3(0., .196, -.104))
	_food(_lid, &"lid", Vector3.ZERO)
	for side in [-1., 1.]:
		var led := panel(_bag, Vector3(side * .206, .081, .202),
				Vector3(.041, .018, .006), AQUA, .005, true)
		_lights.append(led)
	_jar = group(_bag, Vector3(.312, -.006, .016))
	_food(_jar, &"flask", Vector3.ZERO)
	_pail = mounted(avatar.get_socket(&"HandL"),Vector3(.042,-.071,-.208))
	_pail.name = "FamilyBucket"
	_food(_pail,&"bucket",Vector3.ZERO)
	for i in Kit.PORTIONS:
		var t := TAU*i/Kit.PORTIONS
		var leg := _food(_pail,&"drum",Vector3(.113*cos(t),.126+i%3*.021,.113*sin(t)))
		leg.rotation = Vector3(.42*sin(t),-.24*i,-.42*cos(t))
		leg.scale = Vector3.ONE*.72
		_pieces.append(leg)
	_drum = _food(avatar.get_socket(&"HandR"), &"drum", Vector3(-.015,.05,-.078))
	_drum.set_meta(&"duel_look",true)
	_drum.scale = Vector3.ONE*1.18
	animate(0.)


func sync(state: PawnState, live: bool) -> void:
	var cd := state.cooldowns
	_ammo = state.ammo
	_dash = live and cd.get(&"dash_active",0.) > 0.
	_wind = cd.get(&"melee_windup",0.) if live else 0.
	_reload = cd.get(&"reload",0.) if live else 0.
	_buffet = live and cd.get(&"buffet",0.) > 0.
	_low = state.gait == PawnState.Gait.SLIDE
	var hot: bool = live and cd.get(&"hot",0.) > 0.
	if _hot != hot:
		_hot = hot
		_drum.mesh = Food.mesh(&"spicy" if hot else &"drum")
		for part in _pieces:
			part.mesh = _drum.mesh
	if not live:
		_toss = 0.
		_flying = 0.
		_pour = 0.


func react(event: GameEvent) -> void:
	if event.kind != &"skill":
		return
	match event.value.phase:
		&"toss": _toss = .26 if event.value.fan else .39
		&"hot": _pour = .62
		&"bucket": _flying = 1.12


func animate(delta: float) -> void:
	_time += delta
	_toss = maxf(0., _toss-delta)
	_flying = maxf(0., _flying-delta)
	_pour = maxf(0., _pour-delta)
	var moving := clampf(_aim.heavy_speed/7.,0.,1.)
	_bounce = lerpf(_bounce,moving, 1.-exp(-11.*delta))
	var wave := sin(_time*13.5) * _bounce
	var refill := sin(PI*clampf(_reload/Kit.RELOAD,0.,1.))
	var wind := smoothstep(0.,.38,Kit.BUCKET_TIME-_wind) if _wind>0. else 0.
	var cycle := 1. - _toss/(.26 if _buffet else .39)
	var swing := sin(PI*clampf(cycle*2.9,0.,1.))
	var gather := sin(PI*clampf((cycle-.34)*1.52,0.,1.))
	var pour := sin(PI*_pour/.62)
	_drum.visible = _ammo>0 and _reload<.2 and _wind<=0. and (_toss<=0. or cycle>.78)
	_pail.visible = _flying <= 0.
	for i in _pieces.size():
		_pieces[i].visible = i < _ammo-1 or (_reload > 0. and _reload < .45)
	_lid.rotation.x = lerpf(_lid.rotation.x,-.76 if _buffet else -refill*.67,1.-exp(-17.*delta))
	_jar.rotation.z = -.12 + .035*wave + .19*pour
	for led in _lights:
		led.material_override = coat(RED if _hot else SUN if _buffet else AQUA, true)
	var left := Vector3(-.48,-.098 + .022*wave,-.31)
	left += Vector3(-.013,.06,.014)*refill + Vector3(-.056,.30,.19)*wind
	left.y += .095 if _low else 0.
	_aim.bucket_grip = Transform3D(Basis.from_euler(Vector3(.07+.18*refill, .12, -.13-.38*wind)),left)
	var right := Vector3(.453,.007+.017*wave,-.345)
	right += Vector3(.012,.194,.017)*swing + Vector3(-.145,-.10,-.075)*gather
	right += Vector3(-.15,.13,-.054)*refill + Vector3(.057,.19,.154)*wind
	right.y += .081*pour + (.053 if _low else 0.) + (.07 if _buffet else 0.)
	_tilt = lerpf(_tilt,1. if _dash else 0.,1.-exp(-22.*delta))
	right += Vector3(.05,-.074,.42)*_tilt
	_aim.chicken_grip = Transform3D(Basis.from_euler(Vector3(-.26-1.2*swing,.12,-.21-.54*pour)),right)
	_aim.heave = .023*wave + .008*sin(3.1*_time)
	_aim.hurl = .15*gather - .23*swing + .24*wind
	_aim.rushing = _tilt
