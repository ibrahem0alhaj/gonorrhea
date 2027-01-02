extends StaticBody3D
## Identical fixed panels on the host and predicting clients. Only the host
## checks ground and occupancy. The reliable cast contains the final transform.
const PANEL_SIZE := Vector3(2.4, 2.8, .18)
const Aim := preload("res://combat/aim.gd")
var _middle: CollisionShape3D


static func occupied(pawn: CharacterBody3D, placement: Transform3D, panels: int) -> bool:
	var shape := BoxShape3D.new()
	shape.size = PANEL_SIZE * Vector3(panels, 1., 1.) + Vector3(.025, .025, .025)
	var query := PhysicsShapeQueryParameters3D.new()
	query.transform = placement.translated(Vector3.UP * PANEL_SIZE.y * .5)
	query.shape = shape
	query.collision_mask = GameContract.PAWN_LAYER
	return not pawn.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


static func placement_for(pawn: CharacterBody3D, reach: float) -> Vector3:
	var forward := -pawn.global_basis.z
	var start := pawn.global_position
	# Stop before cover. Neither an overhead beam nor a short obstacle should
	# leave the shutter embedded in the wall in front of the player.
	for height in [.4, 1.4, 2.6]:
		var eye: Vector3 = start + Vector3.UP * height
		var wall := Aim.trace(pawn, eye, eye + forward * reach, GameContract.WORLD_LAYER)
		if wall:
			reach = eye.distance_to(wall.position) - PANEL_SIZE.z * .5 - .05
	if reach < 1.:
		return Vector3.INF
	var point := start + forward * reach
	var ground := Aim.trace(pawn, point + Vector3.UP * .38, point - Vector3.UP * 5., GameContract.WORLD_LAYER)
	if not ground or ground.normal.y < .7:
		return Vector3.INF
	var placement := Transform3D(Basis(Vector3.UP, pawn.global_rotation.y), ground.position)
	if occupied(pawn, placement, 3):
		return Vector3.INF
	return placement.origin


func deploy(parent: Node, slot: int, at: Vector3, yaw: float) -> void:
	name = "Shutters%d" % slot
	collision_mask = 0
	collision_layer = GameContract.WORLD_LAYER
	top_level = true
	transform = Transform3D(Basis(Vector3.UP, yaw), at)
	var shape := BoxShape3D.new()
	shape.size = PANEL_SIZE
	for i in [-1, 0, 1]:
		var panel := CollisionShape3D.new()
		panel.shape = shape
		panel.position = Vector3(i * PANEL_SIZE.x, PANEL_SIZE.y * .5, 0.)
		add_child(panel)
		if i == 0:
			_middle = panel
	parent.add_child(self)


func set_open(open: bool) -> void:
	_middle.disabled = open


func retract() -> void:
	collision_layer = 0
	if get_parent():
		get_parent().remove_child(self)
	queue_free()
