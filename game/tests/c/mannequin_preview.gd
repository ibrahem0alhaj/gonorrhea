extends Node3D

const AVATAR := preload("res://cast/avatar.tscn")
const SOCKET_COLORS := {
    "HandR": Color("#ffb548"),
    "HandL": Color("#ffb548"),
    "Back": Color("#64d9bd"),
    "Head": Color("#bca4ff"),
}

var _avatars: Array[Node3D] = []
var _markers: Array[MeshInstance3D] = []
var _posed := true
var _rear := false

func _ready() -> void:
    for i in range(2):
        var avatar := AVATAR.instantiate() as Node3D
        avatar.position.x = 0.74 if i == 0 else -0.74
        add_child(avatar)
        _avatars.append(avatar)
        for socket_name: String in SOCKET_COLORS:
            var marker := MeshInstance3D.new()
            var sphere := SphereMesh.new()
            sphere.radius = 0.022
            sphere.height = 0.044
            marker.mesh = sphere
            var material := StandardMaterial3D.new()
            material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
            material.albedo_color = SOCKET_COLORS[socket_name]
            material.no_depth_test = true
            marker.material_override = material
            avatar.get_socket(socket_name).add_child(marker)
            _markers.append(marker)
    _update_pose()
    var args := OS.get_cmdline_user_args()
    if args.size() >= 2 and args[0] == "--capture":
        if args.size() == 3 and args[2] == "rear":
            _rear = true
            _update_pose()
        await get_tree().process_frame
        await RenderingServer.frame_post_draw
        var result := get_viewport().get_texture().get_image().save_png(args[1])
        get_tree().quit(result)

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_SPACE:
                _posed = not _posed
                _update_pose()
            KEY_R:
                _rear = not _rear
                _update_pose()
            KEY_S:
                for marker in _markers:
                    marker.visible = not marker.visible

func _update_pose() -> void:
    _avatars[0].rotation.y = PI if _rear else 0.0
    _avatars[1].rotation.y = PI - 0.48 if _rear else -0.48
    var rig: Skeleton3D = _avatars[1].skeleton
    for bone in rig.get_bone_count():
        rig.reset_bone_pose(bone)
    if _posed:
        # A single diagnostic bend exercises elbows, knees and attached sockets.
        _rotate(rig, "Chest", Vector3.UP, 0.14)
        _rotate(rig, "UpperArmR", Vector3.BACK, 0.45)
        _rotate(rig, "ForearmR", Vector3.RIGHT, 1.15)
        _rotate(rig, "UpperArmL", Vector3.BACK, 0.12)
        _rotate(rig, "ForearmL", Vector3.RIGHT, 0.45)
        _rotate(rig, "ThighL", Vector3.RIGHT, 0.20)
        _rotate(rig, "ShinL", Vector3.RIGHT, -0.35)
        _rotate(rig, "Head", Vector3.UP, -0.15)

func _rotate(rig: Skeleton3D, bone_name: String, axis: Vector3, radians: float) -> void:
    rig.set_bone_pose_rotation(rig.find_bone(bone_name), Quaternion(axis, radians))
