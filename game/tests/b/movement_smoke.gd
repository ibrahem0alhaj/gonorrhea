extends SceneTree

const DELTA := 1.0 / 60.0
const PREVIEW := preload("res://tests/b/movement_preview.tscn")

var failures := 0
var pawn


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var remote := preload("res://combat/pawn.tscn").instantiate()
	root.add_child(remote)
	check(not remote.get_node("CameraPivot/Camera3D").current, "Pawn camera disabled by default")
	remote.free()

	var arena := PREVIEW.instantiate()
	root.add_child(arena)
	arena.set_physics_process(false)
	pawn = arena.get_node("Pawn")
	var capsule: CapsuleShape3D = pawn.get_node("CollisionShape3D").shape
	check(is_equal_approx(capsule.radius, GameContract.CAPSULE_RADIUS), "Capsule radius")
	check(is_equal_approx(capsule.height, GameContract.CAPSULE_HEIGHT), "Capsule height")
	check(pawn.collision_layer == GameContract.PAWN_LAYER, "Pawn layer")
	check(pawn.get_node("VisualRoot") != null and pawn.camera.current, "Preview sockets and camera")

	await reset(Vector3.ZERO)
	await ticks(1, Vector2.UP)
	check(absf(pawn.velocity.z + 1.) < .01, "Run starts smoothly from rest")
	await ticks(6, Vector2.UP)
	check(absf(pawn.velocity.z + 7.) < .01, "Run reaches full speed on tick seven")
	var start: Vector3 = pawn.position
	await ticks(60, Vector2.UP)
	var straight: float = pawn.position.distance_to(start)
	await reset(Vector3.ZERO)
	await ticks(7, Vector2(-1, -1))
	start = pawn.position
	await ticks(60, Vector2(-1, -1))
	var diagonal: float = pawn.position.distance_to(start)
	check(absf(straight - 7.0) < 0.05 and absf(diagonal - straight) < 0.05,
			"Straight %.3f m, diagonal %.3f m" % [straight, diagonal])

	await reset(Vector3.ZERO)
	await ticks(7, Vector2.UP, 0, PI / 2.0)
	start = pawn.position
	await ticks(60, Vector2.UP, 0, PI / 2.0)
	check(absf(pawn.position.x - start.x + 7.0) < 0.05 and absf(pawn.position.z) < 0.05,
			"Camera-relative movement at 90 degrees")

	await reset(Vector3(0, 0, -10))
	await ticks(60, Vector2.UP)
	check(absf(pawn.position.z + 11.37) < 0.05 and pawn.is_on_wall(),
			"Wall stops capsule at z=%.3f" % pawn.position.z)

	await reset(Vector3.ZERO)
	await ticks(12, Vector2.UP, InputFrame.Action.DASH)
	check(absf(pawn.position.z + 4.0) < 0.05, "Open dash travels %.3f m" % -pawn.position.z)
	var dash_end: Vector3 = pawn.position
	await ticks(1, Vector2.UP, InputFrame.Action.DASH)
	check(absf(dash_end.distance_to(pawn.position) - 7.0 * DELTA) < 0.01,
			"Dash cooldown prevents retrigger")

	await reset(Vector3(4, 0, 0))
	await ticks(12, Vector2.UP, InputFrame.Action.DASH)
	check(absf(pawn.position.z + 2.12) < 0.05 and pawn.position.x > 3.95,
			"Dash into cover stops at z=%.3f" % pawn.position.z)
	check(pawn.read_state().cooldowns[&"dash_active"] <= 0.0, "Cover ends dash")

	await reset(Vector3.ZERO)
	var peak := 0.0
	for i in range(60):
		await ticks(1, Vector2.ZERO, InputFrame.Action.JUMP if i == 0 else 0)
		peak = maxf(peak, pawn.position.y)
	check(absf(peak - 1.2) < 0.1 and pawn.is_on_floor(), "Jump peak %.3f m and lands" % peak)

	await reset(Vector3(0, 0, 10.8))
	await ticks(1, Vector2.ZERO)
	check(pawn.camera.global_position.z < 11.55 and pawn.camera.position.z < 1.0,
			"Camera retracts before rear wall (z=%.3f)" % pawn.camera.global_position.z)
	await reset(Vector3.ZERO)
	await ticks(60, Vector2.ZERO)
	check(absf(pawn.camera.position.z - pawn.CAMERA_DISTANCE) < 0.01, "Camera returns after obstruction")
	await ticks(1, Vector2.ZERO, InputFrame.Action.SHOULDER)
	check(pawn.camera.position.x < 0.0, "Shoulder swap")
	await ticks(1, Vector2.ZERO, 0, 0.0, PI)
	check(is_equal_approx(pawn.aim_pitch, pawn.PITCH_LIMIT), "Pitch is bounded")

	var snapshot: PawnState = pawn.read_state()
	snapshot.slot = 3
	snapshot.kit = &"ibrahim"
	snapshot.team = 1
	snapshot.hp = 75.0
	snapshot.position = Vector3(1, 0, 2)
	snapshot.velocity = Vector3(1, 2, 3)
	snapshot.yaw = 0.4
	snapshot.cooldowns[&"dash"] = 2.0
	pawn.apply_state(snapshot)
	snapshot.cooldowns[&"dash"] = 0.0
	var restored: PawnState = pawn.read_state()
	check(restored.slot == 3 and restored.kit == &"ibrahim" and restored.team == 1
			and restored.hp == 75.0 and restored.position.is_equal_approx(Vector3(1, 0, 2))
			and restored.velocity.is_equal_approx(Vector3(1, 2, 3))
			and is_equal_approx(restored.yaw, 0.4) and restored.cooldowns[&"dash"] == 2.0,
			"PawnState round trip and independent cooldowns")

	print("B0 movement smoke: %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(0 if failures == 0 else 1)


func reset(position: Vector3) -> void:
	var state := PawnState.new()
	state.position = position + Vector3.UP * 0.01
	pawn.apply_state(state)
	await ticks(5, Vector2.ZERO)


func ticks(count: int, move: Vector2, pressed: int = 0, yaw: float = 0.0, pitch: float = 0.0) -> void:
	for i in range(count):
		await physics_frame
		var frame := InputFrame.new()
		frame.move = move
		frame.pressed = pressed if i == 0 else 0
		frame.yaw = yaw
		frame.pitch = pitch
		pawn.step(frame, DELTA)


func check(condition: bool, detail: String) -> void:
	if condition:
		print("PASS: ", detail)
	else:
		failures += 1
		push_error(detail)
