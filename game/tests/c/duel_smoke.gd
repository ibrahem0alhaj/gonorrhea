extends SceneTree
## Godot --headless --path game --script res://tests/c/duel_smoke.gd

const AVATAR := preload("res://cast/avatar.tscn")
var _failures := 0

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var left := AVATAR.instantiate()
    var right := AVATAR.instantiate()
    left.configure(&"", 0)
    right.configure(&"", 1)
    root.add_child(left)
    root.add_child(right)
    var left_mesh := left.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
    var right_mesh := right.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
    _check(left_mesh.mesh == right_mesh.mesh and left_mesh.skin == right_mesh.skin,
        "both teams share the same imported mesh and skin")
    _check(left_mesh.get_instance_shader_parameter(&"team_tint") == Color("#f27a45")
        and right_mesh.get_instance_shader_parameter(&"team_tint") == Color("#39b9e4"),
        "team appearance stays per instance")

    var player := left.get_node("AnimationPlayer") as AnimationPlayer
    player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    var rig: Skeleton3D = left.skeleton
    var root_bone := rig.find_bone("Root")
    var thigh := rig.find_bone("ThighR")
    var arm := rig.find_bone("UpperArmR")
    var chest := rig.find_bone("Chest")
    var rest_root := rig.get_bone_pose(root_bone)
    left.set_motion(0.0, true, 0.0)
    player.advance(0.0)
    _check(player.current_animation == &"idle", "idle starts on motion input")
    left.set_motion(5.5, true, 0.0)
    player.advance(0.0)
    player.advance(0.16)
    var first_stride := rig.get_bone_pose_rotation(thigh)
    player.advance(0.27)
    _check(player.current_animation == &"run"
        and first_stride.angle_to(rig.get_bone_pose_rotation(thigh)) > 0.15
        and rig.get_bone_pose(root_bone).is_equal_approx(rest_root),
        "run alternates the stride with a fixed root")

    left.set_cues_muted(true)
    for action: StringName in [&"fire", &"melee", &"hit"]:
        var before_arm := rig.get_bone_pose_rotation(arm)
        var before_chest := rig.get_bone_pose_rotation(chest)
        left.play_event(_event(action))
        left.set_motion(5.5, true, 0.0)
        player.advance(0.0)
        player.advance(0.04)
        player.advance(0.075)
        _check(player.current_animation == action
            and maxf(before_arm.angle_to(rig.get_bone_pose_rotation(arm)),
                before_chest.angle_to(rig.get_bone_pose_rotation(chest))) > 0.15,
            "%s changes the pose and takes precedence over running" % action)
        player.advance(0.5)
        player.advance(0.0)
        _check(player.current_animation == &"run", "%s returns to running" % action)
        player.advance(0.15)

    left.set_motion(0.0, false, 0.0)
    _check(player.current_animation == &"jump", "airborne fallback")
    left.set_motion(0.0, true, 0.0)
    _check(player.current_animation == &"idle", "landing returns to idle")
    _check(left.transform.is_equal_approx(Transform3D.IDENTITY), "actions preserve the avatar root")

    left.play_event(_event(&"dash"))
    left.play_event(_event(&"shield"))
    for name: String in ["impact", "dash", "shield"]:
        var cue := left.get_node_or_null("Cues/" + name) as Node3D
        _check(cue != null and cue.visible and not cue.find_children("*", "MeshInstance3D", true, false).is_empty(),
            "%s draws while muted" % name)
        var voice := cue.find_children("*", "AudioStreamPlayer3D", true, false)[0] as AudioStreamPlayer3D
        _check(voice.stream.get_length() > 0.0 and voice.volume_db == -80.0, "%s has muted audio" % name)
    left.set_cues_muted(false)
    var shield_voice := left.get_node("Cues/shield").find_children("*", "AudioStreamPlayer3D", true, false)[0] as AudioStreamPlayer3D
    _check(shield_voice.volume_db == -8.0, "unmute restores the cue level")
    right.shield_audio = null
    right.play_event(_event(&"shield"))
    var fallback := right.get_node("Cues/shield")
    _check(not fallback.find_children("*", "MeshInstance3D", true, false).is_empty()
        and fallback.find_children("*", "AudioStreamPlayer3D", true, false).is_empty(),
        "shield renders with no audio resource")
    await create_timer(0.65).timeout
    _check(left.get_node("Cues").get_child_count() == 0 and right.get_node("Cues").get_child_count() == 0,
        "cues clean themselves up")
    print("C1 duel smoke %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
    quit(0 if _failures == 0 else 1)

func _event(kind: StringName) -> GameEvent:
    var event := GameEvent.new()
    event.kind = kind
    event.position = Vector3(0.08, 1.15, -0.20)
    return event

func _check(condition: bool, message: String) -> void:
    if condition:
        print("PASS: ", message)
    else:
        _failures += 1
        push_error(message)
