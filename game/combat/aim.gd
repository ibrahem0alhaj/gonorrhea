extends RefCounted
## Both the firing simulation and the reticle use this sight line. The camera
## chooses the point of interest, but only a clear path from the body can hit it.
const MASK := GameContract.WORLD_LAYER | GameContract.PAWN_LAYER
const THROW_SPEED := 32.
const THROW_RANGE := 32.
const GRAVITY := Vector3(0., -10., 0.)


static func trace(pawn: CharacterBody3D, start: Vector3, end: Vector3, mask := MASK) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(start, end, mask, [pawn.get_rid()])
	query.hit_from_inside = true
	return pawn.get_world_3d().direct_space_state.intersect_ray(query)


static func muzzle(pawn: CharacterBody3D) -> Vector3:
	var side := .31 if pawn._state.kit == &"omar" else .23
	if pawn._state.kit == &"adham":
		side = .34
	return pawn.to_global(Vector3(side * pawn.shoulder_sign, pawn.camera_pivot.position.y - .15, -.20))


static func solution(pawn: CharacterBody3D, reach: float, spread := Vector2.ZERO) -> Dictionary:
	var camera: Camera3D = pawn.camera
	var start := muzzle(pawn)
	var forward := (camera.global_basis * Vector3(spread.x, spread.y, -1)).normalized()
	var sight := camera.global_position
	# Probe beyond the damage cap so the HUD can flag a visible distant target.
	var focus := sight + forward * (maxf(reach, 70.) + camera.position.length())
	var optical := trace(pawn, sight, focus)
	if optical:
		focus = optical.position
	var offset := focus - start
	var blocked := offset.dot(forward) <= 0.
	var end := start if blocked else start + offset.normalized() * minf(offset.length() + .04, reach)
	var hit := {} if blocked else trace(pawn, start, end)
	var behind_cover := blocked or (not hit.is_empty() and hit.get("collider") is StaticBody3D \
			and start.distance_to(hit.position) + .3 < start.distance_to(end))
	return {"from": start, "end": end, "hit": hit, "blocked": blocked, "cover": behind_cover,
		"target": optical.get("collider"), "focus": focus, "in_range": offset.length() <= reach + .1}


static func launch(path: Dictionary) -> Vector3:
	var offset: Vector3 = path.end - path.from
	# Zero on the surface under the reticle. Open sky gets a useful mid-range zero.
	var flight := minf(offset.length(), THROW_RANGE if path.in_range else 14.) / THROW_SPEED
	return offset.normalized() * THROW_SPEED - GRAVITY * (.5 * flight)


static func point(origin: Vector3, velocity: Vector3, t: float) -> Vector3:
	return origin + velocity * t + GRAVITY * (.5 * t * t)
