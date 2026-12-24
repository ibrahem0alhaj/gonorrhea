extends RefCounted
## One optional real collider for testing the kit offline. Never a lobby roster entry.
const Pawn := preload("res://combat/pawn.gd")
const BODY := preload("res://combat/pawn.tscn")
const AVATAR := preload("res://cast/avatar.tscn")
const Combat := preload("res://combat/combat_rules.gd")
const SLOT := GameContract.MAX_PLAYERS - 1

var pawn: Pawn
var _combat: Combat
var _card: Label3D
var _base: PawnState
var _ko := 0.


func place(parent: Node3D, combat: Combat, player: Pawn) -> bool:
	var space := player.get_world_3d().direct_space_state
	var forward := -player.global_basis.z
	var start := player.global_position + Vector3.UP * 1.15 + player.global_basis.x * .72 * player.shoulder_sign
	var trace := PhysicsRayQueryParameters3D.create(start, start + forward * 10., GameContract.WORLD_LAYER)
	var hit := space.intersect_ray(trace)
	var to: Vector3 = hit.position - forward if hit else trace.to
	if (to - start).dot(forward) < 1.5:
		return false
	trace.from = to
	trace.to = to - Vector3.UP * 5.
	hit = space.intersect_ray(trace)
	if hit.is_empty() or hit.normal.y < .7:
		return false
	var pos: Vector3 = hit.position + Vector3.UP * .08
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.collider.shape
	query.collision_mask = GameContract.WORLD_LAYER
	query.transform.origin = pos + Vector3.UP * .9
	if not space.intersect_shape(query, 1).is_empty():
		return false
	clear()
	_combat = combat
	pawn = BODY.instantiate()
	parent.add_child(pawn)
	_base = PawnState.new()
	_base.position = pos
	_base.yaw = player.rotation.y + PI
	_base.slot = SLOT
	_base.team = 1 if player._state.team == 0 else 0
	_base.kit = &"akeel"
	var model := AVATAR.instantiate()
	model.name = "Avatar"
	pawn.get_node("VisualRoot").add_child(model)
	model.configure(_base.kit, 1 - _base.team)
	_card = Label3D.new()
	_card.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_card.font_size = 42
	_card.outline_size = 10
	_card.pixel_size = .005
	_card.position.y = 2.12
	pawn.add_child(_card)
	_reset()
	return true


func _reset() -> void:
	_ko = 0.
	pawn.apply_state(_base)
	pawn.collision_layer = GameContract.PAWN_LAYER
	pawn.get_node("VisualRoot").show()
	_combat.register_pawn(pawn)
	pawn.reset_physics_interpolation()


func advance(delta: float) -> void:
	if not is_instance_valid(pawn):
		return
	if _ko > 0.:
		_ko -= delta
		if _ko <= 0.:
			_combat.unregister_pawn(SLOT)
			_reset()
		return
	var input := InputFrame.new()
	input.yaw = _base.yaw
	pawn.step(input, delta)
	if pawn.global_position.y < _base.position.y - 5.:
		_combat.unregister_pawn(SLOT)
		_reset()
	var emp: float = pawn._state.cooldowns.get(&"outage", 0.)
	var mark: float = pawn._state.cooldowns.get(&"pinged", 0.)
	_card.text = "%d HP" % ceili(pawn._state.hp)
	if mark > 0.:
		_card.text += "   ·   PING"
	if emp > 0.:
		_card.text += "   ·   EMP %.1f" % emp
	_card.modulate = Color("#63ffec") if mark + emp > 0. else Color.WHITE


func impact(event: GameEvent) -> void:
	if event.kind == &"ko":
		pawn.collision_layer = 0
		pawn.get_node("VisualRoot").hide()
		_ko = 1.55
		_card.text = "OFFLINE"
	else:
		pawn.get_node("VisualRoot/Avatar").play_event(event)


func clear() -> void:
	if is_instance_valid(pawn):
		_combat.unregister_pawn(SLOT)
		pawn.collision_layer = 0
		pawn.queue_free()
		pawn = null
