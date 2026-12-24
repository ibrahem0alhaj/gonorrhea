extends SceneTree

const PREVIEW := preload("res://tests/d/food_court_preview.tscn")
const WORLD := 1

var failures := 0
var space: PhysicsDirectSpaceState3D
var pawn


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var preview := PREVIEW.instantiate()
	root.add_child(preview)
	preview.set_physics_process(false)
	pawn = preview.get_node("Pawn")
	var court := preview.get_node("FoodCourt")
	await physics_frame
	await physics_frame
	space = court.get_world_3d().direct_space_state
	var west := court.get_node("Spawns/Team0").get_children()
	var east := court.get_node("Spawns/Team1").get_children()
	var ffa := court.get_node("Spawns/FFA").get_children()
	check(west.size() == 5 and east.size() == 5 and ffa.size() >= 12, "5+5 team starts and %d FFA starts" % ffa.size())
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	var starts := west + east + ffa
	var positions: Array[Vector3] = []
	for marker in starts:
		var pos: Vector3 = marker.global_position
		check(marker is Marker3D and absf(pos.y) < 0.001, "%s foot-rooted marker" % marker.get_path())
		check(clear_shape(capsule, pos + Vector3.UP * 0.92), "%s capsule clear" % marker.get_path())
		check(not ray(pos + Vector3.UP, pos - Vector3.UP).is_empty(), "%s has floor" % marker.get_path())
		for other in positions:
			check(pos.distance_to(other) >= 0.76, "Distinct non-overlapping spawn positions")
		positions.append(pos)
	for left in west:
		for right in east:
			check(not ray(left.position + Vector3.UP * 1.5, right.position + Vector3.UP * 1.5).is_empty(), "Opposing spawns block direct LOS")
	for marker in west + east:
		check(not ray(marker.position + Vector3.UP * 1.5, Vector3.UP * 1.5).is_empty(), "Team spawn screened from central point")
	print("Verified all 22 spawn positions, 25 opposite team LOS pairs and all team-to-center LOS")

	_check_spawn_flow(west)
	_check_spawn_flow(east)

	# Sweep a 3 m diameter capsule along both exit routes from every team start.
	var corridor := CapsuleShape3D.new()
	corridor.radius = 1.5
	corridor.height = 3.0
	for marker in west + east:
		var pos: Vector3 = marker.position
		for lane in [-10.5, 14.0]:
			var points := [pos, Vector3(pos.x, 0, lane), Vector3(0, 0, lane), Vector3.ZERO]
			check(route_clear(corridor, points), "3 m clear team route through lane %s" % lane)
	for marker in ffa:
		var pos: Vector3 = marker.position
		var lane := -10.5 if pos.z < 0 else 14.0
		check(route_clear(capsule, [pos, Vector3(pos.x, 0, lane), Vector3(0, 0, lane), Vector3.ZERO]), "FFA route to Hotspot")
	print("Verified 20 team exit routes (3 m width) and 12 FFA routes")
	for body in court.get_node("Geometry").get_children():
		check(body is StaticBody3D and body.collision_layer == WORLD and body.collision_mask == 0, "World layer for %s" % body.name)
		var collider: CollisionShape3D = body.get_node("Collider")
		var mesh: MeshInstance3D = body.get_node("Mesh")
		check(collider.shape.size.is_equal_approx(mesh.mesh.size), "Matching mesh and solid collision for %s" % body.name)
		if body.name != &"Floor":
			check(not clear_shape(capsule, body.position), "Solid cover %s" % body.name)

	# Sample each lane and the spawn banks with the actual B0 shoulder camera.
	pawn.set_local_camera(true)
	var sphere := SphereShape3D.new()
	sphere.radius = 0.20
	var samples := [Vector3(-19.5, 0, 0), Vector3(19.5, 0, 0), Vector3(-14, 0, -10.5), Vector3(14, 0, -10.5), Vector3(-14, 0, 14), Vector3(14, 0, 14), Vector3.ZERO, Vector3(0, 0, -17), Vector3(0, 0, 17)]
	for pos in samples:
		pawn.global_position = pos
		pawn.velocity = Vector3.ZERO
		await physics_frame
		for yaw in [0.0, PI / 2.0, PI, -PI / 2.0]:
			for shoulder in [-1.0, 1.0]:
				pawn.shoulder_sign = shoulder
				var frame := InputFrame.new()
				frame.yaw = yaw
				pawn.step(frame, 1.0 / 60.0)
				check(clear_shape(sphere, pawn.camera.global_position), "Shoulder camera outside geometry")
	print("Verified 72 actual pawn shoulder camera poses")
	var idle := InputFrame.new()
	for shoulder in [-1.0, 1.0]:
		pawn.shoulder_sign = shoulder
		pawn.global_position = Vector3(0, 0, 17)
		await physics_frame
		pawn.step(idle, 1.0 / 60.0)
		check(pawn.camera.position.z < 1.0, "Camera retracts at south boundary")
		pawn.global_position = Vector3.ZERO
		await physics_frame
		for tick in range(30):
			pawn.step(idle, 1.0 / 60.0)
		check(is_equal_approx(pawn.camera.position.z, pawn.CAMERA_DISTANCE), "Camera restores in open mid")
		check(signf(pawn.camera.position.x) == shoulder, "Camera remains on selected shoulder")

	var zone: Area3D = court.get_node("Hotspot")
	var zone_shape: CylinderShape3D = zone.get_node("Collider").shape
	check(zone.collision_layer == 4 and zone.collision_mask == 2 and zone.monitoring and is_equal_approx(zone_shape.radius, 4.0), "Hotspot layer, pawn mask and radius")
	pawn.global_position = Vector3.ZERO
	await physics_frame
	await physics_frame
	check(zone.overlaps_body(pawn), "Hotspot detects pawn at center")
	pawn.global_position = Vector3(0, 0, 5)
	await physics_frame
	await physics_frame
	check(not zone.overlaps_body(pawn), "Hotspot clears pawn outside radius")
	print("Food Court smoke: %d failures" % failures)
	quit(1 if failures else 0)


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func ray(from: Vector3, to: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, WORLD))


