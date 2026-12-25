extends Node3D
## Beyond the collision perimeter. The jetty is fixed. Every boat moves as
## one rigid hull, with the splash line and draft below the moving surface.

const Art := preload("res://maps/street_life.gd")
const Finish := Art.Finish
const STONE := preload("res://maps/port_material.tres")
const LEVEL := -2.46
const Reflection := preload("res://maps/planar_reflection.gd")
const PlayCamera := preload("res://core/play_camera.gd")
const Mix := preload("res://fx/game_mix.gd")
const MOORINGS := [
	Vector4(-58, 72, -.64, .93), Vector4(-21, 57, .33, .76),
	Vector4(11, 72, -.72, 1.14), Vector4(38, 58, .66, .81),
	Vector4(65, 81, -.32, 1.25), Vector4(0, 105, 0, 1.04)
]

var hulls: Array[MeshInstance3D] = []
var water := ShaderMaterial.new()
var clock := 0.
var _wash: AudioStreamPlayer3D
var fleet := PackedVector4Array(MOORINGS)


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_wash = AudioStreamPlayer3D.new()
	_wash.stream = preload("res://audio/quay.wav")
	_wash.bus = &"Effects"
	Mix.position_voice(_wash, 27., false)
	_wash.panning_strength = .55
	_wash.volume_db = -19.
	add_child(_wash)
	var sea := MeshInstance3D.new()
	sea.name = "Tide"
	var surface := PlaneMesh.new()
	surface.size = Vector2(860, 500)
	surface.subdivide_width = 275
	surface.subdivide_depth = 174
	water.shader = preload("res://maps/sea.gdshader")
	water.set_shader_parameter("swell", preload("res://maps/breeze.tres"))
	water.set_shader_parameter("sea_level", LEVEL)
	surface.material = water
	sea.mesh = surface
	sea.extra_cull_margin = 1
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.position = Vector3(0, LEVEL, 289.8)
	add_child(sea)

	var builder := Art.new()
	_pier(builder, Vector3(-31, LEVEL, 40), -1)
	_pier(builder, Vector3(26, LEVEL, 40), 1)
	_islet(builder, Vector3(76, LEVEL, 125), 1.16)
	_islet(builder, Vector3(-69, LEVEL, 141), .92)
	builder.bake(self, "Moorings", STONE)
	$Moorings.layers |= Reflection.MARINA
	for i in MOORINGS.size():
		_dhow(builder, [Art.TEAL, Art.RED, Art.JADE, Art.SAFFRON, Art.RED, Art.COBALT][i], i % 2 == 0)
		builder.bake(self, "Dhow%d" % i, STONE)
		hulls.append(get_child(-1) as MeshInstance3D)
		hulls[-1].layers |= Reflection.MARINA
		hulls[-1].scale = Vector3.ONE * MOORINGS[i].w
	Reflection.attach(sea, water, LEVEL, true)
	_process(0.)


func _shoreline() -> void:
	# The nearest point on the water's edge follows the listener along the quay.
	# No global ambience in the menus or across the dry side of the map.
	var camera := get_viewport().get_camera_3d() as PlayCamera
	if not camera:
		if _wash.playing:
			_wash.stop()
		return
	var ear := camera.listener.global_position
	_wash.global_position = Vector3(ear.x, LEVEL, 40.)
	if not _wash.playing:
		_wash.play(fposmod(clock, _wash.stream.get_length()))


func _process(delta: float) -> void:
	clock += delta
	_shoreline()
	for i in hulls.size():
		var anchor: Vector4 = MOORINGS[i]
		var pos := Vector2(anchor.x, anchor.y)
		var heading := anchor.z + sin(clock * .33 + i) * .042
		if i == hulls.size() - 1:
			# Keep the entire 16 m hull in the channel between the headlands.
			var phase := clock * .034 - .55
			var course := Vector2(54., 11.)
			pos += course * Vector2(sin(phase), cos(phase))
			heading = atan2(course.y * sin(phase), course.x * cos(phase))
		fleet[i] = Vector4(pos.x, pos.y, heading, anchor.w)
		var bob := clock * 1.14 + i * 2.7
		var tide := .09 * sin(pos.dot(Vector2(.29, .67)) + clock * 1.21) + .055 * sin(bob)
		hulls[i].position = Vector3(pos.x, LEVEL + tide, pos.y)
		hulls[i].rotation = Vector3(.037 * sin(bob + .8), heading, .019 * sin(bob * .73))
	water.set_shader_parameter("fleet", fleet)
	water.set_shader_parameter("tide_time", clock)


func _pier(b: Art, p: Vector3, s: int) -> void:
	var deck := p + Vector3.UP * .91
	for i in 24:
		b.box(deck + Vector3(0, 0, .26 + .54 * i), Vector3(3.72, .23, .513),
			Art.PLANK if i % 3 else Art.WOOD, Finish.TIMBER)
	for z in range(1, 14, 3):
		for side: int in [-1, 1]:
			var post := p + Vector3(1.88 * side, -.54, z)
			b.drum(post, .225, .186, 2.13, Art.WOOD, 8, Finish.TIMBER)
			b.drum(post + Vector3.UP * 1.82, .222, .222, .19, Art.LINEN, 8)
	b.barrels(deck + Vector3(.43 * s, .12, 5.85), 4)
	b.box(deck + Vector3(.39 * s, .865, 10.95), Vector3(1.47, 1.5, 1.47), Art.WOOD, Finish.TIMBER)
	b.crate(deck + Vector3(.39 * s, .115, 10.95), Vector3(1.54, 1.58, 1.54))


