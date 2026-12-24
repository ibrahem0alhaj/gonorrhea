extends SceneTree
## Port Said. Exercise real pawn motion against the same procedural solids as a match.

const MAP := preload("res://maps/port_noor.tscn")
const PAWN := preload("res://combat/pawn.tscn")
const FIRE_RANGE := preload("res://combat/combat_rules.gd").FIRE_RANGE

var space: PhysicsDirectSpaceState3D
var pawn
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var arena := MAP.instantiate()
	root.add_child(arena)
	pawn = PAWN.instantiate()
	root.add_child(pawn)
	await physics_frame
	await physics_frame
	space = arena.get_world_3d().direct_space_state
	var west := arena.get_node("Spawns/Team0").get_children()
	var east := arena.get_node("Spawns/Team1").get_children()
	var ffa := arena.get_node("Spawns/FFA").get_children()
	_check(west.size() == 5 and east.size() == 5 and ffa.size() >= 12, "Spawn banks")
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = pawn.get_node("CollisionShape3D").shape
	query.collision_mask = GameContract.WORLD_LAYER
	for marker in west + east + ffa:
		var at: Vector3 = marker.global_position
		query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * .92)
		_check(space.intersect_shape(query, 1).is_empty(), "Capsule clear at %s" % at)
		var floor_hit := _ray(at + Vector3.UP, at - Vector3.UP)
		_check(not floor_hit.is_empty() and at.distance_to(floor_hit.position) < .01, "Spawn floor at %s" % at)
		for other in west + east + ffa:
			if other != marker:
				_check(at.distance_to(other.position) >= .8, "Distinct spawn at %s" % at)
		if marker in ffa:
			for other in ffa:
				if other.get_index() < marker.get_index() and at.distance_to(other.position) <= FIRE_RANGE:
					_screened(at, other.position)
		else:
			_screened(at, Vector3.ZERO)
			for other in east if marker in west else west:
				_screened(at, other.position)
			_exits(at)

	_interiors()
	_dock_and_gallery(arena)

	# Clear firing lanes, a low crossing beneath two decks, and the high road.
	_check(_ray(Vector3(0, 6.9, -23), Vector3(0, 1.5, 0)).is_empty(), "Deck to plaza fire")
	_check(_ray(Vector3(-19, -2.7, 22), Vector3(21, -2.7, 22)).is_empty(), "Dry dock sightline")
	_walk(Vector3(-20, -4.2, 22), [Vector2(21, 22)], -4.2)
	_walk(Vector3(-19, 0, -27), [Vector2(19, -27)], 0)
	_walk(Vector3(-14, 0, 11), [Vector2(-14, 31)], 0)
	_walk(Vector3(14, 0, 11), [Vector2(14, 31)], 0)
	_walk(Vector3(-29, -4.2, 24.5), [Vector2(-15, 24.5)], 0)
	for s: int in [-1, 1]:
		_walk(Vector3(12 * s, 0, -6), [Vector2(12 * s, -25)], 5.4)
		_walk(Vector3(40 * s, 0, -26), [Vector2(23 * s, -26)], 5.4)
		_walk(Vector3(25 * s, -4.2, 23), [Vector2(25 * s, 10.5)], 0)
		_walk(Vector3(35 * s, -4.2, 35), [Vector2(20 * s, 35)], 0)
		_walk(Vector3(35 * s, -4.2, 28), [Vector2(47 * s, 28)], 0)
	_walk(Vector3(0, -4.2, 23), [Vector2(0, 9)], 0)
	_place(Vector3(12, 0, -6))
	_check(pawn.sweep_charge(Vector3.FORWARD, 7) == null and pawn.position.y > 2, "Uphill charge")
	_place(Vector3(0, -4.2, 23))
	pawn.blink(Vector3.FORWARD, 5)
	_check(pawn.position.y > -3 and pawn.position.z < 19, "Uphill blink")
	_place(Vector3(0, 0, 11))
	var frame := InputFrame.new()
	frame.move = Vector2.DOWN
	frame.pressed = InputFrame.Action.DASH
	for i in 16:
		pawn.step(frame, 1.0 / 60)
		frame.pressed = 0
		_check(pawn.is_on_floor(), "Downhill dash stays grounded")

	var zone: Area3D = arena.get_node("Hotspot")
	_place(Vector3.ZERO)
	await physics_frame
	await physics_frame
	_check(zone.overlaps_body(pawn), "Capture center")
	_place(Vector3(0, 0, -5))
	await physics_frame
	await physics_frame
	_check(not zone.overlaps_body(pawn), "Leave capture radius")
	print("Port Said: 22 starts, 20 team exits, 12 interiors, crossings, ramps and capture. Failures: ", failures)
	quit(1 if failures else 0)


