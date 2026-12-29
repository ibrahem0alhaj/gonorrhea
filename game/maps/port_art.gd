extends "res://maps/harbor_scenery.gd"
## Port Said's playable districts. Wall relief stays shallow at player height.

const SIGN_FONT := preload("res://maps/lettering/ArefRuqaa-Bold.ttf")


# Painted shop and street signs. Work in the board plane so the carving,
# lettering and brass end pieces all turn together on the two gatehouses.
func signboard(parent: Node3D, pos: Vector3, title: String, accent: Color,
		yaw := 0.0, width := 3.94) -> void:
	var frame := Basis(Vector3.UP, yaw)
	var brass := SAFFRON
	var walnut := INK
	var enamel := accent.lerp(INDIGO, .68)
	var half := width * .5
	# The timber backing seats against the wall behind the raised tablet.
	box(pos - frame.z * .06, Vector3(width - .31, .77, .24), walnut, Finish.TIMBER, frame)
	_tablet(pos, frame, half, .448, .068, walnut)
	_tablet(pos, frame, half - .04, .415, .077, brass)
	_tablet(pos, frame, half - .062, .393, .086, enamel)
	for s: int in [-1, 1]:
		var center := pos + frame.x * (half - .393) * s + frame.z * .093
		# Eight-pointed flower between a pair of small leaf-shaped strokes.
		for i in 8:
			var angle := i * PI * .25
			var ray := frame.x * cos(angle) + Vector3.UP * sin(angle)
			var tangent := frame.z.cross(ray)
			quad(center + ray * .043, center + ray * .105 - tangent * .037,
					center + ray * .198, center + ray * .105 + tangent * .037, brass)
		var tip := center - frame.x * s * .25
		var extent := frame.x * s * .33
		var stroke := Vector3.UP * .034
		quad(tip, tip - extent * .5 + stroke * s, tip - extent, tip - extent * .5 - stroke * s, brass)
		for h: int in [-1, 1]:
			var stud := pos + frame * Vector3((half - .215) * s, h * .253, .102)
			box(stud, Vector3(.041, .041, .025), brass, Finish.PAINT,
					frame * Basis(Vector3.BACK, PI * .25))
	var label := Label3D.new()
	label.font = SIGN_FONT
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.font_size = 160
	label.language = "ar"
	label.text_direction = TextServer.DIRECTION_RTL
	var advance := SIGN_FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 160,
			TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_RTL).x
	label.pixel_size = minf(.00288, (width - 2.17) / advance)
	label.modulate = CREAM
	label.outline_size = 2
	label.outline_modulate = Color("361f14")
	label.text = title
	label.double_sided = false
	label.position = pos + frame.z * .113 + Vector3.UP * .065
	label.rotation.y = yaw
	parent.add_child(label)


func _tablet(pos: Vector3, frame: Basis, x: float, h: float, depth: float, tone: Color) -> void:
	var center := pos + frame.z * depth
	var outline := PackedVector2Array([Vector2(x, h-.136), Vector2(x-.136, h), Vector2(.48, h),
		Vector2(.29, h+.058), Vector2(0, h+.111), Vector2(-.29, h+.058), Vector2(-.48, h),
		Vector2(-x+.136, h), Vector2(-x, h-.136), Vector2(-x, -h+.136), Vector2(-x+.136, -h),
		Vector2(x-.136, -h), Vector2(x, -h+.136)])
	for i in outline.size():
		var a := center + frame.x * outline[i-1].x + Vector3.UP * outline[i-1].y
		var b := center + frame.x * outline[i].x + Vector3.UP * outline[i].y
		tri(center, a, b, tone)
		if depth < .07:
			quad(a, a - frame.z * .12, b - frame.z * .12, b, tone, Finish.TIMBER)


