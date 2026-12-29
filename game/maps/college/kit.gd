extends "res://maps/masonry.gd"
## Small shapes are batched per room. Gameplay solids and their finishes share
## one set of dimensions, including the heavy pawn's approach to each counter.

const Mason := preload("res://maps/masonry.gd")
const ContactShadow := preload("res://maps/contact_shadow.gd")
const ARABIC := preload("res://maps/lettering/tajawal/Tajawal-Bold.ttf")
const LATIN := preload("res://ui/menu/BarlowSemiCondensed-SemiBold.ttf")
const SIDES := [-1, 1]
const WHITE := Color("fff6df")
const STONE := Color("d8e3fc")
const INK := Color("1c1439")
const SLATE := Color("393668")
const MINT := Color("18eac7")
const TEAL := Color("078c9f")
const BLUE := Color("374cdd")
const CORAL := Color("ff5824")
const SAFFRON := Color("ffcb24")
const OAK := Color("ffae59")
const WALNUT := Color("8f352f")
const BRASS := Color("ffad21")
const AZURE := Color("3caaff")
const INDIGO := Color("302b88")
const PUNCH := Color("cb214d")
const LED := Color("ffe4af")
const ICE := Color("99edff")
const GLASS := Color("48dcf0")
const GALLERY := 4.4
const WATER_WALL := 12

var geometry: Node3D
var scenery: Node3D
var paint: ShaderMaterial
var glazing := Mason.new()
var glass: StandardMaterial3D


func _init(arena: Node3D, surface: ShaderMaterial, clear: StandardMaterial3D) -> void:
	geometry = arena.get_node("Geometry")
	scenery = arena.get_node("Scenery")
	paint = surface
	glass = clear


func finish(title: String) -> void:
	bake(scenery, title, paint)
	if not glazing.vertices.is_empty():
		glazing.bake(scenery, title + "Glass", glass)
		var pane := scenery.get_child(-1) as MeshInstance3D
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func collider(at: Vector3, shape: Shape3D, title := "", yaw := 0.) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = GameContract.WORLD_LAYER
	body.collision_mask = 0
	body.position = at
	body.rotation.y = yaw
	if title:
		body.name = title
	var hit := CollisionShape3D.new()
	hit.name = "Collider"
	hit.shape = shape
	body.add_child(hit)
	geometry.add_child(body)
	return body


func solid(at: Vector3, size: Vector3, title := "", yaw := 0.) -> StaticBody3D:
	var shape := BoxShape3D.new()
	shape.size = size
	return collider(at, shape, title, yaw)


func block(at: Vector3, size: Vector3, tint: Color, surface := Finish.PAINT, title := "") -> void:
	box(at, size, tint, surface)
	var body := solid(at, size, title)
	if surface == Finish.TIMBER:
		body.add_to_group(&"timber")


func sign_at(at: Vector3, message: String, height: float, color: Color, yaw: float,
		arabic: bool, width: float) -> void:
	var text := Label3D.new()
	text.font = ARABIC if arabic else LATIN
	text.font_size = 96
	# Every plaque has a clear width. Fit the shaped line, including joined
	# Arabic glyphs, using the same direction the sign will render with.
	text.text_direction = TextServer.DIRECTION_RTL if arabic else TextServer.DIRECTION_LTR
	var pixels := text.font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1,
			text.font_size, TextServer.JUSTIFICATION_NONE, text.text_direction).x
	text.pixel_size = minf(height / text.font_size, width / pixels)
	text.outline_size = 0
	text.double_sided = false
	text.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	text.modulate = color
	if arabic:
		text.language = "ar"
	text.position = at
	text.rotation.y = yaw
	text.text = message
	scenery.add_child(text)


