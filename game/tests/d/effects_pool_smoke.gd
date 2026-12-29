extends SceneTree
## Run with --headless --fixed-fps 60. Exercise a single thrower's visual
## ownership, independent of wall-clock audio playback or the hit simulation.

const Kitchen := preload("res://fx/omar_fx.gd")
const Food := preload("res://cast/bucket_model.gd")
const Kit := preload("res://combat/omar_kit.gd")

class SilentKitchen extends Kitchen:
	func _sample(_key: StringName, _at: Vector3, _gain: float) -> void:
		pass


var fx := SilentKitchen.new()
var pawn := Node3D.new()
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.add_child(pawn)
	pawn.add_child(fx)
	# Simultaneous impacts exceed the cache limits. None may be suppressed.
	for i in 5:
		_throw(3*i, true)
	_check(fx.flying.size() == 15, "All five fans visible")
	for i in 15:
		fx.react({"phase": &"splat", "id": i, "at": Vector3.UP, "heal": true, "hot": true}, pawn)
	_check(fx.flying.is_empty() and fx._bursts.size() == 15, "Impacts retire every projectile")
	await create_timer(.4).timeout
	_check(fx._spare_throws.size() == Kitchen.SPARE_THROWS, "Throw cache bounded")
	_check(fx._spare_bursts.size() == Kitchen.SPARE_BURSTS, "Burst cache bounded")
	_check(fx._bursts.is_empty() and not fx.is_processing(), "Idle thrower stops ticking")

	var last = fx._spare_throws.back()
	_throw(23, false)
	var next := fx.flying[23]
	_check(next == last and next.age == 0. and not next.streak.visible, "Fresh trail on reuse")
	_check(next.prop.mesh == Food.mesh(&"drum") and next.prop.visible and
			next.streak.material_override == fx.coat(Kitchen.SUN, true), "No leftover spice")
	fx._pop(Vector3.LEFT, false, true, 14)
	var burst = fx._bursts.back()
	_check(not burst.plus.visible and burst.targets.size() == 14, "No leftover healing icon")
	await create_timer(.4).timeout
	fx._pop(Vector3.RIGHT, false, false, 3)
	_check(fx._bursts.back() == burst and burst.global_position == Vector3.RIGHT and
			burst.chips[2].visible and not burst.chips[3].visible, "Smaller burst hides extra chips")
	await create_timer(.75).timeout
	_check(fx.flying.is_empty(), "Timed-out projectiles also retire")

	for i in Kitchen.SPARE_PATCHES + 3:
		_patch(Vector3.RIGHT * i, Vector3.UP)
	await create_timer(Kit.TRAIL_TIME + .15).timeout
	_check(fx._spare_patches.size() == Kitchen.SPARE_PATCHES, "Patch cache bounded")
	var patch = fx._spare_patches.back()
	var slope := Vector3(.2, 1., .2).normalized()
	_patch(Vector3.BACK, slope)
	_check(patch.visible and patch.global_position == Vector3.BACK and
			patch.basis.y.normalized().is_equal_approx(slope), "Reused patch follows new ground")

	_throw(41, true)
	fx.react({"phase": &"bucket", "start": Vector3.ZERO, "end": Vector3.UP, "landed": true}, pawn)
	fx.react({"phase": &"clear"}, pawn)
	await create_timer(Kit.TRAIL_TIME + .2).timeout
	_check(fx.get_child_count() == 0 and fx.flying.is_empty() and fx._bursts.is_empty() and
			fx._spare_bursts.is_empty() and fx._spare_patches.is_empty() and
			fx._spare_throws.is_empty() and not fx.is_processing(), "No late callbacks after reset")
	_throw(41, false)
	_check(fx.flying.size() == 1, "Fresh round can reuse the same launch ID")
	pawn.queue_free()
	await process_frame
	print("Omer visual reuse, limits and cleanup. Failures: ", failures)
	quit(1 if failures else 0)


func _throw(id: int, spicy: bool) -> void:
	fx.react({"phase": &"toss", "id": id, "start": Vector3.UP, "v": Vector3.FORWARD * 10.,
			"hot": spicy, "fan": spicy}, pawn)


func _patch(at: Vector3, normal: Vector3) -> void:
	fx.react({"phase": &"sauce", "at": at, "up": normal}, pawn)


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
