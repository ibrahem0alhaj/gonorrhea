extends "res://tests/b/movement_preview.gd"

@onready var target = $StationaryTarget
@onready var rules = $CombatRules

var _host_tick := 0


func _ready() -> void:
	super()
	var source_state: PawnState = pawn.read_state()
	source_state.slot = 0
	pawn.apply_state(source_state)
	var target_state: PawnState = target.read_state()
	target_state.slot = 1
	target.apply_state(target_state)
	rules.register_pawn(pawn)
	rules.register_pawn(target)


func _physics_process(delta: float) -> void:
	super(delta)
	target.step(InputFrame.new(), delta)
	_host_tick += 1
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var pressed := 0
		if Input.is_action_just_pressed(&"fire"):
			pressed |= InputFrame.Action.FIRE
		if Input.is_action_just_pressed(&"reload"):
			pressed |= InputFrame.Action.RELOAD
		if Input.is_action_just_pressed(&"melee"):
			pressed |= InputFrame.Action.MELEE
		rules.submit_actions(0, _host_tick, pressed)
	rules.step(_host_tick, delta)
	var state: PawnState = pawn.read_state()
	var reload_time := float(state.cooldowns.get(&"reload", 0.0))
	var ammo_text := "%d/%d" % [state.ammo, rules.MAGAZINE]
	if reload_time > 0.0:
		ammo_text = "Reloading %.1fs" % reload_time
	status.text = "%s   |   Target HP %d" % [ammo_text, target.read_state().hp]
