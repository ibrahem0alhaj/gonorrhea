extends "res://cast/router_model.gd"
## One grip, one imported weapon and bounded presentation meshes per Weezly.
const Kit := preload("res://combat/weezly_kit.gd")
const PARTS := preload("res://cast/weezly_parts.glb")
const Mix := preload("res://fx/game_mix.gd")
const SFX := Mix.Bank.SFX
const SPARK := preload("res://fx/weezly_spark.gdshader")
const MUZZLE := Vector3(0., .095, -.383)
const WRIST := Vector3(.011, -.045, -.002)
static var _parts: Dictionary[StringName, Mesh] = {}
static var _paint: ShaderMaterial
var _aim: SkeletonModifier3D
var _avatar: Node3D
var _gun: MeshInstance3D
var _shine: MeshInstance3D
var _burst: MeshInstance3D
var _light: MeshInstance3D
var _trails: MultiMeshInstance3D
var _letter := preload("res://fx/rose_rain.gd").new()
var _live := false
var _clock := 0.
var _reload := 0.
var _recoil := 0.
var _kick := 0.
var _glint := 0.
var _pulse := 0.


func build(_kit: StringName, avatar: Node3D) -> void:
	_avatar = avatar
	_aim = avatar._aim
	_aim.scatter = true
	if _parts.is_empty():
		var template := PARTS.instantiate()
		for part: MeshInstance3D in template.find_children("*", "MeshInstance3D", true, false):
			_parts[part.name] = part.mesh
		template.free()
		_paint = preload("res://cast/ink_material.gd").new(&"weezly")
	_gun = MeshInstance3D.new()
	_gun.name = "Heartbreaker"
	_gun.mesh = _parts[&"Heartbreaker"]
	_gun.material_override = _paint
	mounted(avatar.get_socket(&"HandR"), -WRIST).add_child(_gun)
	_burst = _spark(_gun, MUZZLE, Color("ffb542"))
	_shine = _spark(mounted(avatar.get_socket(&"Head")), Vector3(.038,-.082,-.124), Color("fff096"))
	_light = _spark(_gun, Vector3(0.,.118,.099), Color("ff457c"))
	_light.scale = Vector3.ONE * .23
	_letter.build(_parts[&"Rose"], _paint)
	add_child(_letter)
	_trails = MultiMeshInstance3D.new()
	_trails.top_level = true
	_trails.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rays := MultiMesh.new()
	rays.transform_format = MultiMesh.TRANSFORM_3D
	rays.mesh = BoxMesh.new()
	rays.instance_count = 9
	_trails.multimesh = rays
	_trails.hide()
	add_child(_trails)
	animate(0.)


func _spark(parent: Node3D, at: Vector3, color: Color) -> MeshInstance3D:
	var quad := MeshInstance3D.new()
	quad.mesh = QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = SPARK
	mat.set_shader_parameter(&"ink", color)
	quad.material_override = mat
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(quad)
	quad.position = at
	quad.hide()
	return quad


func sync(state: PawnState, live: bool) -> void:
	_live = live
	_reload = state.cooldowns.get(&"reload", 0.) if live else 0.
	_light.visible = live and state.cooldowns.get(&"stride", 0.) >= 1.
	if not live:
		_reset()


func _reset() -> void:
	_letter.stop()
	_glint = 0.
	_pulse = 0.
	_recoil = 0.
	_kick = 0.
	_burst.hide()
	_trails.hide()
	_shine.hide()
	_light.hide()


func _sound(cue: StringName, point: Vector3, db := -6.) -> void:
	if not _avatar._muted:
		Mix.one_shot(self, SFX[cue], point, db, _avatar._audio.local_player)


func react(event: GameEvent) -> void:
	match event.kind:
		&"fire":
			var data: Dictionary = event.value if event.value is Dictionary else {}
			var charged: bool = data.get("charged", false)
			_recoil = .24
			_sound(&"burst", _gun.global_position, -3.)
			if charged:
				_sound(&"pulse", _gun.global_position, -7.)
			_scatter(event.position, charged, data.get("aim", false))
		&"melee":
			_kick = .37
			_sound(&"kick", global_position + Vector3.UP)
		&"ko":
			_reset()
		&"skill":
			var point: Vector3 = event.value.point
			match event.value.phase:
				&"glint":
					_glint = Kit.FLASH_WINDUP
					_sound(&"glitter", point)
				&"flash":
					_glint = 0.
					_pulse = .26
					_sound(&"emp", point)
				&"letter":
					_letter.start(point, event.value.normal)
					_sound(&"danger", point)
				&"shower":
					_letter.shower()
					_sound(&"buffet", point)
				&"cancel":
					_reset()


func _scatter(endpoint: Vector3, charged: bool, focused: bool) -> void:
	var start := _gun.to_global(MUZZLE)
	var direction := endpoint - start
	var distance := minf(direction.length(), Kit.REACH)
	if distance < .14:
		return
	var axis := Basis.looking_at(direction, Vector3.UP if absf(direction.normalized().y) < .999 else Vector3.FORWARD)
	_trails.global_transform = Transform3D(axis, start)
	_trails.material_override = coat(Color("ffc347") if charged else Color("ff467a"), true)
	for i in 9:
		var offset := Kit.pellet_offset(i, focused)
		var ray := Vector3(offset.x,offset.y,-1.).normalized()
		var width := .013 if charged else .008
		var length := distance * (.52 + .04 * i)
		var scale_ray := Basis.looking_at(ray) * Basis.from_scale(Vector3(width,width,length))
		_trails.multimesh.set_instance_transform(i, Transform3D(scale_ray, ray*length*.5))
	_trails.show()


func animate(dt: float) -> void:
	_clock += dt
	_recoil = maxf(0., _recoil-dt)
	_kick = maxf(0., _kick-dt)
	_glint = maxf(0., _glint-dt)
	_pulse = maxf(0., _pulse-dt)
	var recoil := pow(_recoil/.24, 2.)
	var kick := sin(_kick/.37*PI)
	var reload_pose := sin(PI * clampf(_reload/Kit.RELOAD, 0., 1.))
	var bob := .012 * sin(_clock*3.7)
	var wrist := Vector3(.219, -.106+bob, -.287)
	var angle := Vector3(.04, .05, -.08)
	if _live:
		wrist += Vector3(.16*kick, .057*recoil-.067*reload_pose, .052*recoil+.18*kick)
		angle += Vector3(.38*recoil+.84*reload_pose, -.64*kick, -.66*reload_pose)
	else:
		wrist = Vector3(.385, .04+bob, -.214)
		angle = Vector3(.97+bob*2., -.36, -.09)
	_aim.scatter_grip = Transform3D(Basis.from_euler(angle),wrist)
	_burst.visible = _recoil > .144
	if _burst.visible:
		_burst.scale = Vector3.ONE * .84 * recoil
	if _recoil < .178:
		_trails.hide()
	_shine.visible = _glint > 0. or _pulse > 0.
	if _shine.visible:
		_shine.scale = Vector3.ONE * (3.2 * _pulse / .26 if _pulse > 0. else .12 + .58*(1.-_glint/Kit.FLASH_WINDUP))
		_shine.material_override.set_shader_parameter(&"power", _pulse / .26 if _pulse > 0. else .76)
