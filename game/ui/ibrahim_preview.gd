extends Control
## A local turntable. The lobby never touches a live pawn to show a kit.
signal closed

const UI := preload("res://ui/match_theme.gd")
const Symbol := preload("res://ui/symbols.gd")
const Kit := preload("res://combat/ibrahim_kit.gd")
const Kitchen := preload("res://combat/omar_kit.gd")
const AVATAR := preload("res://cast/avatar.tscn")

var kit: StringName = &"ibrahim"
var _rear := "ROUTER"
var _stage := Control.new()
var _camera := Camera3D.new()
var _actor: Node3D
var _angle := .43
var _goal := .26
var _pull := 0.
var _full := false
var _dragging := false
var _reverse := false
var _back: Button
var _zoom: Button


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	add_child(_stage)
	resized.connect(_layout)
	_layout()
	_build_display()
	_build_info()
	var done := UI.button(_stage, Rect2(1094,37,141,44), "BACK", UI.CARD, 21)
	done.pressed.connect(closed.emit)
	done.grab_focus()


func _layout() -> void:
	UI.fit(_stage, size)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UI.INK)
	draw_set_transform(_stage.position, 0., _stage.scale)
	draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(635,0),
			Vector2(557,720),Vector2(0,720)]), Color("#261331"))
	draw_line(Vector2(632,0), Vector2(554,720), Color("#45264d"), 5.)
	var center := Vector2(304,311)
	draw_circle(center,250, Color("#f69139"))
	draw_circle(center + Vector2(0,-6),245, UI.GOLD)
	for y in 46:
		for x in 44:
			var at := Vector2(34+12*x+(y%2)*6,44+y*12)
			var radius := at.distance_to(center)
			if radius < 241.:
				draw_circle(at, 3.5 * smoothstep(90., 245., radius), Color("#ffb638"))
			elif radius > 258. and at.y < 560.:
				draw_circle(at, 3.1 * (1. - smoothstep(255., 334., radius)), Color("#54254b"))
	draw_rect(Rect2(0,0,1280,4), UI.GOLD)
	draw_rect(Rect2(0,587,551,3), UI.AQUA)


func _build_display() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(1200,1176)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_2X
	view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(view)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff6fe")
	env.ambient_light_energy = .51
	_camera.environment = env
	_camera.fov = 22.
	view.add_child(_camera)
	for i in 2:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-35,145,0) if i == 0 else Vector3(-18,-46,0)
		light.light_color = Color("#ffe0b9") if i == 0 else Color("#74fff2")
		light.light_energy = 1.08 if i == 0 else .76
		view.add_child(light)
	_actor = AVATAR.instantiate()
	_actor.configure(kit, -1)
	view.add_child(_actor)
	_actor.set_cues_muted(true)
	_actor.set_motion(0., true, 0.)
	var state := PawnState.new()
	state.kit = kit
	state.ammo = Kitchen.PORTIONS if kit == &"omar" else Kit.CELLS
	state.cooldowns[&"battery"] = 100.
	_actor.sync_presentation(state, false)
	_rear = "PACK" if kit == &"omar" else "ROUTER"
	var canvas := TextureRect.new()
	canvas.texture = view.get_texture()
	canvas.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	canvas.texture_filter = TEXTURE_FILTER_LINEAR
	canvas.mouse_default_cursor_shape = CURSOR_DRAG
	canvas.gui_input.connect(_turn)
	UI.place(_stage, canvas, Rect2(4,0,600,588))
	UI.label(_stage, Rect2(59,595,490,33), "Drag to rotate", 17, UI.DIM, false, HORIZONTAL_ALIGNMENT_CENTER)
	_back = UI.button(_stage, Rect2(103,637,192,44), _rear, UI.CARD)
	_back.pressed.connect(_flip)
	_zoom = UI.button(_stage, Rect2(310,637,192,44), "FULL BODY", UI.CARD)
	_zoom.pressed.connect(_scale_view)
	_process(0.)


