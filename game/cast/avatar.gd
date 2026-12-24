extends Node3D
## C0 common rig. Gameplay collision and animation playback are owned elsewhere.

const CEL_MATERIAL := preload("res://cast/mannequin_material.tres")
const SOCKETS := {
    "HandR": ["HandR", Vector3(0.011, -0.045, -0.002)],
    "HandL": ["HandL", Vector3(-0.011, -0.045, -0.002)],
    "Back": ["Chest", Vector3(0.0, 0.035, 0.14)],
    "Head": ["Head", Vector3(0.0, 0.28, 0.0)],
}

@onready var skeleton: Skeleton3D = find_children("*", "Skeleton3D", true, false)[0]

func _ready() -> void:
    for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
        mesh.material_override = CEL_MATERIAL
    for socket_name: String in SOCKETS:
        var data: Array = SOCKETS[socket_name]
        var attachment := BoneAttachment3D.new()
        attachment.name = socket_name + "Attachment"
        attachment.bone_name = data[0]
        skeleton.add_child(attachment)
        var socket := Marker3D.new()
        socket.name = socket_name
        socket.position = data[1]
        attachment.add_child(socket)

func get_socket(socket_name: StringName) -> Marker3D:
    if not SOCKETS.has(String(socket_name)):
        return null
    return skeleton.get_node(NodePath("%sAttachment/%s" % [socket_name, socket_name])) as Marker3D