func _dock_and_gallery(arena: Node3D) -> void:
	# The ramp used to stop bullets but expose its interior from the gallery.
	# Check the actual front-facing triangles as well as the physics wedge.
	var fort: MeshInstance3D = arena.get_node("Scenery/Citadel")
	var faces := fort.mesh.get_faces()
	for s: int in [-1, 1]:
		for y: float in [1.55, 3.73]:
			var a := Vector3(23.97 * s, y, -27)
			var b := Vector3(24.03 * s, y, -27)
			var faced := false
			for i in range(0, faces.size(), 3):
				if not is_equal_approx(faces[i].x, 24. * s):
					continue
				var n := (faces[i+2]-faces[i]).cross(faces[i+1]-faces[i])
				if n.x * s < 0. and Geometry3D.segment_intersects_triangle(
						a, b, faces[i], faces[i+1], faces[i+2]) != null:
					faced = true
					break
			_check(faced and not _ray(a, b).is_empty(), "Closed ramp end at %s" % a)
		var cover: StaticBody3D = arena.get_node("Geometry/WestDockCover" if s < 0 else "Geometry/EastDockCover")
		var half: Vector3 = cover.get_node("Collider").shape.size * .5
		for dx: int in [-1, 1]:
			for dz: int in [-1, 1]:
				var foot := cover.to_global(Vector3(dx * half.x, -half.y, dz * half.z))
				var query := PhysicsRayQueryParameters3D.create(foot + Vector3.UP * .06,
						foot - Vector3.UP * .06, GameContract.WORLD_LAYER, [cover.get_rid()])
				_check(not space.intersect_ray(query).is_empty(), "Unsupported dock cover at %s" % foot)

	var shell: StaticBody3D = arena.get_node("Geometry/TukFloor")
	var axis := shell.basis.z * 1.3
	for x: float in [-.51, .36]:
		var gap := shell.to_global(Vector3(x, 1.01, 0))
		_check(_ray(gap - axis, gap + axis).is_empty(), "Open cabin at %s" % gap)
	var hood := shell.to_global(Vector3(-1.24, .47, 0))
	_check(not _ray(hood - axis, hood + axis).is_empty(), "Tuk-tuk nose is solid")
	var old_edge := shell.to_global(Vector3(-2.35, .58, 0))
	_check(_ray(old_edge - axis, old_edge + axis).is_empty(), "Former car footprint cleared")


func _interiors() -> void:
	# Entrances in local wall directions, including the rotated neighborhood.
	_passage(Vector3(-41, 0, 0), Vector3.BACK, 7.71)
	_passage(Vector3(41, 0, 0), Vector3.BACK, 7.71)
	_passage(Vector3(-21.6, 0, -10.2), Vector3.BACK, 5.1, -.12)
	_passage(Vector3(-20.6, 0, 7.7), Vector3.RIGHT, 3.79, .12)
	_passage(Vector3(21.8, 0, -10.04), Vector3.BACK, 5.4, .07)
	_passage(Vector3(20.4, 0, 6.13), Vector3.RIGHT, 3.62, -.083)
	_passage(Vector3(-45.95, 0, -21.7), Vector3.RIGHT, 4.64)
	_passage(Vector3(46.2, 0, -23.5), Vector3.BACK, 3.97, .18)
	_passage(Vector3(15.5, 5.4, -29.3), Vector3.RIGHT, 3.23)
	_passage(Vector3(0, 5.4, -35), Vector3.RIGHT, 5.6)
	_passage(Vector3(49.88, 0, 29.6), Vector3.BACK, 4.11, -.15)
	_passage(Vector3(0, 0, 35), Vector3.RIGHT, 4.25)
	_check(_ray(Vector3(-41, 3.03, 7), Vector3(-41, 3.03, 5)).is_empty(), "Open arch center")
	_check(not _ray(Vector3(-40, 3.03, 7), Vector3(-40, 3.03, 5)).is_empty(), "Stone arch corner")
	_check(_ray(Vector3(-46, 1.58, -22), Vector3(-46, 1.58, -17)).is_empty(), "Serving hatch sightline")
	_check(not _ray(Vector3(-46, .75, -22), Vector3(-46, .75, -17)).is_empty(), "Counter is solid")


func _passage(center: Vector3, axis: Vector3, distance: float, yaw := 0.0) -> void:
	var offset := axis.rotated(Vector3.UP, yaw) * distance
	var a := center - offset
	var b := center + offset
	_walk(a, [Vector2(b.x, b.z)], b.y)
	_walk(b, [Vector2(a.x, a.z)], a.y)
	var eye := Vector3.UP * 1.5
	_check(_ray(a + eye, b + eye).is_empty(), "Passage at %s" % center)


func _exits(at: Vector3) -> void:
	var s := signf(at.x)
	_walk(at, [Vector2(at.x, -9), Vector2(25.47 * s, -9), Vector2(25.47 * s, -4.72),
		Vector2(3 * s, -4.72), Vector2.ZERO], 0)
	_walk(at, [Vector2(at.x, 7.61), Vector2(39.35 * s, 7.61), Vector2(36.92 * s, 5.14),
		Vector2(25 * s, 5.14), Vector2(24 * s, 3.26), Vector2(15 * s, 3.26),
		Vector2(13 * s, 4.04), Vector2(3.1 * s, 4.04), Vector2.ZERO], 0)


func _place(at: Vector3) -> void:
	var state := PawnState.new()
	state.position = at
	pawn.apply_state(state)
	for i in 3:
		pawn.step(InputFrame.new(), 1.0 / 60)


func _walk(start: Vector3, path: Array, end_y: float) -> void:
	_place(start)
	var frame := InputFrame.new()
	for target: Vector2 in path:
		for i in 600:
			var diff := target - Vector2(pawn.position.x, pawn.position.z)
			if diff.length() < .09:
				break
			frame.move = diff.normalized()
			pawn.step(frame, 1.0 / 60)
			if i == 599:
				_check(false, "Blocked from %s to %s at %s" % [start, target, pawn.position])
				return
	_check(absf(pawn.position.y - end_y) < .04, "Expected floor from %s at %s" % [start, pawn.position])


func _ray(a: Vector3, b: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, GameContract.WORLD_LAYER))


func _screened(a: Vector3, b: Vector3) -> void:
	var eyes := Vector3.UP * 1.5
	_check(not _ray(a + eyes, b + eyes).is_empty(), "Spawn exposure %s to %s" % [a, b])


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
