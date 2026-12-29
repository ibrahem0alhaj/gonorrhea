extends Node3D
## Port Said • X is the team axis. Heights are metres relative to the star.
## The same dimensions generate both visible solids and authoritative collision.

const Evening := preload("res://maps/port_evening.gd")
const ContactShadow := preload("res://maps/contact_shadow.gd")
const Art := preload("res://maps/street_life.gd")
const Finish := Art.Finish
const TukTuk := preload("res://maps/tuk_tuk.gd")
const Marina := preload("res://maps/marina.gd")
const Rooms := preload("res://maps/interiors.gd")
const FORT := 5.4
const DOCK := -4.2
const SIDES := [-1, 1]

const PORT_MATERIAL := preload("res://maps/port_material.tres")

var art := Art.new()
var rooms: Rooms
var night := false
var _evening: Evening
var _lamps: PackedVector3Array
var _room_frames: Array[Transform3D] = []


func _ready() -> void:
	rooms = Rooms.new(art, _solid)
	_market()
	_fort()
	_harbor()
	_edges()
	art.bake($Scenery, "SeaWalls", PORT_MATERIAL)
	art.skyline($Scenery, PORT_MATERIAL)
	var marina := Marina.new()
	marina.name = "Marina"
	$Scenery.add_child(marina)
	_starts()
	_dust()
	var arches := ConcavePolygonShape3D.new()
	arches.backface_collision = true
	arches.set_faces(rooms.arch_faces)
	_body(Vector3.ZERO, arches, "DoorArches")
	rooms = null
	_lamps = art.lamps
	art = null


# End batches only between complete buildings, after local rotations and arch
# collision. Tighter bounds let each camera and shadow cascade skip whole blocks.
func _district(title: String) -> void:
	var district := art.bake($Scenery, title, PORT_MATERIAL)
	district.layers |= ContactShadow.GROUND


func set_night(value: bool) -> void:
	if night == value:
		return
	night = value
	if not _evening:
		_evening = Evening.new()
		_evening.name = "Evening"
		$Scenery.add_child(_evening)
		_evening.prepare($Scenery, _lamps, PORT_MATERIAL)
	_evening.switch(value)


func _starts() -> void:
	for s: int in SIDES:
		var bank: Node3D = $Spawns/Team0 if s < 0 else $Spawns/Team1
		# Smaller teams alternate between the two doors before filling the rear.
		for z: float in [-6.2, 6.2, -3.1, 3.1, 0.0]:
			var north := z < 0 or (z == 0 and s < 0)
			_marker(bank, Vector3(47 * s, 0, z), Vector3(41 * s, 0, -9 if north else 9))

	# The host assigns in order. Start short-handed FFA close to the plaza.
	for p: Vector3 in [Vector3(31, 0, -9), Vector3(-31, 0, 9),
			Vector3(-18, FORT, -34), Vector3(16.48, 0, 33.31),
			Vector3(-48, 0, -32), Vector3(49, 0, 17),
			Vector3(18, FORT, -34), Vector3(-16.94, 0, 33.38),
			Vector3(48, 0, -32), Vector3(-49, 0, 17),
			Vector3(-6, 0, -27), Vector3(31, 0, 9)]:
		_marker($Spawns/FFA, p, Vector3.ZERO)


func _marker(bank: Node3D, pos: Vector3, target: Vector3) -> void:
	var marker := Marker3D.new()
	marker.name = "Start%d" % (bank.get_child_count() + 1)
	bank.add_child(marker)
	marker.position = pos
	marker.look_at(Vector3(target.x, pos.y, target.z))


