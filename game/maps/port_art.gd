extends "res://maps/harbor_scenery.gd"
## Port Noor's playable districts. Wall relief stays shallow at player height.

const SIGN_FONT := preload("res://ui/menu/BarlowSemiCondensed-ExtraBoldItalic.ttf")


func signboard(parent: Node3D, pos: Vector3, title: String, accent: Color, yaw := 0.0) -> void:
	var dir := Vector3.BACK.rotated(Vector3.UP, yaw)
	box(pos, Vector3(4.6, .99, .14), INK, Finish.PAINT, Basis(Vector3.UP, yaw))
	box(pos + dir * .075, Vector3(4.43, .86, .03), accent, Finish.PAINT, Basis(Vector3.UP, yaw))
	var label := Label3D.new()
	label.font = SIGN_FONT
	label.font_size = 96
	label.pixel_size = minf(.008, 4.01 / SIGN_FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x)
	label.modulate = Color("fff4cc")
	label.outline_size = 0
	label.text = title
	label.double_sided = false
	label.position = pos + dir * .108
	label.rotation.y = yaw
	parent.add_child(label)


func star() -> void:
	var at := Vector3.UP * .025
	drum(Vector3.UP * .001, 5.8, 5.8, .012, Color("efe0ba"), 48, Finish.PAVING)
	band(at, 5.12, 5.52, TEAL)
	band(at, 5.58, 5.71, INK)
	band(at, 4.52, 4.67, SAFFRON)
	band(at, 3.86, 4.14, INK)
	band(at, 1.47, 1.59, TEAL)
	for i in 16:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16)
		var b := a.rotated(Vector3.UP, TAU / 32)
		var c := a.rotated(Vector3.UP, -TAU / 32)
		var extent := 3.58 if i % 2 == 0 else 2.55
		tri(at + a * 1.82, at + c * 2.06, at + a * extent, TEAL)
		tri(at + a * 1.82, at + a * extent, at + b * 2.06, INK)
		tri(at + a * 4.97, at + c * 4.72, at + b * 4.72, RED)
	# Stylized four-point rose at the exact origin.
	for i in 4:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 4)
		var b := a.rotated(Vector3.UP, TAU / 8)
		tri(at, at + a * 1.38, at + b * .48, RED)
		tri(at, at + b * .48, at + a.rotated(Vector3.UP, TAU / 4) * 1.38, SAFFRON)


func route(pos: Vector3, along: Vector3, color: Color) -> void:
	var right := along.cross(Vector3.UP).normalized()
	for i in 2:
		var tip := pos + along * i * .66
		for s: int in [-1, 1]:
			var end := tip + right * s * .94 - along * .5
			beam(tip, end, .19, color, .012)


func house(base: Vector3, size: Vector3, accent: Color, tower: bool, shop: bool) -> void:
	var roof := base + Vector3.UP * size.y
	box(base + Vector3.UP * .41, Vector3(size.x + .06, .82, size.z + .06), accent, Finish.TILE)
	box(base + Vector3.UP * .9, Vector3(size.x + .13, .13, size.z + .13), STONE)
	box(roof - Vector3.UP * .55, Vector3(size.x + .12, .36, size.z + .12), accent)
	box(roof - Vector3.UP * .29, Vector3(size.x + .29, .16, size.z + .29), WOOD)
	box(roof - Vector3.UP * .094, Vector3(size.x + .52, .2, size.z + .52), CREAM)
	for i in 4:
		var dir := Vector3.BACK.rotated(Vector3.UP, i * PI * .5)
		var right := Vector3.UP.cross(dir)
		var width := size.x if i % 2 == 0 else size.z
		var at := base + dir * (size.z if i % 2 == 0 else size.x) * .5
		var frame := Basis(right, Vector3.UP, dir)
		if shop and i == 0:
			continue
		_door(at, frame, accent)
		if width > 5.5:
			for s: int in [-1, 1]:
				_shutter(at + right * (width * .5 - .98) * s + Vector3.UP * 1.77, frame, accent)
		if size.y > 4.9:
			for j in (3 if width > 6 else 2):
				var n := j - (1.0 if width > 6 else .5)
				_shutter(at + right * n * 1.44 + Vector3.UP * (size.y - 1.77), frame, WOOD)
		if width >= 5 or (size.y < 5 and i % 2 == 0):
			_awning(at + Vector3.UP * 3.18, frame, minf(width - .42, 5.45), accent)
		if width > 9:
			for s: int in [-1, 1]:
				_hanging(at + right * 3.2 * s + Vector3.UP * (size.y - .27), frame, accent)
		if tower:
			for j in floori(width / 1.3):
				var shift := (j - (floorf(width / 1.3) - 1) * .5) * 1.3
				box(at + right * shift + Vector3.UP * (size.y + .28) - dir * .12,
					Vector3(.68, .55, .48), CREAM, Finish.STUCCO, frame)
	if tower:
		wind_tower(roof, 2.8, 3.8 if size.y > 6 else 3.1, accent)
	else:
		box(roof + Vector3.UP * .1, Vector3(size.x - .38, .22, size.z - .38), STONE, Finish.STONE)