func clear_shape(shape: Shape3D, at: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, at)
	query.collision_mask = WORLD
	return space.intersect_shape(query, 1).is_empty()


func route_clear(shape: CapsuleShape3D, points: Array) -> bool:
	var lift := Vector3.UP * (shape.height * 0.5 + 0.02)
	for index in range(points.size() - 1):
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = shape
		query.transform = Transform3D(Basis.IDENTITY, points[index] + lift)
		query.collision_mask = WORLD
		query.motion = points[index + 1] - points[index]
		if not clear_shape(shape, points[index] + lift) or space.cast_motion(query)[0] < 0.999:
			return false
	return clear_shape(shape, points.back() + lift)


# A allocates the first N marker children. Model departures along the verified
# centerlines to the edge of the objective at the pawn's 7 m/s base speed.
func _check_spawn_flow(bank: Array[Node]) -> void:
	var north := 0
	var south := 0
	var times := PackedFloat32Array()
	for marker in bank:
		var pos: Vector3 = marker.position
		var north_distance := absf(pos.z + 10.5) + absf(pos.x) + 10.5 - 4.0
		var south_distance := absf(pos.z - 14.0) + absf(pos.x) + 14.0 - 4.0
		if north_distance <= south_distance:
			north += 1
		else:
			south += 1
		times.append(minf(north_distance, south_distance) / pawn.MOVE_SPEED)
		print("%s prefix %d: north %d, south %d" % [marker.get_parent().name, north + south, north, south])
		check(absi(north - south) <= 1, "Spawn prefix should distribute shorter approaches across both exits")
	times.sort()
	print("Modeled zone arrival %0.2f–%0.2fs (no acceleration, dash, combat or pawn traffic)" % [times[0], times[-1]])