func _market() -> void:
	_block(Vector3(0, -2.5, -13), Vector3(108, 5, 50), Color("c9ab87"), Finish.PAVING, "Floor")
	art.star()
	_district("Souk")
	for s: int in SIDES:
		var team := Art.TEAL if s < 0 else Art.RED
		_house(Vector3(41 * s, 0, 0), Vector3(4.5, 7.4, 12.6), team, s < 0, 0, Rooms.Kind.GUARD)
		_gate(Vector3(30 * s, 0, 0), s < 0)
		# Recessed approaches interrupt views along the back of each spawn.
		_screen(Vector3(51 * s, 0, -11), Vector3(6, 2.9, 2.5), team)
		# Keep all four feet on the plaza. The ground falls away past z = 12.
		_screen(Vector3(46 * s, 0, 10.48), Vector3(6, 2.68, 2.4), team,
				"WestDockCover" if s < 0 else "EastDockCover")
		art.garden(Vector3(50 * s, 0, -9.34))
		art.scatter(Vector3(49 * s, .015, 8.93), Vector3.RIGHT, 3)
		art.route(Vector3(42 * s, .012, -10), Vector3.FORWARD, Art.TEAL)
		art.route(Vector3(42 * s, .012, 10), Vector3.BACK, Art.RED)
		art.signboard($Scenery, Vector3(43.55 * s, 3.8, 0), "باب الغرب" if s < 0 else "باب الشرق", team, s * PI * .5)
		art.scatter(Vector3(38.2 * s, .014, -4), Vector3.BACK, 4)
		art.scatter(Vector3(53.5 * s, .014, 3), Vector3.BACK, 12)
		art.garden(Vector3(37.93 * s, 0, 3.66))
		art.route(Vector3(30 * s, .012, 6.4), Vector3.LEFT * s, Art.INK)
		_district("WestGate" if s < 0 else "EastGate")

	# West: orchard courtyard, the rug merchant and the shade gate.
	_house(Vector3(-21.6, 0, -10.2), Vector3(4.3, 5.52, 7.7), Art.JADE, false, -.12)
	_house(Vector3(-20.6, 0, 7.7), Vector3(5.8, 4.4, 4.2), Art.SAFFRON, false, .12)
	art.dome(Vector3(-21.6, 5.6, -10.2), 1.86, Art.JADE)
	art.laundry(Vector3(-21.6, 5.6, -6.5), Vector3(-20, 4.4, 5.7))
	art.canopy(Vector3(-30, 6.85, 3.3), Vector3(-41, 6.3, -3.4), Art.TEAL)
	art.canopy(Vector3(-29, 6.79, -3.2), Vector3(-21, 5.5, -8), Art.ROSE)
	art.rug(Vector3(-24.55, .024, 1.5), 2.98, 5.12, Art.ROSE, -.28)
	art.rug(Vector3(-19.53, .025, 3.79), 2.27, 4.91, Art.COBALT, 1.71)
	art.garden(Vector3(-24.78, 0, -7.59))
	art.garden(Vector3(-17.31, 0, 9.22))
	art.scatter(Vector3(-24.34, .02, -10.8), Vector3.BACK, 4)
	_district("Orchard")
	_stall(Vector3(-8.87, 0, .12), 1.71, true)
	_district("FruitStall")
	_palm_bed(Vector3(-29, 0, -16.3), Vector3(6, 1, 4.3), 8.3)
	art.palm(Vector3(-30.88, 1, -15.39), 5.9)
	for i in 9:
		art.leaves(Vector3(-31.4 + i * .59, 1, -17.52 if i % 2 else -14.88), 1.24)
	_crate(Vector3(-35, 0, 9.2), 2.5, 2.55, -.21)
	_crate(Vector3(-34.6, 0, 6.92), 1.6, 1.05, .14)
	_crate(Vector3(-27.9, 0, -4.5), 1.8, 1.05)
	_district("WestPlanters")
	_crate(Vector3(-5.28, 0, 7.79), 2.45, 2.43, -.22)
	_crate(Vector3(-5.8, 0, 5.54), 1.45, 1.0, .18)
	art.jar(Vector3(-6.08, 1, 5.6), .61, Art.CLAY)
	_palm_bed(Vector3(-5.73, 0, -11.76), Vector3(2.78, 1, 3.1), 6.4)
	art.leaves(Vector3(-5.77, 1, -11.87), 1.63)
	art.leaves(Vector3(-4.92, 1, -11.06), .85)
	_district("WestStalls")

	# East: narrow shutters, a pottery stall and a boatyard cut-through.
	_house(Vector3(21.8, 0, -10.04), Vector3(4.62, 7.7, 8.24), Art.SAFFRON, true, .07)
	_house(Vector3(20.4, 0, 6.13), Vector3(5.3, 5.18, 3.92), Art.RED, false, -.083)
	art.festoons(Vector3(21.5, 7.2, -6), Vector3(20, 5.2, 4.5), Art.RED)
	art.festoons(Vector3(39, 6.8, -6), Vector3(22, 6.8, -6), Art.RED)
	art.laundry(Vector3(38.9, 6.8, 4.4), Vector3(31.5, 6.5, 3.8))
	art.garden(Vector3(24.89, 0, -8.37))
	art.scatter(Vector3(23.85, .016, 6.12), Vector3.BACK, 3)
	_district("PotteryLane")
	_stall(Vector3(9.55, 0, -.75), -1.35, false)
	_district("PotteryStall")
	_boat(Vector3(31.2, 0, -17.18), .29)
	# The rear cowl screens the two east FFA starts across the quay.
	TukTuk.new().build(art, $Scenery, Vector3(34.55, 0, 10.57), -.21, _solid)
	_crate(Vector3(27.42, 0, -5.62), 2, 1.07, .1)
	_district("Boatyard")
	_crate(Vector3(5.41, 0, -11.5), 2.56, 2.63, .23)
	_screen(Vector3(5.97, 0, 7.58), Vector3(2.91, 2.36, 3.09), Art.RED)
	art.garden(Vector3(5.52, 0, 5.19))
	art.jar(Vector3(6.25, 2.37, 7.53), 1.12, Art.TEAL)
	art.jar(Vector3(5.46, 2.37, 7.11), .69, Art.CLAY)
	_district("EastStalls")


