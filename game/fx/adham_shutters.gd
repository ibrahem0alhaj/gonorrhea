extends Node3D
## The three roller doors use the same dimensions as their authoritative blockers.
## Bake the slats, lettering and kitchen stripes into one mesh per moving part.
const Mix := preload("res://fx/game_mix.gd")
const Size := preload("res://combat/shop_shutters.gd").PANEL_SIZE
const INK := Color("#231b34")
const SAUCE := Color("#c7262d")
const POP := Color("#ff7026")
const BRASS := Color("#ffbc45")
const CREAM := Color("#ffefc4")
const STEEL := Color("#5c6685")
static var _meshes: Dictionary = {}
var _doors: Array[Node3D] = []
var _light: MeshInstance3D
var _muted := false
var _remaining := 0.
var _duration := 0.
var _lift: Tween
var _st: SurfaceTool


func set_muted(value: bool) -> void:
	_muted = value
	if value:
		for child in get_children():
			if child is AudioStreamPlayer3D:
				child.stop()
				child.queue_free()


func react(data: Dictionary) -> void:
	match data.phase:
		&"shutters":
			_duration = data.duration
			_remaining = _duration
			_build()
			_sound(false)
			for door in _doors:
				door.scale.y = .01
				door.create_tween().tween_property(door, "scale:y", 1., .19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		&"toggle":
			if _lift and _lift.is_valid():
				_lift.kill()
			_sound(data.open)
			_lift = create_tween()
			_lift.tween_property(_doors[1], "scale:y", .001 if data.open else 1., .16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if data.open else Tween.EASE_IN)
		&"retract":
			name = "Departing%d" % get_instance_id()
			set_process(false)
			var exit := create_tween()
			exit.tween_property(self, "scale:y", .001, .2)
			exit.parallel().tween_property(self, "position:y", position.y + Size.y, .2)
			exit.tween_callback(queue_free)


func _sound(open: bool) -> void:
	if not _muted:
		Mix.one_shot(self, Mix.Bank.SFX[&"skewer_open" if open else &"skewer_slam"],
			global_position + Vector3.UP * 1.4, -5., false, 32., false)


func _process(delta: float) -> void:
	if _light:
		_remaining = maxf(0., _remaining - delta)
		_light.scale.x = maxf(.001, _remaining / _duration)


func _part(parent: Node3D, key: StringName, pos: Vector3) -> MeshInstance3D:
	if not _meshes.has(key):
		_st = SurfaceTool.new()
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		match key:
			&"header": _header()
			&"timer": _bar(Vector3.ZERO, Vector3(2.12, .045, .285), BRASS)
			_: _gate(key == &"center")
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.roughness = .8
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_st.set_material(material)
		_st.index()
		_meshes[key] = _st.commit()
		_st = null
	var part := MeshInstance3D.new()
	part.mesh = _meshes[key]
	parent.add_child(part)
	part.position = pos
	return part


func _build() -> void:
	_part(self, &"header", Vector3.UP * Size.y)
	_light = _part(self, &"timer", Vector3.UP * (Size.y + .068))
	for i in [-1, 0, 1]:
		var pivot := Node3D.new()
		add_child(pivot)
		pivot.position = Vector3(i * Size.x, Size.y, 0.)
		_doors.append(pivot)
		_part(pivot, &"center" if i == 0 else &"side", Vector3.ZERO)


func _bar(at: Vector3, size: Vector3, tint: Color, angle := 0.) -> void:
	var shape := BoxMesh.new()
	shape.size = size
	var arrays := shape.surface_get_arrays(0)
	var basis := Basis(Vector3.BACK, angle)
	for i in arrays[Mesh.ARRAY_INDEX]:
		_st.set_normal(basis * arrays[Mesh.ARRAY_NORMAL][i])
		_st.set_color(tint.srgb_to_linear())
		_st.add_vertex(at + basis * arrays[Mesh.ARRAY_VERTEX][i])


func _header() -> void:
	_bar(Vector3(0,.085,0),Vector3(3. * Size.x,.21,.256),INK)
	for i in 24:
		_bar(Vector3((i - 11.5) * .3,.19,0),Vector3(.30,.14,.316),SAUCE if i%2 else CREAM)
	for x in [-3.53, -1.2, 1.2, 3.53]:
		_bar(Vector3(x,.052,0),Vector3(.105,.114,.289),POP)


func _gate(center: bool) -> void:
	_bar(Vector3(0,-1.4,0),Vector3(Size.x, Size.y, .126),INK)
	for j in 16:
		var y := -.086 - j * .174
		var tint := Color("#444965") if center else STEEL
		if j == 0 or j == 15:
			tint = SAUCE
		_bar(Vector3(0,y,0),Vector3(2.27,.157,.144),tint)
		_bar(Vector3(0,y+.06,0),Vector3(2.27,.021,.151),tint.lightened(.18))
	for s in [-1,1]:
		_bar(Vector3(1.16*s,-1.4,0),Vector3(.042,2.76,.17),INK)
		_bar(Vector3(1.12*s,-1.4,0),Vector3(.028,2.73,.174),POP)
		for j in 3:
			_bar(Vector3(s*(.68+.175*j),-2.53,0),Vector3(.09,.23,.17),BRASS,-.38)
	if center:
		for j in 2:
			for s in [-1,1]:
				var y := -1.35 - j * .39
				_bar(Vector3(.258*s,y,0),Vector3(.79,.235,.165), INK, -.56*s)
				_bar(Vector3(.258*s,y,0),Vector3(.685,.126,.175), CREAM if j == 0 else POP,-.56*s)
	else:
		_bar(Vector3(0,-1.38,0), Vector3(1.13,1.13,.155),INK, PI*.25)
		_bar(Vector3(0,-1.38,0), Vector3(1.,1.,.158),SAUCE, PI*.25)
		_bar(Vector3(0,-1.38,0), Vector3(.065,1.28,.164),CREAM)
		for j in 3:
			_bar(Vector3(0,-1.11-j*.245,0),Vector3(.68-j*.09,.176,.172),CREAM if j!=1 else BRASS,.14)
