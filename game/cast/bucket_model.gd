extends RefCounted
## Held and thrown items share meshes, palettes and finishes.
const PARTS := preload("res://cast/omar_parts.glb")
const Ink := preload("res://cast/ink_material.gd")
static var _models: Dictionary[StringName, Mesh] = {}


static func mesh(kind: StringName) -> Mesh:
	if _models.is_empty():
		var template := PARTS.instantiate()
		var finish := Ink.new(&"omar")
		var spicy := Ink.new(&"omar", true)
		for part: MeshInstance3D in template.find_children("*", "MeshInstance3D", true, false):
			var key := StringName(part.name.to_lower())
			var material := spicy if key in [&"spicy", &"spill"] else finish
			part.mesh.surface_set_material(0, material)
			_models[key] = part.mesh
		template.free()
	return _models[kind]