func _gate(base: Vector3, west: bool) -> void:
	var frame := Basis.IDENTITY if west else Basis(Vector3.UP, PI * .5)
	for s: int in SIDES:
		_solid(base + frame.x * s * 3.53 + Vector3.UP * 2.15, (frame * Vector3(1.74, 4.3, 6.4)).abs())
	_solid(base + Vector3.UP * 5.6, (frame * Vector3(8.8, 2.8, 6.4)).abs())
	art.gate(base, west)


func _stall(base: Vector3, yaw: float, fruit: bool) -> void:
	_solid(base + Vector3.UP * 1.44, Vector3(5.2, 2.88, 2.8), "", yaw)
	_solid(base + Vector3.UP * .51, Vector3(5, 1.02, 4.64), "", yaw)
	art.stall(base, yaw, fruit)


func _boat(base: Vector3, yaw: float) -> void:
	_solid(base + Vector3.UP * 1.15, Vector3(7.6, 2.3, 3.2), "", yaw)
	art.boat(base, yaw)


func _fort() -> void:
	# The open gallery underneath links the end bays behind the front piers.
	_block(Vector3(0, FORT * .5, -35), Vector3(48, FORT, 6), Art.STONE, Finish.STONE)
	_block(Vector3(0, FORT - .55, -27), Vector3(48, 1.1, 10), Art.STONE, Finish.STONE)
	art.box(Vector3(0, FORT + .006, -30), Vector3(47.98, .012, 15.98), Art.PAVERS, Finish.PAVING)
	for s: int in SIDES:
		_ramp(Vector3(39 * s, 0, -30), Vector3(24 * s, FORT, -30), 16, Art.PAVERS)
		_ramp(Vector3(12 * s, 0, -7), Vector3(12 * s, FORT, -22), 6, Art.PAVERS)
		_pier(Vector3(3.65 * s, 0, -23), 1.3, 2)
		_pier(Vector3(12 * s, 0, -23), 8.6, 2)
		_pier(Vector3(23.3 * s, 0, -23), 1.4, 2)
		art.arch(Vector3(6.0 * s, 0, -22), 3.4, 4.3)
		art.arch(Vector3(19.45 * s, 0, -22), 6.3, 4.3)
		art.garden(Vector3(5.12 * s, FORT, -37.54))
		art.scatter(Vector3(17 * s, .017, -21.47), Vector3.RIGHT, 4)
		art.scatter(Vector3(12 * s, FORT + .032, -37.5), Vector3.RIGHT, 8)
	art.arch(Vector3(0, 0, -22), 6, 4.3)
	_screen(Vector3(-1.4, FORT, -22.8), Vector3(6.4, 1, 1.6), Art.TEAL)
	_room(Vector3(0, FORT, -35), Vector3(9, 7.4, 6), Art.TEAL, 0, Rooms.Kind.PALACE)
	art.palace(Vector3(0, FORT, -35))
	art.signboard($Scenery, Vector3(0, 4.84, -21.88), "القلعة", Art.TEAL, 0., 3.44)
	art.arcade()
	_district("Citadel")
	_house(Vector3(-45.95, 0, -21.7), Vector3(7.6, 6.5, 5), Art.ROSE, false, 0, Rooms.Kind.GRILL)
	_district("Grill")
	_house(Vector3(46.2, 0, -23.5), Vector3(5.7, 4.55, 6.1), Art.PLANK, true, .18)
	_crate(Vector3(43, 0, -32), 3.0, 2.8, .16)
	_crate(Vector3(41, 0, -31), 1.37, 1.0)
	_district("EastLookout")
	_screen(Vector3(-43, 0, -32.2), Vector3(3.3, 2.7, 4.6), Art.JADE)
	art.palm(Vector3(-43, 2.7, -32.2), 7.78)
	art.garden(Vector3(-44.32, 0, -29.22))
	art.kebab(Vector3(-45.95, 0, -19.17))
	_solid(Vector3(-45.95, .59, -18.78), Vector3(4.2, 1.18, 1.12))
	art.signboard($Scenery, Vector3(-45.95, 4.17, -19.04), "كباب أدهم", Art.ROSE, 0., 4.12)
	art.rug(Vector3(-46.3, .018, -16.53), 2.26, 5.36, Art.ROSE, 1.4)
	_district("GrillYard")
	_crate(Vector3(9.34, 0, -30.35), 2.8, 2.65, .13)
	_barrels(Vector3(-11, 0, -29.65))
	_house(Vector3(15.5, FORT, -29.3), Vector3(5, 5.2, 5), Art.TEAL, true)
	_screen(Vector3(19.5, FORT, -23), Vector3(6, 1, 1.8), Art.TEAL)
	_crate(Vector3(20, FORT, -27.8), 2.25, 1.05, -.24)
	_crate(Vector3(8.36, FORT, -35.5), 3, 2.7, -.18)
	art.festoons(Vector3(14, FORT + 5, -27), Vector3(0, FORT + 7.3, -34), Art.TEAL)
	_district("Watchtower")
	# The western end has a roof garden instead of a second watchtower.
	_screen(Vector3(-15.9, FORT, -29.5), Vector3(5.8, 2.85, 4.7), Art.JADE)
	art.palm(Vector3(-16.69, FORT + 2.85, -29.78), 7.91)
	art.palm(Vector3(-14.28, FORT + 2.85, -28.72), 5.1)
	for i in 9:
		art.leaves(Vector3(-18.16 + i * .58, FORT + 2.85, -31 if i % 2 else -27.81), 1.61)
	_barrels(Vector3(-20.35, FORT, -23.53))
	art.rug(Vector3(-7.41, FORT + .04, -30.12), 3.7, 5.29, Art.COBALT, .37)
	art.canopy(Vector3(-16.6, FORT + 6.45, -29.78), Vector3(-3.77, FORT + 6.13, -35.46), Art.JADE)
	_district("RoofGarden")


