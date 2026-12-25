extends Node3D
## Render-only effects. Host hit tests determine the endpoint and all damage.
const Kit := preload("res://combat/ibrahim_kit.gd")
const Mix := preload("res://fx/game_mix.gd")
const AUDIO := {
	&"blink": preload("res://fx/ibrahim/blink.wav"),
	&"emp": preload("res://fx/ibrahim/emp.wav"),
	&"boot": preload("res://fx/ibrahim/boot.wav"),
	&"beam": preload("res://fx/ibrahim/beam.wav"),
	&"clack": preload("res://fx/ibrahim/clack.wav"),
	&"key_down": preload("res://fx/ibrahim/key_down.wav"),
	&"key_up": preload("res://fx/ibrahim/key_up.wav"),
	&"bars": preload("res://fx/ibrahim/bars.wav"),
}
const CYAN := Color("#42ffed")
const BLUE := Color("#0c98e8")
const GOLD := Color("#ffce32")
const WHITE := Color("#edfffd")
var muted := false
var local_player := false
var _ray := Node3D.new()
var _stream := AudioStreamPlayer3D.new()
var _loops: Array[MeshInstance3D] = []
var _shaft: Array[MeshInstance3D] = []
var _point: MeshInstance3D
var _windup: Node3D
var _whine: AudioStreamPlayer3D
var _t := 0.
var _to := Vector3.ZERO
var _next := Vector3.ZERO
var _on := false
var _beam_fade: Tween
var _shards: BoxMesh


func _ready() -> void:
	add_child(_ray)
	_ray.name = "Waveguide"
	_ray.top_level = true
	_ray.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ray.hide()
	_stream.stream = AUDIO[&"beam"]
	Mix.position_voice(_stream, 36., local_player)
	_stream.bus = &"Effects"
	_stream.volume_db = -60.
	_ray.add_child(_stream)
	for i in 3:
		var shape := CylinderMesh.new()
		shape.radial_segments = 10
		shape.rings = 1
		shape.height = 1.
		shape.bottom_radius = [.016,.042,.078][i]
		shape.top_radius = shape.bottom_radius * .58
		var cord := _mesh(_ray,shape,[WHITE, CYAN, BLUE][i],[1.,.72,.4][i])
		cord.rotation.x = PI*.5
		_shaft.append(cord)
	var bead := SphereMesh.new()
	bead.radius = .061
	bead.height = .122
	bead.radial_segments = 10
	bead.rings = 5
	_point = _mesh(_ray, bead, WHITE)
	# A group of three increasingly wide signal arcs travels down the beam.
	var arc := SurfaceTool.new()
	arc.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 20:
		var a := -1.03+j*.103
		var b := a + .103
		var u := Vector3(sin(a),cos(a),0.)
		var v := Vector3(sin(b),cos(b),0.)
		for p in [u*.88,u,v,v,v*.88,u*.88]:
			arc.add_vertex(p)
	var form := arc.commit()
	for i in 9:
		var wave := _mesh(_ray, form, CYAN if i%3!=0 else WHITE, .82)
		_loops.append(wave)
	_shards = BoxMesh.new()
	_shards.size = Vector3(.027,.015,.027)


func _mesh(parent: Node3D, form: Mesh, color: Color, alpha := 1.) -> MeshInstance3D:
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.albedo_color = Color(color,alpha)
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh := MeshInstance3D.new()
	mesh.mesh = form
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.material_override = ink
	parent.add_child(mesh)
	return mesh


func _at(pos: Vector3, life: float) -> Node3D:
	var pivot := Node3D.new()
	add_child(pivot)
	pivot.top_level = true
	pivot.global_position = pos
	pivot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var t := pivot.create_tween()
	t.tween_interval(life)
	t.tween_callback(pivot.queue_free)
	return pivot


func _sample(key: StringName, origin: Node3D, volume := -6.) -> AudioStreamPlayer3D:
	var sound := AudioStreamPlayer3D.new()
	sound.stream = AUDIO[key]
	sound.bus = &"Effects"
	Mix.position_voice(sound, 40. if key in [&"boot", &"emp"] else 28., local_player)
	if key == &"blink":
		sound.pitch_scale = randf_range(.96, 1.04)
	sound.volume_db = -80. if muted else volume
	origin.add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()
	return sound


func sync(active: bool, goal: Vector3, remaining: float, live: bool, emitter: Node3D) -> void:
	if active != _on:
		if _beam_fade:
			_beam_fade.kill()
		_beam_fade = create_tween()
		if active:
			_to = goal
			_sample(&"key_down", emitter, -4.5)
			if not _stream.playing:
				_stream.volume_db = -60.
				_stream.play()
			_beam_fade.tween_property(_stream, "volume_db", -80. if muted else -8., .024)
		else:
			if live:
				_sample(&"key_up", emitter, -7.)
			_beam_fade.tween_property(_stream, "volume_db", -60., .045)
			_beam_fade.tween_callback(_stream.stop)
	_on = active
	_ray.visible = active
	_next = goal
	if remaining <= 0. and is_instance_valid(_windup):
		_close()