func star() -> void:
	# A screen-printed wind rose with folded rays and a border of breaking waves.
	# Markings stay flush with the original plaza disc.
	var at := Vector3.UP * .021
	drum(Vector3.UP * .001, 5.8, 5.8, .012, INDIGO, 64)
	band(at, 5.52, 5.8, INK, 64)
	band(at, 5.3, 5.52, SAFFRON, 64)
	band(at, 4.45, 5.3, LAGOON, 64)
	band(at, 4.34, 4.45, FOAM, 64)
	band(at, 1.05, 4.11, CREAM, 64)
	band(at, .83, 1.05, INK, 64)
	band(at, .02, .83, RED, 32)
	at += Vector3.UP * .006
	for i in 32:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 32)
		var b := a.rotated(Vector3.UP, TAU / 32)
		var mid := a.lerp(b, .57)
		tri(at + a * 4.53, at + mid * 5.26, at + mid * 4.53, FOAM)
		tri(at + mid * 4.53, at + mid * 5.26, at + b * 4.53, TEAL)
	for i in 16:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16)
		var b := a.rotated(Vector3.UP, TAU / 32)
		var c := a.rotated(Vector3.UP, -TAU / 32)
		var extent := 4.33 if i % 4 == 0 else (3.45 if i % 2 == 0 else 2.59)
		var fold := at + a * 1.02
		var outer := at + a * extent
		var tip := at + a * 1.63
		var bright := SAFFRON if i % 4 == 0 else TEAL
		var dark := RED if i % 4 == 0 else (INDIGO if i % 2 == 0 else LAGOON)
		quad(fold, at + c * 1.9, outer, at + b * 1.9, INK)
		var raise := Vector3.UP * .005
		tri(tip + raise, at + c * 1.9 + raise, outer + raise, bright)
		tri(tip + raise, outer + raise, at + b * 1.9 + raise, dark)
		if i % 2:
			quad(at + a * 3.09, at + c.lerp(a, .63) * 3.52, at + a * 3.97,
				at + b.lerp(a, .63) * 3.52, PLANK)
	for i in 4:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 4)
		var b := a.rotated(Vector3.UP, TAU / 8)
		tri(at, at + a * .72, at + b * .28, CREAM)
		tri(at, at + b * .28, at + a.rotated(Vector3.UP, TAU / 4) * .72, SAFFRON)


func route(pos: Vector3, along: Vector3, color: Color) -> void:
	var right := along.cross(Vector3.UP).normalized()
	var thickness := along * .206
	for i in 2:
		var tip := pos + along * i * .66
		var a := tip - right * .94 - along * .5
		var b := tip + right * .94 - along * .5
		quad(a, a - thickness, tip - thickness, tip, color)
		quad(tip, tip - thickness, b - thickness, b, color)


func roofline(base: Vector3, size: Vector3, accent: Color, tower: bool, shop: bool) -> void:
	var roof := base + Vector3.UP * size.y
	cornice(roof - Vector3.UP * .72, Vector3(size.x + .12, .38, size.z + .12), .22, accent)
	cornice(roof - Vector3.UP * .36, Vector3(size.x + .28, .17, size.z + .28), .28, WOOD)
	cornice(roof - Vector3.UP * .19, Vector3(size.x + .52, .2, size.z + .52), .37, CREAM)
	for i in 4:
		var frame := Basis(Vector3.UP, i * PI * .5)
		var width := size.x if i % 2 == 0 else size.z
		var at := base + frame.z * (size.z if i % 2 == 0 else size.x) * .5
		if shop and i == 0:
			continue
		if size.y >= 6.4:
			if width > 5.6:
				_balcony(at + Vector3.UP * (size.y - 2.72), frame, minf(4.18, width - 1.83), accent)
			else:
				for s: int in [-1, 1]:
					_shutter(at + frame.x * s * .79 + Vector3.UP * (size.y - 1.85), frame, WOOD)
		elif size.y > 5:
			for j in 3:
				box(at + frame.x * (j - 1) * .74 + Vector3.UP * 3.96 + frame.z * .02,
					Vector3(.39, .41, .086), INK, Finish.PAINT, frame)
		for j in floori(width / .68):
			var p := at + frame.x * (j - (floorf(width / .68) - 1) * .5) * .68
			box(p + Vector3.UP * (size.y - .63) + frame.z * .106, Vector3(.13, .25, .35), WOOD, Finish.PAINT, frame)
		if tower:
			var count := maxi(1, floori((width - 1.05) / 1.27))
			for j in count:
				var shift := (j - (count - 1) * .5) * 1.27
				var p := at + frame.x * shift - frame.z * .13
				cornice(p + Vector3.UP * size.y, Vector3(.6, .51, .59), .105, CREAM, Finish.STUCCO)
	if tower:
		wind_tower(roof, 2.8, 3.8 if size.y > 6 else 3.1, accent)
	else:
		cornice(roof, Vector3(size.x - .38, .22, size.z - .38), .39, STONE, Finish.STONE)


