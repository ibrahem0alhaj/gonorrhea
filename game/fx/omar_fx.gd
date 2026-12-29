extends "res://cast/router_model.gd"
## One effect group per throwing player, disposed between rounds. The local arc
## uses the exact launch packet. Only an authoritative impact can end it early.
const Food := preload("res://cast/bucket_model.gd")
const Kit := preload("res://combat/omar_kit.gd")
const Aim := preload("res://combat/aim.gd")
const Mix := preload("res://fx/game_mix.gd")
const SAUCE := preload("res://fx/hot_sauce.gdshader")
static var _pool: BoxMesh
const Bank := Mix.Bank
const THROWS := [
	Bank.SFX[&"toss"], Bank.SFX[&"toss2"],
	Bank.SFX[&"toss3"],
]
const AUDIO := {
	&"splat": Bank.SFX[&"crunch"],
	&"share": Bank.SFX[&"share"], &"hot": Bank.SFX[&"sizzle"],
	&"windup": Bank.SFX[&"bucket"], &"bucket": Bank.SFX[&"bonk"],
	&"buffet": Bank.SFX[&"buffet"], &"sauce": Bank.SFX[&"sauce"],
	&"meal": Bank.SFX[&"meal"], &"tick": Bank.SFX[&"heal"]
}
# Only idle objects count against these per-thrower limits. Every incoming
# cue still gets its full visual effect, including overlapping buffet fans.
const SPARE_THROWS := 9
const SPARE_BURSTS := 6
const SPARE_PATCHES := 16

class Toss:
	var prop: MeshInstance3D
	var streak: MeshInstance3D
	var from: Vector3
	var v: Vector3
	var age := 0.

class Burst extends Node3D:
	var chips: Array[MeshInstance3D] = []
	var targets := PackedVector3Array()
	var plus: Label3D
	var age := 0.

	func advance(delta: float) -> void:
		age += delta
		# The original ease-out, spin and delayed shrink share one clock.
		var left := maxf(0., 1. - age / .23)
		var shrink := lerpf(1., .01, clampf((age - .09) / .19, 0., 1.))
		var spin := Basis(Vector3.RIGHT, 3.8 * minf(age / .24, 1.)).scaled(Vector3.ONE * shrink)
		for i in targets.size():
			chips[i].transform = Transform3D(spin, targets[i] * (1. - left * left))
		if plus and plus.visible:
			plus.position.y = lerpf(.2, .73, minf(age / .32, 1.))

var _spare_throws: Array[Toss] = []
var _spare_bursts: Array[Burst] = []
var _spare_patches: Array[MeshInstance3D] = []
var _bursts: Array[Burst] = []
var local_player := false
var _last_toss := 0
var flying: Dictionary[int, Toss] = {}
var _danger: Node3D
var _thrower: Node3D
var _last_crunch := 0
var _last_heal := 0
var _last_patch := 0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	set_process(false)


func _sample(key: StringName, at: Vector3, gain: float) -> void:
	var own := local_player and key in [&"toss", &"windup", &"hot", &"buffet"]
	if key == &"toss":
		_last_toss = (_last_toss + randi_range(1, THROWS.size() - 1)) % THROWS.size()
		Mix.one_shot(self, THROWS[_last_toss], at, gain, own, 28.)
	else:
		Mix.one_shot(self, AUDIO[key], at, gain, own, 28.)


func _prop(parent: Node3D, kind: StringName) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = Food.mesh(kind)
	parent.add_child(model)
	return model


func _launch(data: Dictionary) -> void:
	_sample(&"toss", data.start, -4.)
	var kind := &"spicy" if data.hot else &"drum"
	var tint := RED if data.hot else SUN
	for i in (3 if data.fan else 1):
		_end(data.id + i)
		var toss: Toss
		if _spare_throws.is_empty():
			toss = Toss.new()
			toss.prop = _prop(self, kind)
			toss.streak = panel(self, Vector3.ZERO, Vector3(.027,.027,.46), tint,.01,true)
		else:
			toss = _spare_throws.pop_back()
			toss.prop.mesh = Food.mesh(kind)
			toss.streak.material_override = coat(tint, true)
		toss.age = 0.
		toss.from = data.start
		toss.v = Kit.spread_velocity(data.v, i)
		var size := 1.05 if data.fan else 1.24
		toss.prop.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), toss.from)
		toss.prop.show()
		toss.streak.hide()
		flying[data.id + i] = toss
	set_process(true)


func _process(delta: float) -> void:
	if is_instance_valid(_danger) and is_instance_valid(_thrower):
		# The direction locks when F is pressed, but a moving thrower still
		# carries the warning with him during the windup.
		_danger.global_position = _thrower.global_position + Vector3.UP * .068
	for id in flying.keys():
		var toss := flying[id]
		toss.age += delta
		var p := Aim.point(toss.from, toss.v, minf(1.,toss.age))
		toss.prop.global_position = p
		toss.prop.rotation = Vector3(toss.age*23.,toss.age*6.,.77)
		if toss.age > .015:
			var axis := (toss.v + Aim.GRAVITY * toss.age).normalized()
			toss.streak.global_position = p - axis*.32
			toss.streak.look_at(p,Vector3.RIGHT if absf(axis.y) > .95 else Vector3.UP)
			toss.streak.show()
		if toss.age >= 1.02:
			_end(id)
	for i in range(_bursts.size() - 1, -1, -1):
		var burst := _bursts[i]
		burst.advance(delta)
		if burst.age >= .34:
			_bursts.remove_at(i)
			burst.hide()
			if _spare_bursts.size() < SPARE_BURSTS:
				_spare_bursts.append(burst)
			else:
				burst.queue_free()
	if flying.is_empty() and _bursts.is_empty() and not is_instance_valid(_danger):
		set_process(false)


