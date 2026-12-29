extends RefCounted
## Ground-floor walk-throughs. Build in local space, then apply the same yaw
## to the art and to every section of the solid wall. +Z is the front.
const Art := preload("res://maps/street_life.gd")
const Finish := Art.Finish
enum Kind { SHOP, GUARD, GRILL, PALACE, LIGHTHOUSE }
enum Opening { WALL, DOOR, WINDOW, COUNTER }
const THICK := .32
const HEIGHT := 3.72
const DOOR := 2.62
const WINDOW := 1.96

var art: Art
var collider: Callable
var arch_spans: Array[Vector2i] = []
var arch_faces := PackedVector3Array()
var base: Vector3
var yaw: float
var accent: Color
var size: Vector3
var kind: Kind


func _init(builder: Art, add_body: Callable) -> void:
	art = builder
	collider = add_body


func build(parent: Node3D, origin: Vector3, dimensions: Vector3, color: Color, angle: float, purpose: Kind) -> void:
	base = origin
	size = dimensions
	accent = color
	yaw = angle
	kind = purpose
	var start := art.vertices.size()
	for side in 4:
		var width := size.x if side % 2 == 0 else size.z
		var depth := size.z if side % 2 == 0 else size.x
		var before := art.vertices.size()
		_wall(side, width, depth, _opening(side))
		art.turn(before, base, side * PI * .5)
		var corner := Vector3(signf(cos(side * PI * .5 + PI * .25)), 0, signf(sin(side * PI * .5 + PI * .25)))
		var at := base + corner * (size * .5 - Vector3.ONE * THICK * .5)
		art.cornice(at, Vector3(.42, HEIGHT - .13, .42), .117, Art.PAVERS, Finish.STONE)
		art.cornice(at, Vector3(.49, .42, .49), .126, Art.STONE, Finish.STONE)
		art.cornice(at + Vector3.UP * (HEIGHT - .13), Vector3(.51, .145, .51), .11, Art.PAVERS)
	var attic := size.y - HEIGHT
	art.cornice(base + Vector3.UP * HEIGHT, Vector3(size.x, attic, size.z), .19, Art.CREAM, Finish.STUCCO)
	_solid(Vector3(0, HEIGHT + attic * .5, 0), Vector3(size.x, attic, size.z), 0)
	_inside(parent)
	art.turn(start, base, yaw)
	# Reuse the curved stone faces after both rotations. This keeps shoulder
	# cameras and shots out of the corners above the walkable openings.
	for span in arch_spans:
		for i in range(span.x, span.y, 3):
			var a := art.vertices[art.indices[i]]
			var b := art.vertices[art.indices[i + 1]]
			var c := art.vertices[art.indices[i + 2]]
			if (b - a).cross(c - a).length_squared() > 1e-10:
				arch_faces.append_array(PackedVector3Array([a, b, c]))
	arch_spans.clear()


func _opening(side: int) -> Opening:
	var along_x := size.x >= size.z
	if (side % 2 == 1) == along_x:
		return Opening.DOOR
	match kind:
		Kind.GUARD:
			# The outer wall screens the spawn bank from crossfire.
			return Opening.DOOR if (side == 1) == (base.x < 0) else Opening.WALL
		Kind.GRILL:
			return Opening.COUNTER if side == 0 else Opening.WINDOW
		Kind.PALACE:
			return Opening.DOOR if side == 0 else Opening.WALL
		Kind.LIGHTHOUSE:
			return Opening.DOOR if side == 2 else Opening.WINDOW
	# One firing port and a solid rear display in the smaller shops.
	var front := (3 if base.x > 0 else 1) if not along_x else (2 if base.z > 0 else 0)
	return Opening.WINDOW if side == front else Opening.WALL


func _solid(local: Vector3, extent: Vector3, side: int) -> void:
	var angle := yaw + side * PI * .5
	collider.call(base + local.rotated(Vector3.UP, angle), extent, "", angle)


