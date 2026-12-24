extends "res://maps/masonry.gd"
## Distant harbor, skyline and architectural landmarks. No gameplay logic.

const CREAM := Color("f6e2ba")
const STONE := Color("d19b69")
const PAVERS := Color("e4c49c")
const TEAL := Color("187f91")
const RED := Color("d24d31")
const SAFFRON := Color("f6ad34")
const WOOD := Color("815037")
const PLANK := Color("b87d4b")
const INK := Color("25344a")


func palace(base: Vector3) -> void:
	var front := base + Vector3.BACK * 3.05
	for i in 5:
		var window := front + Vector3.RIGHT * (i - 2) * 1.6
		box(window + Vector3.UP * 4.88, Vector3(1, 2.03, .13), TEAL, Finish.TILE)
		box(window + Vector3.UP * 4.9 + Vector3.BACK * .08, Vector3(.6, 1.61, .07), INK, Finish.WINDOW)
		for j in 3:
			box(window + Vector3.UP * (4.31 + j * .58) + Vector3.BACK * .125, Vector3(.64, .075, .05), SAFFRON)
	box(base + Vector3.UP * 6.3, Vector3(9.2, .8, 6.2), TEAL, Finish.TILE)
	box(base + Vector3.UP * 6.93, Vector3(9.45, .3, 6.45), SAFFRON)
	box(base + Vector3.UP * 7.36, Vector3(9.8, .36, 6.8), CREAM)
	dome(base + Vector3.UP * 7.5, 3.35, TEAL)


func dome(at: Vector3, radius: float, color: Color) -> void:
	drum(at, radius, radius, .52 * radius, CREAM, 20, Finish.STONE)
	drum(at + Vector3.UP * radius * .31, radius * 1.03, radius * 1.03, radius * .14, SAFFRON, 20)
	var origin := at + Vector3.UP * radius * .5
	for i in 7:
		var a := PI * .5 * i / 7
		var b := PI * .5 * (i + 1) / 7
		var p := origin + Vector3.UP * radius * sin(a)
		drum(p, radius * cos(a), maxf(.04, radius * cos(b)), radius * (sin(b) - sin(a)), color, 20, Finish.TILE)
		for j in 10:
			var dir := Vector3.RIGHT.rotated(Vector3.UP, TAU * j / 10)
			beam(p + dir * cos(a) * radius, origin + radius * (Vector3.UP * sin(b) + dir * cos(b)), .067, SAFFRON)
	drum(origin + Vector3.UP * radius, radius * .13, .035, radius * .56, SAFFRON)
	drum(origin + Vector3.UP * radius * 1.27, radius * .125, radius * .125, .14, SAFFRON)


func wind_tower(base: Vector3, width: float, h: float, color: Color) -> void:
	var top := base + Vector3.UP * h
	box(base + Vector3.UP * h * .5, Vector3(width, h, width), CREAM, Finish.STUCCO)
	box(top - Vector3.UP * .5, Vector3(width + .16, .35, width + .16), color)
	box(top - Vector3.UP * .15, Vector3(width + .47, .27, width + .47), CREAM)
	box(top - Vector3.UP * (h - .39), Vector3(width + .22, .19, width + .22), STONE)
	for i in 4:
		var dir := Vector3.BACK.rotated(Vector3.UP, PI * .5 * i)
		var right := Vector3.UP.cross(dir)
		var at := base + dir * (width * .5 + .03) + Vector3.UP * h * .5
		var frame := Basis(right, Vector3.UP, dir)
		box(at, Vector3(width * .71, h - 1.46, .1), INK, Finish.PAINT, frame)
		for j in 3:
			box(at + right * width * .175 * (j - 1) + dir * .09, Vector3(.14, h - 1.36, .22), STONE, Finish.PAINT, frame)
		box(at + Vector3.UP * (h * .5 - .72) + dir * .11, Vector3(width * .93, .11, .42), WOOD, Finish.PAINT, frame)