func _barrels(base: Vector3) -> void:
	_solid(base + Vector3.UP * .67, Vector3(2.18, 1.34, 2.21))
	art.barrels(base, 4)


func _pier(base: Vector3, width: float, depth: float) -> void:
	_block(base + Vector3.UP * 2.15, Vector3(width, 4.3, depth), Art.CREAM, Finish.STONE)
	art.box(base + Vector3.UP * .46, Vector3(width + .06, .92, depth + .06), Art.TEAL, Finish.TILE)
	art.box(base + Vector3.UP * 3.25, Vector3(width + .2, .24, depth + .2), Art.STONE)


func _harbor() -> void:
	_block(Vector3(0, DOCK - .5, 25), Vector3(72, 1, 26), Color("829294"), Finish.PAVING)
	_block(Vector3(0, DOCK * .5, 34), Vector3(44, -DOCK, 8), Art.STONE, Finish.STONE)
	_ramp(Vector3(0, DOCK, 22), Vector3(0, 0, 12), 11, Art.STONE)
	for s: int in SIDES:
		_block(Vector3(50 * s, DOCK * .5, 25), Vector3(8, -DOCK, 26), Art.PAVERS, Finish.PAVING)
		_ramp(Vector3(36 * s, DOCK, 25), Vector3(46 * s, 0, 25), 26, Art.PAVERS)
		_ramp(Vector3(34 * s, DOCK, 34), Vector3(22 * s, 0, 34), 8, Art.STONE)
		_ramp(Vector3(25.5 * s, DOCK, 22), Vector3(25.5 * s, 0, 12), 7, Art.STONE)
		for z: float in [13.5, 28.5]:
			_block(Vector3(14 * s, -2.52, z), Vector3(6, 3.36, 3), Art.STONE, Finish.STONE)
		art.festoons(Vector3(0, 9, 35), Vector3(19 * s, 5.6, 38), Art.RED)
		art.beam(Vector3(19 * s, 0, 38), Vector3(19 * s, 5.7, 38), .19, Art.WOOD)
		art.scatter(Vector3(51.7 * s, .02, 34), Vector3.BACK, 6)
		art.scatter(Vector3(14 * s, DOCK + .017, 26.51), Vector3.RIGHT, 5)
	_district("Docks")

	# Timber jetty. A loading ramp lets players loop up from the dry dock.
	_block(Vector3(-14, -.42, 21), Vector3(6, .84, 18), Art.WOOD, Finish.TIMBER)
	art.bridge(Vector3(-14, 0, 21))
	_ramp(Vector3(-28, DOCK, 24.5), Vector3(-17, 0, 24.5), 4.8, Art.PLANK)
	_crate(Vector3(-15.61, 0, 18.4), 2.54, 1.05, .044)
	_crate(Vector3(-12.29, 0, 25.38), 2.48, 2.52)
	_palm_bed(Vector3(-49.6, 0, 25), Vector3(4, 1, 5), 8.4)
	_boat(Vector3(-32.1, DOCK, 18.06), 1.26)
	_crate(Vector3(-8.04, DOCK, 18.24), 2.8, 2.94, .15)
	_barrels(Vector3(-5.64, DOCK, 25.32))
	_screen(Vector3(-7, 0, 30.9), Vector3(5, 1, 1.8), Art.RED)
	_crate(Vector3(-19.78, 0, 32.21), 3.2, 2.6, -.2)
	art.wharf(DOCK)
	art.davit(Vector3(-9.21, DOCK, 28.89))
	_solid(Vector3(-9.21, DOCK + 4, 28.89), Vector3(.54, 8, .54))
	_solid(Vector3(-3.46, DOCK + 3.54, 28.89), Vector3(1.75, 1.24, 1.61))
	_district("Jetty")

	# Eastern stone causeway overlooks the rigging yard.
	_block(Vector3(14, -.42, 21), Vector3(6, .84, 18), Art.PAVERS, Finish.STONE)
	art.causeway()
	_screen(Vector3(12, 0, 16.72), Vector3(1.77, 1, 5.7), Art.TEAL)
	_barrels(Vector3(15.53, 0, 26.2))
	_crate(Vector3(33, DOCK, 17.5), 3.4, 3, .22)
	_crate(Vector3(27, DOCK, 26), 2.7, 2.7, -.13)
	_barrels(Vector3(24.23, DOCK, 25.65))
	_crate(Vector3(7.28, DOCK, 25.66), 2.81, 2.62, .19)
	_barrels(Vector3(8.09, DOCK, 17.75))
	_district("Causeway")
	_house(Vector3(49.88, 0, 29.6), Vector3(5, 4.64, 6.4), Art.COBALT, false, -.15)
	art.garden(Vector3(47.28, 0, 24.43))
	_district("EastWharf")
	_screen(Vector3(19.91, 0, 31.74), Vector3(3.67, 2.93, 3.42), Art.COBALT)
	art.garden(Vector3(18.39, 0, 33.96))
	art.rug(Vector3(8.12, .021, 34.22), 3.74, 6.3, Art.RED, 1.33)
	_room(Vector3(0, 0, 35), Vector3(6.5, 9.2, 6), Art.RED, 0, Rooms.Kind.LIGHTHOUSE)
	art.beacon(Vector3(0, 0, 35))
	art.signboard($Scenery, Vector3(0, 4.08, 31.86), "الفنار", Art.TEAL, PI, 3.28)
	art.signboard($Scenery, Vector3(0, DOCK + 2.3, 29.92), "ورشة المراكب", Art.COBALT, PI, 4.26)
	_district("Lighthouse")


