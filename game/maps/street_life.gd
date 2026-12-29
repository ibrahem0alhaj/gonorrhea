extends "res://maps/port_art.gd"
## Human-scale set dressing. All variation is local and seeded so that
## building the street never consumes a gameplay random number.

const JADE := Color("169a81")
const CLAY := Color("e1653c")
const COBALT := Color("4048bc")
const ROSE := Color("d62952")
const LIME := Color("b8d83e")
const LINEN := Color("ffc980")

var rng := RandomNumberGenerator.new()
var lamps := PackedVector3Array()
var _hooks: Dictionary[int, Vector3] = {}


func _init() -> void:
	rng.seed = 91274


func bake(parent: Node3D, title: String, material: Material) -> MeshInstance3D:
	for location in _hooks.values():
		lamps.append(location)
	_hooks.clear()
	var piece := super.bake(parent, title, material)
	piece.extra_cull_margin = .1 # Maximum wind displacement of fabric and fronds.
	return piece


func turn(start: int, pivot: Vector3, yaw: float) -> void:
	var basis := Basis(Vector3.UP, yaw)
	for hook in _hooks:
		if hook >= start:
			_hooks[hook] = pivot + basis * (_hooks[hook] - pivot)
	transform_tail(start, Transform3D(basis, pivot), pivot)


func rug(at: Vector3, width: float, length: float, color: Color, angle := 0.0) -> void:
	var first := vertices.size()
	box(at, Vector3(width, .017, length), color)
	for s: int in [-1, 1]:
		for edge: float in [.11, .24]:
			box(at + Vector3((width * .5 - edge) * s, .014, 0), Vector3(.055, .01, length - .16), LINEN)
			box(at + Vector3(0, .014, (length * .5 - edge) * s), Vector3(width - .16, .012, .062), LINEN)
		for i in 15:
			box(at + Vector3((i - 7) * width / 16, 0, s * (length * .5 + .06)), Vector3(.052, .029, .17), LINEN)
	for i in 3:
		var center := at + Vector3(0, .017, (i - 1) * (length - .65) / 3)
		var size := minf(width * .42, (length - .55) * .21)
		for j in 3:
			var v := size * (1 - j * .34)
			box(center + Vector3.UP * j * .006, Vector3(v, .009, v), [SAFFRON, INK, LINEN][j],
				Finish.PAINT, Basis(Vector3.UP, PI * .25))
	turn(first, at, angle)


func jar(at: Vector3, h: float, color: Color) -> void:
	drum(at, h * .22, h * .39, h * .54, color, 9)
	drum(at + Vector3.UP * h * .54, h * .39, h * .17, h * .28, color, 9)
	drum(at + Vector3.UP * h * .55, h * .4, h * .35, h * .064, LINEN, 9)
	drum(at + Vector3.UP * h * .82, h * .17, h * .2, h * .15, color, 9)
	drum(at + Vector3.UP * h * .97, h * .22, h * .22, h * .034, color.lightened(.14), 9)
	drum(at + Vector3.UP * h * 1.005, h * .16, h * .16, .004, WOOD, 9)
	for s: int in [-1, 1]:
		var ear := at + Vector3(s * .44, .76, 0) * h
		beam(at + Vector3(s * .17, .87, 0) * h, ear, h * .054, color)
		beam(ear, at + Vector3(s * .36, .5, 0) * h, h * .054, color)


func leaves(at: Vector3, size: float, count := 14) -> void:
	for i in count:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var edge := d.cross(Vector3.UP) * size * rng.randf_range(.06, .16)
		var joint := at + (Vector3.UP * .52 + d * rng.randf_range(.13, .52)) * size
		var tip := joint + (Vector3.UP * rng.randf_range(-.23, .53) + d * .44) * size
		var green: Color = [JADE, Color("47bc68"), LIME, Color("066b78")][i % 4]
		for side: Vector3 in [edge, -edge]:
			var mid := joint + side - Vector3.UP * .09 * size
			var leaf := green if side == edge else green.lerp(INDIGO, .31)
			quad(at, mid, tip, joint, leaf)
			quad(joint, tip, mid, at, leaf.darkened(.14))


