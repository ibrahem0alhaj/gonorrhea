extends RefCounted
## A parked Egyptian three-wheeler. All parts share the Souk mesh/material.
## Local -X faces the street. The middle of the passenger cabin is open.

const LETTERING := preload("res://maps/lettering/ArefRuqaa-Bold.ttf")
const Art := preload("res://maps/masonry.gd")
const Finish := Art.Finish
const RUBBER := Color("17122d")
const BODY := Color("154682")
const CANVAS := Color("231838")
const YELLOW := Color("ffa129")
const LEMON := Color("ffdf53")
const CREAM := Color("fff1c7")
const RED := Color("f35032")
const CHROME := Color("9ae3e5")
const GLASS := Color("176ca3")
const TEAL := Color("00b5ba")
const SEAT := Color("923248")
const SIDES := [-1, 1]

var art: Art


func build(batch: Art, parent: Node3D, origin: Vector3, yaw: float, solid: Callable) -> void:
	art = batch
	var start := art.vertices.size()
	_chassis()
	_cabin()
	_front()
	_roof()
	var basis := Basis(Vector3.UP, yaw)
	for i in range(start, art.vertices.size()):
		art.vertices[i] = origin + basis * art.vertices[i]
		art.normals[i] = basis * art.normals[i]

	_paint(parent, origin + basis * Vector3(1.545, 1.526, 0), yaw, "على مهلك", .00167, CREAM)
	_paint(parent, origin + basis * Vector3(1.561, .635, 0), yaw, "مصر  ١٠", .00071, RUBBER)

	# Separate shell, windscreen and seat backs. A cross-cabin shot clears
	# the low seat. No collision extends into the old parking footprint.
	for piece: Array in [
			["TukFloor", Vector3(.23, .45, 0), Vector3(2.52, .39, 1.46)],
			["TukNose", Vector3(-1.27, .36, 0), Vector3(.61, .72, .31)],
			["TukCowl", Vector3(-1.03, .9, 0), Vector3(.44, .58, 1.22)],
			["TukGlass", Vector3(-.997, 1.5, 0), Vector3(.16, .68, 1.25)],
			["TukBench", Vector3(1.05, .79, 0), Vector3(.85, .42, 1.48)],
			["TukBack", Vector3(1.32, 1.41, 0), Vector3(.35, .86, 1.43)],
			["TukSeat", Vector3(-.17, .79, 0), Vector3(.52, .3, .68)],
			["TukPartition", Vector3(.03, 1., 0), Vector3(.1, .73, 1.37)],
			["TukRoof", Vector3(.25, 1.926, 0), Vector3(2.53, .236, 1.58)]]:
		solid.call(origin + basis * piece[1], piece[2], piece[0], yaw)


func _paint(parent: Node3D, pos: Vector3, yaw: float, words: String, scale: float, ink: Color) -> void:
	var sign := Label3D.new()
	sign.font = LETTERING
	sign.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sign.font_size = 128
	sign.pixel_size = scale
	sign.modulate = ink
	sign.text_direction = TextServer.DIRECTION_RTL
	sign.language = "ar"
	sign.outline_size = 0
	sign.text = words
	sign.double_sided = false
	sign.position = pos
	sign.rotation.y = yaw + PI * .5
	parent.add_child(sign)


