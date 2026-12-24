extends RefCounted
## Host-owned lifetime for the four B4 signatures.

const Pawn := preload("res://combat/pawn.gd")
const CHEST := Vector3(0, 0.9, 0)
const EYES := Vector3(0, 1.5, 0)

var _kind: StringName
var _tuning: Dictionary
var _center := Vector3.ZERO
var _remaining := 0.0


func cast(host, pawn: Pawn, kind: StringName, tuning: Dictionary) -> bool:
	var origin := pawn.global_position
	_center = origin
	match kind:
		&"spill":
			var near := origin + Vector3.UP * 0.4
			var forward := -pawn.global_basis.z
			var end: Vector3 = near + forward * tuning.range
			var wall := _world_ray(pawn, near, end)
			if not wall.is_empty():
				end = wall.position - forward * 0.05
			var floor_hit := _world_ray(pawn, end, end - Vector3.UP * 8.0)
			if floor_hit.is_empty() or floor_hit.normal.y < 0.7:
				return false
			_center = floor_hit.position
		&"voice":
			var eye := origin + EYES
			var direction := -pawn.camera.global_basis.z
			var camera_origin := pawn.camera.global_position
			var ground := _world_ray(pawn, camera_origin, camera_origin + direction * (tuning.range + Pawn.CAMERA_DISTANCE))
			if ground.is_empty() or ground.normal.y < 0.7:
				return false
			var point: Vector3 = ground.position
			if eye.distance_to(point) > tuning.range or not _world_ray(pawn, eye, point + Vector3.UP * 0.04).is_empty():
				return false
			_center = point
		&"blink":
			if pawn._state.cooldowns.get(&"shove_active", 0.0) > 0.0:
				return false
			var direction := pawn.skill_move_direction
			if direction.is_zero_approx():
				direction = -pawn.global_basis.z
			pawn.blink(direction, tuning.range)
			if pawn.global_position.distance_squared_to(origin) < 0.0001:
				return false
			_emit(host, pawn, &"land", pawn.global_position)
	_kind = kind
	_tuning = tuning
	_remaining = tuning.duration
	var payload := {"duration": tuning.duration}
	if tuning.has("radius"):
		payload["radius"] = tuning.radius
	if kind == &"blink":
		payload["yaw"] = pawn.global_rotation.y
	_emit(host, pawn, &"windup" if kind == &"burst" or kind == &"voice" else &"cast", _center, payload)
	return true


func step(host, pawn: Pawn, delta: float) -> bool:
	if _kind == &"":
		return false
	var busy := _kind == &"burst"
	_remaining -= delta
	if _remaining > 0.00001:
		return busy
	match _kind:
		&"burst":
			_burst(host, pawn)
		&"voice":
			_emit(host, pawn, &"pulse", _center, {"radius": _tuning.radius})
			for combatant in host._combatants.values():
				var target: Pawn = combatant.pawn
				if host._is_enemy(pawn, target) and _in_radius(target, _center, _tuning.radius):
					_hit_visible(host, pawn, target, _center + CHEST, _center)
	clear(host, pawn, &"expired")
	return busy


func clear(host, pawn: Pawn, reason: StringName) -> void:
	if _kind == &"":
		return
	_emit(host, pawn, &"end", _center, {"reason": reason})
	_kind = &""
	_remaining = 0.0


func contains(pawn: Pawn) -> bool:
	return _kind == &"spill" and _in_radius(pawn, _center, _tuning.radius) \
			and _world_ray(pawn, _center + Vector3.UP * 0.15, pawn.global_position + Vector3.UP * 0.15).is_empty()


func _burst(host, pawn: Pawn) -> void:
	var origin := pawn.global_position + EYES
	var aim := -pawn.camera.global_basis.z
	var threshold := cos(deg_to_rad(_tuning.angle))
	var best: Pawn
	var best_distance: float = _tuning.range * _tuning.range
	for combatant in host._combatants.values():
		var target: Pawn = combatant.pawn
		if not host._is_enemy(pawn, target):
			continue
		var offset := target.global_position + CHEST - origin
		var distance := offset.length_squared()
		if distance > best_distance or offset.normalized().dot(aim) < threshold:
			continue
		if distance == best_distance and best != null and target._state.slot > best._state.slot:
			continue
		if _world_ray(pawn, origin, target.global_position + CHEST).is_empty():
			best = target
			best_distance = distance
	_emit(host, pawn, &"burst", origin)
	if best != null:
		_hit_visible(host, pawn, best, origin, pawn.global_position)


func _hit_visible(host, pawn: Pawn, target: Pawn, origin: Vector3, push_origin: Vector3) -> void:
	var center := target.global_position + CHEST
	if _world_ray(pawn, origin, center).is_empty():
		target.apply_shove(target.global_position - push_origin, _tuning.push)
		host._damage(pawn, target, _tuning.damage, center)


func _in_radius(pawn: Pawn, origin: Vector3, radius: float) -> bool:
	return pawn.global_position.distance_squared_to(origin) <= radius * radius


func _world_ray(pawn: Pawn, origin: Vector3, end: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(origin, end, GameContract.WORLD_LAYER)
	query.hit_from_inside = true
	return pawn.get_world_3d().direct_space_state.intersect_ray(query)


func _emit(host, pawn: Pawn, phase: StringName, position: Vector3, payload: Dictionary = {}) -> void:
	payload["kit"] = pawn._state.kit
	payload["phase"] = phase
	# The existing skill relay transports value, but omits GameEvent.position.
	payload["position"] = position
	payload["host_tick"] = host._last_tick
	host._record(&"skill", pawn, position, -1, payload)