func lantern(at: Vector3, length: float, outside := true) -> void:
	var hook := at - Vector3.UP * length
	if outside:
		_hooks[vertices.size()] = hook - Vector3.UP * .37
	beam(at, hook, .028, WOOD)
	drum(hook - Vector3.UP * .18, .23, .044, .18, INK, 6)
	drum(hook - Vector3.UP * .55, .21, .21, .37, Color("ffbe45"), 6, Finish.LAMP)
	drum(hook - Vector3.UP * .67, .065, .246, .118, INK, 6)
	for i in 6:
		var edge := hook + Vector3.RIGHT.rotated(Vector3.UP, i * PI / 3) * .205
		beam(edge - Vector3.UP * .165, edge - Vector3.UP * .565, .036, WOOD)


func _fruit(tray: Vector3, color: Color) -> void:
	box(tray, Vector3(1.34, .18, .78), PLANK, Finish.TIMBER)
	for s: int in [-1, 1]:
		box(tray + Vector3(0, .099, s * .4), Vector3(1.4, .14, .064), WOOD)
		box(tray + Vector3(s * .67, .099, 0), Vector3(.064, .14, .85), WOOD)
	for j in 4:
		for i in (5 if j < 3 else 3):
			var center := tray + Vector3((i - (2 if j < 3 else 1)) * .24, .11 if j < 3 else .285, ((j % 3) - 1) * .225 if j < 3 else .095)
			var tint := color.lightened(rng.randf_range(0, .2))
			drum(center, .085, .121, .064, tint, 6)
			drum(center + Vector3.UP * .064, .121, .071, .105, tint, 6)
			if i % 2:
				beam(center + Vector3.UP * .175, center + Vector3(.08, .21, .033), .043, JADE)


func stall(at: Vector3, yaw: float, fruit: bool) -> void:
	var start := vertices.size()
	var tint := JADE if fruit else ROSE
	var trim := SAFFRON if fruit else COBALT
	box(at + Vector3.UP * 1.4, Vector3(5.2, 2.8, 2.8), PLANK if fruit else CLAY, Finish.TIMBER if fruit else Finish.STUCCO)
	box(at + Vector3.UP * 2.8, Vector3(5.58, .24, 3.18), WOOD)
	box(at + Vector3.UP * .45, Vector3(5.28, .9, 2.88), tint, Finish.TILE)
	for s: int in [-1, 1]:
		var p := at + Vector3(0, 0, 1.4 * s)
		var frame := Basis(Vector3.UP, 0.0 if s > 0 else PI)
		box(p + Vector3.UP * 1.78, Vector3(4.76, 1.98, .11), INK)
		for i in 2:
			var ledge := p + Vector3(0, 1.51 + i * .51, s * .14)
			box(ledge, Vector3(4.67, .074, .35), PLANK)
			for j in 9:
				var h := rng.randf_range(.24, .44)
				var color: Color = [CREAM, RED, JADE, SAFFRON, CLAY][rng.randi_range(0, 4)]
				var pot := ledge + Vector3((j - 4) * .51, .038, s * .073)
				drum(pot, .135, .18, h * .81, color, 8)
				drum(pot + Vector3.UP * h * .81, .18, .108, h * .19, LINEN, 8)
		box(p + Vector3(0, .47, s * .43), Vector3(4.92, .94, .92), tint, Finish.TIMBER)
		box(p + Vector3(0, .96, s * .47), Vector3(5, .1, .98), PLANK)
		_counter_art(p + frame * Vector3(0, .49, .9), frame, fruit)
		if fruit:
			for j in 3:
				_fruit(p + Vector3((j - 1) * 1.54, 1.08, s * .53), [Color("ff8d12"), LIME, Color("dc3527")][j])
		else:
			for j in 7:
				jar(p + Vector3((j - 3) * .65, 1.01, s * .53), rng.randf_range(.41, .78), [TEAL, CLAY, LINEN, COBALT][j % 4])
		_awning(p + Vector3.UP * 2.95, frame, 5.38, tint if s == 1 else trim)
		for x: float in [-2.49, 2.49]:
			beam(p + Vector3(x, 0, 0), p + Vector3(x, 3, 0), .19, WOOD)
			lantern(p + Vector3(x * .92, 2.61, s * .99), .27)
		_hanging(at + Vector3(2.6 * s, 2.72, 0), Basis(Vector3.UP, s * PI * .5), trim, 2.54)
	rug(at + Vector3(.26, .022, -3.06), 2.2, 4.05, tint, 1.5)
	turn(start, at, yaw)


