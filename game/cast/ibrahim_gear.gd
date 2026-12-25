extends "res://cast/router_model.gd"
## The board tracks the chest. Two-bone IK seats both hands on the same animated pose.
const Kit := preload("res://combat/ibrahim_kit.gd")
const BACK_OFFSET := Vector3(0.,.035,.14)
var board: Node3D
var router: Node3D
var emitter: Node3D
var core: Node3D
var arms: Array[Node3D] = []
var signal_bars: Array[Node3D] = []
var _keys: MultiMesh
var _rows: Array[Transform3D] = []
var _space: Node3D
var _plug: Node3D
var _cable: Node3D
var _beam := false
var _ammo := Kit.CELLS
var _reload := 0.
var _boot := 0.
var _voltage := 0.
var _charge := 0.
var _fired := 0.
var _ping := 0.
var _slap := 0.
var _time := 0.
var _lift := 0.
var _focus := 0.
var _in_match := false
var _braced := 0.
var _tuck := 0.
var _feet := false
var _low := false
var effects := preload("res://fx/router_fx.gd").new()
var _body: MeshInstance3D
var _move := 0.
var _sprint := false
var _stamp := -1
var _stroke := -1
var _aim: SkeletonModifier3D


func build(_kit: StringName, avatar: Node3D) -> void:
	_aim = avatar._aim
	_body = avatar._meshes[0]
	effects.local_player = avatar._audio.local_player
	add_child(effects)
	effects.muted = avatar._muted
	visor(avatar.get_socket(&"Head"))
	var back := avatar.get_socket(&"Back") as Node3D
	router = backpack(back)
	for s: int in [-1,1]:
		for i in 4:
			arms.append(router.get_node("Spine%d_%d" % [s,i]))
	core = group(router, Vector3(0.,0.,.157))
	for i in 3:
		var bar := group(core)
		for j in 8:
			var a := -.78 + j * .195
			var b := a + .195
			var radius := .029 + i*.023
			strip(bar,Vector3(sin(a)*radius,cos(a)*radius-.035,0.),
					Vector3(sin(b)*radius,cos(b)*radius-.035,0.),.011,AQUA,true)
		signal_bars.append(bar)
	panel(core,Vector3(0.,-.039,0.),Vector3(.017,.017,.01),SUN,.005,true)
	board = mounted(back)
	board.name = "PacketLoss"
	_keyboard()
	animate(.01)


func _keyboard() -> void:
	panel(board,Vector3.ZERO,Vector3(.522,.071,.207),ONYX,.02)
	panel(board,Vector3(0.,.008,0.),Vector3(.516,.036,.21),TEAL,.013)
	panel(board,Vector3(0.,.02,0.),Vector3(.512,.044,.201),CARBON,.01)
	panel(board,Vector3(0.,.038,0.),Vector3(.493,.011,.178),ONYX)
	for i in 11:
		panel(board,Vector3(.019*i-.097,.009,-.107),Vector3(.01,.024,.01),PLATE,.003)
	panel(board,Vector3(-.17,.008,-.107),Vector3(.075,.023,.011),ONYX)
	panel(board,Vector3(-.17,.008,-.114),Vector3(.055,.007,.004),AQUA,.002,true)
	for s: int in [-1,1]:
		panel(board,Vector3(.192*s,-.035,.01),Vector3(.067,.022,.11),CARBON,.02)
		panel(board,Vector3(.225*s,-.041,.013),Vector3(.013,.016,.089),PLATE,.006)
		for i in 4:
			panel(board,Vector3(.259*s,.001,.056-.037*i),Vector3(.007,.024,.02),STEEL,.002)
	emitter = group(board, Vector3(.186,.001,-.133))
	panel(emitter,Vector3(0.,0.,.031),Vector3(.129,.084,.059),PLATE,.018)
	panel(emitter,Vector3.ZERO,Vector3(.1,.053,.015),ONYX,.012)
	panel(emitter,Vector3(0.,0.,-.012),Vector3(.083,.023,.011),AQUA,.006,true)
	var batch := MultiMeshInstance3D.new()
	_keys = MultiMesh.new()
	_keys.transform_format = MultiMesh.TRANSFORM_3D
	_keys.use_colors = true
	_keys.use_custom_data = true
	_keys.mesh = bevel(Vector3(.028,.027,.027),.004)
	for row in 5:
		for col in 14:
			if row == 4 and col >= 3 and col <= 9:
				continue
			if row == 2 and col >= 12:
				continue
			var at := Vector3((col-6.5)*.033,.051,(row-2.)*.032)
			_rows.append(Transform3D(Basis.IDENTITY,at))
	_keys.instance_count = _rows.size()
	var top := ShaderMaterial.new()
	top.shader = preload("res://cast/keycap.gdshader")
	batch.material_override = top
	batch.multimesh = _keys
	board.add_child(batch)
	panel(board,Vector3(.199,.054,0.),Vector3(.061,.027,.029),SUN,.006)
	strip(board,Vector3(.183,.07,0.),Vector3(.211,.07,0.),.004,ONYX)
	strip(board,Vector3(.211,.07,0.),Vector3(.211,.07,-.008),.004,ONYX)
	panel(board,Vector3(-.014,.05,.064),Vector3(.227,.027,.029),ONYX,.006)
	_space = group(board,Vector3(-.119,.067,.064))
	panel(_space,Vector3(.104,0.,0.),Vector3(.21,.004,.02),AQUA,.002,true)
	_plug = group(board, Vector3(-.247,-.012,-.054))
	panel(_plug,Vector3(-.026,0.,0.),Vector3(.057,.028,.042),SUN)
	panel(_plug,Vector3(.012,0.,0.),Vector3(.031,.016,.026),STEEL)
	_cable = group(_plug)
	for i in 7:
		var a := i*PI/7.
		var b := a+PI/7.
		strip(_cable,Vector3(-.05-.053*sin(a),-.053*(1.-cos(a)),0.),
				Vector3(-.05-.053*sin(b),-.053*(1.-cos(b)),0.),.011,ONYX)