func pool(at: Vector3, tint: Color, radius: float, power: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = tint
	light.omni_range = radius
	light.omni_attenuation = 1.04
	light.light_energy = power * .53
	light.light_specular = 0.
	light.distance_fade_enabled = true
	light.distance_fade_begin = 32.
	light.distance_fade_length = 14.
	scenery.add_child(light)


func rod(a: Vector3, b: Vector3, width: float, tint: Color, surface := Finish.PAINT) -> void:
	var axis := (b - a).normalized()
	var up := Vector3.RIGHT if absf(axis.y) > .99 else Vector3.UP
	box((a + b) * .5, Vector3(width, width, a.distance_to(b) + width * .21),
			tint, surface, Basis.looking_at(axis, up))


func hoop(center: Vector3, radius: float, width: float, tint: Color, surface: int, sides := 48) -> void:
	var a := center + Vector3.RIGHT * radius
	for i in range(1, sides + 1):
		var b := center + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / sides) * radius
		rod(a, b, width, tint, surface)
		a = b


# Draw a flat illustration directly into its room mesh. Local +Z faces
# the viewer, +Y is up and the layers follow a sign's orientation.
func decal(plane: Transform3D, shape: PackedVector2Array, tint: Color, depth := 0.) -> void:
	var indices := Geometry2D.triangulate_polygon(shape)
	var points := PackedVector3Array()
	for p in shape:
		points.append(plane * Vector3(p.x, p.y, depth))
	for i in range(0, indices.size(), 3):
		tri(points[indices[i]], points[indices[i+1]], points[indices[i+2]], tint)


func disc(plane: Transform3D, radius: float, tint: Color, depth := 0.) -> void:
	var center := plane * Vector3(0, 0, depth)
	var right := plane.basis.x * radius
	var up := plane.basis.y * radius
	var last := center + right
	for i in range(1, 33):
		var pt := center + right * cos(TAU*i/32.) + up * sin(TAU*i/32.)
		tri(center, last, pt, tint)
		last = pt


func symbol(plane: Transform3D, clinical: bool) -> void:
	# A cut-paper heart for the clinic, an open spine for the library.
	disc(plane, 1., INK)
	disc(plane, .91, MINT if clinical else SAFFRON, .009)
	disc(plane, .83, INDIGO, .016)
	if clinical:
		decal(plane, [Vector2(-.69,.18),Vector2(-.56,.46),Vector2(-.29,.57),Vector2(0,.4),
				Vector2(.29,.57),Vector2(.56,.46),Vector2(.69,.18),Vector2(.6,-.13),
				Vector2(0,-.68),Vector2(-.6,-.13)], CORAL, .024)
		decal(plane, [Vector2(-.69,.18),Vector2(-.56,.46),Vector2(-.29,.57),Vector2(0,.4),
				Vector2(-.4,.3),Vector2(-.54,.01)], SAFFRON, .031)
		var pulse := PackedVector2Array([Vector2(-1.,0),Vector2(-.24,0),Vector2(-.09,.29),
				Vector2(.06,-.26),Vector2(.2,.09),Vector2(.32,0),Vector2(1.,0)])
		for width: float in [.08,.038]:
			for outline in Geometry2D.offset_polyline(pulse, width, Geometry2D.JOIN_MITER):
				decal(plane, outline, INK if width>.05 else WHITE, .05 - width*.11)
	else:
		for s: int in SIDES:
			decal(plane, [Vector2(0,-.48),Vector2(.7*s,-.34),Vector2(.7*s,.32),
					Vector2(0,.11)], MINT, .024)
			decal(plane, [Vector2(.035*s,-.38),Vector2(.56*s,-.21),Vector2(.56*s,.46),
					Vector2(.23*s,.39),Vector2(.035*s,.27)], WHITE, .032)
			for y: float in [.075, -.08]:
				decal(plane, [Vector2(.14*s,y),Vector2(.44*s,y+.105),
						Vector2(.44*s,y+.16),Vector2(.14*s,y+.055)], INDIGO, .04)


