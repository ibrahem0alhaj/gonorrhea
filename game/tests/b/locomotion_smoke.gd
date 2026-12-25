extends SceneTree
## Deterministic 60 Hz drills on the actual Port Said collision geometry.
const MAP := preload("res://maps/port_noor.tscn")
const PAWN := preload("res://combat/pawn.tscn")
const Player := preload("res://combat/pawn.gd")
const Profile := preload("res://combat/movement_profile.gd")
const A := InputFrame.Action
const Gait := PawnState.Gait
const DT := 1. / 60.

var failures := 0
var pawn: Player
var other: Player


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.add_child(MAP.instantiate())
	pawn = PAWN.instantiate()
	other = PAWN.instantiate()
	root.add_child(pawn)
	root.add_child(other)
	other.position = Vector3(-11., 0., 17.)
	await physics_frame
	await physics_frame
	for kit: StringName in GameContract.KIT_IDS:
		var baseline: Profile = Profile.for_kit(kit)
		if kit == &"ibrahim":
			_check(baseline.run == 7.65 and baseline.sprint == 10.15, "Ibrahim takes the light profile")
		elif kit == &"omar":
			_check(baseline.run == 6.15 and baseline.sprint == 8.35, "Omer uses heavy movement")
		else:
			_check(baseline.run == 7. and baseline.sprint == 9.45, "Common roster pace")
	for weight in [Profile.Weight.STANDARD, Profile.Weight.HEAVY, Profile.Weight.LIGHT]:
		_profile_drill(weight)
	pawn.profile = Profile.new()
	_buffers()
	_slides()
	_ramps()
	await _clearance()
	print("B11 movement drills: ", failures, " failures")
	quit(int(failures > 0))


func _place(point := Vector3(0., 0., 8.)) -> void:
	var state := PawnState.new()
	state.position = point + Vector3.UP * .014
	pawn.apply_state(state)
	_ticks(6, Vector2.ZERO)
	_check(pawn.is_on_floor(), "Grounded start at %s" % point)


func _ticks(count: int, move: Vector2, held := 0, press := 0) -> void:
	var frame := InputFrame.new()
	frame.move = move
	frame.held = held
	frame.pressed = press
	for i in count:
		pawn.step(frame, DT)
		frame.pressed = 0


func _profile_drill(weight: Profile.Weight) -> void:
	_place()
	var p := Profile.new(weight)
	pawn.profile = p
	_ticks(14, Vector2.UP, A.WALK | A.SPRINT)
	_check(absf(-pawn.velocity.z - p.walk) < .005, "Walk wins over sprint")
	_ticks(14, Vector2.UP)
	_check(absf(-pawn.velocity.z - p.run) < .005, "Run pace")
	_ticks(14, Vector2.UP, A.SPRINT)
	_check(absf(-pawn.velocity.z - p.sprint) < .005, "Sprint pace")
	var stop := pawn.position
	_ticks(10, Vector2.ZERO)
	_check(pawn.velocity.is_zero_approx() and stop.distance_to(pawn.position) < .6, "Precise sprint stop")
	_ticks(20, Vector2.UP, A.SPRINT | A.AIM)
	_check(absf(-pawn.velocity.z - p.walk) < .005, "Aiming is stable")
	_ticks(15, Vector2.DOWN, A.SPRINT)
	_check(pawn.velocity.z > p.run * .95, "Fast reversal")
	_place()
	var peak := 0.
	for i in 50:
		_ticks(1, Vector2.ZERO, 0, A.JUMP if i == 0 or i == 4 else 0)
		peak = maxf(peak, pawn.position.y)
	_check(absf(peak - 1.2) < .03 and pawn.is_on_floor(), "Shared jump height, no double jump")
	var distance := _slide_distance(Vector3(0., 0., 10.), Vector2.UP)
	_check(distance > 5. and distance < 7.8, "Useful flat slide on each weight")
	print(Profile.Weight.keys()[weight], " walk ", p.walk, " run ", p.run, " sprint ", p.sprint,
			" jump %.2f slide %.2f m" % [peak, distance])


func _buffers() -> void:
	_place(Vector3(31., 0., 10.))
	for i in 36:
		_ticks(1, Vector2.DOWN)
		if not pawn.is_on_floor():
			break
	_check(not pawn.is_on_floor(), "Walked off the quay")
	_ticks(3, Vector2.DOWN)
	_ticks(1, Vector2.DOWN, 0, A.JUMP)
	_check(pawn.velocity.y > 7., "Grace jump after leaving a ledge")
	_place()
	_ticks(1, Vector2.ZERO, 0, A.JUMP)
	for i in 40:
		_ticks(1, Vector2.ZERO)
		if pawn.velocity.y < 0. and pawn.position.y < .37:
			break
	_check(not pawn.is_on_floor(), "Jump queued in air")
	_ticks(6, Vector2.ZERO, 0, A.JUMP)
	_check(pawn.velocity.y > 5., "Buffered jump on landing")
	_place()
	_ticks(14, Vector2.UP)
	_ticks(30, Vector2.UP, 0, A.JUMP)
	_check(not pawn.is_on_floor(), "Slide queued in air")
	_ticks(8, Vector2.UP, 0, A.SLIDE)
	_check(pawn._state.gait == Gait.SLIDE, "Buffered slide on landing")


