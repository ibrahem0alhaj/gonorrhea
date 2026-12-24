extends SceneTree
## Godot --headless --path game --script res://tests/c/mannequin_smoke.gd

const AVATAR := preload("res://cast/avatar.tscn")
var _failures := 0

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var avatar := AVATAR.instantiate() as Node3D
    root.add_child(avatar)
    await process_frame
    var rig: Skeleton3D = avatar.skeleton
    _check(rig.get_bone_count() == 20, "20 reusable joints")
    _check(avatar.find_children("*", "CollisionObject3D", true, false).is_empty(), "visual has no gameplay collision")
    var mesh := avatar.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
    var bounds := mesh.get_aabb()
    _check(is_equal_approx(bounds.position.y, 0.0), "feet at y=0")
    _check(absf(bounds.size.y - 1.8) < 0.025, "height near 1.8 m")
    _check(bounds.position.z < -0.16 and bounds.end.z < 0.18, "-Z face and toe geometry")
    _check(mesh.skin != null and mesh.skin.get_bind_count() == 20, "mesh bound to common skeleton")
    _check(mesh.material_override is ShaderMaterial, "cel material installed")
    print("C0 mesh bounds: ", bounds)

    var expected := {
        "HandR": Vector3(0.411, 0.835, -0.027),
        "HandL": Vector3(-0.411, 0.835, -0.027),
        "Back": Vector3(0, 1.325, 0.14),
        "Head": Vector3(0, 1.79, 0),
    }
    for socket_name: String in expected:
        var socket: Marker3D = avatar.get_socket(socket_name)
        _check(socket != null and socket.global_position.distance_to(expected[socket_name]) < 0.005,
            "%s socket at rest" % socket_name)
        if socket:
            print(socket_name, ": ", socket.global_position)

    var hand: Marker3D = avatar.get_socket("HandR")
    var initial := hand.global_position
    rig.set_bone_pose_rotation(rig.find_bone("ForearmR"), Quaternion(Vector3.RIGHT, 1.15))
    rig.force_update_all_bone_transforms()
    await process_frame
    _check(hand.global_position.distance_to(initial) > 0.15, "hand socket follows posed forearm")
    rig.reset_bone_pose(rig.find_bone("ForearmR"))
    rig.force_update_all_bone_transforms()
    await process_frame
    _check(hand.global_position.distance_to(initial) < 0.005, "rest pose restored")
    avatar.queue_free()
    print("C0 mannequin smoke: ", "PASS" if _failures == 0 else "FAIL (%d)" % _failures)
    quit(0 if _failures == 0 else 1)

func _check(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        push_error(label)
    else:
        print("PASS: ", label)