func beacon(base: Vector3) -> void:
	for i in [1, 2]:
		box(base + Vector3.UP * (i * 3 + 2.26), Vector3(6.56, 1.12, 6.09), RED, Finish.STUCCO)
	box(base + Vector3.UP * 9.15, Vector3(7.1, .58, 6.6), PLANK)
	drum(base + Vector3.UP * 9.4, 3, 1.9, 6.9, CREAM, 16, Finish.STONE)
	for i in 2:
		drum(base + Vector3.UP * (10 + i * 3), 3.02 - i * .48, 2.76 - i * .48, 1.57, RED, 16)
	drum(base + Vector3.UP * 16, 2, 2.84, .84, INK, 16)
	drum(base + Vector3.UP * 16.8, 1.57, 1.57, 2.56, Color("ffda6e"), 12, Finish.LAMP)
	for i in 12:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 12)
		beam(base + dir * 1.64 + Vector3.UP * 16.775, base + dir * 1.64 + Vector3.UP * 19.5, .16, INK)
		beam(base + dir * 2.64 + Vector3.UP * 16.8, base + dir * 2.64 + Vector3.UP * 17.76, .1, INK)
		beam(base + dir * 2.64 + Vector3.UP * 17.76,
			base + dir.rotated(Vector3.UP, TAU / 12) * 2.64 + Vector3.UP * 17.76, .1, INK)
	drum(base + Vector3.UP * 19.32, 2.32, .34, 1.5, RED)
	drum(base + Vector3.UP * 20.8, .17, .06, 1.9, SAFFRON)


func palm(base: Vector3, height: float) -> void:
	var top := base + Vector3.UP * height
	drum(base, .34, .21, height, WOOD, 8)
	for i in range(1, 12):
		drum(base + Vector3.UP * height * i / 12, .38 - i * .012, .3 - i * .012, .31, PLANK, 8)
	for i in 5:
		var p := top + Vector3.RIGHT.rotated(Vector3.UP, i * 1.26) * .29 - Vector3.UP * .31
		drum(p, .14, .21, .29, Color("9c722d"), 7)
	# Each leaflet tapers back from the rib in a different shade of green.
	for i in 17:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4 + base.z)
		var side := dir.cross(Vector3.UP)
		var length := minf(height, 10.) * (.49 - .038 * (i % 4))
		var rise := length * (.47 + .18 * (i % 4))
		var drop := length * .91
		var color: Color = [Color("226951"), Color("358454"), Color("679b3d"), Color("85a941")][i % 4]
		var count := 12 if absf(base.z) < 40 and absf(base.x) < 54 else 7
		for j in count:
			var a := float(j) / count
			var b := float(j + 1) / count
			var p := top + dir * length * a + Vector3.UP * (rise * a - drop * a * a)
			var q := top + dir * length * b + Vector3.UP * (rise * b - drop * b * b)
			var breadth := (.035 + sin(PI * pow((a + b) * .5, .84)) * .14) * length
			for s: int in [-1, 1]:
				var wing := (side * s - Vector3.UP * (.62 + .45 * a) + dir * (.67 + .52 * a)) * breadth
				var r := p + wing
				var t := q.lerp(p, .34) + wing * .95
				var tint := color.lightened(.035 * (j % 3)) if s > 0 else color.darkened(.21)
				quad(p, q, t, r, tint, Finish.FROND)
				quad(r, t, q, p, tint, Finish.FROND)


func _headland(at: Vector3, width: float, height: float, rng: RandomNumberGenerator) -> void:
	var lower := PackedVector3Array()
	var middle := PackedVector3Array()
	var upper := PackedVector3Array()
	for j in 9:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, j * TAU / 9) * width * rng.randf_range(.69, 1.24)
		lower.append(at + axis * 2.37)
		middle.append(at + axis + Vector3.UP * height * rng.randf_range(.36, .69))
		upper.append(at + axis * rng.randf_range(.39, .84) + Vector3.UP * height * rng.randf_range(.84, 1.03))
	for j in 9:
		var k := j - 1
		quad(lower[k], lower[j], middle[j], middle[k], Color("d39b77"))
		quad(middle[k], middle[j], upper[j], upper[k], Color("b17866"))
		tri(upper[k], upper[j], at + Vector3.UP * height * 1.1, Color("ebad7d"))


