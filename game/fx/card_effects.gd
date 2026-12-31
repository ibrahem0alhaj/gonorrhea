extends Node3D
## Draw the same curve as the host. Ease out the small hand-to-muzzle offset
## near the wrist, then leave the flight entirely in world space.
const Kit := preload("res://combat/akeel_kit.gd")
const GOLD := Color("#ffbf29")
const PAPER := Color("#fffbd6")


class Flight:
	var mesh: MeshInstance3D
	var at: Vector3
	var end: Vector3
	var arc: Vector3
	var offset: Vector3
	var start_rotation: Quaternion
	var start_size: Vector3
	var duration: float
	var time := 0.
	var angle := 0.
	var speed := 0.
	var scale := 1.


var _paint: ShaderMaterial
var _parts: Dictionary[StringName, Mesh]
var _active: Dictionary[int, Flight] = {}
var _pool: Array[Flight] = []
var _spark_pool: Array[MeshInstance3D] = []
var _mark: Node3D
var _fuse := 0.
var _spark_gate := 0.
var _spark_tween: Tween


func build(parts: Dictionary[StringName, Mesh], paint: ShaderMaterial) -> void:
	_parts = parts
	_paint = paint
	top_level = true
	global_transform = Transform3D.IDENTITY
	set_process(false)


func _glow(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	return mat


func _piece(shape: Mesh, parent: Node3D) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(piece)
	return piece


func _take(key: StringName) -> Flight:
	var f: Flight
	if _pool.is_empty():
		f = Flight.new()
		f.mesh = _piece(_parts[key], self)
		f.mesh.material_override = _paint
	else:
		f = _pool.pop_back()
		f.mesh.mesh = _parts[key]
	f.mesh.show()
	f.time = 0.
	return f


func launch(data: Dictionary, starts: Array[Transform3D]) -> void:
	var mode: StringName = data.mode
	var royal := mode == &"royal"
	var big := mode == &"counter"
	if royal:
		_mark_spot(data.end, data.duration, data.get("normal",Vector3.UP))
	for i in int(data.count):
		var id: int = data.id + i
		var f := _take(&"Black" if not big and (i + int(data.index)) % 3 == 1 else &"Gold")
		f.at = data.at
		f.end = Kit.endpoint(mode, i, data.at, data.end)
		f.arc = Kit.shape(mode, i, data.at, data.end)
		f.duration = data.duration
		var held := starts[i]
		f.offset = held.origin - f.at
		f.start_rotation = held.basis.get_rotation_quaternion()
		f.start_size = held.basis.get_scale()
		f.angle = .55 * i
		f.scale = 5.6 if big else 1.65 if royal else 1.14
		f.speed = (-1. if id % 2 == 0 else 1.) * (9. if big else 27.)
		_active[id] = f
		_position(f,0.)
	set_process(true)


func _position(f: Flight, t: float) -> void:
	# Keep the first frame flush with the exact card that left the fingers.
	var lift := smoothstep(0.,.103,f.time)
	var at := Kit.point(f.at,f.end,f.arc,t) + f.offset * (1. - lift)
	var direction := (f.end - f.at) + f.arc * (4. - 8.*t)
	if direction.is_zero_approx():
		direction = Vector3.FORWARD
	var axis := Vector3.UP if absf(direction.normalized().y) < .99 else Vector3.RIGHT
	var basis_flight := Basis.looking_at(direction.normalized(),axis)
	var forward := basis_flight * Basis(Vector3.RIGHT,.85) * Basis(Vector3.BACK,f.angle)
	var face := Basis(f.start_rotation.slerp(forward.get_rotation_quaternion(),lift))
	var spin := Basis(Vector3.BACK,f.time*f.speed)
	var size := f.start_size.lerp(Vector3(f.scale,f.scale,f.scale*.41),lift)
	f.mesh.transform = Transform3D((face * spin).scaled_local(size),at)


func retire(id: int) -> void:
	if _active.has(id):
		var f := _active[id]
		_active.erase(id)
		f.mesh.hide()
		_pool.append(f)


func impact(at: Vector3, scale_factor := 1.) -> void:
	if _spark_gate > 0.:
		return
	_spark_gate = .15
	if _spark_pool.is_empty():
		for i in 6:
			var quad := QuadMesh.new()
			quad.size = Vector2(.025,.138)
			var shine := _glow(PAPER if i % 2 else GOLD)
			shine.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			shine.billboard_keep_scale = true
			quad.material = shine
			_spark_pool.append(_piece(quad, self))
	if _spark_tween:
		_spark_tween.kill()
	_spark_tween = create_tween().set_parallel()
	for i in _spark_pool.size():
		var spark := _spark_pool[i]
		var angle := TAU * i / _spark_pool.size()
		var ray := Vector3(cos(angle),sin(angle),cos(2.*angle)) * scale_factor
		spark.position = at + ray * .045
		spark.scale = Vector3.ONE * scale_factor
		spark.show()
		_spark_tween.tween_property(spark, "position", at + ray * .23, .135).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_spark_tween.tween_property(spark, "scale", Vector3.ONE*.001, .145)
	_spark_tween.chain().tween_callback(_hide_sparks)
	set_process(true)


func _hide_sparks() -> void:
	for spark in _spark_pool:
		spark.hide()


func preview(at: Vector3, normal: Vector3) -> void:
	if _fuse <= 0.:
		_mark_spot(at,0.,normal)


func end_preview() -> void:
	if _mark and _fuse <= 0.:
		_mark.hide()


func _mark_spot(at: Vector3, duration: float, normal: Vector3) -> void:
	if not _mark:
		_mark = Node3D.new()
		add_child(_mark)
		var outline := TorusMesh.new()
		outline.inner_radius = .445
		outline.outer_radius = .555
		outline.rings = 36
		outline.ring_segments = 8
		outline.material = _glow(Color("#251831"))
		_piece(outline,_mark)
		var ring := TorusMesh.new()
		ring.inner_radius = .47
		ring.outer_radius = .53
		ring.rings = 36
		ring.ring_segments = 6
		ring.material = _glow(GOLD)
		_piece(ring, _mark).position.y = .046
		var arrow := BoxMesh.new()
		arrow.size = Vector3(.105,.045,.105)
		arrow.material = _glow(PAPER)
		for i in 4:
			var pip := _piece(arrow,_mark)
			pip.position = Vector3.FORWARD.rotated(Vector3.UP,PI*.5*i)*.60
			pip.rotation.y = PI*.25
	_mark.transform = Transform3D(Basis(Quaternion(Vector3.UP,normal.normalized())),at + normal*.086)
	_mark.show()
	_fuse = duration


func _process(dt: float) -> void:
	_spark_gate = maxf(0., _spark_gate-dt)
	if _fuse > 0.:
		_fuse = maxf(0.,_fuse-dt)
		_mark.scale = Vector3.ONE * (.28 + 1.35*_fuse/Kit.ROYAL_TIME)
		_mark.rotate_object_local(Vector3.UP,dt*4.)
		if _fuse == 0.:
			_mark.hide()
			impact(_mark.position,1.5)
	for id: int in _active.keys():
		var f := _active[id]
		f.time += dt
		if f.time >= f.duration:
			retire(id)
		else:
			_position(f, f.time/f.duration)
	if _active.is_empty() and _fuse <= 0. and _spark_gate <= 0.:
		set_process(false)


func clear_all() -> void:
	for id: int in _active.keys():
		retire(id)
	_fuse = 0.
	_spark_gate = 0.
	if _spark_tween:
		_spark_tween.kill()
	_hide_sparks()
	if _mark:
		_mark.hide()
	set_process(false)