func _wall(side: int, width: float, depth: float, opening: Opening) -> void:
	var at := base + Vector3.BACK * depth * .5
	var aperture: float = [0., DOOR, WINDOW, 3.78][opening]
	var end := width * .5 - THICK
	var clear_top := 3.22 if opening == Opening.DOOR else 2.84 if opening == Opening.COUNTER else 2.59
	for s: int in [-1, 1]:
		var length := end - aperture * .5
		var x := s * (end + aperture * .5) * .5
		var p := at + Vector3.RIGHT * x
		_panel(p, length, 0, HEIGHT, side)
		_dado(p, length)
		if length > 2.18 and kind != Kind.GRILL and not (opening == Opening.WALL and width < 6.1):
			art._shutter(p + Vector3.UP * 1.84, Basis.IDENTITY, accent)
	# Square corner cores give the camera and shots the same continuous edge.
	_solid(Vector3(end + THICK * .5, HEIGHT * .5, (depth - THICK) * .5),
		Vector3(THICK, HEIGHT, THICK), side)
	if opening != Opening.WALL:
		_panel(at, aperture, clear_top, HEIGHT, side)
	if opening == Opening.DOOR:
		_portal(at, aperture, clear_top)
	elif opening == Opening.WINDOW:
		_panel(at, aperture, 0, 1.03, side)
		_dado(at, aperture)
		_window(at, side)
	elif opening == Opening.COUNTER:
		_panel(at, aperture, 0, 1.11, side)
		_dado(at, aperture)
		_solid(at - base + Vector3(0, 1.141, -.39), Vector3(3.88, .12, .56), side)
		art.box(at + Vector3(0, 1.141, -.39), Vector3(3.88, .12, .56), Art.PLANK, Finish.TIMBER)
		for s: int in [-1, 1]:
			_shelves(at + Vector3(s * 2.6, 0, -THICK), 2.47, side)
	else:
		_shelves(at - Vector3.BACK * THICK, width, side)
		if kind == Kind.GUARD:
			for s: int in [-1, 1]:
				art._hanging(at + Vector3(s * 3.96, 3.26, -.34), Basis(Vector3.UP, PI), accent, 2.03)
		if kind != Kind.GRILL and width >= 4.5:
			art._hanging(at + Vector3.UP * 3.34, Basis.IDENTITY, accent, 2.25)
	if kind == Kind.GUARD and width > 8:
		for s: int in [-1, 1]:
			art._hanging(at + Vector3(s * 4.6, size.y - .28, 0), Basis.IDENTITY, accent)
	if opening == Opening.WINDOW and kind == Kind.SHOP and width > 5:
		art._awning(at + Vector3.UP * 3.36, Basis.IDENTITY, minf(3.68, width - .58), accent)


func _panel(p: Vector3, width: float, bottom: float, top: float, side: int) -> void:
	var center := p + Vector3(0, (top + bottom) * .5, -THICK * .5)
	var extent := Vector3(width, top - bottom, THICK)
	art.box(center, extent, Art.CREAM, Finish.STUCCO)
	_solid(center - base, extent, side)


func _dado(p: Vector3, width: float) -> void:
	art.box(p + Vector3(0, .41, -THICK * .5), Vector3(width - .018, .8, THICK + .04), accent, Finish.TILE)
	art.box(p + Vector3(0, .842, -THICK * .5), Vector3(width - .011, .126, THICK + .096), Art.INK)
	art.box(p + Vector3(0, .904, -THICK * .5), Vector3(width - .012, .054, THICK + .105), Art.SAFFRON)


func _portal(at: Vector3, aperture: float, top: float) -> void:
	var spring := 2.54
	var origin := at + Vector3.UP * spring
	var offset := Vector3.BACK * .092
	var back := Vector3.FORWARD * (THICK + .058)
	var trim := Art.LAGOON if accent == Art.SAFFRON else Art.SAFFRON
	for s: int in [-1, 1]:
		var jamb := at + Vector3(s * (aperture * .5 + .102), 0, -THICK * .5)
		art.cornice(jamb, Vector3(.24, spring - .115, .49), .054, accent, Finish.STONE)
		art.box(jamb + Vector3.UP * 1.36, Vector3(.059, 2.13, .509), Art.CREAM)
		art.cornice(jamb, Vector3(.29, .37, .53), .064, Art.INDIGO)
		art.cornice(jamb + Vector3.UP * (spring - .16), Vector3(.32, .179, .57), .055, trim)
	var arch_start := art.indices.size()
	for i in 16:
		var u := PI * i / 16
		var v := PI * (i + 1) / 16
		var a := Vector3(cos(u) * aperture * .5, sin(u) * (top - spring), 0)
		var b := Vector3(cos(v) * aperture * .5, sin(v) * (top - spring), 0)
		var aa := Vector3(a.x, top - spring, 0)
		var bb := Vector3(b.x, top - spring, 0)
		art.quad(origin + a, origin + aa, origin + bb, origin + b, Art.CREAM, Finish.STUCCO)
		var inner := origin - Vector3.BACK * THICK
		art.quad(inner + b, inner + bb, inner + aa, inner + a, Art.CREAM, Finish.STUCCO)
		art.quad(origin + a + offset, origin + b + offset, origin + b + back, origin + a + back, Art.INDIGO)
		var outer_a := a + Vector3(cos(u), sin(u), 0) * .21
		var outer_b := b + Vector3(cos(v), sin(v), 0) * .21
		var stone := accent if i % 2 else trim
		var f := origin + offset
		art.quad(f + a, f + outer_a, f + outer_b, f + b, stone)
		art.quad(f + outer_a, origin + outer_a, origin + outer_b, f + outer_b, Art.INK)
		var r := origin + back
		art.quad(r + b, r + outer_b, r + outer_a, r + a, stone)
	arch_spans.append(Vector2i(arch_start, art.indices.size()))
	art.box(at + Vector3(0, 3.29, .117), Vector3(.27, .35, .085), Art.INDIGO)
	art.box(at + Vector3(0, 3.29, .167), Vector3(.139, .139, .029), Art.CREAM,
		Finish.PAINT, Basis(Vector3.BACK, PI * .25))
	art.box(at + Vector3(0, .019, -.148), Vector3(aperture, .038, .76), Art.STONE, Finish.STONE)