func _door(at: Vector3, frame: Basis, accent: Color) -> void:
	box(at + frame.z * .031 + Vector3.UP * 1.21, Vector3(2.04, 2.42, .08), STONE, Finish.STONE, frame)
	box(at + frame.z * .074 + Vector3.UP * 1.11, Vector3(1.7, 2.22, .04), INK, Finish.PAINT, frame)
	for s: int in [-1, 1]:
		var p := at + frame.x * s * .397 + frame.z * .099
		box(p + Vector3.UP * 1.08, Vector3(.75, 2.16, .025), accent.darkened(.22), Finish.TIMBER, frame)
		box(p - frame.x * s * .24 + Vector3.UP * 1.08 + frame.z * .04, Vector3(.09, .29, .08), SAFFRON, Finish.PAINT, frame)
		for h: float in [.25, 1.87]:
			box(p + Vector3.UP * h + frame.z * .02, Vector3(.74, .09, .04), WOOD, Finish.PAINT, frame)
	var cap := at + Vector3.UP * 2.19 + frame.z * .1
	for i in 12:
		var a := PI * i / 12
		var b := PI * (i + 1) / 12
		var r := frame.x * cos(a) + Vector3.UP * sin(a) * .72
		var t := frame.x * cos(b) + Vector3.UP * sin(b) * .72
		tri(cap, cap + r * .83, cap + t * .83, INK)
		quad(cap + r * .83, cap + r * 1.02, cap + t * 1.02, cap + t * .83, CREAM if i % 2 else STONE)
		if i % 3 == 0:
			beam(cap, cap + r * .83, .045, SAFFRON)


func _shutter(at: Vector3, frame: Basis, accent: Color) -> void:
	box(at + frame.z * .04, Vector3(.95, 1.21, .1), INK, Finish.PAINT, frame)
	box(at + frame.z * .101, Vector3(.8, 1.08, .04), accent, Finish.TIMBER, frame)
	box(at + frame.z * .12 - Vector3.UP * .62, Vector3(1.1, .12, .22), STONE, Finish.PAINT, frame)
	for i in 4:
		box(at + frame.z * .13 + Vector3.UP * (.39 - .24 * i), Vector3(.78, .06, .065), accent.lightened(.18), Finish.PAINT, frame)


func _awning(at: Vector3, frame: Basis, width: float, color: Color) -> void:
	var extent := frame.z * 1.18 - Vector3.UP * .39
	var step := frame.x * width / 11
	for i in 11:
		var p := at + step * (i - 5.5)
		var tint := color if i % 2 == 0 else CREAM
		quad(p, p + extent, p + extent + step, p + step, tint)
		quad(p, p + step, p + extent + step, p + extent, tint.darkened(.17))
		var hem := p + extent
		box(hem - Vector3.UP * .113, Vector3(width / 11, .226, .044), tint, Finish.PAINT, frame)
		tri(hem - Vector3.UP * .22, hem + step * .5 - Vector3.UP * .32, hem + step - Vector3.UP * .22, tint)
	for s: int in [-1, 1]:
		var side := at + frame.x * s * width * .48
		beam(side, side + extent, .079, WOOD)


func _hanging(top: Vector3, frame: Basis, color: Color, length := 3.8) -> void:
	box(top + frame.z * .21 - Vector3.UP * length * .5, Vector3(1.45, length, .04), color, Finish.PAINT, frame)
	for h: float in [.27, length - .43, length - .2]:
		box(top + frame.z * .24 - Vector3.UP * h, Vector3(1.4, .1, .03), SAFFRON, Finish.PAINT, frame)
	for r: float in [.77, .48, .24]:
		box(top + frame.z * (.312 - r * .08) - Vector3.UP * length * .5, Vector3(r, r, .018),
			color if r == .48 else CREAM, Finish.PAINT, frame * Basis(Vector3.BACK, PI / 4))


func screen(base: Vector3, size: Vector3, accent: Color) -> void:
	var rim := base + Vector3.UP * size.y
	box(rim - Vector3.UP * .36, Vector3(size.x + .04, .39, size.z + .04), accent, Finish.TILE)
	box(rim - Vector3.UP * .094, Vector3(size.x + .14, .19, size.z + .14), CREAM)
	if size.y < 2:
		return
	for s: int in [-1, 1]:
		for t: int in [-1, 1]:
			box(base + Vector3(s * (size.x * .5 - .24), size.y * .5, t * (size.z * .5 - .24)),
				Vector3(.62, size.y + .13, .62), CREAM, Finish.STONE)
		var dir := Vector3.RIGHT * s
		var tangent := Vector3.UP.cross(dir)
		var center := base + dir * (size.x * .5 + .03) + Vector3.UP * 1.24
		box(center, Vector3(.08, 1.08, 3.54), accent, Finish.TILE)
		for i in 5:
			var p := center + tangent * (i - 2) * .68
			box(p + dir * .05, Vector3(.048, .4, .4), CREAM, Finish.PAINT, Basis(dir, PI * .25))
			box(p + dir * .09, Vector3(.048, .23, .23), INK, Finish.PAINT, Basis(dir, PI * .25))