func _chassis() -> void:
	art.cornice(Vector3(.21, .33, 0), Vector3(2.59, .19, 1.47), .22, BODY)
	art.cornice(Vector3(.21, .515, 0), Vector3(2.56, .11, 1.46), .18, Color("41414a"))
	art.cornice(Vector3(1.041, .456, 0), Vector3(.933, .49, 1.526), .184, BODY)
	art.cornice(Vector3(1.035, .917, 0), Vector3(.955, .062, 1.54), .166, YELLOW)
	art.cornice(Vector3(1.051, .974, 0), Vector3(.92, .105, 1.5), .138, BODY)
	# Rear axle, side steps and painted wheel arches.
	_axle(Vector3(.99, .32, 0), .055, 1.36, RUBBER)
	for s: int in SIDES:
		var wheel := Vector3(.99, .32, .69 * s)
		_wheel(wheel)
		_fender(wheel, .39, 17., 164., .244, BODY)
		_fender(wheel + Vector3.BACK * s * .124, .396, 17., 164., .031, YELLOW)
		art.box(Vector3(-.15, .332, .724 * s), Vector3(1.4, .066, .253), RUBBER)
		art.box(Vector3(-.15, .333, .852 * s), Vector3(1.36, .036, .022), CHROME)
		art.box(Vector3(-.19, .505, .734 * s), Vector3(1.53, .038, .019), YELLOW)
		art.box(Vector3(-.15, .452, .738 * s), Vector3(1.32, .016, .019), RED)
		art.box(Vector3(1.36, .26, .685 * s), Vector3(.038, .33, .234), RUBBER)
		art.box(Vector3(1.38, .135, .685 * s), Vector3(.012, .027, .204), CREAM)
		for i in 3:
			var lamp := Vector3(1.513, .62 + i * .094, .526 * s)
			_lens(lamp, Vector3.RIGHT, .062, [CREAM, RED, YELLOW][i])
	art.cornice(Vector3(1.42, .336, 0), Vector3(.31, .097, 1.56), .1, CHROME)
	art.box(Vector3(1.521, .624, 0), Vector3(.045, .18, .433), RUBBER)
	art.box(Vector3(1.547, .624, 0), Vector3(.014, .134, .398), CREAM)
	art.box(Vector3(1.554, .686, 0), Vector3(.009, .025, .398), TEAL)
	for i in 4:
		art.box(Vector3(1.516, .768 + i * .039, 0), Vector3(.023, .019, .604), RUBBER)


func _axle(at: Vector3, radius: float, depth: float, color: Color) -> void:
	_disc(at - Vector3.BACK * depth * .5, Vector3.BACK, radius, radius, depth, color)


func _disc(at: Vector3, axis: Vector3, inner: float, outer: float, length: float,
		color: Color, finish := Finish.PAINT) -> void:
	var first := art.vertices.size()
	art.drum(Vector3.ZERO, inner, outer, length, color, 20, finish)
	var rotate := Basis(Quaternion(Vector3.UP, axis))
	for i in range(first, art.vertices.size()):
		art.vertices[i] = at + rotate * art.vertices[i]
		art.normals[i] = rotate * art.normals[i]


func _lens(at: Vector3, axis: Vector3, radius: float, color: Color, lit := false) -> void:
	_disc(at - axis * .017, axis, radius, radius * .92, .051, CHROME)
	_disc(at + axis * .031, axis, radius * .79, radius * .64, .028, color,
			Finish.LAMP if lit else Finish.PAINT)


func _wheel(at: Vector3) -> void:
	_axle(at, .32, .126, RUBBER)
	for s: int in SIDES:
		var axis := Vector3.BACK * s
		_disc(at + axis * .062, axis, .32, .277, .04, RUBBER)
		_disc(at + axis * .102, axis, .205, .193, .016, CREAM)
		_disc(at + axis * .117, axis, .158, .136, .008, BODY)
		_disc(at + axis * .125, axis, .071, .054, .048, CHROME)
		for i in 5:
			var spoke := Vector3.RIGHT.rotated(axis, TAU * i / 5.)
			var center := at + axis * .127
			art.beam(center + spoke * .048, center + spoke * .172, .04, CHROME, .017)


func _fender(center: Vector3, radius: float, from: float, to: float, width: float, ink: Color) -> void:
	# Join the curved segments edge-to-edge so light cannot leak between them.
	var z := Vector3.BACK * width * .5
	var a := center
	var b := center
	for i in 13:
		var angle := deg_to_rad(lerpf(from, to, i / 12.))
		var dir := Vector3.RIGHT.rotated(Vector3.BACK, angle)
		var c := center + dir * (radius + .032)
		var d := center + dir * (radius - .032)
		if i == 0:
			art.quad(c - z, c + z, d + z, d - z, ink)
		else:
			art.quad(a - z, c - z, c + z, a + z, ink)
			art.quad(b - z, b + z, d + z, d - z, ink)
			art.quad(a + z, c + z, d + z, b + z, ink)
			art.quad(a - z, b - z, d - z, c - z, ink)
		a = c
		b = d
	art.quad(a - z, b - z, b + z, a + z, ink)


