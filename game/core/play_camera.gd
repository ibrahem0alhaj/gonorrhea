extends Camera3D
## Render camera. The pawn's camera still supplies the host's physics aim ray.

var correction := Vector3.ZERO


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func update_view(pawn: CharacterBody3D, yaw: float, pitch: float, aiming: bool, delta: float, reduced_shake := false) -> void:
	correction = correction.move_toward(Vector3.ZERO, delta * (6.0 if reduced_shake else 12.0))
	var pivot: Node3D = pawn.get_node("CameraPivot")
	var body := pawn.get_global_transform_interpolated()
	var rotation_basis := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	# B's physics sweep already bounds this arm length.
	var offset: Vector3 = pivot.get_node("Camera3D").position
	global_transform = Transform3D(rotation_basis, body.origin + pivot.position + correction + rotation_basis * offset)
	fov = pawn.AIM_FOV if aiming else pawn.HIP_FOV