func crate(base: Vector3, size: Vector3) -> void:
	var h := size.y
	for i in 4:
		var dir := Vector3.BACK.rotated(Vector3.UP, i * PI * .5)
		var right := Vector3.UP.cross(dir)
		var frame := Basis(right, Vector3.UP, dir)
		var face := base + dir * size.x * .5
		var edge := right * (size.x * .5 - .095)
		for v: Vector3 in [edge, -edge]:
			box(face + v + Vector3.UP * h * .5, Vector3(.19, h, .09), PLANK, Finish.PAINT, frame)
		for y: float in [.1, h - .1]:
			box(face + Vector3.UP * y, Vector3(size.x, .2, .11), PLANK, Finish.PAINT, frame)
		beam(face - edge + Vector3.UP * .15, face + edge + Vector3.UP * (h - .15), .135, PLANK)
		if h > 2:
			var pos := face + dir * .06 - edge * .48 + Vector3.UP * (h - .58)
			box(pos, Vector3(.62, .39, .025), CREAM, Finish.PAINT, frame)
			for n in 3:
				box(pos + dir * .017 + right * (n - 1) * .14, Vector3(.065, .26, .018), RED, Finish.PAINT, frame)


func arch(at: Vector3, width: float, height: float) -> void:
	var origin := at + Vector3.UP * (height - 1.1) + Vector3.BACK * .025
	for i in 16:
		var u := PI * i / 16
		var v := PI * (i + 1) / 16
		var a := Vector3(width * .5 * cos(u), sin(u), 0)
		var b := Vector3(width * .5 * cos(v), sin(v), 0)
		var upper_a := Vector3(a.x, 1.11, 0)
		var upper_b := Vector3(b.x, 1.11, 0)
		quad(origin + a, origin + upper_a, origin + upper_b, origin + b, STONE)
		quad(origin + b - Vector3.BACK * .36, origin + upper_b - Vector3.BACK * .36,
			origin + upper_a - Vector3.BACK * .36, origin + a - Vector3.BACK * .36, STONE)
		quad(origin + a, origin + b, origin + b - Vector3.BACK * .36, origin + a - Vector3.BACK * .36, CREAM)
		beam(origin + a, origin + b, .24, TEAL if i % 2 == 0 else CREAM)


func bridge(at: Vector3) -> void:
	for s: int in [-1, 1]:
		var edge := at + Vector3.RIGHT * (s * 2.86)
		box(edge - Vector3.UP * .2, Vector3(.36, .42, 18), PLANK)
		box(edge - Vector3.UP * .58, Vector3(.38, .31, 18), RED)
		for z: int in [-8, -6, 6, 8]:
			box(edge + Vector3(0, -1.85, z), Vector3(.39, 4.13, .42), WOOD)
		for z: int in [-6, 6]:
			beam(edge + Vector3(0, -2.5, z), edge + Vector3(0, -.78, z * .7), .35, PLANK)
	for i in 18:
		box(at + Vector3(0, .008, i - 8.5), Vector3(5.55, .014, .96), PLANK if i % 3 == 0 else WOOD.lightened(.16), Finish.TIMBER)


func canopy(a: Vector3, b: Vector3, color: Color) -> void:
	for i in 9:
		var z1 := lerpf(a.z, b.z, i / 9.0)
		var z2 := lerpf(a.z, b.z, (i + 1) / 9.0)
		for j in 6:
			var p := a.lerp(b, j / 6.0) - Vector3.UP * sin(PI * j / 6) * .84
			var q := a.lerp(b, (j + 1) / 6.0) - Vector3.UP * sin(PI * (j + 1) / 6) * .84
			var tint := color if i % 4 != 0 else CREAM
			var v1 := Vector3(p.x, p.y, z1)
			var v2 := Vector3(p.x, p.y, z2)
			var v3 := Vector3(q.x, q.y, z2)
			var v4 := Vector3(q.x, q.y, z1)
			quad(v1, v2, v3, v4, tint)
			quad(v4, v3, v2, v1, tint)


func festoons(a: Vector3, b: Vector3, color: Color) -> void:
	var n := ceili(a.distance_to(b) / 1.1)
	for i in n:
		var left := a.lerp(b, float(i) / n) - Vector3.UP * sin(PI * i / n) * 1.22
		var right := a.lerp(b, float(i + 1) / n) - Vector3.UP * sin(PI * (i + 1) / n) * 1.22
		var tip := left.lerp(right, .54) + Vector3(.15, -.72, .08)
		var tint: Color = [color, CREAM, SAFFRON, RED][i % 4]
		beam(left, right, .038, WOOD)
		tri(left.lerp(right, .1), left.lerp(right, .92), tip, tint, Finish.CLOTH)
		tri(left.lerp(right, .92), left.lerp(right, .1), tip, tint, Finish.CLOTH)