func _cabin() -> void:
	# Ribbed oxblood vinyl, passenger bench, centre rail and driver's seat.
	art.cornice(Vector3(.894, .818, 0), Vector3(.543, .175, 1.317), .095, SEAT)
	art.cornice(Vector3(1.235, .951, 0), Vector3(.136, .415, 1.293), .064, SEAT)
	art.cornice(Vector3(-.19, .664, 0), Vector3(.546, .218, .718), .095, SEAT)
	art.cornice(Vector3(-.038, .863, 0), Vector3(.119, .412, .701), .055, SEAT)
	for i in range(-4, 5):
		art.box(Vector3(1.159, 1.158, i * .134), Vector3(.022, .355, .012), Color("c67346"))
	art.box(Vector3(.04, .854, 0), Vector3(.08, .55, 1.362), BODY)
	art.box(Vector3(.036, 1.34, 0), Vector3(.058, .048, 1.411), CHROME)
	art.cornice(Vector3(1.365, 1.02, 0), Vector3(.27, .866, 1.494), .123, CANVAS)
	art.box(Vector3(1.505, 1.494, 0), Vector3(.029, .517, 1.114), RUBBER)
	art.box(Vector3(1.524, 1.494, 0), Vector3(.012, .435, 1.028), GLASS)
	# Egyptian tricolour across the rear panel and side piping.
	for i in 3:
		art.box(Vector3(1.51, 1.187 - .046 * i, 0), Vector3(.025, .045, 1.24), [RED, CREAM, RUBBER][i])
	art.box(Vector3(1.532, 1.139, 0), Vector3(.021, .078, .078), YELLOW, Finish.PAINT,
			Basis(Vector3.RIGHT, PI * .25))
	for s: int in SIDES:
		art.beam(Vector3(.04, .578, .694 * s), Vector3(.04, 1.914, .694 * s), .061, CHROME)
		art.beam(Vector3(1.292, 1.032, .71 * s), Vector3(.96, 1.851, .71 * s), .076, CANVAS)
		art.box(Vector3(1.306, 1.406, .732 * s), Vector3(.185, .897, .056), CANVAS)
		art.box(Vector3(.985, 1.075, .701 * s), Vector3(.638, .056, .048), CHROME)
		art.box(Vector3(.68, .988, .701 * s), Vector3(.045, .214, .045), CHROME)
		art.box(Vector3(.692, 1.418, .72 * s), Vector3(.043, .86, .051), BODY)
		art.box(Vector3(.858, 1.498, .753 * s), Vector3(.329, .469, .042), CANVAS)
		art.box(Vector3(.858, 1.514, .778 * s), Vector3(.262, .347, .02), GLASS)
		art.box(Vector3(.859, 1.311, .777 * s), Vector3(.319, .037, .017), YELLOW)
		art.beam(Vector3(-.804, 1.14, .69 * s), Vector3(-.722, 1.92, .69 * s), .06, BODY)
		art.beam(Vector3(-.762, 1.146, .65 * s), Vector3(-.421, 1.075, .65 * s), .045, CHROME)
		art.beam(Vector3(-.421, 1.075, .65 * s), Vector3(-.488, .658, .65 * s), .044, CHROME)


