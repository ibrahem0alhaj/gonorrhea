extends SkeletonModifier3D
## Add the current local aim after the clip has evaluated.

var pitch := 0.0

func _process_modification() -> void:
    if is_zero_approx(pitch):
        return
    var rig := get_skeleton()
    var chest := rig.find_bone("Chest")
    var pose := rig.get_bone_pose_rotation(chest)
    rig.set_bone_pose_rotation(chest, pose * Quaternion(Vector3.RIGHT, pitch))
