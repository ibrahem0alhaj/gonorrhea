extends "res://cast/router_model.gd"
## Follow the right hand through a windup, release and recovery. Only a host
## launch can detach a skewer. The mug stays gripped by its copper handle.
const Kit := preload("res://combat/adham_kit.gd")
const PARTS := preload("res://cast/adham_parts.glb")
const Ink := preload("res://cast/ink_material.gd")
const Mix := preload("res://fx/game_mix.gd")
const TOSS := [&"skewer_toss1", &"skewer_toss2", &"skewer_toss3"]
static var _parts: Dictionary[StringName, Mesh] = {}
static var _paint: ShaderMaterial
static var _hot_paint: ShaderMaterial
var _avatar: Node3D
var _aim: SkeletonModifier3D
var _skewer: MeshInstance3D
var _mug: MeshInstance3D
var _fx := preload("res://fx/skewer_effects.gd").new()
var _clock := 0.
var _age := 0.
var _move: StringName
var _pour_target: Vector3
var _prime := false
var _current_hot := false
var _charge := 0.
var _draw := 0.
var _reload := 0.
var _live := false
var _impact_gate := 0.
var _toss := 0
var _voice: AudioStreamPlayer3D


func build(_kit: StringName, avatar: Node3D) -> void:
	_avatar = avatar
	_aim = avatar._aim
	_aim.dual_grip = true
	_aim.broad = true
	if _parts.is_empty():
		var template := PARTS.instantiate()
		for part: MeshInstance3D in template.find_children("*", "MeshInstance3D", true, false):
			_parts[part.name] = part.mesh
		template.free()
		_paint = Ink.new(&"adham")
		_hot_paint = Ink.new(&"adham", true)
	_skewer = _grip(&"HandR", &"Skewer", .005)
	_mug = _grip(&"HandL", &"Mug", -.005)
	add_child(_fx)
	_fx.build(_skewer, _paint, _hot_paint)
	animate(0.)


func _grip(socket: StringName, key: StringName, lateral: float) -> MeshInstance3D:
	var wrist: Marker3D = _avatar.get_socket(socket)
	var mesh := MeshInstance3D.new()
	mesh.mesh = _parts[key]
	mesh.material_override = _paint
	mounted(wrist, -wrist.position).add_child(mesh)
	mesh.position = Vector3(lateral,-.014,-.074)
	return mesh


func sync(state: PawnState, live: bool) -> void:
	if _live and not live:
		_reset()
	_live = live
	if live:
		_prime = state.cooldowns.get(&"grill", 0.) >= 2.
		_charge = state.cooldowns.get(&"skewer_charge", 0.)
		_reload = state.cooldowns.get(&"reload", 0.)


func _stop_charge() -> void:
	if is_instance_valid(_voice):
		_voice.stop()
		_voice.queue_free()
	_voice = null


func stop_sounds() -> void:
	_stop_charge()
	for child in _fx.get_children():
		if child is AudioStreamPlayer3D:
			child.stop()
			child.queue_free()


func _reset() -> void:
	_move = &""
	_prime = false
	_current_hot = false
	_reload = 0.
	_draw = 0.
	_charge = 0.
	_fx.clear()
	stop_sounds()


func _sound(key: StringName, point: Vector3, db: float, local := true) -> AudioStreamPlayer3D:
	if _avatar._muted:
		return null
	return Mix.one_shot(_fx, Mix.Bank.SFX[key], point, db, local and _avatar._audio.local_player, 29., false)


func _begin(move: StringName) -> void:
	_move = move
	_age = 0.


func react(event: GameEvent) -> void:
	if event.kind == &"ko":
		_reset()
	elif event.kind == &"melee":
		_begin(&"sweep")
		_sound(&"skewer_sweep", _skewer.global_position, -3.)
	elif event.kind == &"skill":
		var data: Dictionary = event.value
		if data.get(&"kit") != &"adham":
			return
		match data.phase:
			&"charge":
				_begin(&"charge")
				_stop_charge()
				_voice = _sound(&"skewer_charge", _skewer.global_position, -5.)
			&"lower":
				_charge = 0.
				_stop_charge()
			&"windup":
				_stop_charge()
				_draw = data.charge
				_current_hot = data.hot
				_begin(&"windup")
			&"throw":
				_begin(&"recover")
				_fx.launch(data, _skewer.global_transform)
				_toss = (_toss + 1) % TOSS.size()
				_sound(&"skewer_heavy" if data.charge >= .75 else TOSS[_toss], _skewer.global_position, -3.)
			&"impact", &"pierce":
				if data.phase == &"impact":
					if data.id < 0:
						_begin(&"recover")
					_fx.retire(data.id)
				if _impact_gate <= 0.:
					_impact_gate = .07
					_fx.contact(data.at, data.hot)
					_sound(&"skewer_sizzle" if data.hot else &"skewer_hit", data.at, -6., false)
			&"sear":
				_begin(&"sear")
				_sound(&"skewer_prime", _skewer.global_position, -4.)
			&"cast":
				_begin(&"pour")
				_pour_target = data.position
			&"shutters", &"toggle":
				_begin(&"lift" if data.open else &"drop")
			&"cancel":
				_reset()