func outer_wall(s: int) -> void:
	var accent := TEAL if s < 0 else RED
	box(Vector3(55 * s, 1, 0), Vector3(2.08, 2, 75.86), CREAM, Finish.STUCCO)
	box(Vector3(55 * s, 2, 0), Vector3(2.14, .34, 75.8), accent, Finish.TILE)
	box(Vector3(55 * s, 6.4, 0), Vector3(2.35, .39, 76), CREAM)
	for z in range(-36, 37, 6):
		box(Vector3(55 * s, 3.2, z), Vector3(2.32, 6.8, .81), CREAM, Finish.STONE)
		box(Vector3(55 * s, 6.8, z), Vector3(2.43, .51, 1.02), accent)
		for j in 3:
			box(Vector3(54 * s, 4.5, z + 2 + j), Vector3(.08, 1.47, .43), WOOD)


func skyline(parent: Node3D, material: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1054
	# Clustered sandstone headlands leave a clear channel beyond the marina.
	for i in 19:
		var angle := i * TAU / 19 + rng.randf_range(-.22, .22)
		var dir := Vector3.RIGHT.rotated(Vector3.UP, angle)
		var h := rng.randf_range(18, 46) if dir.z < .25 else rng.randf_range(6, 17)
		if dir.z > .88:
			continue
		var base := dir * rng.randf_range(126, 193) - Vector3.UP * 8
		for j in 5:
			var at := base + Vector3(rng.randf_range(-31, 31), 0, rng.randf_range(-30, 30))
			var height := h * rng.randf_range(.65, 1.28)
			var width := rng.randf_range(5, 19)
			_headland(at, width, height, rng)
	for i in 52:
		var angle := lerpf(-.42, PI + .42, i / 51.0)
		var dir := Vector3.RIGHT.rotated(Vector3.UP, angle)
		var h := rng.randf_range(9, 24)
		var base := dir * rng.randf_range(67, 83) - Vector3.UP * 6
		var color: Color = [STONE, CREAM, PAVERS, Color("e7a178")][i % 4]
		box(base + Vector3.UP * h * .5, Vector3(11, h, 11), color, Finish.STUCCO)
		box(base + Vector3.UP * h, Vector3(11.42, .45, 11.42), CREAM)
		if i % 13 == 0:
			dome(base + Vector3.UP * h, 3.7, TEAL if i % 2 else RED)
		elif i % 5 == 0:
			wind_tower(base + Vector3.UP * h, 4, 5, RED)
		for j in range(-1, 2):
			box(base + Vector3(2.5 * j, h - 2.4, 5.52), Vector3(1.08, 2.4, .14), WOOD, Finish.WINDOW if (j + i) % 4 != 1 else Finish.PAINT)
			box(base + Vector3(-5.52 * signf(dir.x), h - 2.4, 2.5 * j), Vector3(.14, 2.4, 1.08), TEAL, Finish.WINDOW if (2 * j + i) % 3 else Finish.PAINT)
	for i in 12:
		var x := -52 + i * 9
		box(Vector3(x, 10.27, -39), Vector3(8.9, .59, 2.23), CREAM)
		for j in 4:
			box(Vector3(x + j * 2.25 - 3.4, 11, -39), Vector3(1.15, .95, 1.82), STONE)
		if i % 3 == 0:
			palm(Vector3(x, 0, -43), rng.randf_range(13, 18))
	for s: int in [-1, 1]:
		for z in range(-34, 39, 12):
			palm(Vector3(58 * s, 0, z), rng.randf_range(8.8, 13.8))
	bake(parent, "OldTown", material)
	# Gulls bank above the water, beyond the play space.
	for i in 13:
		var origin := Vector3(rng.randf_range(-54, 64), rng.randf_range(13, 30), rng.randf_range(52, 92))
		for s: int in [-1, 1]:
			var edge := origin + Vector3(s * .72, .32, 0)
			var tip := origin + Vector3(s * 1.43, -.05, -.25)
			var back := origin - Vector3.BACK * .38
			tri(origin, edge, back, INK, Finish.GULL)
			tri(origin, back, edge, INK, Finish.GULL)
			tri(back, edge, tip, INK, Finish.GULL)
			tri(back, tip, edge, INK, Finish.GULL)
	bake(parent, "Gulls", material)
