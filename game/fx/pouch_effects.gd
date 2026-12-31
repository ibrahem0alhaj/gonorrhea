extends Node3D
## All world effects stay in the shooter's viewport, independent of their
## movement. Flight paths use the host's launch values until a contact arrives.
const Kit := preload("res://combat/weezly_kit.gd")
const Aim := preload("res://combat/aim.gd")
const WARNING := preload("res://fx/tin_warning.gdshader")
const DROPS := 10
const PACKETS := 16
const SPLASH_LIMIT := 6
const SPRAY_TIME := .78


class Flight:
	var mesh: Node3D
	var start: Vector3
	var hand: Vector3
	var velocity: Vector3
	var age := 0.
	var large: bool


var _parts: Dictionary
var _paint: ShaderMaterial
var _flight: Dictionary[int, Flight] = {}
var _tags: Dictionary[int, Node3D] = {}
var _drop: SphereMesh
var _splashes: Array[MultiMeshInstance3D] = []
var _warning: MeshInstance3D
var _can: Node3D
var _fuse := 0.
var _spray: MultiMeshInstance3D
var _cap: MeshInstance3D
var _burst_age := SPRAY_TIME


func build(parts: Dictionary, paint: ShaderMaterial) -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_parts = parts
	_paint = paint
	_drop = SphereMesh.new()
	_drop.radial_segments = 6
	_drop.rings = 3
	var glaze := StandardMaterial3D.new()
	glaze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glaze.albedo_color = Color("67dcff")
	_drop.material = glaze
	set_process(false)


func _mesh(key: StringName, parent: Node3D) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = _parts[key]
	item.material_override = _paint
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	return item


func _multimesh(mesh: Mesh, count: int) -> MultiMeshInstance3D:
	var item := MultiMeshInstance3D.new()
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.multimesh = MultiMesh.new()
	item.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	item.multimesh.mesh = mesh
	item.multimesh.instance_count = count
	add_child(item)
	return item


func _closed_tin() -> Node3D:
	var tin := _mesh(&"Tin", self)
	var lid := _mesh(&"Lid", tin)
	lid.position.y = .059
	return tin


func launch(data: Dictionary, hand: Vector3) -> void:
	var item := Flight.new()
	item.start = data.point
	item.hand = hand
	item.velocity = data.v
	item.large = data.large
	item.mesh = _closed_tin() if item.large else _mesh(&"Pouch", self)
	item.mesh.position = hand
	_flight[data.id] = item
	set_process(true)


func land(id: int) -> void:
	if _flight.has(id):
		_flight[id].mesh.queue_free()
		_flight.erase(id)


func stick(slot: int, target: Node3D, count: int) -> void:
	if not is_instance_valid(target):
		return
	unstick(slot)
	var actor := target.get_node("VisualRoot/Avatar")
	var back: Marker3D = actor.get_socket(&"Back")
	# Follow the actual chest through crouching and turning. The local
	# direction is locked on contact, so each patch stays on its side.
	var anchor := Node3D.new()
	back.add_child(anchor)
	anchor.position = -back.position
	var toward := target.to_local(get_parent().global_position)
	anchor.rotation.y = atan2(-toward.x, -toward.z)
	# Clear Omer’s wider torso and the packs on the back of each rig.
	var depth := .33 if actor._kit == &"omar" else .185
	if toward.z > absf(toward.x):
		depth += .125 if actor._kit in [&"omar",&"weezly",&"ibrahim"] else .0
	for i in mini(count, Kit.LIMIT):
		var piece := _mesh(&"Pouch",anchor)
		piece.position = Vector3([.015,-.104,.108][i], [-.035,-.166,-.193][i], -depth)
		piece.rotation = Vector3(.04,.0, [.32,-.4,.52][i])
		piece.scale = Vector3.ONE * 1.18
	_tags[slot] = anchor
	anchor.scale = Vector3.ONE * .56
	anchor.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(
			anchor, "scale", Vector3.ONE, .135)


func unstick(slot: int) -> void:
	if _tags.has(slot):
		if is_instance_valid(_tags[slot]):
			_tags[slot].queue_free()
		_tags.erase(slot)


func splash(at: Vector3, normal: Vector3, size: float) -> void:
	var drops: MultiMeshInstance3D
	for pool in _splashes:
		if not pool.visible:
			drops = pool
			break
	if not drops:
		if _splashes.size() == SPLASH_LIMIT:
			return
		drops = _multimesh(_drop, DROPS)
		_splashes.append(drops)
	drops.transform = Transform3D(Basis(Quaternion(Vector3.UP, normal.normalized())), at)
	drops.show()
	var tween := drops.create_tween()
	tween.tween_method(_spray_drops.bind(drops.multimesh,size), 0., 1., .255)
	tween.tween_callback(drops.hide)
	drops.set_meta(&"flow",tween)