func _counter_art(at: Vector3, frame: Basis, fruit: bool) -> void:
	# Twin cuts in a painted wave frame a citrus slice or a terracotta amphora.
	var x := frame.x
	var y := frame.y
	var z := frame.z
	var edge := FOAM if fruit else LINEN
	var shade := LAGOON if fruit else INDIGO
	box(at, Vector3(4.92, .83, .018), shade, Finish.PAINT, frame)
	for side: int in [-1, 1]:
		var u := x * side
		var start := at + z * .017
		for i in 4:
			var point := start + u * (i * .47 + .48)
			var a := point - y * .405
			var b := a + u * .462
			var c := b + y * (.57 + i * .068)
			var d := a + u * .1 + y * .29
			if side < 0:
				tri(a, c, b, TEAL if fruit else RED)
				tri(a, d, c, edge)
			else:
				tri(a, b, c, TEAL if fruit else RED)
				tri(a, c, d, edge)
		var ribbon := at + u * 1.48 + z * .022
		box(ribbon + y * .35, Vector3(1.95, .094, .018), SAFFRON, Finish.PAINT, frame)
		box(ribbon - y * .391, Vector3(1.95, .062, .018), INK, Finish.PAINT, frame)
	var label := at + z * .034
	for i in 16:
		var a := x.rotated(z, TAU * i / 16.)
		var b := x.rotated(z, TAU * (i + 1) / 16.)
		tri(label, label + a * .401, label + b * .401, CREAM if fruit else INK)
		quad(label + a * .401, label + a * .446, label + b * .446, label + b * .401, INK if fruit else edge)
	label += z * .012
	if fruit:
		for i in 8:
			var a := x.rotated(z, i * PI * .25 + .065)
			var b := x.rotated(z, (i + 1) * PI * .25 - .065)
			var mid := (a + b).normalized()
			var inner := label + mid * .044
			quad(inner, label + a * .33, label + mid * .348, label + b * .33, PLANK if i % 2 else SAFFRON)
	else:
		var vase := [Vector2(.117,-.288), Vector2(.216,-.102), Vector2(.217,.054),
			Vector2(.095,.166), Vector2(.095,.239), Vector2(.14,.243), Vector2(.14,.301)]
		for i in range(1, vase.size()):
			var a: Vector2 = vase[i-1]
			var b: Vector2 = vase[i]
			quad(label - x * a.x + y * a.y, label + x * a.x + y * a.y,
				label + x * b.x + y * b.y, label - x * b.x + y * b.y, RED if i == 2 else CREAM)


