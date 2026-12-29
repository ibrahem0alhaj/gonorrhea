extends Node3D
## The host sends a warning, impact and optional interruption. The flowers
## are cosmetic. One instanced mesh is reused across all five landings.
const Kit := preload("res://combat/weezly_kit.gd")
const MARK := preload("res://fx/rose_mark.gdshader")
const ROWS := 22
const FLIGHT := .58
const LINGER := .19
var _ground: ShaderMaterial
var _heart: ShaderMaterial
var _flowers := MultiMesh.new()
var _sign := MeshInstance3D.new()
var _elapsed := 0.
var _falling := false


func _ink(node: MeshInstance3D, upright: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = MARK
	mat.set_shader_parameter(&"upright", upright)
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return mat


func build(bloom: Mesh, paint: Material) -> void:
	name = "LoveLetter"
	top_level = true
	var ring := MeshInstance3D.new()
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * Kit.RADIUS * 2.
	ring.mesh = disc
	_ground = _ink(ring, false)
	var sign := QuadMesh.new()
	sign.size = Vector2(2.15, 2.15)
	_sign.mesh = sign
	_heart = _ink(_sign, true)
	var rain := MultiMeshInstance3D.new()
	_flowers.transform_format = MultiMesh.TRANSFORM_3D
	_flowers.mesh = bloom
	_flowers.instance_count = ROWS * 2
	rain.multimesh = _flowers
	rain.material_override = paint
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)
	stop()


func start(point: Vector3, normal: Vector3) -> void:
	global_transform = Transform3D(Basis(Quaternion(Vector3.UP, normal.normalized())), point + normal*.045)
	_elapsed = 0.
	_falling = false
	_sign.show()
	show()
	set_process(true)
	_process(0.)


func shower() -> void:
	_falling = true
	_elapsed = Kit.WARNING
	_sign.hide()
	_process(0.)


func stop() -> void:
	hide()
	set_process(false)


func _process(delta: float) -> void:
	_elapsed += delta
	if not _falling:
		_elapsed = minf(_elapsed, Kit.WARNING)
	var t := _elapsed - Kit.WARNING
	var last := (Kit.WAVE_COUNT - 1) * Kit.WAVE_INTERVAL
	if t >= last + LINGER:
		stop()
		return
	_sign.position.y = 1.6 + .18 * sin(_elapsed * PI / Kit.WARNING)
	_heart.set_shader_parameter(&"opacity", smoothstep(0., .14, _elapsed))
	_ground.set_shader_parameter(&"warning", minf(1., _elapsed / Kit.WARNING))
	_ground.set_shader_parameter(&"wave", clampf(t / last, 0., 1.))
	_ground.set_shader_parameter(&"opacity", 1. - smoothstep(last, last + LINGER, t))
	var count := 0
	for wave in Kit.WAVE_COUNT:
		var age := t - wave * Kit.WAVE_INTERVAL
		if age < -FLIGHT or age > LINGER:
			continue
		for i in ROWS:
			var angle := (wave * ROWS + i) * 2.399963
			var dir := Vector3(cos(angle), 0., sin(angle))
			var radius := sqrt((i + .4) / ROWS) * (Kit.RADIUS - .2)
			var flight := maxf(0., -age / FLIGHT)
			var y := .105 + flight * (8. + 2.*sin(angle*3.))
			var at := dir * (radius + flight * .65) + Vector3.UP * y
			var rot := Basis.from_euler(Vector3(.86 + sin(angle)*.45, angle + flight*2., angle*.4))
			var scale_factor := 3.8 * (1. - smoothstep(.04, LINGER, age))
			_flowers.set_instance_transform(count, Transform3D(rot.scaled(Vector3.ONE*scale_factor), at))
			count += 1
	_flowers.visible_instance_count = count