func _edges() -> void:
	for s: int in SIDES:
		_block(Vector3(55 * s, 2.5, 0), Vector3(2, 8, 78), Art.STONE, Finish.STONE)
		art.outer_wall(s)
		for z: int in [-24, 0, 24]:
			var seat := Vector3(53.36 * s, 0, z + s * 2)
			art.rest_stop(seat, -s * PI * .5)
			_solid(seat + Vector3.UP * .64, Vector3(.74, 1.28, 3.14))
	_block(Vector3(0, 4, -39), Vector3(108, 12, 2), Art.STONE, Finish.STONE)
	# Quay overlooks. Leave a low stone sill under the rope rail. Protect
	# the deeper basin with a full retaining wall.
	_block(Vector3(0, -2.16, 39), Vector3(108, 5.34, 2), Art.STONE, Finish.STONE)
	art.box(Vector3(0, .568, 39), Vector3(107.96, .134, 2.16), Art.CREAM)
	for s: int in SIDES:
		_block(Vector3(35 * s, .98, 39), Vector3(22, .98, 1.93), Art.STONE, Finish.STONE)
		art.cornice(Vector3(35 * s, 1.47, 39), Vector3(22.2, .22, 2.1), .102, Art.PAVERS)
		art.railing(3.65 * s, 23.8 * s, 7)
		art.railing(46.25 * s, 53.6 * s, 3)
	# Keep the sea visible over a low coping. A continuous backstop also
	# catches jumping dashes from the raised quay, props and the fort.
	for s: int in SIDES:
		_solid(Vector3(0, 10, 39 * s), Vector3(110, 23, 1.98))
		_solid(Vector3(55 * s, 10, 0), Vector3(1.98, 23, 78))


