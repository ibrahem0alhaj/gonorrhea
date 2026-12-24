extends SkeletonModifier3D
## Apply step direction and posture after the action clip, leaving aim intact.

# A seated slide with one heel out, the other foot planted and the head level.
const SLIDE := {
    "Hips": Vector3(0, 0, 0), "Spine": Vector3(18, 0, -6),
    "Chest": Vector3(-7, 8, 0), "Head": Vector3(-11, -8, 6),
    "ThighR": Vector3(108, 0, 9), "ShinR": Vector3(-45, 0, 0),
    "FootR": Vector3(-38, 0, 0), "ThighL": Vector3(137, 0, -13),
    "ShinL": Vector3(-118, 0, 0), "FootL": Vector3(-18, 0, 0),
}
const SLIDE_ARMS := {
    "UpperArmR": Vector3(72, 0, -7), "ForearmR": Vector3(28, 0, 0),
    "UpperArmL": Vector3(-8, 0, -22), "ForearmL": Vector3(20, 0, 0),
}

var pitch := 0.0
var turn := 0.
var sliding := false
var floor_up := Vector3.UP
var _grade := Quaternion.IDENTITY
var _turn := 0.
var _low := 0.
var _arms := 0.
var _landing := 0.


func land() -> void:
    _landing = .16


func advance_pose(delta: float, action: bool) -> void:
    _low = move_toward(_low, 1. if sliding else 0., delta * 9.5)
    _arms = move_toward(_arms, 1. if sliding and not action else 0., delta * 19.)
    _turn = lerpf(_turn, turn, 1. - exp(-18. * delta))
    var target := Quaternion(Vector3.UP, floor_up.normalized()) if sliding else Quaternion.IDENTITY
    _grade = _grade.slerp(target, 1. - exp(-35. * delta)).normalized()
    _landing = maxf(0., _landing - delta)


func _process_modification() -> void:
    var rig := get_skeleton()
    var hips := rig.find_bone("Hips")
    var spine := rig.find_bone("Spine")
    var chest := rig.find_bone("Chest")
    var low := smoothstep(0., 1., _low)
    var sink := sin(PI * _landing / .16) * (1. - low)
    if low > 0. or sink > 0.:
        var height := rig.get_bone_pose_position(hips)
        height.y = lerpf(height.y, .161, low) - sink * .066
        rig.set_bone_pose_position(hips, height)
    if low > 0.:
        _blend(rig, SLIDE, low)
    if _arms > 0.:
        _blend(rig, SLIDE_ARMS, minf(low, _arms))
    if sink > 0.:
        for side in ["L", "R"]:
            _rotate(rig, rig.find_bone("Thigh" + side), Vector3.RIGHT, .36 * sink)
            _rotate(rig, rig.find_bone("Shin" + side), Vector3.RIGHT, -.73 * sink)
            _rotate(rig, rig.find_bone("Foot" + side), Vector3.RIGHT, .37 * sink)
    # Turn the legs into a strafe while keeping the chest on the crosshair.
    if absf(_turn) > .001:
        _rotate(rig, hips, Vector3.UP, _turn)
        _rotate(rig, spine, Vector3.UP, -_turn)
    if low > 0.:
        # Angle the extended leg along the ramp, keeping the upper body upright.
        var slope := Quaternion.IDENTITY.slerp(_grade, low)
        var pelvis := rig.get_bone_pose_rotation(hips)
        rig.set_bone_pose_rotation(hips, slope * pelvis)
        rig.set_bone_pose_rotation(spine, pelvis.inverse() * slope.inverse() * pelvis * rig.get_bone_pose_rotation(spine))
    if not is_zero_approx(pitch):
        var pose := rig.get_bone_pose_rotation(chest)
        rig.set_bone_pose_rotation(chest, pose * Quaternion(Vector3.RIGHT, pitch))


func _rotate(rig: Skeleton3D, bone: int, axis: Vector3, angle: float) -> void:
    rig.set_bone_pose_rotation(bone, Quaternion(axis, angle) * rig.get_bone_pose_rotation(bone))


func _blend(rig: Skeleton3D, target: Dictionary, weight: float) -> void:
    for joint: String in target:
        var bone := rig.find_bone(joint)
        var pose := rig.get_bone_pose_rotation(bone)
        var goal := Quaternion.from_euler(target[joint] * PI / 180.)
        rig.set_bone_pose_rotation(bone, pose.slerp(goal, weight))
