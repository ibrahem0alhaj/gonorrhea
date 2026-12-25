extends "res://maps/masonry.gd"
## Small shapes are batched per room. Gameplay solids and their finishes share
## one set of dimensions, including the heavy pawn's approach to each counter.

const Mason := preload("res://maps/masonry.gd")
const ARABIC := preload("res://maps/lettering/tajawal/Tajawal-Bold.ttf")
const LATIN := preload("res://ui/menu/BarlowSemiCondensed-SemiBold.ttf")
const SIDES := [-1, 1]
const WHITE := Color("fffaf1")
const STONE := Color("e7decd")
const INK := Color("17354a")
const SLATE := Color("476278")
const MINT := Color("1bb1a8")
const TEAL := Color("08797f")
const BLUE := Color("216baa")
const CORAL := Color("e96a3b")
const SAFFRON := Color("ffba39")
const OAK := Color("cb8c55")
const WALNUT := Color("754632")
const BRASS := Color("edb96b")
const LED := Color("ffe4af")
const ICE := Color("99edff")
const GLASS := Color("7bd3e4")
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


func sign_at(at: Vector3, message: String, height: float, color: Color, yaw := 0.,
		arabic := false, width := 10.) -> void:
	var text := Label3D.new()
	text.font = ARABIC if arabic else LATIN
	text.font_size = 96
	var pixels := text.font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
	text.pixel_size = minf(height / 96., width / pixels)
	text.outline_size = 0
	text.double_sided = false
	text.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	text.modulate = color
	if arabic:
		text.language = "ar"
		text.text_direction = TextServer.DIRECTION_RTL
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


func planter(base: Vector3, radius := .63, height := 1.8) -> void:
	var shape := CylinderShape3D.new()
	shape.height = .78
	shape.radius = radius
	collider(base + Vector3.UP * .39, shape)
	drum(base, radius * .78, radius, .77, WHITE, 16)
	drum(base + Vector3.UP * .68, radius, radius, .055, BRASS, 16, Finish.TILE)
	drum(base + Vector3.UP * .77, radius * .90, radius * .90, .025, WALNUT, 16)
	leaves(base + Vector3.UP * .79, height)


func leaves(base: Vector3, height: float) -> void:
	for i in 15:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, i * 2.39996)
		var h := height * (.53 + .47 * (i % 5) / 4.)
		var w := dir.cross(Vector3.UP) * height * .059
		var bend := dir * height * (.71 - h / height * .48)
		var mid := base + bend * .46 + Vector3.UP * h * .77
		var tip := base + bend + Vector3.UP * h * .92
		var spine := mid + Vector3.UP * height * .059
		var tint: Color = [Color("18755c"), Color("559852"), Color("94bb54"), Color("278568")][i % 4]
		for s: int in SIDES:
			var edge := mid + w * s
			tri(base, spine, edge, tint, Finish.FROND)
			tri(edge, spine, base, tint.darkened(.17), Finish.FROND)
			tri(spine, tip, edge, tint, Finish.FROND)
			tri(edge, tip, spine, tint.darkened(.12), Finish.FROND)


func couch(base: Vector3, length: float, tint: Color, facing: int) -> void:
	# The back follows the outside edge so players can slide alongside the seat.
	solid(base + Vector3.UP * .27, Vector3(length, .54, 1.04))
	cornice(base, Vector3(length - .2, .19, .84), .12, INK)
	cornice(base + Vector3.UP * .15, Vector3(length, .39, 1.04), .22, tint, Finish.CLOTH)
	var back := base + Vector3(0, .5, -.39 * facing)
	cornice(back, Vector3(length, .47, .26), .11, tint.darkened(.08), Finish.CLOTH)
	solid(back + Vector3.UP * .24, Vector3(length, .46, .26))
	for i in range(1, 3):
		box(base + Vector3(length * (i / 3. - .5), .541, .09 * facing),
				Vector3(.018, .004, .79), tint.darkened(.33))


func screen(base: Vector3, tint: Color, face := 1) -> void:
	box(base + Vector3.UP * .026, Vector3(.39, .052, .26), SLATE)
	box(base + Vector3.UP * .18, Vector3(.081, .29, .08), SLATE)
	var panel := base + Vector3.UP * .42
	box(panel, Vector3(.8, .49, .08), INK)
	box(panel + Vector3.BACK * face * .044, Vector3(.74, .42, .012), Color("0e2031"))
	var path := [0.,0.,.045,0.,0.,-.061,.135,-.094,0.,0.,.045,0.,0.]
	for i in range(1, path.size()):
		rod(panel + Vector3((i - 7) * .054, path[i-1], face * .054),
				panel + Vector3((i - 6) * .054, path[i], face * .054), .014, tint, Finish.LAMP)
	solid(panel, Vector3(.8, .49, .08))