func laundry(a: Vector3, b: Vector3) -> void:
	var n := ceili(a.distance_to(b))
	for i in n:
		var p := a.lerp(b, float(i) / n) - Vector3.UP * sin(PI * i / n) * .53
		var q := a.lerp(b, float(i + 1) / n) - Vector3.UP * sin(PI * (i + 1) / n) * .53
		beam(p, q, .025, WOOD)
		if i % 4 == 0:
			continue
		var right := (q - p).normalized()
		var drape := right.cross(Vector3.UP)
		var tint: Color = [LINEN, TEAL, CREAM, ROSE, SAFFRON][i % 5]
		var h := rng.randf_range(.72, 1.35)
		var frame := Basis(right, Vector3.UP, drape).orthonormalized()
		var center := p.lerp(q, .5) - Vector3.UP * h * .49
		box(center, Vector3(.68, h, .04), tint, Finish.PAINT, frame)
		if i % 2:
			box(p.lerp(q, .5) - Vector3.UP * .14, Vector3(.97, .26, .04), tint, Finish.PAINT, frame)
		else:
			box(center - Vector3.UP * (h * .5 - .16), Vector3(.685, .091, .052), WOOD, Finish.PAINT, frame)


func gate(base: Vector3, west: bool) -> void:
	var color := TEAL if west else RED
	var frame := Basis.IDENTITY if west else Basis(Vector3.UP, PI * .5)
	var size := Vector3(8.89, 2.62, 6.48)
	var roof := base + Vector3.UP * 6.9
	for s: int in [-1, 1]:
		var pier := base + frame.x * s * 3.53
		box(pier + Vector3.UP * 2.15, Vector3(1.74, 4.3, 6.4), CREAM, Finish.STONE, frame)
		box(pier + Vector3.UP * .73, Vector3(1.83, 1.46, 6.44), color, Finish.TILE, frame)
		var side := frame.z * 3.26 * s
		var front := Basis(frame.x * s, Vector3.UP, frame.z * s)
		for j in 5:
			_shutter(base + side + frame.x * (j - 2) * 1.44 + Vector3.UP * 5.65, front, color)
		_awning(base + side + Vector3.UP * 6.42, front, 7.9, color)
		_hanging(base + side + frame.x * s * 3.51 + Vector3.UP * 4.58, front, color)
		lantern(base + side * .75 + Vector3.UP * 4.26, .56)
		_door(base + frame.x * s * 4.4, Basis(-frame.z * s, Vector3.UP, frame.x * s), color)
	box(roof - Vector3.UP * 1.31, size, STONE if west else CREAM, Finish.STUCCO, frame)
	box(roof - Vector3.UP * 2.54, Vector3(9, .26, 6.6), WOOD, Finish.PAINT, frame)
	box(roof, Vector3(9.16, .31, 6.73), CREAM, Finish.PAINT, frame)
	if west:
		dome(roof + Vector3.UP * .14, 2.37, Color("d68026"))
		rug(base + Vector3.UP * .023, 3.5, 5.7, ROSE, .046)
	else:
		wind_tower(roof + Vector3.BACK * 1.7, 3.42, 3.3, color)
		for i in 3:
			drum(roof + Vector3(-1, .13, -1.18 - i), .55, .55, 1.25, JADE, 9)
		rug(base + Vector3.UP * .022, 3.36, 5.58, COBALT, 1.55)


func garden(at: Vector3) -> void:
	for i in 3:
		var p := at + Vector3(rng.randf_range(-.22, .22), 0, i * .59)
		var h := [1.02, .59, .75][i] as float
		jar(p, h, [CLAY, COBALT, LINEN][i])
		if i != 1:
			leaves(p + Vector3.UP * h, .83 if i == 0 else .56)


func scatter(at: Vector3, along: Vector3, length: float) -> void:
	for i in 24:
		var p := at + along * rng.randf_range(-.5, .5) * length + along.cross(Vector3.UP) * rng.randf_range(-.43, .43)
		var width := rng.randf_range(.024, .124)
		box(p, Vector3(width, .026 + i * .0011, width * .8), [STONE, PLANK, CREAM][i % 3],
			Finish.PAINT, Basis(Vector3.UP, i * 1.7))
		if i % 9 == 0:
			leaves(p, rng.randf_range(.19, .46), 7)