func _slides() -> void:
	_place()
	_ticks(12, Vector2.UP, A.WALK, A.SLIDE)
	_check(pawn._state.gait == Gait.WALK, "No slide from rest or walk")
	_ticks(13, Vector2.UP)
	_ticks(1, Vector2.UP, 0, A.SLIDE)
	_check(pawn._state.gait == Gait.SLIDE and pawn.collider.shape.height < 1.2, "Run into low slide")
	_check(other.collider.shape.height > 1.79, "Other player keeps independent capsule")
	var speed := -pawn.velocity.z
	_ticks(5, Vector2.RIGHT)
	_check(pawn.velocity.x > 0. and -pawn.velocity.z < speed and -pawn.velocity.z > 8., "Steer with momentum")
	_ticks(1, Vector2.UP, 0, A.JUMP)
	_check(pawn.velocity.y > 7. and -pawn.velocity.z > 8. and pawn.collider.shape.height > 1.79,
			"Slide jump keeps speed and returns to standing")
	_place()
	_ticks(14, Vector2.UP)
	_ticks(3, Vector2.UP, 0, A.SLIDE)
	_ticks(12, Vector2.DOWN)
	_check(pawn._state.gait != Gait.SLIDE, "Brake to cancel")
	_place()
	_ticks(14, Vector2.UP)
	_ticks(3, Vector2.UP, 0, A.SLIDE)
	var saved := pawn.read_state()
	_ticks(12, Vector2.UP)
	var end := pawn.position
	pawn.apply_state(saved)
	_ticks(12, Vector2.UP)
	_check(end.distance_to(pawn.position) < .002, "Active slide replay")
	pawn.apply_shove(Vector3.RIGHT)
	_check(pawn._state.gait != Gait.SLIDE and pawn.collider.shape.height > 1.79, "Shove interrupts slide")
	_ticks(12, Vector2.UP, A.SPRINT, A.SLIDE)
	_check(absf(pawn.position.x - end.x - 3.) < .02, "Slide does not extend shove")
	_place(Vector3(0., 0., -26.))
	_ticks(14, Vector2.UP)
	_ticks(38, Vector2.UP, A.SPRINT, A.SLIDE)
	_check(pawn.is_on_wall() and pawn._state.gait != Gait.SLIDE and pawn.position.z > -32., "Wall stops slide")


func _slide_distance(point: Vector3, dir: Vector2) -> float:
	_place(point)
	_ticks(15, dir, A.SPRINT)
	var start := pawn.position
	_ticks(1, dir, A.SPRINT, A.SLIDE)
	for i in 80:
		if pawn._state.gait != Gait.SLIDE:
			break
		_ticks(1, dir, A.SPRINT)
	_check(pawn._state.gait != Gait.SLIDE, "Slide expires")
	return start.distance_to(pawn.position)


func _ramps() -> void:
	var flat := _slide_distance(Vector3(0., 0., 10.), Vector2.UP)
	for s in [-1., 1.]:
		var uphill := _slide_distance(Vector3(s * 38., .36, -27.), Vector2(-s, 0.))
		var downhill := _slide_distance(Vector3(s * 24.5, 5.22, -27.), Vector2(s, 0.))
		print("Ramp ", s, " uphill/flat/downhill %.2f / %.2f / %.2f" % [uphill, flat, downhill])
		_check(uphill < flat - 1. and downhill > flat + 1. and downhill < 14.,
				"Both outer ramps respond to the grade")


func _clearance() -> void:
	var awning := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(4., .2, 6.)
	awning.add_child(shape)
	root.add_child(awning)
	awning.position = Vector3(0., 1.4, 0.)
	await physics_frame
	await physics_frame
	_place()
	_ticks(13, Vector2.UP)
	_ticks(48, Vector2.UP, 0, A.SLIDE)
	_check(pawn.position.z < 2.5 and pawn.collider.shape.height < 1.2, "No standing through a low ceiling")
	_ticks(1, Vector2.UP, 0, A.JUMP)
	_check(pawn.velocity.y < .1, "Headroom prevents upward jump")
	_ticks(100, Vector2.UP)
	_check(pawn.position.z < -3.4 and pawn.collider.shape.height > 1.79, "Walk clear and stand up")
	awning.queue_free()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
