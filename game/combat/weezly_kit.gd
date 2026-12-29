extends RefCounted
## The host owns all rays, movement credit, exposure and flower impacts.
const Pawn := preload("res://combat/pawn.gd")
const Aim := preload("res://combat/aim.gd")
const Router := preload("res://combat/ibrahim_kit.gd")
const SHELLS := 6
const RELOAD := 1.55
const INTERVAL := .67
const REACH := 16.
const PELLET := 7.
const CHARGED_PELLET := 10.
const RUN_METRES := 14.
const FLASH_WINDUP := .32
const FLASH_RADIUS := 13.
const FLASH_DURATION := 1.85
const FLASH_COOLDOWN := 16.
const MARK_RANGE := 24.
const RADIUS := 4.5
const WARNING := 1.1
const WAVE_COUNT := 5
const WAVE_INTERVAL := .4
const WAVE_DAMAGE := 26.

var _mark := Vector3.ZERO
var _waves := 0
var _next_wave := 0.


static func _cue(host, pawn: Pawn, phase: StringName, point: Vector3, data := {}) -> void:
	data[&"kit"] = &"weezly"
	data[&"phase"] = phase
	data[&"point"] = point
	host._record(&"skill", pawn, point, -1, data)


static func pellet_offset(i: int, focused: bool) -> Vector2:
	if i == 0:
		return Vector2.ZERO
	# Two staggered groups keep a useful centre at the edge of the cone.
	var radius := .036 if i <= 3 else .082
	var angle := (i - 1) * TAU / 3. if i <= 3 else (i - 4) * TAU / 5. + .42
	return Vector2.from_angle(angle) * radius * (.78 if focused else 1.)


static func shoot(host, pawn: Pawn, drift: Vector2) -> void:
	var cd := pawn._state.cooldowns
	var ready: bool = cd.get(&"stride", 0.) >= 1.
	if ready:
		cd[&"stride"] = 0.
	var path := Aim.solution(pawn, REACH, drift)
	var start: Vector3 = path.from
	var axis: Vector3 = path.end - start
	var payload := {"charged": ready, "aim": pawn.aiming}
	if path.blocked or axis.length_squared() < .000001:
		host._record(&"fire", pawn, start, -1, payload)
		return
	# Converge on the crosshair, then spread from the muzzle. Each ray
	# terminates at the first surface. One damage event per victim per shot.
	var basis := Basis.looking_at(axis, Vector3.UP if absf(axis.normalized().y) < .999 else Vector3.FORWARD)
	var victims: Dictionary[Pawn, float] = {}
	var impacts: Dictionary[Pawn, Vector3] = {}
	var end: Vector3 = path.hit.get("position", path.end)
	host._record(&"fire", pawn, end, -1, payload)
	for i in 9:
		var offset := pellet_offset(i, pawn.aiming)
		var ray := basis * Vector3(offset.x, offset.y, -1.).normalized()
		var hit := Aim.trace(pawn, start, start + ray * REACH)
		var other := hit.get("collider") as Pawn
		if not host._is_enemy(pawn, other):
			continue
		var falloff := 1. - .65 * smoothstep(5., REACH, start.distance_to(hit.position))
		victims[other] = victims.get(other, 0.) + (CHARGED_PELLET if ready else PELLET) * falloff
		impacts[other] = hit.position
	for other in victims:
		host._damage(pawn, other, victims[other], impacts[other])


static func start_flash(host, pawn: Pawn) -> void:
	pawn._state.cooldowns[&"glint"] = FLASH_WINDUP
	_cue(host, pawn, &"glint", pawn.camera_pivot.global_position)


static func _flash(host, pawn: Pawn) -> void:
	var origin := pawn.camera_pivot.global_position + Vector3.UP * .18
	_cue(host, pawn, &"flash", origin)
	for entry in host._combatants.values():
		var target: Pawn = entry.pawn
		if not host._is_enemy(pawn, target):
			continue
		var eyes := target.camera_pivot.global_position
		var to_light := origin - eyes
		var distance := to_light.length()
		if distance >= FLASH_RADIUS or Aim.trace(pawn, origin, eyes, GameContract.WORLD_LAYER):
			continue
		var facing := -target.camera.global_basis.z.dot(to_light.normalized())
		var exposure := lerpf(.13, 1., smoothstep(-.15, .72, facing))
		exposure *= 1. - smoothstep(6., FLASH_RADIUS, distance)
		var cd := target._state.cooldowns
		cd[&"blind"] = maxf(cd.get(&"blind", 0.), FLASH_DURATION * exposure)


