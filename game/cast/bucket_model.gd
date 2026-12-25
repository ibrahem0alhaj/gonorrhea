extends RefCounted
## Held and thrown items share meshes, palettes and finishes.
const PARTS := preload("res://cast/omar_parts.glb")
static var _models: Dictionary[StringName, Mesh] = {}


static func mesh(kind: StringName) -> Mesh:
	if _models.is_empty():
		var template := PARTS.instantiate()
		var finish := ShaderMaterial.new()
		finish.shader = preload("res://cast/kitchen.gdshader")
		finish.set_shader_parameter(&"canvas", preload("res://cast/omar_materials.png"))
		for part: MeshInstance3D in template.find_children("*", "MeshInstance3D", true, false):
			var key := StringName(part.name.to_lower())
			var material := finish
			if key in [&"spicy", &"spill"]:
				material = finish.duplicate()
				material.set_shader_parameter(&"hot", true)
			part.mesh.surface_set_material(0, material)
			_models[key] = part.mesh
		template.free()
	return _models[kind]
