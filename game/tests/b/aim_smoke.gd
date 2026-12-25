extends SceneTree
## Test the actual collision arm, center ray and reticle classification at 60 Hz.
const Pawn := preload("res://combat/pawn.gd")
const BODY := preload("res://combat/pawn.tscn")
const Sight := preload("res://core/play_camera.gd")
const Aim := preload("res://combat/aim.gd")
const DELTA := 1./60.
var failures := 0
var eye := Sight.new()
var shooter: Pawn
var target: Pawn


func _initialize() -> void:
	call_deferred("_run")


func _box(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	body.position = at
	root.add_child(body)
	return body


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _settle(ticks: int, aim := false) -> void:
	var frame := InputFrame.new()
	frame.held = InputFrame.Action.AIM if aim else 0
	for i in ticks:
		await physics_frame
		shooter.step(frame, DELTA)
		eye.inspect(shooter)
		eye.update_view(shooter,0.,0.,aim,DELTA)


func _run() -> void:
	_box(Vector3(0,-1,-20),Vector3(60,2,80))
	shooter = BODY.instantiate()
	target = BODY.instantiate()
	root.add_child(shooter)
	shooter.host_combat = true
	root.add_child(target)
	root.add_child(eye)
	eye.make_current()
	var state := PawnState.new()
	state.kit = &"ibrahim"
	state.team = 0
	state.position = Vector3.UP * .005
	shooter.apply_state(state)
	target._state.team = 1
	target.position = Vector3(.72,.01,-11.)
	await _settle(20)
	_check(eye.target == Sight.Target.ENEMY and is_equal_approx(eye.fov, Pawn.HIP_FOV), "Beam sight")
	var before := eye.position
	await _settle(2, true)
	_check(eye.fov < Pawn.HIP_FOV and eye.fov > Pawn.AIM_FOV, "Progressive aim transition")
	await _settle(30, true)
	var path := Aim.solution(shooter,26.)
	_check(absf(eye.fov-51.) < .01 and before.z - eye.position.z > 1., "Beam zoom")
	_check(eye.unproject_position(path.focus).distance_to(eye.get_viewport().size * .5) < .25,
			"Displayed center agrees with authority at beam focus")
	var wall := _box(Vector3(.28,1.1,-.9),Vector3(.44,2.2,.25))
	await _settle(1,true)
	_check(eye.target == Sight.Target.BLOCKED and Aim.solution(shooter,26.).hit.collider == wall,
			"Camera sees a target over the shoulder but the weapon hits cover")
	wall.position = Vector3(0,1.,.94)
	await _settle(1,true)
	_check(eye.position.z < .82 and not shooter.get_node("VisualRoot").visible, "Camera stays in front of a wall")
	wall.queue_free()
	target.position = Vector3(.72,.01,-33.)
	await _settle(55)
	_check(eye.target == Sight.Target.FAR and shooter.get_node("VisualRoot").visible, "Reopen arm and signal range cap")
	_check(Aim.solution(shooter,26.).hit.is_empty(), "Out of range means no damage")
	state.kit = &"omar"
	state.ammo = 8
	shooter.apply_state(state)
	target._state.team = 0
	target._state.hp = 70.
	target.position = Vector3(.93,.01,-17.)
	await _settle(38,true)
	_check(eye.target == Sight.Target.HEAL and eye.arc.size() >= 9 and absf(eye.fov-56.) < .01,
			"Wide heavy aim and healing cue")
	_check(eye.arc[-1].distance_to(target.position + Vector3.UP*1.5) < .4,
			"Throw preview ends on target")
	target._state.hp = 100.
	await _settle(1,true)
	_check(eye.target == Sight.Target.FRIEND, "Full ally needs no healing")
	shooter.shoulder_sign = -1.
	target.position.x = -.93
	await _settle(18)
	_check(eye.position.x < -.9 and eye.arc.is_empty() and eye.target == Sight.Target.FRIEND,
			"Shoulder swap changes launch side and dropping aim hides trajectory")
	shooter._state.team = GameContract.TEAM_FFA
	target._state.team = GameContract.TEAM_FFA
	await _settle(1)
	_check(eye.target == Sight.Target.ENEMY, "Free For All has no healing targets")
	target.position = Vector3(-.93,.01,-1.12)
	await _settle(2)
	_check(eye.bucket_close, "A close enemy under the swapped shoulder sight is inside the throw cone")
	shooter._state.ammo = 0
	await _settle(1)
	_check(not eye.bucket_close, "Empty bucket suppresses finisher prompt")
	print("Aim and arm smoke failures ",failures)
	quit(int(failures > 0))