func _end(id: int) -> void:
	if not flying.has(id):
		return
	var toss := flying[id]
	flying.erase(id)
	toss.prop.hide()
	toss.streak.hide()
	if _spare_throws.size() < SPARE_THROWS:
		_spare_throws.append(toss)
	else:
		toss.prop.queue_free()
		toss.streak.queue_free()


func _pop(at: Vector3, heal: bool, hot: bool, count := 6) -> void:
	var fx: Burst
	if _spare_bursts.is_empty():
		fx = Burst.new()
		add_child(fx)
	else:
		fx = _spare_bursts.pop_back()
	fx.age = 0.
	fx.global_position = at
	if heal and not fx.plus:
		fx.plus = Label3D.new()
		fx.plus.text = "+"
		fx.plus.font_size = 80
		fx.plus.outline_size = 8
		fx.plus.modulate = Color("#60ffd0")
		fx.plus.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		fx.add_child(fx.plus)
	if fx.plus:
		fx.plus.visible = heal
	fx.targets.resize(count)
	for i in count:
		var a := TAU * i / count
		var color := AQUA if heal else RED if hot and i%2 == 0 else SUN
		if i == fx.chips.size():
			fx.chips.append(panel(fx,Vector3.ZERO, Vector3(.042,.046,.031), color,.007,true))
		else:
			fx.chips[i].material_override = coat(color, true)
			fx.chips[i].show()
		fx.targets[i] = Vector3(sin(a),.2+i%3*.36,cos(a)) * randf_range(.2,.43)
	for i in range(count, fx.chips.size()):
		fx.chips[i].hide()
	fx.advance(0.)
	fx.show()
	_bursts.append(fx)
	set_process(true)


func _retire_patch(patch: MeshInstance3D) -> void:
	patch.hide()
	if _spare_patches.size() < SPARE_PATCHES:
		_spare_patches.append(patch)
	else:
		patch.queue_free()


func react(data: Dictionary, pawn: Node3D) -> void:
	var at := pawn.global_position + Vector3.UP*1.2
	match data.phase:
		&"toss":
			_launch(data)
		&"splat":
			_end(data.id)
			if not data.get("impact",true):
				return
			var now := Time.get_ticks_msec()
			if now - _last_crunch > 85:
				_sample(&"share" if data.heal else &"splat", data.at, -5.)
				_last_crunch = now
			_pop(data.at, data.heal, data.hot)
		&"sauce":
			var now := Time.get_ticks_msec()
			if now - _last_patch >= 240:
				_sample(&"sauce", data.at, -11.)
				_last_patch = now
			if not _pool:
				_pool = BoxMesh.new()
				_pool.size = Vector3(2., .18, 2.)
				var paint := ShaderMaterial.new()
				paint.shader = SAUCE
				_pool.material = paint
			var patch: MeshInstance3D
			if _spare_patches.is_empty():
				patch = MeshInstance3D.new()
				patch.mesh = _pool
				patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(patch)
			else:
				patch = _spare_patches.pop_back()
				patch.show()
			patch.global_position = data.at
			patch.quaternion = Quaternion(Vector3.UP,data.up)
			patch.scale = Vector3.ONE*.2
			var grow := patch.create_tween()
			grow.tween_property(patch,"scale",Vector3.ONE * Kit.RADIUS,.07)
			grow.tween_interval(Kit.TRAIL_TIME-.19)
			grow.tween_property(patch,"scale",Vector3.ONE*.08,.12)
			grow.tween_callback(_retire_patch.bind(patch))
		&"bucket":
			var pail := _prop(self,&"bucket")
			pail.global_position = data.start
			var flight := pail.create_tween().set_parallel()
			flight.tween_property(pail,"global_position",data.end,.075)
			flight.tween_property(pail,"rotation:x",-3.4,.075)
			flight.chain().tween_callback(_pop.bind(data.end,false,false,13))
			flight.chain().tween_callback(_sample.bind(&"bucket",data.end,-3. if data.landed else -7.))
			flight.chain().tween_callback(pail.queue_free)
		&"windup":
			_sample(&"windup",at,-5.)
			var tell := group(self)
			_danger = tell
			_thrower = pawn.get_node("VisualRoot")
			set_process(true)
			tell.global_position = pawn.global_position + Vector3.UP*.068
			var fwd: Vector3 = data.dir
			for i in range(-6,6):
				strip(tell,fwd.rotated(Vector3.UP,i*.095)*Kit.BUCKET_REACH,
						fwd.rotated(Vector3.UP,(i+1)*.095)*Kit.BUCKET_REACH,.046,RED,true)
			for s in [-1,1]:
				strip(tell,Vector3.ZERO,fwd.rotated(Vector3.UP,s*.57)*Kit.BUCKET_REACH,.024,SUN,true)
			var t := tell.create_tween()
			t.tween_interval(Kit.BUCKET_TIME)
			t.tween_callback(tell.queue_free)
		&"meal", &"tick":
			if Time.get_ticks_msec() - _last_heal > 750:
				_sample(data.phase, at, -8. if data.phase == &"meal" else -13.)
				_pop(at + Vector3.UP*.48,true,false,3)
				_last_heal = Time.get_ticks_msec()
		&"hot", &"buffet":
			_sample(data.phase, at,-5.)
			_pop(at,false,true,14)
		&"clear":
			# Detach before deferred deletion so bound tweens cannot return a
			# cancelled patch or spawn a late bucket impact after a reset.
			for node in get_children():
				remove_child(node)
				node.queue_free()
			flying.clear()
			_bursts.clear()
			_spare_throws.clear()
			_spare_bursts.clear()
			_spare_patches.clear()
			_danger = null
			_thrower = null
			set_process(false)