func boat(base: Vector3, yaw: float) -> void:
	var start := vertices.size()
	var hull := base + Vector3.UP * .4
	for s: int in [-1, 1]:
		box(base + Vector3(s * 2.03, .24, 0), Vector3(.44, .45, 3.36), WOOD)
		for j in 4:
			var y := j * .42
			var length := 6.03 + j * .54
			var edge := hull + Vector3(0, y + .21, s * (1.16 + j * .14))
			box(edge, Vector3(length, .43, .26), [INK, TEAL, CREAM, RED][j], Finish.TIMBER)
			for t: int in [-1, 1]:
				var tip := hull + Vector3(t * (length * .5 + .94), y + .62, 0)
				beam(edge + Vector3(t * length * .5, 0, 0), tip, .32, [INK, TEAL, CREAM, RED][j], .47)
		for i in 5:
			var p := hull + Vector3((i - 2) * 1.32, 1.05, 1.48 * s)
			box(p, Vector3(.47, .46, .3), INK)
			box(p, Vector3(.31, .31, .32), SAFFRON)
	box(hull + Vector3.UP * 1.53, Vector3(7.47, .245, 2.99), PLANK, Finish.TIMBER)
	var mast := hull - Vector3.RIGHT * .7
	var peak := mast + Vector3.UP * 8.5
	beam(mast, peak, .21, WOOD)
	var bottom := mast + Vector3(4.6, 3, 0)
	var top := peak + Vector3(-1, -.48, .11)
	var corner := mast + Vector3(-2.45, 2.25, 0)
	beam(top, bottom, .14, PLANK)
	beam(peak, hull + Vector3(-4.8, 2.3, 0), .045, WOOD)
	beam(peak, hull + Vector3(4.8, 2.3, 0), .045, WOOD)
	for i in 7:
		var a := top.lerp(bottom, float(i) / 7)
		var b := top.lerp(bottom, float(i + 1) / 7)
		var tint: Color = [INDIGO, TEAL, FOAM, CREAM, LINEN, RED, SAFFRON][i]
		tri(corner, a, b, tint)
		tri(corner, b, a, tint)
	turn(start, base, yaw)


func barrels(base: Vector3, count: int) -> void:
	for i in count:
		var p := base + Vector3((i % 2 - .5) * 1.11, 0, (floorf(i * .5) - .5) * 1.14)
		drum(p, .47, .572, .67, PLANK, 10, Finish.TIMBER)
		drum(p + Vector3.UP * .67, .572, .47, .67, PLANK, 10, Finish.TIMBER)
		for h: float in [.12, .55, .79, 1.22]:
			var r := .524 if h < .3 or h > 1 else .587
			drum(p + Vector3.UP * (h - .04), r, r, .08, INK, 10)
		drum(p + Vector3.UP * 1.34, .38, .38, .012, WOOD, 10)


func davit(at: Vector3) -> void:
	# Dockside pulley with a suspended bundle above player clearance.
	beam(at, at + Vector3.UP * 8, .54, WOOD)
	beam(at + Vector3(-1, 6.5, 0), at + Vector3(6.4, 7.25, 0), .47, PLANK)
	beam(at + Vector3.UP * 3, at + Vector3(4.6, 7, 0), .38, WOOD)
	beam(at + Vector3.UP * 8, at + Vector3(6.3, 7.35, 0), .08, INK)
	for i in 4:
		box(at + Vector3.UP * (2.4 + i * .13), Vector3(.59, .1, .59), LINEN)
	var hook := at + Vector3(5.75, 5.22, 0)
	beam(hook, hook + Vector3.UP * 2.14, .065, INK)
	var cargo := hook - Vector3.UP * 1.68
	box(cargo, Vector3(1.75, 1.24, 1.61), JADE, Finish.TIMBER)
	for s: int in [-1, 1]:
		for t: int in [-1, 1]:
			beam(hook, cargo + Vector3(s * .72, .61, t * .72), .068, LINEN)
		box(cargo + Vector3(s * .62, 0, 0), Vector3(.13, 1.28, 1.67), LINEN)
		box(cargo + Vector3(0, 0, s * .6), Vector3(1.8, 1.29, .13), LINEN)


