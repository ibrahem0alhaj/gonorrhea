extends Camera3D
## Keep mouse rotation immediate. Damping is only for the camera arm, field of
## view, landing height and corrections. World queries run on physics ticks.
const Aim := preload("res://combat/aim.gd")
const Pawn := preload("res://combat/pawn.gd")
const Combat := preload("res://combat/combat_rules.gd")
const Chef := preload("res://combat/omar_kit.gd")
const Router := preload("res://combat/ibrahim_kit.gd")
enum Target { CLEAR, ENEMY, FRIEND, HEAL, BLOCKED, FAR }

var correction := Vector3.ZERO
var focus := 0.
var bucket_close := false
var royal_spot := Vector3.INF
var royal_normal := Vector3.UP
var target := Target.CLEAR
var arc := PackedVector3Array()
var _eye := 1.5
var _pace := 0.
var _range := 10.
var _arm := Vector3.ZERO
var _is_close := false
var _last: WeakRef
var listener := AudioListener3D.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(listener)
	listener.top_level = true
	add_child(preload("res://fx/world_ink.gd").new())


func inspect(pawn: Pawn) -> void:
	arc.clear()
	royal_spot = Vector3.INF
	bucket_close = false
	target = Target.CLEAR
	if pawn._state.hp <= 0.:
		return
	var kit := pawn._state.kit
	var chef := kit == &"omar"
	var reach := Aim.THROW_RANGE if chef else Router.BEAM_RANGE if kit == &"ibrahim" else Combat.FIRE_RANGE
	if kit == &"akeel":
		reach = Combat.Akeel.ROYAL_RANGE if pawn._state.cooldowns.get(&"royal", 0.) > 0. else Combat.Akeel.REACH
	if kit == &"weezly":
		reach = Combat.Weezly.REACH
	if kit == &"adham":
		reach = Combat.Adham.REACH
	var path := Aim.solution(pawn, reach)
	if kit == &"akeel" and pawn._state.cooldowns.get(&"royal",0.) > 0. and not path.blocked:
		royal_spot = path.end
		royal_normal = Combat.Akeel.mark_normal(path)
	_range = clampf(pawn.camera.global_position.distance_to(path.focus), 1.5, 25.)
	var intended := path.target as Pawn
	var hit := path.hit as Dictionary
	var thrown := chef or kit == &"weezly"
	if thrown and not path.blocked:
		# Follow the same gravity and launch velocity as the authoritative toss.
		# A short preview makes the drop readable without showing enemies behind walls.
		var speed := Aim.launch(path)
		var start: Vector3 = path.from
		hit = {}
		var stop := clampf(start.distance_to(path.end)/Aim.THROW_SPEED+.015, .02, 1.)
		for i in range(1,13):
			var p := Aim.point(path.from, speed, stop*i/12.)
			hit = Aim.trace(pawn, start, p)
			if hit:
				p = hit.position
			if pawn.aiming:
				arc.append(p)
			if hit:
				break
			start = p
	var contact := hit.get("collider") as Pawn
	if path.blocked or (hit.get("collider") is StaticBody3D and
			(path.cover or intended or (thrown and hit.position.distance_to(path.end) > .6))):
		target = Target.BLOCKED
	elif contact and contact._state.hp > 0.:
		var ally := pawn._state.team != GameContract.TEAM_FFA and pawn._state.team == contact._state.team
		if ally:
			target = Target.HEAL if chef and contact._state.hp < GameContract.max_health(contact._state.kit) else Target.FRIEND
		else:
			target = Target.ENEMY
			if chef and Chef.bucket_ready(pawn._state):
				var start := pawn.global_position + pawn.collider.position
				var center := contact.global_position + contact.collider.position
				bucket_close = Chef.bucket_in_cone(center - start, Chef.bucket_direction(pawn,path)) \
						and Aim.trace(pawn,start,center).get("collider") == contact
	elif intended and not path.in_range:
		target = Target.FAR


func update_view(pawn: Pawn, yaw: float, pitch: float, aiming: bool, delta: float, reduced_shake := false) -> void:
	var snap: bool = delta <= 0. or not _last or _last.get_ref() != pawn
	var heavy := pawn._state.kit == &"omar"
	var pose := pawn.get_global_transform_interpolated()
	var look := Basis.from_euler(Vector3(pitch, yaw, 0.))
	var pivot := pawn.camera_pivot.position.y
	# Sounds are relative to the player, even when a wall pushes the camera forward.
	listener.global_transform = Transform3D(Basis(Vector3.UP, yaw), pose.origin + Vector3.UP * pivot)
	var goal := pawn.camera.position
	if snap:
		_last = weakref(pawn)
		_eye = pivot
		_arm = goal
		_pace = 0.
		focus = 1. if aiming else 0.
		correction = Vector3.ZERO
	else:
		focus = lerpf(focus, 1. if aiming else 0., 1. - exp(-19.*delta))
		correction *= exp(-delta * (14. if reduced_shake else 22.))
		_eye = lerpf(_eye, pivot, 1. - exp(-23.*delta))
		# A newly obstructed camera must retract immediately. Its outward sweep
		# is already damped by the physics arm on the pawn.
		var wall := goal.z < pawn.boom_length() - .03
		_arm.x = goal.x if wall else move_toward(_arm.x,goal.x,delta*12.)
		_arm.z = goal.z
		if wall:
			_eye = pivot
			correction = Vector3.ZERO
	var motion := 0.
	if not aiming and not reduced_shake and pawn.is_on_floor():
		if pawn._state.gait == PawnState.Gait.SLIDE:
			motion = 3.4
		elif pawn._state.gait == PawnState.Gait.SPRINT:
			motion = 2.6 * clampf(pawn.get_real_velocity().length()/pawn.profile.sprint,0.,1.)
	_pace = lerpf(_pace, motion, 1.-exp(-9.*delta))
	# Push forward along the optical axis. Zooming never changes the shot line.
	var zoom := smoothstep(0., 1., focus)
	var push := minf((1.02 if heavy else 1.14)*zoom, maxf(0.,_arm.z-1.1))
	var eye := pose.origin + Vector3.UP*_eye + correction + look * (_arm - Vector3.BACK*push)
	var anchor := pose.origin + Vector3.UP*pivot + look * (goal + Vector3.FORWARD*_range)
	global_transform = Transform3D(look, eye)
	if (anchor-eye).length_squared() > .02:
		look_at(anchor,Vector3.UP)
	fov = lerpf(Pawn.HIP_FOV+_pace, 56. if heavy else Pawn.AIM_FOV, zoom)
	var distance := goal.z
	var limit := 1.35 if heavy else 1.
	# A tight wall can squeeze the lens inside a backpack. Hide only the
	# local rig during that short first-person transition, with hysteresis.
	var close := distance < limit + (.14 if _is_close else 0.)
	if close != _is_close or snap:
		_is_close = close
		pawn.get_node("VisualRoot").visible = not close
