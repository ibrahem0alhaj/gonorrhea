extends Decal
## Broad indoor lights and roofed lanes need a soft contact shadow even where
## the sun is blocked. Only the walkable meshes receive this shared texture.
const GROUND := 1 << 16
static var _falloff: GradientTexture2D


static func attach(parent: Node3D, at := Vector3.ZERO, bed := false) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not _falloff:
		_falloff = GradientTexture2D.new()
		_falloff.fill = GradientTexture2D.FILL_RADIAL
		_falloff.fill_from = Vector2(.5,.5)
		_falloff.fill_to = Vector2(1.,.5)
		_falloff.gradient = Gradient.new()
		_falloff.gradient.offsets = PackedFloat32Array([0.,.39,.81,1.])
		_falloff.gradient.colors = PackedColorArray([Color("0d2335b2"),Color("14324790"),
				Color("14324723"),Color("14324700")])
	var shade := new()
	shade.texture_albedo = _falloff
	shade.cull_mask = GROUND
	shade.size = Vector3(2.68,.12,4.69) if bed else Vector3(1.43,.81,1.23)
	shade.position = at
	shade.normal_fade = .91
	if not bed:
		# Fade with height as the character jumps. The decal follows the
		# interpolated avatar and shares its visibility during respawns.
		shade.position.y = -.09
		shade.lower_fade = 1.5
		shade.upper_fade = .12
		shade.modulate.a = .85
	shade.distance_fade_enabled = true
	shade.distance_fade_begin = 24.
	shade.distance_fade_length = 10.
	parent.add_child(shade)