func wharf(depth: float) -> void:
	for x: int in [-19, -9, 9, 19]:
		var p := Vector3(x, depth, 29.87)
		box(p + Vector3.UP * 2.1, Vector3(.44, 4.28, .35), WOOD)
		box(p + Vector3.UP * 3.68, Vector3(.51, .23, .42), INK)
		for i in 4:
			box(p + Vector3.UP * (.7 + i * .14), Vector3(.51, .104, .42), PLANK)
	for i in 3:
		var face := Vector3(0, depth + .4 + i * .18, 29.985)
		box(face, Vector3(43.87, .106, .04), TEAL if i != 1 else CREAM)
	for s: int in [-1, 1]:
		var at := Vector3(s * 20, depth, 18)
		for i in 4:
			box(at + Vector3(i * .24, .014, 0), Vector3(.095, .024, 4.35), INK)
		for i in 7:
			box(at + Vector3(.35, .026, i * .68 - 2.04), Vector3(.94, .028, .12), WOOD)
		for x: int in [8, 19, 32]:
			var wall := Vector3(s * x, depth, 12.032)
			box(wall + Vector3.UP * 1.15, Vector3(4.45, 2.3, .1), TEAL, Finish.STONE)
			box(wall + Vector3.UP * 2.4, Vector3(4.49, .203, .11), LINEN)
			for j in 6:
				box(wall + Vector3((j - 2.5) * .57, 1.28, .06), Vector3(.19, 1.1, .08), INK)
			scatter(wall + Vector3.BACK * .42, Vector3.RIGHT, 4)
	# Tide stripes and sun-faded identification marks on the quay.
	for n in range(-4, 5):
		if n == 0:
			continue
		var at := Vector3(n * 4.8, depth + 3.64, 29.96)
		for j in 3:
			beam(at + Vector3(j * .6, -.32, 0), at + Vector3(j * .6 + .36, .32, 0), .2, SAFFRON)


func causeway() -> void:
	for s: int in [-1, 1]:
		var at := Vector3(14 + s * 3.036, -.51, 21)
		box(at, Vector3(.12, .5, 17.93), TEAL, Finish.TILE)
		box(at + Vector3.UP * .37, Vector3(.15, .223, 17.96), CREAM)
		for t: int in [-1, 1]:
			var p := at + Vector3(-s * .14, 0, t * 6.42)
			box(p - Vector3.UP * 1.95, Vector3(.42, 3.52, .68), CREAM, Finish.STONE)
			for j in 4:
				var edge := p + Vector3(0, -1.36 + j * .26, -t * (.31 + j * .14))
				box(edge, Vector3(.33, .27, .51 + j * .28), STONE, Finish.STONE)
	for i in 11:
		var p := Vector3(14, .018, 13 + i * 1.6)
		box(p, Vector3(5.76, .028, 1.55), PAVERS if i % 2 else CREAM, Finish.PAVING)


