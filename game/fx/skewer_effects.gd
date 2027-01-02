extends Node3D
## All flights follow the host's ray. Blend only the first few centimetres of
## travel from the throwing hand and keep flying through pierced enemies.
const EMBER := Color("#ff6926")
const FIRE := Color("#ffdb58")
const MILK := Color("#f4ffff")
var _held: MeshInstance3D
var _plain: ShaderMaterial
var _hot: ShaderMaterial
var _flights: Dictionary = {}
var _spares: Array[MeshInstance3D] = []
var _sparks: Array[MeshInstance3D] = []
var _glints: Array[MeshInstance3D] = []
var _materials := {}


func build(hand: MeshInstance3D, plain: ShaderMaterial, hot: ShaderMaterial) -> void:
	_held = hand
	_plain = plain
	_hot = hot
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in 6:
		var glint := _dot(FIRE if i % 2 else EMBER)
		glint.visible = false
		_glints.append(glint)
	set_process(false)


func _dot(tint: Color) -> MeshInstance3D:
	if not _materials.has(tint):
		var bead := SphereMesh.new()
		bead.radial_segments = 6
		bead.rings = 3
		var ink := StandardMaterial3D.new()
		ink.albedo_color = tint
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bead.material = ink
		_materials[tint] = bead
	var dot := MeshInstance3D.new()
	dot.mesh = _materials[tint]
	dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dot)
	return dot


func heat(visible_now: bool, clock: float) -> void:
	for i in _glints.size():
		var dot := _glints[i]
		dot.visible = visible_now
		if visible_now:
			var t := fmod(clock * 2.5 + i * .27, 1.)
			dot.position = _held.to_global(Vector3(.05 * cos(i * 4.),.11 + i * .063,.05 * sin(i * 4.))) + Vector3.UP * t * .145
			dot.scale = Vector3(.026,.069,.026) * maxf(.01,sin(t*PI))


func launch(data: Dictionary, hand: Transform3D) -> void:
	retire(data.id)
	var dart: MeshInstance3D
	if _spares.is_empty():
		dart = MeshInstance3D.new()
		dart.mesh = _held.mesh
		dart.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dart)
	else:
		dart = _spares.pop_back()
	dart.visible = true
	dart.material_override = _hot if data.hot else _plain
	var ray: Vector3 = data.at.direction_to(data.end)
	var tilt := Quaternion(Vector3.UP, ray)
	var length: float = 1. + .24 * data.charge
	dart.transform = hand
	var from: Vector3 = data.at - ray * (.49 * length)
	_flights[data.id] = {"mesh": dart, "from": from, "offset": hand.origin - from,
		"travel": data.end - data.at, "rotation": tilt, "scale": length,
		"duration": data.duration, "age": 0.}
	set_process(true)


func retire(id: int) -> void:
	if _flights.has(id):
		var dart: MeshInstance3D = _flights[id].mesh
		dart.hide()
		_spares.append(dart)
		_flights.erase(id)
		if _flights.is_empty():
			set_process(false)


func _process(dt: float) -> void:
	for id in _flights.keys():
		var flight: Dictionary = _flights[id]
		flight.age += dt
		var t: float = flight.age / flight.duration
		if t >= 1.:
			retire(id)
			continue
		var dart: MeshInstance3D = flight.mesh
		dart.position = flight.from + flight.travel * t + flight.offset * (1. - smoothstep(0., .047, flight.age))
		dart.basis = Basis(flight.rotation) * Basis(Vector3.UP, flight.age * 9.)
		dart.scale = Vector3.ONE * flight.scale


func _arc(dot: MeshInstance3D, start: Vector3, end: Vector3, size: float, lift: float, t: float) -> void:
	dot.position = start.lerp(end,t) + Vector3.UP * (4. * lift * t * (1. - t))
	dot.scale = Vector3.ONE * size * maxf(.01, 1. - t*t)


func _scatter(start: Vector3, end: Vector3, tint: Color, size: float, lift: float, length: float, wait: float) -> void:
	var dot := _dot(tint)
	dot.visible = false
	_sparks.append(dot)
	var tween := dot.create_tween()
	tween.tween_interval(wait)
	tween.tween_callback(dot.show)
	tween.tween_method(func(t: float): _arc(dot,start,end,size,lift,t), 0.,1.,length)
	tween.tween_callback(func():
		_sparks.erase(dot)
		dot.queue_free())


func pour(start: Vector3, end: Vector3) -> void:
	for i in 14:
		var scatter := Vector3(sin(i * 5.4),.015,cos(i * 5.4)) * (.07 + i * .027)
		_scatter(start,end + scatter,MILK,.12 + .04 * cos(i),.46 + .08 * sin(i),.29,i * .008)


func contact(at: Vector3, hot: bool) -> void:
	for i in 6:
		var dir := Vector3(cos(i * 2.4),.22 * sin(i*1.4),sin(i * 2.4))
		_scatter(at, at + dir * .28, EMBER if hot else FIRE, .047, .125, .17, 0.)


func clear() -> void:
	for id in _flights.keys():
		retire(id)
	for dot in _sparks:
		dot.queue_free()
	_sparks.clear()
	heat(false,0.)