func _spray_drops(t: float, drops: MultiMesh, size: float) -> void:
	for i in DROPS:
		var a := i*2.39996
		var dir := Vector3(cos(a),.58+(i%4)*.34,sin(a))
		var offset := dir*(.095+t*size*(.52+.11*(i%3))) - Vector3.UP*.32*t*t
		var width := (.036+.057*size)*(1.-t*t)
		var angle := Basis(Quaternion(Vector3.UP, dir.normalized()))
		drops.set_instance_transform(i, Transform3D(angle*Basis.from_scale(Vector3(width,width*1.85,width)),offset))


func arm(at: Vector3, normal: Vector3) -> void:
	if not _warning:
		_warning = MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE*Kit.RADIUS*2.
		_warning.mesh = plane
		_warning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ink := ShaderMaterial.new()
		ink.shader = WARNING
		_warning.material_override = ink
		add_child(_warning)
		_can = _closed_tin()
	_warning.transform = Transform3D(Basis(Quaternion(Vector3.UP,normal.normalized())), at)
	_warning.show()
	_can.show()
	_fuse = Kit.FUSE
	set_process(true)
	_tick_fuse(0.)


func _tick_fuse(dt: float) -> void:
	_fuse = maxf(0.,_fuse-dt)
	var f := 1.-_fuse/Kit.FUSE
	var bounce := absf(sin(f*PI*2.7)) * pow(1.-f, 2.)
	var roll := sin(f*28.)*(.14+.16*f)
	var size := 3.65+.24*sin(f*22.)+.9*f*f
	var tilt := Basis.from_euler(Vector3(.12*roll, f*1.26, roll))
	_can.transform = _warning.transform*Transform3D(tilt.scaled(Vector3.ONE*size),Vector3.UP*(.19+bounce*.39))
	_warning.material_override.set_shader_parameter(&"fuse", f)


func burst(at: Vector3) -> void:
	_fuse = 0.
	if _warning:
		_warning.hide()
		_can.hide()
	if not _spray:
		_spray = _multimesh(_parts[&"Pouch"], PACKETS)
		_spray.material_override = _paint
		_cap = _mesh(&"Lid",self)
	_spray.position = at
	_spray.show()
	_cap.show()
	_burst_age = 0.
	splash(at,Vector3.UP,2.4)
	_tick_burst(0.)
	set_process(true)


func _tick_burst(dt: float) -> void:
	_burst_age = minf(SPRAY_TIME,_burst_age+dt)
	var t := _burst_age/SPRAY_TIME
	if t >= 1.:
		_spray.hide()
		_cap.hide()
		return
	var shrink := 1.-smoothstep(.62,1.,t)
	_cap.position = _spray.position + Vector3(.44*t, .24+t*(10.-11.*t), -.67*t)
	_cap.rotation = Vector3(t*8.,t*6.,t*4.)
	_cap.scale = Vector3.ONE*3.7*shrink
	for i in PACKETS:
		var angle := 2.39996*i
		var radius := .18 + (Kit.RADIUS-.18)*(.67+.33*sin(1.23*i))*(1.-pow(1.-t,3.))
		var height := .16+t*(6.1+3.*sin(angle*.68)-8.5*t)
		var p := Vector3(radius*cos(angle),maxf(.06,height),radius*sin(angle))
		var spin := Basis.from_euler(Vector3(t*(9.+i%6),angle+t*2.,t*11.+i))
		_spray.multimesh.set_instance_transform(i,Transform3D(spin.scaled(Vector3.ONE*1.56*shrink),p))


func _process(dt: float) -> void:
	for id: int in _flight.keys():
		var item := _flight[id]
		item.age += dt
		var t := item.age
		var limit := Kit.REACH/(Kit.CAN_SPEED if item.large else Aim.THROW_SPEED)
		if t > limit + .25:
			land(id)
			continue
		var pos := Aim.point(item.start,item.velocity,minf(limit,t))
		pos += (item.hand-item.start)*(1.-smoothstep(0.,.062,t))
		var spin := Vector3(t*8.,t*5.,t*4.) if item.large else Vector3(t*18.,t*10.,t*14.)
		var scale_factor := lerpf(1.5,3.65,smoothstep(0.,.2,t)) if item.large else 1.72
		item.mesh.transform = Transform3D(Basis.from_euler(spin).scaled(Vector3.ONE*scale_factor),pos)
	if _fuse > 0.:
		_tick_fuse(dt)
	if _burst_age < SPRAY_TIME:
		_tick_burst(dt)
	if _flight.is_empty() and _fuse <= 0. and _burst_age >= SPRAY_TIME:
		set_process(false)


func clear_all() -> void:
	for id: int in _flight.keys():
		land(id)
	for slot: int in _tags.keys():
		unstick(slot)
	for drops in _splashes:
		drops.get_meta(&"flow").kill()
		drops.hide()
	for item: Node3D in [_warning, _can, _spray, _cap]:
		if item:
			item.hide()
	_fuse = 0.
	_burst_age = SPRAY_TIME
	set_process(false)


func _exit_tree() -> void:
	# Chest attachments are children of their targets, not of this gear.
	for slot: int in _tags.keys():
		unstick(slot)
