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
    _add(library, &"walk", rig_path, hip_rest, true, [
        [0.0, _walk(1, false), -0.038], [0.23, _walk(1, true), 0.0],
        [0.46, _walk(-1, false), -0.038], [0.69, _walk(-1, true), 0.0],
        [0.92, _walk(1, false), -0.038],
    ])
    _add(library, &"run", rig_path, hip_rest, true, [
        [0.0, _stride(1, false), -0.015], [0.15, _stride(1, true), 0.035],
        [0.30, _stride(-1, false), -0.015], [0.45, _stride(-1, true), 0.035],
        [0.60, _stride(1, false), -0.015],
    ])
    _add(library, &"sprint", rig_path, hip_rest, true, [
        [0.0, _sprint(1, false), -0.058], [0.115, _sprint(1, true), 0.022],
        [0.23, _sprint(-1, false), -0.058], [0.345, _sprint(-1, true), 0.022],
        [0.46, _sprint(1, false), -0.058],
    ])
    var tuck := {
        "Spine": Vector3(-13, 0, 0), "UpperArmR": Vector3(33, 0, 12),
        "UpperArmL": Vector3(26, 0, -12), "ForearmR": Vector3(55, 0, 0),
        "ForearmL": Vector3(50, 0, 0), "ThighR": Vector3(48, 0, 0),
        "ThighL": Vector3(25, 0, 0), "ShinR": Vector3(-64, 0, 0),
        "ShinL": Vector3(-48, 0, 0),
    }
    var lift := {
        "Spine": Vector3(-9, 0, 0), "UpperArmL": Vector3(62, 0, -9),
        "ForearmL": Vector3(51, 0, 0), "UpperArmR": Vector3(-31, 0, 10),
        "ForearmR": Vector3(45, 0, 0), "ThighR": Vector3(56, 0, 0),
        "ShinR": Vector3(-82, 0, 0), "ThighL": Vector3(-16, 0, 0),
        "ShinL": Vector3(-23, 0, 0),
    }
    var drop := {
        "Spine": Vector3(-6, 0, 0), "UpperArmR": Vector3(5, 0, 36),
        "UpperArmL": Vector3(9, 0, -34), "ForearmR": Vector3(22, 0, 0),
        "ForearmL": Vector3(20, 0, 0), "ThighR": Vector3(9, 0, 0),
        "ShinR": Vector3(-12, 0, 0), "ThighL": Vector3(21, 0, 0),
        "ShinL": Vector3(-30, 0, 0),
    }
    _add(library, &"jump", rig_path, hip_rest, true, [
        [0.0, lift, 0.0], [.23, tuck, 0.018], [.49, drop, 0.0], [3., drop, 0.0],
    ])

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

    # The heel reaches full extension on the same damage tick as melee.
    var chamber := {
        "Spine": Vector3(6, 4, 6), "Chest": Vector3(0, 8, -2),
        "ThighR": Vector3(78, 0, 8), "ShinR": Vector3(-99, 0, 0),
        "ThighL": Vector3(11, 0, -5), "ShinL": Vector3(-14, 0, 0),
        "UpperArmL": Vector3(34, 0, -22), "ForearmL": Vector3(56, 0, 0)
    }
    var kick := {
        "Hips": Vector3(0, 11, 3), "Spine": Vector3(-17, -13, -6),
        "Chest": Vector3(2, -12, 1), "Head": Vector3(14, 12, 0),
        "ThighR": Vector3(107, 3, 8), "ShinR": Vector3(-12, 0, 0), "FootR": Vector3(-22, 0, 0),
        "ThighL": Vector3(4, -15, -9), "ShinL": Vector3(-7, 0, 0), "FootL": Vector3(3, 0, 6),
        "UpperArmL": Vector3(52, -18, -35), "ForearmL": Vector3(32, 5, 0)
    }
    _add(library, &"kick", rig_path, hip_rest, false, [
        [0., idle, 0.], [.07, chamber, -.028], [.12, kick, .005],
        [.17, kick, .005], [.27, chamber, -.02], [.37, idle, 0.]
    ])
    var dip := {"Chest": Vector3(16, -9, 0), "Head": Vector3(14, 3, 0),
        "UpperArmL": Vector3(68, 0, -18), "ForearmL": Vector3(42, 0, 0)}
    var shine := {"Chest": Vector3(-10, 0, 2), "Head": Vector3(-9, 0, 0),
        "UpperArmL": Vector3(-16, 0, -38), "ForearmL": Vector3(19, 0, 0)}
    _add(library, &"glint", rig_path, hip_rest, false, [
        [0., idle, 0.], [.17, dip, -.028], [.25, dip, -.028], [.32, shine, .016], [.52, idle, 0.]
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

static func _walk(side: int, passing: bool) -> Dictionary:
    var lead := "R" if side == 1 else "L"
    var trail := "L" if side == 1 else "R"
    return {
        "Chest": Vector3(-3, side * 6, side * -1),
        "Head": Vector3(3, side * -4, 0),
        "UpperArm" + lead: Vector3(-4 if passing else -17, 0, 0),
        "UpperArm" + trail: Vector3(2 if passing else 15, 0, 0),
        "Forearm" + lead: Vector3(13, 0, 0), "Forearm" + trail: Vector3(24, 0, 0),
        "Thigh" + lead: Vector3(3 if passing else 23, 0, 0),
        "Thigh" + trail: Vector3(14 if passing else -14, 0, 0),
        "Shin" + lead: Vector3(-7 if passing else -9, 0, 0),
        "Shin" + trail: Vector3(-44 if passing else -18, 0, 0),
        "Foot" + lead: Vector3(4 if passing else -6, 0, 0),
        "Foot" + trail: Vector3(12 if passing else 19, 0, 0),
    }


static func _sprint(side: int, passing: bool) -> Dictionary:
    var lead := "R" if side == 1 else "L"
    var trail := "L" if side == 1 else "R"
    return {
        "Spine": Vector3(-17, 0, 0), "Chest": Vector3(-9, side * 14, -side * 6),
        "Head": Vector3(19, -side * 10, side * 3),
        "UpperArm" + lead: Vector3(-4 if passing else -31, 0, -side * 6),
        "UpperArm" + trail: Vector3(30 if passing else 65, 0, side * 9),
        "Forearm" + lead: Vector3(59, 0, 0), "Forearm" + trail: Vector3(86, 0, 0),
        "Thigh" + lead: Vector3(3 if passing else 57, 0, 0),
        "Thigh" + trail: Vector3(-4 if passing else -39, 0, 0),
        "Shin" + lead: Vector3(-13 if passing else -42, 0, 0),
        "Shin" + trail: Vector3(-114 if passing else -32, 0, 0),
        "Foot" + lead: Vector3(-8, 0, 0), "Foot" + trail: Vector3(27, 0, 0),
    }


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
