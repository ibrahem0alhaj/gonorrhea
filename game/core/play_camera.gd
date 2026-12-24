extends Camera3D
## Render camera. The pawn's camera still supplies the host's physics aim ray.

var correction := Vector3.ZERO
var _speed_fov := 0.
var _eye := 1.5


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func update_view(pawn: CharacterBody3D, yaw: float, pitch: float, aiming: bool, delta: float, reduced_shake := false) -> void:
	correction = correction.move_toward(Vector3.ZERO, delta * (6.0 if reduced_shake else 12.0))
	var pivot: Node3D = pawn.get_node("CameraPivot")
	var body := pawn.get_global_transform_interpolated()
	var rotation_basis := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	# B's physics sweep already bounds this arm length.
	var offset: Vector3 = pivot.get_node("Camera3D").position
	# The physics aim and collision sweep stay deterministic. Smooth the
	# transition into the low camera at render rate without adding head bob.
	var pace := 0.
	if not reduced_shake and not aiming and pawn.is_on_floor():
		if pawn._state.gait == PawnState.Gait.SLIDE:
			pace = 4.
		elif pawn._state.gait == PawnState.Gait.SPRINT:
			pace = 3. * clampf(pawn.get_real_velocity().length() / pawn.profile.sprint, 0., 1.)
	if delta <= 0.:
		_eye = pivot.position.y
		_speed_fov = 0.
	_eye = lerpf(_eye, pivot.position.y, 1. - exp(-28. * delta))
	_speed_fov = lerpf(_speed_fov, pace, 1. - exp(-10. * delta))
	var eye := body.origin + Vector3.UP * _eye + correction
	global_transform = Transform3D(rotation_basis, eye + rotation_basis * offset)
	fov = pawn.AIM_FOV if aiming else pawn.HIP_FOV + _speed_fov