func planter(base: Vector3, radius := .63, height := 1.8) -> void:
	var shape := CylinderShape3D.new()
	shape.height = .78
	shape.radius = radius
	collider(base + Vector3.UP * .39, shape)
	drum(base, radius * .77, radius * .835, .17, INK, 12)
	drum(base + Vector3.UP * .17, radius * .835, radius * .97, .475, BLUE, 12)
	drum(base + Vector3.UP * .645, radius * .97, radius, .038, WHITE, 12)
	drum(base + Vector3.UP * .683, radius, radius, .087, SAFFRON, 12, Finish.TILE)
	drum(base + Vector3.UP * .77, radius * .90, radius * .90, .025, INK, 12)
	leaves(base + Vector3.UP * .79, height)


func leaves(base: Vector3, height: float) -> void:
	for i in 15:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, i * 2.39996)
		var h := height * (.53 + .47 * (i % 5) / 4.)
		var w := dir.cross(Vector3.UP) * height * .084
		var bend := dir * height * (.71 - h / height * .48)
		var mid := base + bend * .46 + Vector3.UP * h * .77
		var tip := base + bend + Vector3.UP * h * .92
		var spine := mid + Vector3.UP * height * .059
		var tint: Color = [Color("00c599"), Color("2bd779"), Color("bfe742"), Color("009dab")][i % 4]
		for s: int in SIDES:
			var edge := mid + w * s
			var green := tint if s>0 else tint.lerp(INDIGO,.45)
			tri(base, spine, edge, green, Finish.FROND)
			tri(edge, spine, base, green.darkened(.17), Finish.FROND)
			tri(spine, tip, edge, green, Finish.FROND)
			tri(edge, tip, spine, green.darkened(.12), Finish.FROND)


func couch(base: Vector3, length: float, tint: Color, facing: int) -> void:
	# The back follows the outside edge so players can slide alongside the seat.
	solid(base + Vector3.UP * .27, Vector3(length, .54, 1.04))
	cornice(base, Vector3(length - .2, .19, .84), .12, INK)
	cornice(base + Vector3.UP * .15, Vector3(length, .39, 1.04), .22, tint, Finish.CLOTH)
	cornice(base + Vector3.UP * .21, Vector3(length+.005, .045, 1.05), .22, INK)
	var back := base + Vector3(0, .5, -.39 * facing)
	cornice(back, Vector3(length, .47, .26), .11, tint.lerp(INDIGO,.3), Finish.CLOTH)
	for s: int in SIDES:
		var pad := back + Vector3(.5*(length-.35)*s, .245, .136*facing)
		box(pad, Vector3(.13,.43,.014), SAFFRON, Finish.CLOTH, Basis(Vector3.BACK, -.37))
	solid(back + Vector3.UP * .24, Vector3(length, .46, .26))
	for i in range(1, 3):
		box(base + Vector3(length * (i / 3. - .5), .541, .09 * facing),
				Vector3(.018, .004, .79), tint.darkened(.33))


