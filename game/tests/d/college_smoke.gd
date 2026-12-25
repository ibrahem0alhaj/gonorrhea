extends "res://tests/d/arena_smoke.gd"
## Reuse the arena fixture's physical walk, ray and capture checks. Run the
## entire route with Omer, whose capsule is wider than the other nine kits.

const COLLEGE := preload("res://maps/college/college.tscn")
const Mason := preload("res://maps/masonry.gd")


func _run() -> void:
	var arena := COLLEGE.instantiate()
	root.add_child(arena)
	pawn = PAWN.instantiate()
	root.add_child(pawn)
	pawn.set_local_camera(true)
	await physics_frame
	await physics_frame
	space = arena.get_world_3d().direct_space_state
	_interior(arena.get_node("Scenery"))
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
	print("Fakeeh: 8 doors, 8 workstations, lifts, signs, 22 starts, 20 exits, flanks, 4 ramps, drops, camera, capture. Failures ", failures)
	quit(int(failures > 0))


func _interior(scenery: Node3D) -> void:
	var indicators := 0
	var clinical := 0
	for label: Label3D in scenery.find_children("*","Label3D",false,false):
		if label.text == "G":
			indicators += 1
			_check(label.position.x * label.basis.z.x < 0., "Lift doors face the atrium")
		if label.text in ["مركز المهارات السريرية","CLINICAL SKILLS CENTER"]:
			clinical += 1
			var width := label.get_aabb().size.x
			_check(width > 0. and absf(label.position.x) + width*.5 < 3., "Clinical sign margins")
		if label.language == "ar":
			_check(label.font == preload("res://maps/lettering/tajawal/Tajawal-Bold.ttf"),label.text)
	_check(indicators == 4 and clinical == 2, "One front for each lift and both lines on the lab wall")
	var library: Array = scenery.get_node("Library").mesh.surface_get_arrays(0)
	var reception: Array = scenery.get_node("StudentServices").mesh.surface_get_arrays(0)
	for s: int in [-1,1]:
		var gallery := scenery.get_node("NorthGallery" if s < 0 else "SouthGallery") as MeshInstance3D
		var faces := gallery.mesh.get_faces()
		for x: int in [-1,1]:
			var a := Vector3(x*24,1.4,s*3.94)
			var b := Vector3(x*32,1.4,s*3.94)
			var front := _ray(a,b)
			var rear := _ray(b,a)
			_check(front and rear and rear.position.distance_to(front.position) >= 2.5, "Solid lift shaft")
			for edge: float in [5.5,10.,25.,30.5]:
				_single_surface(faces,Vector3(x*edge,1.37,12*s+.06),Vector3.RIGHT)
			for center: float in [7.75,27.75]:
				_single_surface(faces,Vector3(x*center,3.5,12*s+.06),Vector3.UP)
		_station(library,Vector3(s*29.18,.88,-18.19),Vector3.FORWARD)
		_station(library,Vector3(s*17.99,.88,-19.53),Vector3.FORWARD)
		_station(library,Vector3(s*1.65,.88,-14.16),Vector3.FORWARD)
		_station(reception,Vector3(s*2.34,1.13,-8.17),Vector3.BACK)


# Probe the baked triangles, since a collision ray cannot see a repeated wall
# face behind the trim. Sample away from the diagonal of each quad.
func _single_surface(faces: PackedVector3Array, at: Vector3, axis: Vector3) -> void:
	var hits := 0
	for i in range(0,faces.size(),3):
		if Geometry3D.segment_intersects_triangle(at - axis*.04, at + axis*.04,
				faces[i],faces[i+1],faces[i+2]) != null:
			hits += 1
	_check(hits == 1, "Expected a single frame face at %s, got %d" % [at,hits])


func _station(data: Array, desk: Vector3, toward: Vector3) -> void:
	var seat := desk + toward
	var hit := _ray(seat + Vector3.UP,seat - Vector3.UP)
	_check(hit and absf(desk.y - hit.position.y - .36) < .02,"Chair facing desk at %s" % desk)
	var panel := desk + Vector3.UP*.43 - toward*.16
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var surfaces: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var lit := false
	for i in range(0,points.size(),3):
		if surfaces[i].x != Mason.Finish.LAMP or points[i].distance_squared_to(panel) > .23:
			continue
		lit = true
		if (points[i]-panel).dot(toward) <= 0.:
			_check(false,"Screen faces its chair at %s" % desk)
			return
	_check(lit,"Active display at %s" % desk)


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
