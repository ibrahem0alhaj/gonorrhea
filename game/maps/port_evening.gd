extends Node3D
## Per-arena light rig. No global material edits or changes to collision.
const Mason := preload("res://maps/masonry.gd")
const NIGHT_SKY := preload("res://maps/night_sky.gdshader")
const VAPOR := preload("res://maps/breeze.tres")
const FILAMENT := [Color("ffb956"),Color("ffd791"),Color("ff9662"),Color("ffc863")]
var _world: WorldEnvironment
var _day: Environment
var _night: Environment
var _sun: DirectionalLight3D
var _angle: Vector3
var _color: Color
var _energy: float
var _water: ShaderMaterial
var _dust: MultiMeshInstance3D
var _stone: Array[MeshInstance3D] = []


func prepare(scenery: Node3D, lamps: PackedVector3Array, stone: Material) -> void:
	var level := scenery.get_parent().get_parent()
	_world = level.get_node_or_null("WorldEnvironment")
	_sun = level.get_node_or_null("DirectionalLight3D")
	_dust = scenery.get_node_or_null("SunlitDust")
	_water = scenery.get_node("Marina").water
	if _world:
		_day = _world.environment
		_night = _make_environment()
	if _sun:
		_angle = _sun.rotation
		_color = _sun.light_color
		_energy = _sun.light_energy
	if DisplayServer.get_name() == "headless":
		return
	for pos in lamps:
		var stall := pos.y < 2.25
		_pool(pos, 4.65 if stall else 6.7, 1.55 if stall else 2.32 if pos.x < -40 else 3.12)
	_strings(stone)
	for piece in scenery.find_children("*", "MeshInstance3D", true, false):
		if piece.material_override == stone:
			_stone.append(piece)


func switch(on: bool) -> void:
	visible = on
	if _world:
		_world.environment = _night if on else _day
	if _sun:
		_sun.rotation = Vector3(deg_to_rad(-32.),deg_to_rad(16.),0.) if on else _angle
		_sun.light_color = Color("#8fbaff") if on else _color
		_sun.light_energy = .42 if on else _energy
	if _dust:
		_dust.visible = not on
	if _water.shader:
		_water.set_shader_parameter("night", on)
	for piece in _stone:
		piece.set_instance_shader_parameter("night", 1. if on else 0.)


func _make_environment() -> Environment:
	var env := _day.duplicate() as Environment
	var skymat := ShaderMaterial.new()
	skymat.shader = NIGHT_SKY
	skymat.set_shader_parameter("vapor", VAPOR)
	env.sky = Sky.new()
	env.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	env.sky.sky_material = skymat
	env.ambient_light_color = Color("#778eed")
	env.ambient_light_energy = .41
	env.tonemap_exposure = 1.03
	env.fog_light_color = Color("#56548c")
	env.fog_density = .0022
	env.volumetric_fog_density = .0063
	env.volumetric_fog_emission = Color("8ca6c5")
	env.volumetric_fog_emission_energy = .18
	env.volumetric_fog_sky_affect = .12
	env.glow_enabled = true
	env.glow_intensity = .68
	env.glow_strength = 1.03
	env.glow_hdr_threshold = .92
	env.glow_bloom = .05
	return env


func _pool(pos: Vector3, radius: float, energy: float, color := Color("ffb45d")) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = pos
	lamp.omni_range = radius
	lamp.omni_attenuation = 1.27
	lamp.light_energy = energy
	lamp.light_color = color
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 40.
	lamp.distance_fade_length = 18.
	add_child(lamp)


func _strings(stone: Material) -> void:
	# Bring electricity from the stall roofs to the eaves on both lanes.
	var art := preload("res://maps/street_life.gd").new()
	# Hang small brass lamps over the dry dock on the four existing pier posts.
	for x in [-19,-9,9,19]:
		var bracket := Vector3(x,-.31,29.78)
		art.beam(bracket,bracket + Vector3.FORWARD * .66,.072,art.WOOD)
		art.lantern(bracket + Vector3.FORWARD * .6,.21,false)
		_pool(bracket + Vector3(0,-.73,-.94),5.71,2.69)
	_pool(Vector3(0,17.79,35),7.5,6.2,Color("ffcc72"))
	var northwest := Vector3(-20,5.39,-6.69)
	var northeast := Vector3(20.14,7.27,-6.33)
	var southwest := Vector3(-19.01,4.32,5.99)
	var southeast := Vector3(19.01,4.91,4.7)
	for s: int in [-1,1]:
		var stall := Vector3(-8.87,2.86,.12) if s < 0 else Vector3(9.55,2.86,-.75)
		var mast := stall + Vector3.UP * (3.04 if s < 0 else 3.63)
		art.beam(stall, mast, .107, Color("5d3f3d"))
		art.drum(mast, .107, .065, .14, Color("edb250"), 8)
		_string(art, mast, northwest if s < 0 else northeast, .93)
		_string(art, mast, southwest if s < 0 else southeast, .81)
		_string(art, Vector3(s * 38.99,6.16,2.52), Vector3(s * 30.32,6.59,2.53), .91)
		var post := Vector3(19*s,5.59,38)
		_string(art, Vector3(0,8.99,35), post, 1.22, true)
		_pool(Vector3(19*s,3.14,38), 7.1, 4.24)
	_string(art,Vector3(-8.87,5.9,.12),Vector3(9.55,6.49,-.75),1.35)
	_string(art,northwest,southwest,.74)
	_string(art,Vector3(21.5,7.2,-6),Vector3(20,5.2,4.5),1.22,true)
	_string(art,Vector3(39,6.8,-6),Vector3(22,6.8,-6),1.22,true)
	_string(art,Vector3(14,10.4,-27),Vector3(0,12.7,-34),1.22,true)
	art.bake(self, "MarketLights", stone)


func _string(art: Mason, a: Vector3, b: Vector3, sag: float, pennants := false) -> void:
	# The existing pennant cables have a lamp at each knot. All new
	# catenaries are built into this same draw call.
	var count := ceili(a.distance_to(b) / (1.1 if pennants else .94))
	var last := a
	for i in range(1, count + 1):
		var t := float(i) / count
		var p := a.lerp(b,t) - Vector3.UP * sin(t * PI) * sag
		if not pennants:
			art.beam(last, p, .028, Color("362433"))
		last = p
		if i == count:
			break
		var tint: Color = FILAMENT[i % FILAMENT.size()]
		var drop := .19 if i % 3 else .32
		var tip := p - Vector3.UP * drop
		art.beam(p, tip, .022, Color("241d2b"))
		art.drum(tip,.068,.043,.082,Color("44333b"),7)
		art.drum(tip - Vector3.UP * .103,.099,.057,.104,tint,8,Mason.Finish.BULB)
		art.drum(tip - Vector3.UP * .182,.034,.099,.08,tint,8,Mason.Finish.BULB)
		if i == count / 2:
			_pool(tip - Vector3.UP * (1.91 if pennants else .41), 8.4, 3.48, Color("ffbd7a"))