func workstation(top: Vector3, check_in := false) -> void:
	# A single direction puts the display, keyboard, mouse and chair on the
	# same side of the desk. Readers sit by the windows, visitors in the hall.
	var toward := Vector3.BACK if check_in else Vector3.FORWARD
	var right := Vector3.UP.cross(toward)
	var foot := top - toward*.16
	var panel := foot + Vector3.UP*.43
	cornice(foot,Vector3(.39,.045,.252),.046,SLATE,Finish.TILE)
	box(foot + Vector3.UP*.126,Vector3(.09,.18,.074),SLATE,Finish.TILE)
	block(panel,Vector3(.858,.504,.075),INK)
	# The vented rear casing and its stand are visible from the door.
	var rear := panel - toward*.052
	box(rear,Vector3(.61,.32,.034),SLATE)
	box(rear - toward*.024 - Vector3.UP*.131,Vector3(.092,.246,.04),INK)
	for i in 9:
		box(rear - toward*.021 + Vector3((i-4)*.055,.102,0),Vector3(.031,.015,.012),INK)
	var lcd := panel + toward*.046
	box(lcd,Vector3(.799,.441,.019),Color("102b41"))
	var face := lcd + toward*.015
	box(face + Vector3.UP*.184,Vector3(.788,.059,.013),TEAL,Finish.LAMP)
	# A check-in cross or a pair of open pages beside a short list.
	var icon := face - right*.213 - Vector3.UP*.018
	if check_in:
		box(icon,Vector3(.176,.062,.012),ICE,Finish.LAMP)
		for s: int in SIDES:
			box(icon + Vector3.UP*.06*s,Vector3(.062,.058,.012),ICE,Finish.LAMP)
	else:
		for s: int in SIDES:
			box(icon + Vector3.RIGHT*.068*s,Vector3(.114,.153,.012),LED,Finish.LAMP,
					Basis(Vector3.BACK,.15*s))
	for i in 3:
		var line := face + right*(.154 - .023*i) + Vector3.UP*(.057 - .065*i)
		box(line,Vector3(.332-.046*i,.022,.012),ICE if i == 0 else SLATE,Finish.LAMP)
	var keys := top + toward*.366
	cornice(keys,Vector3(.576,.027,.213),.024,INK)
	for row in 4:
		for col in 11:
			var cap := SAFFRON if col == 10 else WHITE if row == 0 else BLUE
			box(keys + Vector3((col-5)*.049,.032,(row-1.5)*.044),Vector3(.041,.012,.034),cap)
	var mouse := keys + right*.432
	cornice(mouse,Vector3(.196,.012,.231),.028,TEAL)
	cornice(mouse + Vector3.UP*.012,Vector3(.092,.053,.144),.043,WHITE)
	var chair := Vector3(top.x,0,top.z) + toward*(1.096 if check_in else .928)
	_chair(chair, toward, top.y - .36, INK if check_in else TEAL)


func _chair(at: Vector3, back: Vector3, height: float, cloth: Color) -> void:
	ContactShadow.attach(scenery,at)
	var seat := at + Vector3.UP * height
	solid(at + Vector3.UP * height*.5,Vector3(.668,height,.63))
	cornice(seat - Vector3.UP*.143,Vector3(.663,.063,.609),.091,OAK,Finish.TIMBER)
	cornice(seat - Vector3.UP*.086,Vector3(.669,.086,.617),.103,cloth,Finish.CLOTH)
	for s: int in SIDES:
		var side := Vector3.RIGHT*.243*s
		for d: int in SIDES:
			rod(at + side*1.12 + back*.263*d,seat + side + back*.202*d - Vector3.UP*.13,
					.048,INK,Finish.TILE)
		rod(seat + side + back*.203 - Vector3.UP*.113,
				seat + side + back*.327 + Vector3.UP*.441,.042,INK,Finish.TILE)
	if height > .65:
		box(at - back*.237 + Vector3.UP*.264,Vector3(.53,.044,.041),BRASS,Finish.TILE)
	var rest := seat + back*.319 + Vector3.UP*.119
	cornice(rest,Vector3(.669,.394,.126),.06,cloth,Finish.CLOTH)
	cornice(rest + Vector3.UP*.389,Vector3(.677,.048,.131),.061,OAK,Finish.TIMBER)
	solid(rest + Vector3.UP*.216,Vector3(.677,.438,.132))


func stool(at: Vector3, tint: Color) -> void:
	ContactShadow.attach(scenery,at)
	var shape := CylinderShape3D.new()
	shape.radius = .306
	shape.height = .74
	collider(at + Vector3.UP*.37,shape)
	drum(at,.291,.231,.06,INK,16,Finish.TILE)
	drum(at + Vector3.UP*.06,.069,.054,.55,SLATE,12,Finish.TILE)
	hoop(at + Vector3.UP*.267,.205,.032,BRASS,Finish.TILE,12)
	box(at + Vector3.UP*.267,Vector3(.406,.032,.027),BRASS,Finish.TILE)
	drum(at + Vector3.UP*.61,.264,.3,.052,OAK,16,Finish.TIMBER)
	drum(at + Vector3.UP*.662,.306,.295,.078,tint,16,Finish.CLOTH)