func animate(delta: float, emitter: Node3D) -> void:
	_t += delta
	if is_instance_valid(_windup):
		_windup.rotation.z += delta * 7.
		_windup.scale = Vector3.ONE * (.88 + .11*sin(_t*29.))
	if not _on:
		return
	if _to.distance_to(_next) > 1.8:
		_to = _next
	_to = _to.lerp(_next,1.-exp(-52.*delta))
	var origin := emitter.global_position
	var dist := origin.distance_to(_to)
	_ray.visible = dist > .08
	if not _ray.visible:
		return
	var up := Vector3.UP if absf((_to-origin).normalized().y) < .999 else Vector3.RIGHT
	_ray.global_transform = Transform3D(Basis.looking_at(_to-origin,up),origin)
	_point.position.z = -dist
	_point.scale = Vector3.ONE*(1.+.3*sin(31.*_t))
	for cable in _shaft:
		cable.position.z = -dist*.5
		cable.scale.y = dist
	for i in _loops.size():
		var wave := _loops[i]
		var d := fposmod(_t*11. + floori(i/3.)*3.3,9.9)+.08*(i%3)
		wave.visible = d < dist-.06
		wave.position.z = -d
		wave.scale = Vector3.ONE * (.089+.064*(i%3)+.016*d)


func react(event: GameEvent, core: Node3D, emitter: Node3D, body: MeshInstance3D) -> void:
	match event.kind:
		&"melee":
			var tween := create_tween()
			tween.tween_interval(.12)
			tween.tween_callback(_caps.bind(emitter))
		&"dash":
			if event.value is Dictionary:
				_blink(event.value.from, event.value.to, body)
		&"skill":
			match event.value.phase:
				&"boot": _start(core)
				&"outage": _pulse(core.global_position)
				&"cancel": _close()
				&"refund": _sample(&"bars",core,-4.)
		&"ko":
			_close()
			_ray.hide()
			_stream.stop()


func _caps(emitter: Node3D) -> void:
	var prop := _at(emitter.global_position,.66)
	_sample(&"clack",prop,-5.)
	for i in 8:
		var cap := _mesh(prop,_shards,GOLD if i==1 else WHITE if i%2 else BLUE)
		var motion := Vector3(sin(2.4*i),.36+.09*i,cos(2.4*i))
		var tween := cap.create_tween().set_parallel()
		tween.tween_property(cap,"position",motion*.52,.27).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(cap,"rotation",motion*9.,.52)
		tween.tween_property(cap,"position",Vector3(motion.x,-.53,motion.z)*.75,.29).set_delay(.27)
		tween.tween_property(cap,"scale",Vector3.ONE*.01,.23).set_delay(.3)


func _blink(origin: Vector3, target: Vector3, body: MeshInstance3D) -> void:
	var prop := _at(origin,.7)
	_sample(&"blink",prop,-4.)
	if DisplayServer.get_name() != "headless":
		var frozen := body.bake_mesh_from_current_skeleton_pose()
		if frozen:
			var remnant := _mesh(prop,frozen,CYAN,.35)
			remnant.global_basis = body.global_basis
			var t := remnant.create_tween()
			t.tween_property(remnant.material_override,"albedo_color:a",0.,.33)
	for i in 26:
		var pixel := _mesh(prop,_shards,CYAN if i%3 else WHITE)
		pixel.position = (target-origin)*(i/26.) + Vector3(.23*sin(i),.3+absf(sin(i*2.52))*1.08,.15*cos(i))
		var step := pixel.create_tween().set_parallel()
		pixel.scale *= 1.65
		step.tween_property(pixel,"scale",Vector3.ONE*.01,.37)
		step.tween_property(pixel,"position",pixel.position + Vector3.UP*.38,.42)


func _ring(parent: Node3D, radius: float, thick: float, ink: Color) -> MeshInstance3D:
	var hoop := TorusMesh.new()
	hoop.inner_radius = radius - thick
	hoop.outer_radius = radius + thick
	hoop.rings = 72
	hoop.ring_segments = 6
	return _mesh(parent,hoop,ink,.85)


func _start(core: Node3D) -> void:
	_close()
	_whine = _sample(&"boot",core,-7.)
	_windup = Node3D.new()
	core.add_child(_windup)
	var hoop := _ring(_windup,.139,.008,GOLD)
	hoop.rotation.x = PI*.5
	for i in 8:
		var spoke := _mesh(_windup,_shards,WHITE)
		spoke.rotation.z = i*PI*.25
		spoke.position = Vector3.UP.rotated(Vector3.BACK,spoke.rotation.z)*.169
		spoke.scale = Vector3(.32,3.2,.5)


func _close() -> void:
	if is_instance_valid(_windup):
		_windup.queue_free()
		_windup = null
	if is_instance_valid(_whine):
		_whine.queue_free()
		_whine = null


func _pulse(origin: Vector3) -> void:
	_close()
	var wave := _at(origin,1.48)
	_sample(&"emp",wave,-2.5)
	for i in 4:
		var ring := _ring(wave,1.,.008 if i!=2 else .018,[CYAN,WHITE,BLUE,CYAN][i])
		ring.scale = Vector3.ONE*.14
		var t := ring.create_tween().set_parallel()
		t.tween_property(ring,"scale",Vector3.ONE * Kit.RADIUS,.78).set_delay(.045*i).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.tween_property(ring,"position:y",(i-1.5)*.79,.7)
		t.tween_property(ring.material_override,"albedo_color:a",0.,.49).set_delay(.39)
	for i in 28:
		var p := _mesh(wave,_shards,GOLD if i%4==0 else WHITE)
		var ray := Vector3(cos(i*2.4),.5*sin(i),sin(i*2.4))
		p.scale = Vector3(2.,3.,5.)
		p.quaternion = Quaternion(Vector3.BACK,ray.normalized())
		var t := p.create_tween().set_parallel()
		t.tween_property(p,"position",ray*(2.4+i*.21),.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(p,"scale",Vector3.ONE*.001,.25).set_delay(.18)