func arcade() -> void:
	# Deep-blue dado, recessed bays, lanterns and a carpet runner under the fort.
	box(Vector3(0, .72, -31.956), Vector3(47.92, 1.44, .1), COBALT, Finish.TILE)
	box(Vector3(0, 1.52, -31.921), Vector3(48, .14, .13), CREAM)
	for s: int in [-1, 1]:
		# Return the tiled dado around the exposed end walls of the gallery.
		box(Vector3(23.953 * s, .718, -27.94), Vector3(.1, 1.436, 7.95), COBALT, Finish.TILE)
		box(Vector3(23.926 * s, 1.514, -27.93), Vector3(.13, .14, 7.79), CREAM)
		for z: float in [-30, -26]:
			_shutter(Vector3(23.97 * s, 2.68, z), Basis(Vector3.UP, -s * PI * .5), WOOD)
	for i in range(-3, 4):
		var bay := Vector3(i * 6.75, 0, -31.87)
		_door(bay, Basis.IDENTITY, JADE if i % 2 else TEAL)
		for s: int in [-1, 1]:
			_shutter(bay + Vector3(s * 2, 2.4, 0), Basis.IDENTITY, WOOD)
		lantern(bay + Vector3(0, 4.3, 4.44), .51 if i % 2 else .67)
		box(bay + Vector3(0, 4.18, 4.82), Vector3(.36, .208, 10), WOOD)
		if i % 2:
			garden(bay + Vector3(-1.72, 0, .47))
	for i in 3:
		rug(Vector3(-5.3 + 5.47 * i, .026, -27), 3.38, 5.25, [ROSE, COBALT, RED][i], 1.59)
	for x: float in [-49, -31.7, -12, 12, 30, 47]:
		var top := 9.74 if absf(x) < 37 else 8.1
		_hanging(Vector3(x, top, -37.91), Basis.IDENTITY, JADE if x < 0 else RED, 4.06 if absf(x) < 37 else 5.59)
		for s: int in [-1, 1]:
			var p := Vector3(x + s * 2.12, top - 1.55, -37.97)
			_shutter(p, Basis.IDENTITY, WOOD)
	box(Vector3(0, 5.12, -21.99), Vector3(47.9, .17, .15), CREAM)
	box(Vector3(0, 4.856, -21.966), Vector3(47.85, .46, .09), INDIGO)
	box(Vector3(0, 4.51, -21.966), Vector3(47.85, .27, .09), LAGOON, Finish.TILE)
	for side: int in [-1, 1]:
		var column := Vector3(side * 3.65, 2., -21.947)
		box(column, Vector3(1.08, 2.13, .036), LAGOON)
		box(column, Vector3(.85, 1.93, .081), INDIGO)
		_dhow_stamp(column + Vector3.BACK * .06, Basis.IDENTITY, .356, CREAM)
		for h: int in [-1, 1]:
			box(column + Vector3(0, .677 * h, .068), Vector3(.188,.188,.025), SAFFRON,
				Finish.PAINT, Basis(Vector3.BACK, PI * .25))
		for i in 4:
			var pennant := Vector3(side * (i * 1.35 + 2.5), 4.84, -21.902)
			tri(pennant + Vector3(-.47,.165,0), pennant + Vector3(0,-.162,0),
				pennant + Vector3(.47,.165,0), SAFFRON if i == 0 else TEAL)
	garden(Vector3(16.82, 0, -21.41))
	garden(Vector3(-22.43, 0, -21.41))


func kebab(at: Vector3) -> void:
	# A takeaway window and vertical grill. Front faces south.
	for s: int in [-1, 1]:
		box(at + Vector3(1.94 * s, 1.58, 0), Vector3(.17, 3.12, .18), WOOD)
	box(at + Vector3(0, 2.95, -.1), Vector3(4.09, .27, .6), WOOD)
	box(at + Vector3(.55, 2.74, .115), Vector3(1.27, .26, .25), PLANK)
	box(at + Vector3(0, .54, .36), Vector3(4.16, 1.08, .94), RED, Finish.TILE)
	box(at + Vector3(0, 1.13, .38), Vector3(4.29, .13, 1.05), CREAM)
	var spit := at + Vector3(-1.22, 1.2, .31)
	beam(spit, spit + Vector3.UP * 1.69, .052, CREAM)
	for i in 14:
		var width := .17 + i * .013
		drum(spit + Vector3.UP * (i * .087 + .09), width, width + .02, .09, [CLAY, WOOD, PLANK][i % 3], 8)
	box(at + Vector3(.55, 2.37, .26), Vector3(1.97, .81, .09), PLANK)
	box(at + Vector3(.55, 2.37, .32), Vector3(1.84, .7, .048), JADE)
	for i in 3:
		var line := at + Vector3(.5, 2.58 - i * .21, .36)
		box(line - Vector3.RIGHT * .2, Vector3(1.1 - .136 * i, .064, .02), LINEN)
		box(line + Vector3.RIGHT * .68, Vector3(.19, .072, .02), SAFFRON)
	for i in 4:
		var cup := at + Vector3(.48 + i * .34, 1.2, .59)
		drum(cup, .087, .12, .26, CREAM, 9)
		drum(cup + Vector3.UP * .096, .107, .117, .093, TEAL, 9)
		beam(cup + Vector3.UP * .26, cup + Vector3(.06, .43, 0), .029, RED)
	for i in 2:
		lantern(at + Vector3(1.78 - i * 3.56, 3.58, .84), .37)
	_awning(at + Vector3.UP * 3.69, Basis.IDENTITY, 4.6, RED)