func start_letter(host, pawn: Pawn) -> bool:
	var cd := pawn._state.cooldowns
	if _waves or cd.get(&"battery", 0.) < 100. or cd.get(&"outage", 0.) > 0. or cd.get(&"ult_lock", 0.) > 0.:
		return false
	var path := Aim.solution(pawn, MARK_RANGE)
	# Allow aiming at feet, an enemy or a wall. Drop the marker onto the
	# near side of the first obstruction. A sky shot never spends charge.
	var contact: Dictionary = path.hit
	var foot: Dictionary = {}
	if not path.blocked and contact:
		var near: Vector3 = contact.position + contact.normal * .09
		foot = Aim.trace(pawn, near, near + Vector3.DOWN * 5., GameContract.WORLD_LAYER)
	if foot.is_empty() or foot.normal.y < .7 or pawn.global_position.distance_to(foot.position) > MARK_RANGE \
			or Aim.trace(pawn, pawn.camera_pivot.global_position, foot.position + Vector3.UP * .12, GameContract.WORLD_LAYER):
		cd[&"no_floor"] = .96
		return false
	_mark = foot.position
	_waves = WAVE_COUNT
	_next_wave = WARNING
	cd.erase(&"no_floor")
	cd[&"battery"] = 0.
	cd[&"ult_lock"] = 12. if host.practice else Router.MIN_ULT_TIME
	_cue(host, pawn, &"letter", _mark, {"normal": foot.normal})
	return true


func _wave(host, pawn: Pawn) -> void:
	for entry in host._combatants.values():
		var target: Pawn = entry.pawn
		if not host._is_enemy(pawn, target):
			continue
		var offset := target.global_position - _mark
		if absf(offset.y) > 2.6 or Vector2(offset.x, offset.z).length_squared() > RADIUS * RADIUS:
			continue
		var center := target.global_position + target.collider.position
		if not Aim.trace(pawn, _mark + Vector3.UP * .85, center, GameContract.WORLD_LAYER):
			host._damage(pawn, target, WAVE_DAMAGE, center, false)


func step(host, pawn: Pawn, dt: float) -> bool:
	var state := pawn._state
	var cd := state.cooldowns
	if state.gait in [PawnState.Gait.RUN, PawnState.Gait.SPRINT] and pawn.is_on_floor() \
			and not pawn.dashed_this_step and cd.get(&"shove_active", 0.) <= 0.:
		var travel := pawn.get_position_delta()
		var metres := minf(Vector2(travel.x, travel.z).length(), pawn.profile.sprint * dt)
		cd[&"stride"] = minf(1., cd.get(&"stride", 0.) + metres / RUN_METRES)
	if _waves > 0:
		_next_wave -= dt
		while _waves > 0 and _next_wave <= .00001:
			if _waves == WAVE_COUNT:
				_cue(host, pawn, &"shower", _mark)
			_wave(host, pawn)
			_waves -= 1
			_next_wave += WAVE_INTERVAL
	else:
		var time := 16. if host.practice else Router.CHARGE_TIME
		cd[&"battery"] = minf(100., cd.get(&"battery", 0.) + dt * 100. / time)
	if cd.has(&"no_floor"):
		cd[&"no_floor"] = maxf(0., cd[&"no_floor"] - dt)
	if cd.get(&"glint", 0.) > 0.:
		cd[&"glint"] -= dt
		if cd[&"glint"] <= .00001:
			cd.erase(&"glint")
			_flash(host, pawn)
		return true
	return false


func cancel(host, pawn: Pawn) -> void:
	var cd := pawn._state.cooldowns
	if cd.erase(&"glint") or _waves:
		_cue(host, pawn, &"cancel", pawn.global_position)
	_waves = 0
	cd.erase(&"stride")
	cd.erase(&"no_floor")
