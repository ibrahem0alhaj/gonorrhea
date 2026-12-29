extends TextureRect
## One clean sample per display pixel. A small model can afford a 2 × 2
## resolve without rendering the unused areas to the sides of the lineup.

const DOUBLE_LIMIT := 960 * 1080
var _viewport: SubViewport
var _frame := Rect2()


func _init(view: SubViewport) -> void:
	_viewport = view
	texture = view.get_texture()
	expand_mode = EXPAND_IGNORE_SIZE
	texture_filter = TEXTURE_FILTER_LINEAR
	mouse_filter = MOUSE_FILTER_IGNORE


func frame(rect: Rect2) -> void:
	_frame = rect
	fit()


func fit() -> void:
	if not _frame.has_area() or not is_inside_tree():
		return
	# Match both edges to the pixel grid, including fractional layout scales.
	# This is a UI surface, independent of the player's 3D render scale.
	var parent := get_parent() as Control
	var transform := parent.get_global_transform_with_canvas()
	var corner := (transform * _frame.position).round()
	var pixels := Vector2i((transform * _frame.end).round() - corner).maxi(2)
	var inverse := transform.affine_inverse()
	position = inverse * corner
	size = Vector2(pixels) / transform.get_scale()
	var target := pixels * 2 if pixels.x * pixels.y <= DOUBLE_LIMIT else pixels
	if _viewport.size != target:
		_viewport.size = target
