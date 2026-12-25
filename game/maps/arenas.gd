extends RefCounted
## Both maps inherit the same spawn banks and capture area. Detach the old
## world synchronously so its physics never overlap the new one.

const Lobby := preload("res://modes/party_lobby.gd")
const SCENES := {
	Lobby.PORT: preload("res://maps/port_noor.tscn"),
	Lobby.COLLEGE: preload("res://maps/college/college.tscn"),
}


static func select(current: Node3D, id: StringName) -> Node3D:
	var scene: PackedScene = SCENES[id]
	if current.scene_file_path == scene.resource_path:
		return current
	var level := current.get_parent()
	var next := scene.instantiate() as Node3D
	next.name = current.name
	current.set_night(false)
	level.remove_child(current)
	current.queue_free()
	level.add_child(next)
	return next
