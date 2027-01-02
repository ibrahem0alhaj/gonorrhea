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

var heavy := false
var broad := false
var bucket_grip := Transform3D.IDENTITY
var chicken_grip := Transform3D.IDENTITY
var heavy_speed := 0.
var hurl := 0.
var heave := 0.
var rushing := 0.
var dual_grip := false
var right_hand := Transform3D.IDENTITY
var left_hand := Transform3D.IDENTITY
var throw_turn := Vector3.ZERO
var keyboard := false
var hip_ready := 0.
var braced := 0.
var board := Transform3D.IDENTITY
var pull := 0.
var type_key := 0.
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
    if heavy or broad:
        for side: String in ["L","R"]:
            var sign_x := 1. if side == "R" else -1.
            for part: String in ["Shoulder", "Thigh"]:
                var joint := rig.find_bone(part + side)
                var shift := .135 if part == "Shoulder" else .045
                if broad:
                    shift = .06 if part == "Shoulder" else .026
                rig.set_bone_pose_position(joint,rig.get_bone_rest(joint).origin + Vector3.RIGHT*shift*sign_x)
    if heavy:
        _rotate(rig,spine,Vector3.RIGHT,heave - rushing*.17)
        _rotate(rig,chest,Vector3.UP,hurl)
        _rotate(rig,rig.find_bone("Head"),Vector3.UP,-hurl*.85)
        var base_pose := rig.get_bone_global_pose(chest)
        _arm(rig,"L",base_pose * bucket_grip,Vector3.ZERO,-1.)
        _arm(rig,"R",base_pose * chicken_grip,Vector3.ZERO,1.)
    if dual_grip:
        # Keep the feet in their movement cycle and counter-turn the head.
        _rotate(rig,spine,Vector3.RIGHT,throw_turn.x)
        _rotate(rig,chest,Vector3.UP,throw_turn.y)
        _rotate(rig,chest,Vector3.BACK,throw_turn.z)
        _rotate(rig,rig.find_bone("Head"),Vector3.UP,-throw_turn.y*.88)
        _rotate(rig,rig.find_bone("Head"),Vector3.RIGHT,-throw_turn.x*.7)
        var shoulders := rig.get_bone_global_pose(chest)
        _arm(rig,"R",shoulders * right_hand,Vector3.ZERO,1.)
        _arm(rig,"L",shoulders * left_hand,Vector3.ZERO,-1.)
    if keyboard:
        if hip_ready > .0:
            var base := rig.get_bone_pose_position(hips)
            base.y -= .034 * hip_ready
            rig.set_bone_pose_position(hips,base)
            _blend(rig, {
                "ThighR": Vector3(4, -8, 8), "ShinR": Vector3(-24,0,0),
                "FootR": Vector3(20,0,-8), "ThighL": Vector3(25,12,-7),
                "ShinL": Vector3(-22,0,0), "FootL": Vector3(-3,0,7)
            },hip_ready)
        _rotate(rig,chest,Vector3.UP,-.30*braced)
        _rotate(rig,rig.find_bone("Head"),Vector3.UP,.27*braced)
        var mount := rig.get_bone_global_pose(chest) * board
        _arm(rig,"R",mount,Vector3(.245,.095 + type_key,.126),1.)
        _arm(rig,"L",mount,Vector3(-.165-pull*.131,-.092+pull*.054,.010-pull*.055),-1.)


func _arm(rig: Skeleton3D, side: String, mount: Transform3D, wrist: Vector3, sign_x: float) -> void:
    var upper := rig.find_bone("UpperArm"+side)
    var lower := rig.find_bone("Forearm"+side)
    var hand := rig.find_bone("Hand"+side)
    var shoulder := rig.get_bone_global_pose(upper).origin
    var to_wrist := mount * wrist - shoulder
    var u := rig.get_bone_rest(lower).origin
    var v := rig.get_bone_rest(hand).origin
    var axis := to_wrist.normalized()
    var reach := clampf(to_wrist.length(), .08, u.length()+v.length()-.001)
    var down := Vector3(.56*sign_x,-1.,.15).slide(axis).normalized()
    var along := (u.length_squared()-v.length_squared()+reach*reach)/(2.*reach)
    var bend := sqrt(maxf(0.,u.length_squared()-along*along))
    var elbow := axis*along+down*bend
    var shoulder_pose := Basis(Quaternion(u.normalized(),elbow.normalized()))
    var elbow_pose := Basis(Quaternion(v.normalized(),(axis*reach-elbow).normalized()))
    var palm_pose := mount.basis
    var parent := rig.get_bone_global_pose(rig.get_bone_parent(upper)).basis
    rig.set_bone_pose_rotation(upper,(parent.inverse()*shoulder_pose).get_rotation_quaternion())
    rig.set_bone_pose_rotation(lower,(shoulder_pose.inverse()*elbow_pose).get_rotation_quaternion())
    rig.set_bone_pose_rotation(hand,(elbow_pose.inverse()*palm_pose).get_rotation_quaternion())


func _rotate(rig: Skeleton3D, bone: int, axis: Vector3, angle: float) -> void:
    rig.set_bone_pose_rotation(bone, Quaternion(axis, angle) * rig.get_bone_pose_rotation(bone))


func _blend(rig: Skeleton3D, target: Dictionary, weight: float) -> void:
    for joint: String in target:
        var bone := rig.find_bone(joint)
        var pose := rig.get_bone_pose_rotation(bone)
        var goal := Quaternion.from_euler(target[joint] * PI / 180.)
        rig.set_bone_pose_rotation(bone, pose.slerp(goal, weight))