func _pulse(t: float, peak: float, end: float) -> float:
	return smoothstep(0., peak, t) * (1. - smoothstep(peak, end, t))


func animate(dt: float) -> void:
	_clock += dt
	var old := _age
	_age += dt
	_impact_gate = maxf(0., _impact_gate - dt)
	var bob := .009 * sin(_clock * 2.9) + .013 * sin(_clock * 13.) * clampf(_aim.heavy_speed / 7., 0., 1.)
	var right := Vector3(.412, -.008+bob, -.277)
	var left := Vector3(-.422, -.156-bob, -.242)
	var palm := Vector3(-.13, -.046, .076)
	var handle := Vector3(.042, .24, -.04)
	var turn := Vector3(-.04, -.066, -.014)
	var t := _age
	var hot := _prime
	var size := 1.
	var extent := 1.
	var drawing := _charge
	var send := 0.
	if _move == &"windup":
		var flick := _pulse(t, .036, Kit.RELEASE)
		drawing = lerpf(_draw, 1., flick) * (1. - smoothstep(.03, Kit.RELEASE, t))
		send = smoothstep(.034, Kit.RELEASE, t)
		hot = _current_hot
	elif _move == &"recover" and t < .4:
		drawing = 0.
		send = 1. - smoothstep(.018, .31, t)
		size = smoothstep(.15, .31, t)
		var retrieve := _pulse(t, .176, .357)
		right += Vector3(.046,-.127,.134) * retrieve
		palm.z += .53 * retrieve
	if drawing > 0. or send > 0.:
		var wind := smoothstep(0., .54, drawing)
		right = right.lerp(Vector3(.49,.212,.051), wind)
		right.y += .037 * drawing
		palm = palm.lerp(Vector3(-1.24, -.016, .11), wind)
		turn += Vector3(.067, -.41, -.045) * wind
		left += Vector3(.064,.015,-.089) * wind
		right = right.lerp(Vector3(.345,.072,-.491),send)
		palm = palm.lerp(Vector3(-1.62, .01, -.03),send)
		turn += Vector3(-.11, .42, .04) * send
		left += Vector3(-.014,-.04,.105) * send
	elif _move == &"sweep" and t < .58:
		var pre := _pulse(t,.078,.16)
		var swing := _pulse(t,.17,.48)
		var angle := lerpf(1.38,-1.42,smoothstep(.087,.294,t))
		extent += 2.55 * swing
		right = right.lerp(Vector3(.51,.06,-.12), pre)
		right = right.lerp(Vector3(.29+sin(angle)*.21,-.046,-.434), swing)
		palm = palm.lerp(Vector3(-1.54,-angle,0.), swing)
		turn.y += -.24 * pre + .43 * _pulse(t,.275,.54)
		left += Vector3(-.04,-.085,.12) * swing
	elif _move == &"pour" and t < .63:
		var swing := _pulse(t,.195,.57)
		left = left.lerp(Vector3(-.25,.054,-.418),swing)
		handle = handle.lerp(Vector3(-1.88, .14, -.22), swing)
		turn.y -= .22 * swing
		if old < .14 and t >= .14:
			_fx.pour(_mug.to_global(Vector3(-.174,.125,0.)),_pour_target)
	elif _move == &"sear" and t < .44:
		var lean := _pulse(t,.122,.42)
		right += Vector3(.09,.051,.09)*lean
		palm.x -= .81*lean
		turn.x -= .21*lean
	elif _move in [&"lift",&"drop"] and t < .52:
		var point := _pulse(t,.145,.48)
		right += Vector3(-.047,.13,-.113)*point
		palm.x -= (.57 if _move == &"lift" else 1.74)*point
	if _reload > 0. and send == 0. and _move != &"windup" and not (_move == &"sweep" and t < .55):
		var progress := 1. - _reload / Kit.RELOAD
		var grab := _pulse(progress,.47,.93)
		right = right.lerp(Vector3(.242,.265,.177), grab)
		palm.x -= grab*.83
		size = minf(size, smoothstep(.42,.6,progress))
		turn.y -= grab*.4
	_aim.right_hand = Transform3D(Basis.from_euler(palm), right)
	_aim.left_hand = Transform3D(Basis.from_euler(handle), left)
	_aim.throw_turn = turn
	_skewer.visible = size > .02
	_skewer.scale = Vector3(1.,extent,1.) * maxf(.01,size)
	_skewer.material_override = _hot_paint if hot else _paint
	_fx.heat(hot and _skewer.visible, _clock)