func _room(base: Vector3, size: Vector3, accent: Color, yaw: float, kind: Rooms.Kind) -> void:
	rooms.build($Scenery, base, size, accent, yaw, kind)
	# Map the walk-through floor into a unit box, including rotated shops.
	var frame := Basis(Vector3.UP, yaw).scaled_local(Vector3(size.x, Rooms.HEIGHT, size.z))
	_room_frames.append(Transform3D(frame, base).affine_inverse())


func sound_zone(at: Vector3) -> StringName:
	var ear := at + Vector3.UP * 1.45
	for frame in _room_frames:
		if AABB(Vector3(-.5, 0, -.5), Vector3.ONE).has_point(frame * ear):
			return &"arcade"
	if at.z < -22. and absf(at.x) < 24. and ear.y < FORT:
		return &"arcade"
	if at.z < -18. and at.y > 3.:
		return &"citadel"
	if at.z > -13. and at.z < 12. and absf(at.x) < 38.:
		return &"souk"
	return &""


func _house(base: Vector3, size: Vector3, accent: Color, tower := false, yaw := 0.0,
		kind := Rooms.Kind.SHOP) -> void:
	_room(base, size, accent, yaw, kind)
	var start := art.vertices.size()
	art.roofline(base, size, accent, tower, kind == Rooms.Kind.GRILL)
	art.turn(start, base, yaw)