func _islet(b: Art, p: Vector3, scale_factor: float) -> void:
	for j in 7:
		var at := p + Vector3(4.3 * (j - 3), -.97, 3.1 * cos(j * 1.72)) * scale_factor
		var r := 5.9 * scale_factor
		var h := (2.12 + sin(j * 2.2) * 1.16) * scale_factor
		b.drum(at, r, r * .56, h, Art.STONE if j % 2 else Art.PAVERS, 8)
		if j in [1, 3, 4, 5]:
			b.palm(at + Vector3.UP * h, scale_factor * (6.9 + j * .62))
		b.leaves(at + Vector3.UP * h, 2.6 * scale_factor)


func _dhow(b: Art, trim: Color, cabin: bool) -> void:
	# Taper from a deep keel to upswept bow and stern. Keep the decks clear
	# of the outer strakes so they never fight at grazing view angles.
	var bands := [Vector3(-.85,.55,.02), Vector3(.2,1.44,.05), Vector3(1.18,1.89,.2),
		Vector3(1.41,2.01,.22), Vector3(1.73,2.1,.24)]
	for side: int in [-1, 1]:
		for j in 4:
			var a: Vector3 = bands[j]
			var edge: Vector3 = bands[j + 1]
			var color: Color = [Art.INK, Art.WOOD, Art.CREAM, trim][j]
			for i in 12:
				var u := i / 6. - 1.
				var v := (i + 1) / 6. - 1.
				var l := _hull_point(a, u, side)
				var r := _hull_point(a, v, side)
				var t := _hull_point(edge, v, side)
				var q := _hull_point(edge, u, side)
				b.quad(l, r, t, q, color, Finish.TIMBER)
				b.quad(l, q, t, r, color, Finish.TIMBER)
				if j == 3:
					b.tri(Vector3(0,1.68,0), q, t, Art.PLANK, Finish.TIMBER)
					b.tri(Vector3(0,1.68,0), t, q, Art.PLANK, Finish.TIMBER)
					b.beam(q, t, .115, Art.INK)
	if cabin:
		b.cornice(Vector3(-3.42,1.7,0), Vector3(3.1,1.69,2.85), .16, Art.PAVERS, Finish.TIMBER)
		b.cornice(Vector3(-3.42,3.36,0), Vector3(3.52,.21,3.32), .18, trim)
		for s: int in [-1,1]:
			for i in 3:
				b.box(Vector3(-4.32 + i * .9, 2.83, 1.43 * s), Vector3(.68,.58,.086), Art.INK, Finish.WINDOW)
	else:
		b.barrels(Vector3(-3.7,1.77,0), 4)
	var head := Vector3(.27, 15.32, 0)
	b.beam(Vector3(.27,1.62,0), head, .195, Art.WOOD)
	b.beam(head, Vector3(7.69,2.56,0), .056, Art.INK)
	b.beam(head, Vector3(-7.46,2.13,0), .054, Art.INK)
	_sail(b, Vector3(2.83,15.1,0), Vector3(-7.4,4.12,0), Vector3(4.72,3.11,0), trim)
	_sail(b, Vector3(3.22,11.1,.13), Vector3(5.3,3.03,.13), Vector3(7.83,2.82,.13), trim)
	b.tri(head, head + Vector3(-3,-.51,0), head - Vector3.UP * 1.14, trim, Finish.CLOTH)
	b.tri(head, head - Vector3.UP * 1.14, head + Vector3(-3,-.51,0), trim, Finish.CLOTH)


func _hull_point(rib: Vector3, u: float, s: int) -> Vector3:
	return Vector3(u * (6.45 + rib.y * .86), rib.x + u * u * (.35 + rib.z * (1. + u)),
		rib.y * s * (1. - pow(absf(u), 2.55)))


func _sail(b: Art, a: Vector3, left: Vector3, right: Vector3, trim: Color) -> void:
	b.beam(a, left, .106, Art.PLANK)
	for i in 12:
		var u := i / 12.
		var v := (i + 1) / 12.
		var color := trim if i == 10 else Art.CREAM if i % 3 else Art.LINEN
		for j in 6:
			var p := _cloth(a, left, right, u, j / 6.)
			var q := _cloth(a, left, right, v, j / 6.)
			var r := _cloth(a, left, right, v, (j + 1) / 6.)
			var t := _cloth(a, left, right, u, (j + 1) / 6.)
			b.quad(p, q, r, t, color)
			b.quad(p, t, r, q, color)


func _cloth(a: Vector3, left: Vector3, right: Vector3, height: float, width: float) -> Vector3:
	var p := a.lerp(left.lerp(right, width), height)
	return p + Vector3.FORWARD * sin(PI * width) * sin(height * 2.45) * 1.13