func _build_info() -> void:
	var omer := kit == &"omar"
	UI.label(_stage, Rect2(661,37,408,40), "EGYPT" if omer else "SYRIA", 22, UI.AQUA, true)
	UI.label(_stage, Rect2(655,71,530,87), "OMER" if omer else "IBRAHIM", 80, UI.PAPER, true)
	var intro := "The Bucket Boss     ·     Heavy movement     ·     RMB to line up a throw" if omer else "The IT Department     ·     Light movement     ·     RMB to focus"
	UI.label(_stage, Rect2(664,158,555,34), intro, 20, UI.DIM)
	if omer:
		_line(221, &"drumstick", "LMB", "DRUMSTICKS", "Throw for 34 damage or heal a teammate for 7. R to refill.", "8 throws")
		_line(302, &"rush", "C", "BELLY RUSH", "Charge forward, hit for 18 and push enemies away.", "10 s")
		_line(383, &"sauce", "E", "HOT SAUCE", "For 6 s, your throws burn enemies and leave a spicy trail.", "21 s")
		_line(464, &"bucket", "F", "WHOLE BUCKET", "Wind up for a point-blank knockout. Hit or miss, you refill.", "18 s")
		_line(545, &"buffet", "V", "OPEN BUFFET", "Rapid-fire three at once for 6 s. Try adding Hot Sauce.", "105 s")
	else:
		_line(221, &"packet", "LMB", "PACKET LOSS", "Hold for a Wi-Fi beam. %d cells per charge. R to reload." % Kit.CELLS, "26 m")
		_line(302, &"phase", "C", "LAG SPIKE", "Blink up to 5 m in your movement direction, even in midair.", "8 s")
		_line(383, &"radar", "E", "PING", "Mark the nearest enemy within 20 m. Your team hears 3 pings.", "18 s")
		_line(464, &"slap", "F", "KEYBOARD SLAP", "Hit for 24 damage and knock your opponent back.", "1.1 s")
		_line(545, &"blackout", "V", "NETWORK OUTAGE", "Jam gadgets and disrupt enemy fire within 18 m for 4 s.", "105 s")
	var passive := UI.panel(_stage, Rect2(636,636,595,46), Color("#183038"), Color("#206966"), 7)
	Symbol.add(passive, &"meal" if omer else &"signal", Vector2(25,23), 26, UI.AQUA)
	UI.label(passive, Rect2(49,0,121,46), "FAMILY MEAL" if omer else "FULL BARS", 18, UI.AQUA, true)
	var perk := "Refills heal over 4 s. Damage stops it. 22 s cooldown." if omer else "Three beam hits on a pinged enemy cut 1.5 s off Blink."
	UI.label(passive, Rect2(159,0,430,46), perk, 17)


func _line(y: int, icon: StringName, key: String, title: String, tip: String, stat: String) -> void:
	var ink := UI.GOLD if key == "V" else UI.AQUA
	var tile := UI.panel(_stage,Rect2(645,y,60,62),UI.PANEL,UI.EDGE,8)
	Symbol.add(tile, icon, Vector2(30,22), 27, ink)
	UI.label(tile,Rect2(0,35,60,23),key,16,UI.PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(_stage,Rect2(723,y-2,400,34),title,24,UI.PAPER,true)
	UI.label(_stage,Rect2(1123,y-2,96,34),stat,18,ink,false,HORIZONTAL_ALIGNMENT_RIGHT)
	UI.label(_stage,Rect2(723,y+27,530,37),tip,18,UI.DIM)


func _turn(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	if event is InputEventMouseMotion and _dragging:
		_goal += event.relative.x * .011
		_reverse = cos(_goal) < 0.
		_back.text = "FRONT" if _reverse else _rear


func _flip() -> void:
	_reverse = not _reverse
	var angle := PI + .28 if _reverse else .26
	_goal += wrapf(angle - _goal, -PI, PI)
	_back.text = "FRONT" if _reverse else _rear


func _scale_view() -> void:
	_full = not _full
	_zoom.text = "CLOSE UP" if _full else "FULL BODY"


func _process(delta: float) -> void:
	_angle = lerpf(_angle, _goal, 1. - exp(-14. * delta))
	_actor.rotation.y = _angle
	_pull = lerpf(_pull, 1. if _full else 0., 1. - exp(-12. * delta))
	var heavy := kit == &"omar"
	var target := Vector3(0, lerpf(1.18 if heavy else 1.315,.93,_pull), 0)
	var radius := lerpf(4.38,5.92,_pull) if heavy else lerpf(3.04,5.15,_pull)
	_camera.position = target + Vector3(0.,.13, -radius)
	_camera.look_at(target)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed(&"menu") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
