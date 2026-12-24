extends RefCounted
## Local-space pose clips for the C0 rig. Rotations are degrees, hip offsets are metres.

const BONES := [
    "Hips", "Spine", "Chest", "Head",
    "UpperArmR", "ForearmR", "UpperArmL", "ForearmL",
    "ThighR", "ShinR", "FootR", "ThighL", "ShinL", "FootL",
]

static func build(rig_path: NodePath, hip_rest: Vector3) -> AnimationLibrary:
    var library := AnimationLibrary.new()
    var idle := {"ForearmR": Vector3(8, 0, 0), "ForearmL": Vector3(8, 0, 0)}
    var breath := idle.merged({"Chest": Vector3(-3, 0, 0), "Head": Vector3(2, 0, 0)})
    _add(library, &"idle", rig_path, hip_rest, true, [
        [0.0, idle, 0.0], [0.95, breath, 0.013], [1.9, idle, 0.0],
    ])
    _add(library, &"run", rig_path, hip_rest, true, [
        [0.0, _stride(1, false), -0.015], [0.15, _stride(1, true), 0.035],
        [0.30, _stride(-1, false), -0.015], [0.45, _stride(-1, true), 0.035],
        [0.60, _stride(1, false), -0.015],
    ])
    var tuck := {
        "Spine": Vector3(-13, 0, 0), "UpperArmR": Vector3(33, 0, 12),
        "UpperArmL": Vector3(26, 0, -12), "ForearmR": Vector3(55, 0, 0),
        "ForearmL": Vector3(50, 0, 0), "ThighR": Vector3(48, 0, 0),
        "ThighL": Vector3(25, 0, 0), "ShinR": Vector3(-64, 0, 0),
        "ShinL": Vector3(-48, 0, 0),
    }
    _add(library, &"jump", rig_path, hip_rest, true, [[0.0, tuck, 0.0], [0.3, tuck, 0.0]])

    var aim := {
        "Chest": Vector3(-5, 12, 0), "UpperArmR": Vector3(57, 0, -22),
        "ForearmR": Vector3(36, 0, 0), "UpperArmL": Vector3(44, 0, 22),
        "ForearmL": Vector3(50, 0, 0), "Head": Vector3(0, -10, 0),
    }
    var recoil := aim.merged({
        "Chest": Vector3(8, 18, 0), "ForearmR": Vector3(59, 0, 0),
        "UpperArmR": Vector3(62, 0, -17),
    }, true)
    _add(library, &"fire", rig_path, hip_rest, false, [
        [0.0, aim, 0.0], [0.04, recoil, 0.014], [0.11, aim, 0.0], [0.18, idle, 0.0],
    ])

    var windup := {
        "Chest": Vector3(8, 40, -9), "Head": Vector3(2, -25, 0),
        "UpperArmR": Vector3(-24, 0, 18), "ForearmR": Vector3(96, 0, 0),
        "UpperArmL": Vector3(25, 0, 16), "ForearmL": Vector3(56, 0, 0),
        "ThighR": Vector3(12, 0, 0), "ShinR": Vector3(-20, 0, 0),
    }
    var shove := {
        "Spine": Vector3(-12, 0, 0), "Chest": Vector3(-12, -26, 6),
        "Head": Vector3(8, 18, 0), "UpperArmR": Vector3(66, 0, -5),
        "ForearmR": Vector3(14, 0, 0), "UpperArmL": Vector3(60, 0, 14),
        "ForearmL": Vector3(22, 0, 0), "ThighL": Vector3(18, 0, 0),
        "ShinL": Vector3(-24, 0, 0),
    }
    # Match B1's 120 ms melee windup at the point of full extension.
    _add(library, &"melee", rig_path, hip_rest, false, [
        [0.0, idle, 0.0], [0.075, windup, -0.012], [0.12, shove, -0.012],
        [0.19, shove, -0.012], [0.38, idle, 0.0],
    ])

    var flinch := {
        "Hips": Vector3(4, 0, 0), "Spine": Vector3(19, 0, 0),
        "Chest": Vector3(17, -10, 8), "Head": Vector3(-17, 9, 0),
        "UpperArmR": Vector3(20, 0, 42), "UpperArmL": Vector3(26, 0, -44),
        "ForearmR": Vector3(26, 0, 0), "ForearmL": Vector3(31, 0, 0),
        "ThighR": Vector3(34, 0, 0), "ShinR": Vector3(-44, 0, 0),
        "ThighL": Vector3(-14, 0, 0), "ShinL": Vector3(-18, 0, 0),
    }
    _add(library, &"hit", rig_path, hip_rest, false, [
        [0.0, idle, 0.0], [0.065, flinch, -0.01], [0.15, flinch, -0.01],
        [0.32, idle, 0.0],
    ])
    return library

static func _stride(side: int, passing: bool) -> Dictionary:
    var right := side == 1
    var lead := "R" if right else "L"
    var trail := "L" if right else "R"
    return {
        "Spine": Vector3(-9, 0, 0), "Chest": Vector3(-8, side * 11, side * -4),
        "Head": Vector3(9, side * -7, 0),
        "UpperArm" + lead: Vector3(-20 if passing else -29, 0, side * -12),
        "UpperArm" + trail: Vector3(22 if passing else 34, 0, side * 12),
        "Forearm" + lead: Vector3(40, 0, 0), "Forearm" + trail: Vector3(75, 0, 0),
        "Thigh" + lead: Vector3(8 if passing else 42, 0, 0),
        "Thigh" + trail: Vector3(-14 if passing else -29, 0, 0),
        "Shin" + lead: Vector3(-15, 0, 0), "Shin" + trail: Vector3(-94 if passing else -36, 0, 0),
        "Foot" + lead: Vector3(-12, 0, 0), "Foot" + trail: Vector3(22, 0, 0),
    }

static func _add(library: AnimationLibrary, key: StringName, rig_path: NodePath,
        hip_rest: Vector3, loop: bool, frames: Array) -> void:
    var clip := Animation.new()
    clip.length = frames.back()[0]
    clip.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
    for bone: String in BONES:
        var track := clip.add_track(Animation.TYPE_ROTATION_3D)
        clip.track_set_path(track, NodePath("%s:%s" % [rig_path, bone]))
        for frame: Array in frames:
            var degrees: Vector3 = frame[1].get(bone, Vector3.ZERO)
            clip.rotation_track_insert_key(track, frame[0], Quaternion.from_euler(degrees * PI / 180.0))
    var hip := clip.add_track(Animation.TYPE_POSITION_3D)
    clip.track_set_path(hip, NodePath("%s:Hips" % rig_path))
    for frame: Array in frames:
        clip.position_track_insert_key(hip, frame[0], hip_rest + Vector3.UP * frame[2])
    library.add_animation(key, clip)