func _window(at: Vector3, side: int) -> void:
	_solid(at - base + Vector3(0, 1.04, -.14), Vector3(2.36, .14, .69), side)
	_solid(at - base + Vector3(0, 2.59, -.12), Vector3(2.4, .18, .57), side)
	art.box(at + Vector3(0, 1.04, -.14), Vector3(2.36, .14, .69), Art.PLANK, Finish.TIMBER)
	art.box(at + Vector3(0, 2.59, -.12), Vector3(2.4, .18, .57), Art.WOOD)
	for s: int in [-1, 1]:
		var frame := at + Vector3(s * .996, 1.8, -.16)
		art.box(frame, Vector3(.104, 1.48, .46), Art.WOOD)
		var leaf := at + Vector3(s * 1.42, 1.8, .112)
		art.box(leaf, Vector3(.72, 1.48, .084), accent, Finish.TIMBER)
		for i in 7:
			art.box(leaf + Vector3(0, (i - 3) * .204, .065), Vector3(.68, .07, .066), accent.lightened(.18))


func _shelves(at: Vector3, width: float, side: int) -> void:
	if kind == Kind.PALACE:
		art.mosaic(at)
		return
	var span := minf(3.1, width - 1.42)
	var center := at + Vector3(0, 1.72, -.077)
	_solid(center - base + Vector3(0, 0, -.11), Vector3(span + .16, 1.49, .37), side)
	art.box(center, Vector3(span, 1.49, .118), Art.INDIGO, Finish.TIMBER)
	art.box(center + Vector3(0, .702, -.106), Vector3(span + .16, .086, .224), Art.SAFFRON)
	for i in 2:
		var shelf := center + Vector3(0, i * .71 - .65, -.132)
		art.box(shelf, Vector3(span + .16, .081, .325), Art.PLANK)
		var count := floori(span / .45)
		for j in count:
			var pot := shelf + Vector3((j - (count - 1) * .5) * .45, .041, -.044)
			var tint: Color = [Art.JADE, Art.PAVERS, Art.CLAY, Art.COBALT][(i + j) % 4]
			if kind == Kind.GRILL:
				art.drum(pot, .15, .17, .25 + .095 * (j % 3), tint, 10)
			else:
				art.jar(pot, .33 + .08 * (j % 3), tint)


func _inside(parent: Node3D) -> void:
	var long_x := size.x >= size.z
	var length := maxf(size.x, size.z) - 2 * THICK
	var width := minf(size.x, size.z) - 2 * THICK
	var frame := Basis(Vector3.UP, PI * .5 if long_x else 0.)
	var floor_pos := base + Vector3.UP * (.036 if base.y > 0 else .022)
	art.box(floor_pos - Vector3.UP * .016, Vector3(width - .013, .031, length - .013), Art.PLANK, Finish.TIMBER, frame)
	var runners := 3 if length > 9 else 1
	for i in runners:
		var p := floor_pos + frame.z * (i - (runners - 1) * .5) * 3.41
		art.rug(p + Vector3.UP * .014, minf(width - .78, 3.78 if kind == Kind.PALACE else 2.37),
			3.18 if runners == 3 else length - 1.17, accent if i != 1 else Art.ROSE, PI * .5 if long_x else 0.)
	var n := ceili(length / 1.4)
	for i in n:
		var p := base + frame.z * length * ((i + .5) / n - .5)
		art.box(p + Vector3.UP * 3.618, Vector3(width, .195, .144), Art.WOOD, Finish.TIMBER, frame)
	for i in (2 if length > 7 else 1):
		var p := base + frame.z * ((i - .5) * length * .47 if length > 7 else 0.)
		art.lantern(p + Vector3.UP * 3.72, .19, false)
		var light := OmniLight3D.new()
		light.position = base + (p - base).rotated(Vector3.UP, yaw) + Vector3.UP * 2.79
		light.light_color = Color("ffbb71")
		light.light_energy = 2.8
		light.omni_range = minf(width * .81, 3.86)
		light.distance_fade_enabled = true
		light.distance_fade_begin = 31.
		light.distance_fade_length = 12.
		parent.add_child(light)