func _front() -> void:
	var front := Vector3(-1.29, .32, 0)
	_wheel(front)
	_fender(front, .387, 29., 161., .318, YELLOW)
	_fender(front, .396, 46., 148., .066, BODY)
	art.cornice(Vector3(-1.018, .558, 0), Vector3(.433, .459, 1.325), .199, BODY)
	art.cornice(Vector3(-1.018, .958, 0), Vector3(.448, .233, 1.369), .217, YELLOW)
	art.cornice(Vector3(-1.018, .924, 0), Vector3(.444, .038, 1.365), .201, CHROME)
	art.cornice(Vector3(-1.018, 1.146, 0), Vector3(.461, .064, 1.378), .221, BODY)
	# One big round headlight and two amber indicators.
	_lens(Vector3(-1.285, .967, 0), Vector3.LEFT, .177, Color("f4d999"), true)
	_disc(Vector3(-1.215, .967, 0), Vector3.LEFT, .188, .175, .067, RUBBER)
	for s: int in SIDES:
		var fork := front + Vector3.BACK * .156 * s
		art.beam(fork, Vector3(-1.135, .813, .157 * s), .062, CHROME)
		_lens(Vector3(-1.239, 1.028, .425 * s), Vector3.LEFT, .076, Color("db652b"))
		for i in 3:
			art.box(Vector3(-1.236, .726 + .06*i, .361 * s), Vector3(.025, .02, .258), CHROME)
	# Three raked panes with narrow corner posts.
	var slope := Vector3(.149, .593, 0)
	var sill := PackedVector3Array([Vector3(-1.047, 1.18, -.651), Vector3(-1.198, 1.18, -.407),
			Vector3(-1.198, 1.18, .407), Vector3(-1.047, 1.18, .651)])
	for i in 3:
		var a := sill[i]
		var b := sill[i + 1]
		var tone := GLASS if i == 1 else Color("4b6c73")
		art.quad(a, b, b + slope, a + slope, tone)
		if i == 1:
			# A soft sky reflection along the glass, clear of the wiper.
			var top := a + slope + Vector3.LEFT * .002
			var across := Vector3.BACK * .813
			art.quad(top, top - slope * .37, top + across - slope * .18, top + across, Color("40616b"))
		art.quad(a, a + slope, b + slope, b, tone)
		art.beam(a, b, .072, YELLOW)
		art.beam(a + slope, b + slope, .092, YELLOW)
		art.beam(a, a + slope, .058, YELLOW if i == 0 else RUBBER)
		if i == 2:
			art.beam(b, b + slope, .058, YELLOW)
	art.beam(Vector3(-1.226, 1.186, .257), Vector3(-1.2, 1.317, -.035), .019, RUBBER)
	art.beam(Vector3(-1.211, 1.297, -.301), Vector3(-1.192, 1.355, .218), .029, RUBBER)
	# Handlebar, stalk mirrors, blue glass beads and hanging fringe.
	art.beam(Vector3(-.901, .67, 0), Vector3(-.719, 1.205, 0), .069, BODY)
	_axle(Vector3(-.716, 1.193, 0), .023, .633, CHROME)
	for s: int in SIDES:
		_axle(Vector3(-.716, 1.193, .304 * s), .038, .163, RUBBER)
		var stem := Vector3(-1.001, 1.348, .651 * s)
		var mirror := Vector3(-1.113, 1.566, .859 * s)
		art.beam(stem, mirror + Vector3.RIGHT * .031, .024, CHROME)
		_disc(mirror, Vector3.RIGHT, .114, .108, .057, BODY)
		_disc(mirror + Vector3.RIGHT * .054, Vector3.RIGHT, .098, .09, .014, CHROME)
		var bead := mirror + Vector3.DOWN * .105
		art.drum(bead - Vector3.UP * .166, .011, .011, .171, CREAM, 6)
		for i in 4:
			art.drum(bead - Vector3.UP * (.041 * i + .042), .027, .023, .034, [RED, CREAM, TEAL, YELLOW][i], 8)
		art.drum(bead - Vector3.UP * .276, .045, .018, .119, RED, 9)


func _roof() -> void:
	# Rolled canvas on a bowed frame with a yellow rain lip and brass studs.
	art.cornice(Vector3(.219, 1.762, 0), Vector3(2.656, .099, 1.61), .246, BODY)
	art.cornice(Vector3(.221, 1.831, 0), Vector3(2.675, .055, 1.63), .246, YELLOW)
	art.cornice(Vector3(.22, 1.875, 0), Vector3(2.641, .124, 1.6), .267, CANVAS)
	art.cornice(Vector3(.23, 1.977, 0), Vector3(2.471, .069, 1.45), .308, CANVAS)
	for s: int in SIDES:
		for i in 11:
			var p := Vector3(-.812 + .201 * i, 1.783, .794 * s)
			art.box(p, Vector3(.043, .044, .04), LEMON)
			if i < 5:
				art.drum(p - Vector3.UP * .114, .037, .019, .103, [RED, TEAL, YELLOW][i % 3], 8)
	for i in range(-4, 5):
		art.box(Vector3(-1.104, 1.935, i * .112), Vector3(.021, .062, .062),
				[CREAM, TEAL, RED][posmod(i, 3)], Finish.PAINT, Basis(Vector3.RIGHT, PI * .25))