func _screen(base: Vector3, size: Vector3, accent: Color, title := "") -> void:
	_solid(base + Vector3.UP * size.y * .5, size, title)
	art.screen(base, size, accent)


func _palm_bed(base: Vector3, size: Vector3, height: float) -> void:
	_screen(base, size, Art.TEAL)
	art.palm(base + Vector3.UP * size.y, height)
	_solid(base + Vector3.UP * (size.y + height * .5), Vector3(.48, height, .48))


func _crate(base: Vector3, width: float, height: float, yaw := 0.0) -> void:
	var start := art.vertices.size()
	var size := Vector3(width, height, width)
	var center := base + Vector3.UP * height * .5
	_solid(center, size, "", yaw).add_to_group(&"timber")
	art.crate(base, size)
	art.turn(start, base, yaw)


func _block(center: Vector3, size: Vector3, color: Color, finish: int, title := "") -> void:
	var body := _solid(center, size, title)
	if finish == Finish.TIMBER:
		body.add_to_group(&"timber")
	art.box(center, size, color, finish)


func _solid(center: Vector3, size: Vector3, title := "", yaw := 0.0) -> StaticBody3D:
	var shape := BoxShape3D.new()
	shape.size = size
	return _body(center, shape, title, yaw)


func _body(center: Vector3, shape: Shape3D, title := "", yaw := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = GameContract.WORLD_LAYER
	body.collision_mask = 0
	if not title.is_empty():
		body.name = title
	var collider := CollisionShape3D.new()
	collider.name = "Collider"
	collider.shape = shape
	body.add_child(collider)
	$Geometry.add_child(body)
	body.position = center
	body.rotation.y = yaw
	return body


func _ramp(low: Vector3, high: Vector3, width: float, color: Color) -> void:
	var side := (high - low).cross(Vector3.UP).normalized()
	var edge := side * width * .5
	var bottom := Vector3(high.x, low.y, high.z)
	var shape := ConvexPolygonShape3D.new()
	shape.margin = .001
	shape.points = PackedVector3Array([-edge, edge, bottom - low - edge, bottom - low + edge,
			high - low - edge, high - low + edge])
	var body := _body(low, shape)
	if color == Art.PLANK:
		body.add_to_group(&"timber")
	art.quad(low - edge, low + edge, high + edge, high - edge, color, Finish.PAVING)
	art.tri(low + edge, bottom + edge, high + edge, Art.STONE, Finish.STONE)
	art.tri(low - edge, high - edge, bottom - edge, Art.STONE, Finish.STONE)
	# The full height of the wedge is solid, even where the landing above it
	# is only a thin deck. Face the gallery at the fort and the bridge below.
	art.quad(bottom - edge, high - edge, high + edge, bottom + edge, Art.STONE, Finish.STONE)
	for s: int in SIDES:
		var offset := (edge - side * .24) * s + Vector3.UP * .014
		var trim := Art.TEAL if high.y > 0 else Art.CLAY
		art.beam(low + offset, high + offset, .41, Art.CREAM, .034)
		art.beam(low + offset + Vector3.UP * .021, high + offset + Vector3.UP * .021, .25, trim, .018)
		for i in 9:
			var at := low.lerp(high, (i + .5) / 9) + offset + Vector3.UP * .043
			art.beam(at - side * .18, at + side * .18, .126, Art.SAFFRON, .012)


func _dust() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 258
	var quad := QuadMesh.new()
	quad.material = ShaderMaterial.new()
	quad.material.shader = preload("res://maps/dust.gdshader")
	var dust := MultiMesh.new()
	dust.transform_format = MultiMesh.TRANSFORM_3D
	dust.mesh = quad
	dust.instance_count = 980
	for i in dust.instance_count:
		var pos := Vector3(rng.randf(), rng.randf(), rng.randf()) * 18.
		dust.set_instance_transform(i, Transform3D(Basis.IDENTITY, pos))
	var motes := MultiMeshInstance3D.new()
	motes.name = "SunlitDust"
	motes.multimesh = dust
	motes.custom_aabb = AABB(Vector3(-66, -15, -52), Vector3(132, 52, 104))
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	$Scenery.add_child(motes)
