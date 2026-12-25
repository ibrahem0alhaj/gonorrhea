extends Node3D
## Jeddah • Al Hamra. A fictional medical college with an open, two-level
## atrium. Both times of day share every collider, spawn and objective.

const Concourse := preload("res://maps/college/concourse.gd")
const Wings := preload("res://maps/college/wings.gd")
const DAY := preload("res://maps/daylight.tres")
const NIGHT := preload("res://maps/night_sky.gdshader")
const VAPOR := preload("res://maps/breeze.tres")
const Reflection := preload("res://maps/planar_reflection.gd")
const ContactShadow := preload("res://maps/contact_shadow.gd")
const SIDES := [-1, 1]

var night := false
var _finish := ShaderMaterial.new()
var _floor: ShaderMaterial
var _world: WorldEnvironment
var _sun: DirectionalLight3D
var _outside: Environment
var _sun_angle: Vector3
var _sun_color: Color
var _sun_energy: float
var _day: Environment
var _night: Environment


func _ready() -> void:
	add_to_group(&"terrazzo_arena")
	$Hotspot/ObjectiveLabel.font = Concourse.ARABIC
	_finish.shader = preload("res://maps/college/interior.gdshader")
	_finish.set_shader_parameter("oak", preload("res://maps/college/materials/oak_veneer_01.jpg"))
	_finish.set_shader_parameter("terrazzo", preload("res://maps/college/materials/terrazzo_tiles.jpg"))
	_finish.set_shader_parameter("grain", VAPOR)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.albedo_color = Color("6fc4d33d")
	glass.roughness = .16
	glass.metallic = .22
	glass.rim_enabled = true
	glass.rim = .28
	glass.rim_tint = .44
	Concourse.new(self, _finish, glass).build()
	Wings.new(self, _finish, glass).build()
	var floor_mesh: MeshInstance3D = $Scenery/Terrazzo
	_floor = _finish.duplicate()
	floor_mesh.material_override = _floor
	Reflection.attach(floor_mesh, _floor, 0., false)
	for mesh: MeshInstance3D in [floor_mesh, $Scenery/NorthGallery, $Scenery/SouthGallery]:
		mesh.layers |= ContactShadow.GROUND
	_starts()
	_lighting()


func _starts() -> void:
	for s: int in SIDES:
		var bank: Node3D = $Spawns/Team0 if s < 0 else $Spawns/Team1
		for z: float in [-6., 6., -3., 3., 0.]:
			var north := z < 0. or (z == 0. and s < 0)
			# Look past the corner of the lift shaft toward the open lane.
			_marker(bank, Vector3(32 * s, 0, z), Vector3(26 * s, 0, -10.5 if north else 10.5))
	# Opposite members of each pair start far apart in a short-handed game.
	for at: Vector3 in [Vector3(-17,0,-1), Vector3(17,0,1),
			Vector3(-32.5,0,16.4), Vector3(32.5,0,-16.4),
			Vector3(-12.92,0,-14.84), Vector3(12.92,0,14.84),
			Vector3(-32.1,0,-4.48), Vector3(32.1,0,4.48),
			Vector3(-32.5,0,-16.4), Vector3(32.5,0,16.4),
			Vector3(12.92,0,-14.84), Vector3(-12.92,0,14.84)]:
		var target_x := 27.6 if absf(at.x)>25. else 15.
		var look := Vector3(signf(at.x)*target_x, 0, signf(at.z)*9.)
		# Face the inner starts through the doors, clear of the worktops.
		if absf(at.x) < 15.:
			look = Vector3(signf(at.x)*7.65, 0, signf(at.z)*12.25)
		_marker($Spawns/FFA, at, look)


func _marker(bank: Node3D, at: Vector3, toward: Vector3) -> void:
	var marker := Marker3D.new()
	marker.name = "Start%d" % (bank.get_child_count() + 1)
	bank.add_child(marker)
	marker.position = at
	marker.look_at(toward)


func _lighting() -> void:
	_world = get_parent().get_node_or_null("WorldEnvironment")
	_sun = get_parent().get_node_or_null("DirectionalLight3D")
	if _world:
		_outside = _world.environment
	if _sun:
		_sun_angle = _sun.rotation
		_sun_color = _sun.light_color
		_sun_energy = _sun.light_energy
	_day = DAY.duplicate()
	_day.tonemap_exposure = .89
	_day.ambient_light_color = Color("e6edff")
	_day.ambient_light_energy = .55
	_day.fog_light_color = Color("eefaff")
	_day.fog_density = .0009
	_day.volumetric_fog_length = 46.
	_day.volumetric_fog_density = .0039
	_day.volumetric_fog_albedo = Color("edf8ff")
	_day.volumetric_fog_emission = Color("cfebff")
	_day.volumetric_fog_emission_energy = .20
	_day.volumetric_fog_sky_affect = .1
	_day.ssao_radius = 1.42
	_day.ssao_detail = .87
	_day.ssao_intensity = 3.55
	_day.ssao_light_affect = .68
	_day.glow_enabled = true
	_day.glow_hdr_threshold = 1.14
	_day.glow_intensity = .36
	_night = _day.duplicate()
	var sky := ShaderMaterial.new()
	sky.shader = NIGHT
	sky.set_shader_parameter("vapor", VAPOR)
	_night.sky = Sky.new()
	_night.sky.sky_material = sky
	_night.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	_night.ambient_light_color = Color("7395ec")
	_night.ambient_light_energy = .36
	_night.fog_density = .0015
	_night.volumetric_fog_density = .0124
	_night.volumetric_fog_emission_energy = .13
	_night.glow_intensity = .69
	_night.glow_hdr_threshold = .88
	_night.glow_bloom = .054
	_apply_light()


func set_night(value: bool) -> void:
	if night != value:
		night = value
		_apply_light()


func _apply_light() -> void:
	_finish.set_shader_parameter("night", night)
	_floor.set_shader_parameter("night", night)
	if _world:
		_world.environment = _night if night else _day
	if _sun:
		_sun.rotation_degrees = Vector3(-58, -24, 0) if night else Vector3(-64, 32, 0)
		_sun.light_color = Color("8fb4ff") if night else Color("fff0d7")
		_sun.light_energy = .36 if night else 1.04


func _exit_tree() -> void:
	if is_instance_valid(_world):
		_world.environment = _outside
	if is_instance_valid(_sun):
		_sun.rotation = _sun_angle
		_sun.light_color = _sun_color
		_sun.light_energy = _sun_energy