func _balcony(at: Vector3, frame: Basis, width: float, accent: Color) -> void:
	var face := at + frame.z * .67
	box(at + frame.z * .33, Vector3(width, .18, .84), WOOD, Finish.TIMBER, frame)
	box(at + frame.z * .28 + Vector3.UP * .9, Vector3(width - .28, 1.71, .58), INK, Finish.PAINT, frame)
	box(at + frame.z * .35 + Vector3.UP * 1.75, Vector3(width + .23, .19, 1.14), PLANK, Finish.PAINT, frame)
	for s: int in [-1, 1]:
		var offset := frame.x * s * (width * .5 - .23)
		beam(at + offset - Vector3.UP * .45, face + offset, .134, WOOD)
		box(face + offset + Vector3.UP * .85, Vector3(.14, 1.7, .14), WOOD, Finish.PAINT, frame)
	var span := (width - .62) / 9
	for i in 9:
		var p := face + frame.x * (i - 4) * span
		box(p + Vector3.UP * .365, Vector3(span - .027, .58, .08), accent, Finish.TIMBER, frame)
		for s: int in [-1, 1]:
			var side := frame.x * span * .5 * s
			beam(p + side + Vector3.UP * .7, p - side + Vector3.UP * 1.57, .047, PLANK)
	for h: float in [.68, 1.59]:
		box(face + Vector3.UP * h, Vector3(width - .31, .096, .138), WOOD, Finish.PAINT, frame)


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
	box(at + frame.z * .04, Vector3(.95, 1.21, .1), INK, Finish.WINDOW, frame)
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
		# Bent canvas facets catch the sun. Ink and lining continue around the hem.
		var fold := p + extent * .65 + Vector3.UP * .135
		quad(p, fold, fold + step, p + step, tint)
		quad(fold, p + extent, p + extent + step, fold + step, tint.lerp(INDIGO, .21))
		quad(p, p + step, fold + step, fold, tint.lerp(INDIGO, .48))
		quad(fold, fold + step, p + extent + step, p + extent, tint.lerp(INDIGO, .48))
		var hem := p + extent
		var l := hem - Vector3.UP * .18
		var r := l + step
		var low := hem + step * .5 - Vector3.UP * .34
		quad(l, r, hem + step, hem, tint)
		tri(l, low, r, tint)
		quad(hem, hem + step, r, l, tint.lerp(INDIGO, .35))
		tri(r, low, l, tint.lerp(INDIGO, .35))
		var drop := Vector3.DOWN * .06
		quad(l + drop, low + drop, low, l, INK)
		quad(low + drop, r + drop, r, low, INK)
		box(hem + step * .5, Vector3(width / 11, .054, .044), SAFFRON, Finish.PAINT, frame)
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
	var tall := size.y > 2
	var band_height := .33 if tall else .23
	var cap := Vector3.UP * (size.y - .16)
	cornice(base, Vector3(size.x, size.y - .16 - band_height, size.z), .18, STONE, Finish.STONE)
	cornice(base + cap - Vector3.UP * band_height,
		Vector3(size.x + .046, band_height, size.z + .046), .2, accent, Finish.TILE)
	cornice(base + cap, Vector3(size.x + .16, .16, size.z + .16), .22, CREAM)
	if not tall:
		return
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			var corner := base + Vector3(x * (size.x * .5 - .22), 0, z * (size.z * .5 - .22))
			cornice(corner, Vector3(.56, size.y - .171, .56), .1, CREAM, Finish.STONE)
	for i in 4:
		var frame := Basis(Vector3.UP, i * PI * .5)
		var width := size.x if i % 2 == 0 else size.z
		var depth := size.z if i % 2 == 0 else size.x
		# Leave a full joint at the two piers, even on the narrow end caps.
		var span := width - 1.18
		var count := maxi(1, floori(span / .68))
		var pitch := span / count
		var center := base + frame.z * (depth * .5 + .026) + Vector3.UP * (size.y - .49) * .5
		box(center, Vector3(span, .86, .072), accent, Finish.TILE, frame)
		for y: float in [-.46, .46]:
			box(center + Vector3.UP * y, Vector3(span, .06, .088), CREAM, Finish.PAINT, frame)
		for j in count:
			var p := center + frame.x * pitch * (j - (count - 1) * .5)
			var diamond := frame * Basis(Vector3.BACK, PI * .25)
			box(p + frame.z * .049, Vector3(.39, .39, .035), CREAM, Finish.PAINT, diamond)
			box(p + frame.z * .077, Vector3(.24, .24, .033), INK, Finish.PAINT, diamond)
			box(p + frame.z * .099, Vector3(.11, .11, .026), SAFFRON, Finish.PAINT, diamond)