func rest_stop(at: Vector3, yaw: float) -> void:
	var start := vertices.size()
	for s: int in [-1, 1]:
		var p := at + Vector3.RIGHT * s * 1.24
		for z: float in [-.27, .27]:
			box(p + Vector3(0, .27, z), Vector3(.18, .54, .12), WOOD)
		box(p + Vector3.UP * .95, Vector3(.11, .86, .12), PLANK)
	for i in 4:
		box(at + Vector3(0, .56, i * .19 - .28), Vector3(3.12, .13, .168), PLANK)
	for i in 3:
		box(at + Vector3(0, .85 + i * .21, -.14), Vector3(3.11, .16, .098), JADE)
	turn(start, at, yaw)


func mosaic(at: Vector3) -> void:
	# Mosaic at the back of the gallery, echoing the plaza's compass.
	var center := at + Vector3.UP * 2.09 + Vector3.BACK * .053
	box(center, Vector3(4.55, 2.21, .084), COBALT, Finish.TILE)
	for i in range(-1, 2):
		var p := center + Vector3(i * 1.41, 0, .054)
		for j in 8:
			var a := Vector3.RIGHT.rotated(Vector3.BACK, j * TAU / 8)
			var b := a.rotated(Vector3.BACK, PI / 8)
			var c := a.rotated(Vector3.BACK, PI / 4)
			tri(p, p + a * .69, p + b * .31, CREAM)
			tri(p, p + b * .31, p + c * .69, SAFFRON)
		for j in 2:
			box(p + Vector3.BACK * (.025 + j * .023), Vector3(.39 - j * .2, .39 - j * .2, .02),
				TEAL if j == 0 else CREAM, Finish.PAINT, Basis(Vector3.BACK, .785))
	for s: int in [-1, 1]:
		box(center + Vector3.UP * s * 1.1, Vector3(4.72, .13, .2), SAFFRON)
		box(center + Vector3.RIGHT * s * 2.27, Vector3(.14, 2.13, .21), WOOD)
		jar(at + Vector3(s * 3, 0, .63), 1.18, TEAL)
		leaves(at + Vector3(s * 3, 1.18, .63), 1.05)


func railing(from_x: float, to_x: float, spans: int) -> void:
	var p := Vector3(from_x, .62, 38.24)
	var step := (to_x - from_x) / spans
	for i in spans + 1:
		drum(p, .115, .103, .78, WOOD, 10, Finish.TIMBER)
		drum(p + Vector3.UP * .68, .124, .129, .12, PLANK, 10)
		drum(p + Vector3.UP * .53, .119, .119, .083, LINEN, 10)
		if i < spans:
			for n in 6:
				var a := n / 6.
				var b := (n + 1) / 6.
				var left := p + Vector3(a * step, .55 - sin(PI * a) * .2, 0)
				var right := p + Vector3(b * step, .55 - sin(PI * b) * .2, 0)
				beam(left, right, .063, WOOD)
		p.x += step
