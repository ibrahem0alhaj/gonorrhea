extends "res://tests/d/arena_smoke.gd"
## Reuse the arena fixture's physical walk, ray and capture checks. Run the
## entire route with Omer, whose capsule is wider than the other nine kits.

const COLLEGE := preload("res://maps/college/college.tscn")


func _run() -> void:
	var arena := COLLEGE.instantiate()
	root.add_child(arena)
	pawn = PAWN.instantiate()
	root.add_child(pawn)
	pawn.set_local_camera(true)
	await physics_frame
	await physics_frame
	space = arena.get_world_3d().direct_space_state
	_starts(arena)
	_routes()
	for x: int in [-1,1]:
		# Circle both teaching beds, including the aisle at the head of the bed.
		_walk(Vector3(19.44*x,0,14.64),[Vector2(22.48*x,14.64),Vector2(22.48*x,19.34),
				Vector2(19.44*x,19.34),Vector2(19.44*x,14.64)],0.)
	_check(_ray(Vector3(0,5.9,-7.6),Vector3(0,1.5,0)).is_empty(), "Clear gallery firing notch")
	_check(not _ray(Vector3(6,5,-8.6),Vector3(6,5,-6.8)).is_empty(), "Solid glass guard")
	_check(_ray(Vector3(6,6,-8.6),Vector3(6,6,-6.8)).is_empty(), "Above guard")
	var count := arena.get_node("Geometry").get_child_count()
	arena.set_night(true)
	_check(arena.night and arena.get_node("Geometry").get_child_count() == count, "Same world at night")
	var zone: Area3D = arena.get_node("Hotspot")
	_place(Vector3.ZERO)
	await physics_frame
	await physics_frame
	_check(zone.overlaps_body(pawn), "Atrium capture")
	_place(Vector3(0,0,-5))
	await physics_frame
	await physics_frame
	_check(not zone.overlaps_body(pawn), "Outside the inlay")
	print("Fakeeh: 22 starts, 20 exits, both flanks, 4 ramps, drops, camera, capture. Failures ", failures)
	quit(int(failures > 0))


func _place(at: Vector3) -> void:
	var state := PawnState.new()
	state.kit = &"omar"
	state.position = at
	pawn.apply_state(state)
	for i in 3:
		pawn.step(InputFrame.new(),1./60.)


func _starts(arena: Node3D) -> void:
	var west := arena.get_node("Spawns/Team0").get_children()
	var east := arena.get_node("Spawns/Team1").get_children()
	var ffa := arena.get_node("Spawns/FFA").get_children()
	_check(west.size() == 5 and east.size() == 5 and ffa.size() == 12, "Banks")
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = GameContract.WORLD_LAYER
	for marker in west + east + ffa:
		var at: Vector3 = marker.global_position
		_place(at)
		query.shape = pawn.collider.shape
		query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP*.92)
		_check(space.intersect_shape(query,1).is_empty(), "Capsule at %s" % at)
		var hit := _ray(at+Vector3.UP,at-Vector3.UP)
		_check(hit and hit.position.distance_to(at)<.01,"Grounded at %s" % at)
		var input := InputFrame.new()
		input.yaw = marker.global_rotation.y
		for i in 20:
			pawn.step(input,1./60.)
		var eye: Vector3 = pawn.camera_pivot.global_position
		var camera: Vector3 = pawn.camera.global_position
		_check(camera.distance_to(eye)>1.25 and _ray(eye,camera).is_empty(),"Camera at %s" % at)
		var forward: Vector3 = -marker.global_basis.z
		_check(_ray(eye,eye+forward*5.).is_empty(),"Clear spawn view at %s" % at)
		input.move = Vector2(0,-1)
		for i in 39:
			pawn.step(input,1./60.)
		_check((pawn.position-at).dot(forward)>3.4,"Walk forward at %s" % at)
		for other in west + east + ffa:
			if marker != other:
				_check(at.distance_to(other.position) > 1.1, "Distinct start at %s" % at)
		if marker in ffa:
			for other in ffa:
				if other.get_index() < marker.get_index() and at.distance_to(other.position) <= FIRE_RANGE:
					_screened(at,other.position)
		else:
			_screened(at,Vector3.ZERO)
			for other in east if marker in west else west:
				_screened(at,other.position)
			for s: int in [-1,1]:
				var x := signf(at.x)
				_walk(at,[Vector2(at.x,9*s),Vector2(24.7*x,9*s),Vector2(24.7*x,2.37*s),
						Vector2(17.9*x,2.37*s),Vector2(17.9*x,4.12*s),Vector2(2*x,4.12*s),Vector2.ZERO],0.)


func _routes() -> void:
	for s: int in [-1,1]:
		for x: int in [-1,1]:
			var base := Vector3(x*24.7,0,s*8.59)
			var high := Vector3(x*9.88,4.4,s*8.59)
			_walk(base,[Vector2(high.x,high.z)],high.y)
			_walk(high,[Vector2(base.x,base.z)],0.)
			_walk(base,[Vector2(0,8.59*s),Vector2(0,2.1*s)],0.)
			_walk(Vector3(7.78*x,0,4.22*s),[Vector2(9.6*x,4.22*s),Vector2(9.6*x,9.4*s),
					Vector2(8.1*x,9.4*s),Vector2(8.1*x,16*s)],0.)
		_walk(Vector3(-11,4.4,8.39*s),[Vector2(11,8.39*s)],4.4)
		_wing(s)


func _wing(s: int) -> void:
	var path := [Vector2(28.1,9.3),Vector2(28.1,16.63),Vector2(24.52,16.63),Vector2(24.52,18.58),
			Vector2(19.44,18.58),Vector2(19.44,16.39),Vector2(8.24,16.39),Vector2(8.24,18.46),
			Vector2(3,18.46),Vector2(2.95,16.6),Vector2(0,16.6)]
	if s > 0:
		path[1].y = 19.44
		path[2].y = 19.44
		path[3].y = 19.4
		path[4].y = 19.4
	else:
		path[4].x = 20.2
	for i in range(path.size()-2,-1,-1):
		path.append(Vector2(-path[i].x,path[i].y))
	for i in path.size():
		path[i].y *= s
	_walk(Vector3(path[0].x,0,path[0].y),path,0.)
	path.reverse()
	_walk(Vector3(path[0].x,0,path[0].y),path,0.)