func crate(base: Vector3, size: Vector3) -> void:
	# Keep the inset boards separate from posts and battens on every face.
	var h := size.y
	var edge := size.x * .5 - .082
	var stain := LAGOON if base.x < 0. else WOOD
	box(base + Vector3.UP * (h - .047) * .5, size - Vector3(.103, .047, .103), stain, Finish.TIMBER)
	for i in 4:
		var frame := Basis(Vector3.UP, i * PI * .5)
		var face := base + frame.z * (edge + .035)
		var post := base + (frame.x + frame.z) * edge
		box(post + Vector3.UP * h * .5, Vector3(.164, h, .164), PLANK)
		for y: float in [.085, h - .085]:
			box(face + Vector3.UP * y, Vector3(size.x - .328, .17, .111), PLANK, Finish.PAINT, frame)
			for s: int in [-1, 1]:
				var nail := face + frame.x * s * edge + frame.z * .056 + Vector3.UP * y
				box(nail, Vector3(.047, .047, .031), INK, Finish.PAINT, frame)
		var inset := frame.x * (edge - .082)
		beam(face - inset + Vector3.UP * .16, face + inset + Vector3.UP * (h - .16), .16, PLANK)
		var across := frame.x * (edge - .11)
		var lower := face + frame.z * .01 + Vector3.UP * .19
		tri(lower + across, lower + across + Vector3.UP * (h - .41), lower - across, stain.lerp(INK, .39))
		if h > 2:
			# Stencilled dhow stamp. The two sails face the positive local X axis.
			var pos := face + frame.z * .018 - inset * .54 + Vector3.UP * (h - .66)
			_dhow_stamp(pos, frame, .43, CREAM)
			for j in 3:
				var stripe := lower + across * .78 + frame.z * .018 + Vector3.UP * (.21 + j * .165)
				quad(stripe - frame.x * .29, stripe, stripe + frame * Vector3(.055,.09,0),
					stripe + frame * Vector3(-.235,.09,0), SAFFRON)


func _dhow_stamp(center: Vector3, frame: Basis, scale: float, color: Color) -> void:
	var x := frame.x * scale
	var y := frame.y * scale
	tri(center - x * .76 - y * .25, center - x * .08 - y * .25, center - x * .08 + y, color)
	tri(center + x * .05 - y * .25, center + x * .79 - y * .25, center + x * .05 + y * .68, SAFFRON)
	quad(center - x * .66 - y * .8, center + x * .56 - y * .8, center + x - y * .39,
		center - x - y * .39, color)


func arch(at: Vector3, width: float, height: float) -> void:
	var origin := at + Vector3.UP * (height - 1.1) + Vector3.BACK * .025
	for i in 16:
		var u := PI * i / 16
		var v := PI * (i + 1) / 16
		var a := Vector3(width * .5 * cos(u), sin(u), 0)
		var b := Vector3(width * .5 * cos(v), sin(v), 0)
		var upper_a := Vector3(a.x, 1.11, 0)
		var upper_b := Vector3(b.x, 1.11, 0)
		quad(origin + a, origin + upper_a, origin + upper_b, origin + b, INDIGO)
		quad(origin + b - Vector3.BACK * .36, origin + upper_b - Vector3.BACK * .36,
			origin + upper_a - Vector3.BACK * .36, origin + a - Vector3.BACK * .36, STONE)
		quad(origin + a, origin + b, origin + b - Vector3.BACK * .36, origin + a - Vector3.BACK * .36, CREAM)
		var trim := origin + Vector3.BACK * .085
		var da := Vector3(cos(u), sin(u), 0)
		var db := Vector3(cos(v), sin(v), 0)
		var tint := TEAL if i % 2 == 0 else LAGOON
		if i in [7, 8]:
			tint = RED
		quad(trim + a, trim + a + da * .11, trim + b + db * .11, trim + b, INK)
		quad(trim + a + da * .11, trim + a + da * .38, trim + b + db * .38, trim + b + db * .11, tint)
		quad(trim + a + da * .38, trim + a + da * .46, trim + b + db * .46, trim + b + db * .38, SAFFRON)
		var gloss := trim + Vector3.BACK * .012
		tri(gloss + a + da * .11, gloss + a + da * .38,
			gloss + a.lerp(b, .64) + da.lerp(db, .64) * .38, CREAM if i % 2 else FOAM)
		quad(trim + a, trim + b, origin + b, origin + a, CREAM)


func bridge(at: Vector3) -> void:
	for s: int in [-1, 1]:
		var edge := at + Vector3.RIGHT * (s * 2.86)
		box(edge - Vector3.UP * .2, Vector3(.36, .42, 17.94), PLANK)
		box(edge - Vector3.UP * .58, Vector3(.38, .31, 17.94), RED)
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
