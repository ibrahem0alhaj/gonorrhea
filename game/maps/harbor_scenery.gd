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
		box(window + Vector3.UP * 3, Vector3(1, 4.9, .13), TEAL, Finish.TILE)
		box(window + Vector3.UP * 3.7 + Vector3.BACK * .08, Vector3(.6, 2.75, .07), INK)
		for j in 3:
			box(window + Vector3.UP * (3 + j * .78) + Vector3.BACK * .125, Vector3(.64, .075, .05), SAFFRON)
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
	for i in 3:
		box(base + Vector3.UP * (i * 3 + 2), Vector3(6.56, 1.16, 6.09), RED, Finish.STUCCO)
	box(base + Vector3.UP * 9.15, Vector3(7.1, .58, 6.6), PLANK)
	drum(base + Vector3.UP * 9.4, 3, 1.9, 6.9, CREAM, 16, Finish.STONE)
	for i in 2:
		drum(base + Vector3.UP * (10 + i * 3), 3.02 - i * .48, 2.76 - i * .48, 1.57, RED, 16)
	drum(base + Vector3.UP * 16, 2, 2.84, .84, INK, 16)
	drum(base + Vector3.UP * 16.8, 1.57, 1.57, 2.56, Color("ffda6e"))
	for i in 12:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 12)
		beam(base + dir * 1.64 + Vector3.UP * 16.8, base + dir * 1.64 + Vector3.UP * 19.5, .16, INK)
		beam(base + dir * 2.64 + Vector3.UP * 16.8, base + dir * 2.64 + Vector3.UP * 17.76, .1, INK)
		beam(base + dir * 2.64 + Vector3.UP * 17.76,
			base + dir.rotated(Vector3.UP, TAU / 12) * 2.64 + Vector3.UP * 17.76, .1, INK)
	drum(base + Vector3.UP * 19.32, 2.32, .34, 1.5, RED)
	drum(base + Vector3.UP * 20.8, .17, .06, 1.9, SAFFRON)


func palm(base: Vector3, height: float) -> void:
	var top := base + Vector3.UP * height
	drum(base, .34, .21, height, WOOD, 8)
	for i in 12:
		drum(base + Vector3.UP * height * i / 12, .38 - i * .012, .3 - i * .012, .31, PLANK, 8)
	for i in 15:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var side := d.cross(Vector3.UP)
		var length := height * (.52 - .071 * (i % 3))
		var up := .48 + (i % 3) * .56
		var color: Color = [Color("267969"), Color("409050"), Color("87ad45")][i % 3]
		for j in 6:
			var a := j / 6.0
			var b := (j + 1) / 6.0
			var p := top + d * length * a + Vector3.UP * (a * up * 2 - a * a * 2.57)
			var q := top + d * length * b + Vector3.UP * (b * up * 2 - b * b * 2.57)
			for s: int in [-1, 1]:
				var wing := (side * s - Vector3.UP * .55 + d * .58) * .55
				var r := p + wing * sin(PI * a)
				var t := q + wing * sin(PI * b) * .82
				var tint := color if s == 1 else color.darkened(.18)
				quad(p, q, t, r, tint)
				quad(r, t, q, p, tint)


func outer_wall(s: int) -> void:
	var accent := TEAL if s < 0 else RED
	box(Vector3(55 * s, 1, 0), Vector3(2.08, 2, 76), CREAM, Finish.STUCCO)
	box(Vector3(55 * s, 2, 0), Vector3(2.14, .34, 76), accent, Finish.TILE)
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
			drum(at, width * 2.52, width * .8, height * .64, Color("c88565"), 7)
			drum(at + Vector3.UP * height * .49, width, width * .88, height * .51, Color("aa6660"), 6)
			drum(at + Vector3.UP * height, width * .9, width * .81, 1.8, Color("efaa73"), 6)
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
			box(base + Vector3(2.5 * j, h - 2.4, 5.52), Vector3(1.08, 2.4, .14), WOOD)
			box(base + Vector3(-5.52 * signf(dir.x), h - 2.4, 2.5 * j), Vector3(.14, 2.4, 1.08), TEAL)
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
	box(Vector3(0, -5.4, 112), Vector3(390, .6, 178), Color("289ca8"))
	for i in 360:
		box(Vector3(rng.randf_range(-110, 110), -5.08, rng.randf_range(41, 153)),
			Vector3(rng.randf_range(.6, 6), .03, .32), Color("69c9bd") if i % 3 else CREAM, Finish.RIPPLE)
	for i in 6:
		var at := Vector3(-84 + i * 32 + rng.randf_range(-6, 6), -5, rng.randf_range(59, 107))
		_dhow(at, rng.randf_range(.64, 1.34), [RED, TEAL, SAFFRON][i % 3])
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
	bake(parent, "Bay", material)


func _dhow(base: Vector3, scale: float, color: Color) -> void:
	var main := base + Vector3.UP * 20 * scale
	box(base + Vector3.UP * scale, Vector3(16, 2, 4) * scale, WOOD, Finish.TIMBER)
	box(base + Vector3.UP * 2 * scale, Vector3(18, .6, 4.2) * scale, color)
	for s: int in [-1, 1]:
		beam(base + Vector3(7 * s, 1, 0) * scale, base + Vector3(10 * s, 3, 0) * scale, 2.3 * scale, WOOD)
	beam(base, main, .32 * scale, WOOD)
	var a := main + Vector3(3, 0, 0) * scale
	var b := base + Vector3(-10, 5, 0) * scale
	var c := base + Vector3(7, 3, 0) * scale
	beam(a, b, .29, PLANK)
	var d := a.lerp(b, .84)
	var e := a.lerp(c, .84)
	tri(a, e, d, CREAM)
	tri(a, d, e, CREAM)
	quad(b, c, e, d, color)
	quad(d, e, c, b, color)