func sync(state: PawnState, live: bool) -> void:
	_in_match = live
	_beam = live and state.transmitting
	_feet = state.gait == PawnState.Gait.IDLE and absf(state.velocity.y) < .1
	_ammo = state.ammo
	_reload = state.cooldowns.get(&"reload", 0.)
	_boot = state.cooldowns.get(&"emp_boot", 0.)
	_charge = state.cooldowns.get(&"battery", 0.)
	_low = state.gait == PawnState.Gait.SLIDE
	_sprint = state.gait == PawnState.Gait.SPRINT
	_move = Vector2(state.velocity.x,state.velocity.z).length()
	effects.sync(_beam, state.beam_end, _boot if live else 0., live, emitter)
	if not live:
		_fired = 0.
		_slap = 0.
		_ping = 0.
		_boot = 0.
		_reload = 0.


func react(event: GameEvent) -> void:
	effects.react(event,core,emitter,_body)
	if event.kind == &"melee":
		_slap = .40
	elif event.kind == &"skill":
		match event.value.phase:
			&"cast": _ping = .55
			&"boot": _boot = Kit.BOOT
			&"outage": _fired = .55
			&"cancel": _boot = 0.


func animate(delta: float) -> void:
	_time += delta
	effects.animate(delta,emitter)
	_slap = maxf(0., _slap-delta)
	_ping = maxf(0., _ping-delta)
	_fired = maxf(0., _fired-delta)
	_lift = move_toward(_lift, 1. if _beam else 0., 10.*delta)
	_focus = move_toward(_focus, 1. if _low else 0., 9.*delta)
	_voltage = move_toward(_voltage, 1. if _boot>0. or _fired>0. else _ping*.5, delta*3.5)
	for i in arms.size():
		var k := i%4
		var rest: float = [.21,.56,2.43,2.92][k]
		var open: float = [.55,1.26,1.95,2.47][k]
		arms[i].rotation.z = lerpf(rest, open, _voltage) * (1. if i<4 else -1.)
		arms[i].rotation.x = .18 + _voltage * .25
	for i in 3:
		var lit := _charge >= (i+1)*33.3 or _voltage > .25
		signal_bars[i].visible = lit or i==0
		signal_bars[i].scale = Vector3.ONE * (1. + .08*sin(_time*19.)*_voltage)
	# Release the latch, pull free, then snap the plug home with the second click.
	var elapsed := Kit.RELOAD - _reload
	var pull := smoothstep(.12, .52, elapsed) * (1. - smoothstep(1.04, 1.27, elapsed))
	_plug.position.x = -.247 - pull*.136
	_space.scale.x = maxf(.005,float(_ammo)/Kit.CELLS)
	var stroke := int(_time*20.) if _beam or _boot>0. else -1
	if stroke != _stroke or _stamp != _ammo:
		_stroke = stroke
		_stamp = _ammo
		for i in _rows.size():
			var t := _rows[i]
			var lit := stroke >= 0 and (i+stroke)%7 < 2
			if lit:
				t.origin.y -= .008
			_keys.set_instance_transform(i,t)
			var ink := Color("#e8a327") if i==0 else Color("#535162") if i%14 in [0,13] else Color("#b8a99a")
			_keys.set_instance_color(i, (AQUA if lit else ink).srgb_to_linear())
			_keys.set_instance_custom_data(i, Color(1. if lit else 0.,0.,0.,1.))
	var swing := 1. - _slap/.40
	var slap := sin(PI*pow(swing,.62)) if _slap>0. else 0.
	var run := clampf(_move*.12,0.,1.)*(1.-_lift)
	var at := Vector3(.056,-.113,-.347)
	at.y += .105*_lift+.071*_focus+.09*pull+.012*run*sin(_time*15.)
	at.z -= .061*_lift+.067*slap
	at.x += .11*_lift+.08*slap*cos(swing*PI)
	var tilt := Vector3(-.94+1.26*_lift+.66*pull+1.1*slap, .15-.07*_lift-.26*pull, .13+.16*pull-.64*slap)
	_tuck = lerpf(_tuck, run if _sprint else .32*run, 1. - exp(-11.*delta))
	var ready := (1.-pull)*(1.-slap) if _in_match else 0.
	_braced = lerpf(_braced,ready,1.-exp(-18.*delta))
	at = at.lerp(Vector3(.199+.022*_lift,.019+.011*_lift,-.293-.016*_lift),_braced)
	tilt = tilt.lerp(Vector3(.75+.03*_lift,.13,-.25+.20*_lift),_braced)
	# Tuck the keyboard against the chest at speed. Raise it to transmit.
	at += _braced * Vector3(-.078*_tuck, -.107*_tuck+.016*run*sin(_time*15.)+.036*_focus, .014*_tuck)
	tilt += _braced * Vector3(-.21*_tuck, -.14*_tuck, .37*_tuck+.05*run*cos(_time*15.))
	_aim.braced = _braced
	_aim.hip_ready = move_toward(_aim.hip_ready,1. if _feet and not _low else 0.,delta*8.)
	var pose := Transform3D(Basis.from_euler(tilt), at)
	board.transform = Transform3D(pose.basis, pose.origin - BACK_OFFSET)
	_aim.keyboard = true
	_aim.board = pose
	_aim.pull = pull
	_aim.type_key = sin(_time*56.)*.012 if _beam or _boot>0. else .0
