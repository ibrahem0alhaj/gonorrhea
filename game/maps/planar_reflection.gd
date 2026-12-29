extends SubViewport
## One small mirror view per active map. Only the receiver samples its
## texture, and the receiver is always outside the mirror camera's mask.
## On the sea, include only the fleet and moorings above the retaining wall.

const MARINA := 1 << 18
const RECEIVER := 1 << 17

var _surface: ShaderMaterial
var _camera := Camera3D.new()
var _height: float
var _sea: bool
var _source: Environment


static func attach(mesh: MeshInstance3D, material: ShaderMaterial, height: float, sea: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mirror := new()
	mirror.name = "Reflection"
	mirror._surface = material
	mirror._sea = sea
	mirror._height = height
	mesh.layers = RECEIVER
	mesh.add_child(mirror)


func _ready() -> void:
	process_priority = 100
	size = Vector2i(512,288)
	render_target_update_mode = UPDATE_DISABLED
	gui_disable_input = true
	_camera.cull_mask = MARINA if _sea else 1
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	_surface.set_shader_parameter("planar_view",get_texture())


func _process(_delta: float) -> void:
	var viewport := get_parent().get_viewport()
	var eye := viewport.get_camera_3d()
	var active := not viewport.disable_3d and eye and eye.projection == Camera3D.PROJECTION_PERSPECTIVE
	if active:
		var pos := eye.global_position
		active = pos.y > _height+.04
		if _sea:
			active = active and pos.z > 2. and eye.global_basis.z.z < .42
		else:
			active = active and absf(pos.z)<14. and eye.global_basis.z.y>-.77
	if active != (render_target_update_mode == UPDATE_ALWAYS):
		render_target_update_mode = UPDATE_ALWAYS if active else UPDATE_DISABLED
		_surface.set_shader_parameter("has_planar_view",active)
	if not active:
		return
	var rect := viewport.get_visible_rect().size
	var width := clampi(roundi(rect.x * .4),320,768)
	var target := Vector2i(width,maxi(roundi(width * rect.y / rect.x),1))
	if size != target:
		size = target
	var env := eye.environment if eye.environment else eye.get_world_3d().environment
	if env != _source:
		# Avoid repeating the full post-processing stack for blurred reflections.
		_source = env
		_camera.environment = env.duplicate() if env else null
		if env:
			_camera.environment.ssao_enabled = false
			_camera.environment.volumetric_fog_enabled = false
			_camera.environment.glow_enabled = false
	_camera.keep_aspect = eye.keep_aspect
	_camera.set_perspective(eye.fov,eye.near,eye.far)
	var view := eye.get_camera_transform()
	view.origin.y = 2.*_height-view.origin.y
	# Reflect the view across the horizontal plane. Flipping up here and
	# the screen V coordinate in the shader retains front-face winding.
	var forward := (-view.basis.z).bounce(Vector3.UP)
	var up := -view.basis.y.bounce(Vector3.UP)
	_camera.global_transform = Transform3D(Basis.looking_at(forward,up),view.origin)
