extends Control
## A local turntable. The lobby never touches a live pawn to show a kit.
signal closed

const UI := preload("res://ui/match_theme.gd")
const Symbol := preload("res://ui/symbols.gd")
const Info := preload("res://ui/roster.gd")
const Surface := preload("res://ui/character_surface.gd")
const Combat := preload("res://combat/combat_rules.gd")
const Kitchen := preload("res://combat/omar_kit.gd")
const AVATAR := preload("res://cast/avatar.tscn")

var kit: StringName = &"ibrahim"
var _rear := "ROUTER"
var _stage := Control.new()
var _camera := Camera3D.new()
var _actor: Node3D
var _surface: Surface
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
	if _surface:
		_surface.fit()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UI.INK)
	draw_set_transform(_stage.position, 0., _stage.scale)
	var bleed := _stage.position / _stage.scale
	var ink := Color("f85237") if kit == &"omar" else Color("3f5ae2")
	if kit not in [&"ibrahim", &"omar"]:
		ink = Info.CAST[kit][3].darkened(.33)
	# Extend the printed backdrop to the edge of the window.
	var top := Vector2(635,0) + Vector2(.12,-1.) * bleed.y
	var bottom := Vector2(548.6,720) + Vector2(-.12,1.) * bleed.y
	draw_colored_polygon(PackedVector2Array([-bleed,top,bottom,Vector2(-bleed.x,bottom.y)]),ink)
	var center := Vector2(304,311)
	draw_circle(center,251.,UI.INK,true,-1.,true)
	draw_circle(center + Vector2(0,-7),247.,UI.GOLD,true,-1.,true)
	for y in range(-ceili(bleed.y/14.),42):
		for x in range(-ceili(bleed.x/14.),45):
			var at := Vector2(4+14*x+(y%2)*7,6+y*14)
			var radius := at.distance_to(center)
			if radius < 236.:
				draw_circle(at,3.8*smoothstep(72.,240.,radius),Color("ffa826"))
			elif radius > 264. and at.x < 629.-at.y*.12:
				draw_circle(at,2.6,Color(UI.INK,.22))
	UI.stripes(self,Vector2(35,38),UI.PAPER,27.)
	UI.star(self,Vector2(507,94),25.,UI.PAPER)
	UI.star(self,Vector2(86,153),14.,UI.PAPER)
	UI.star(self,Vector2(39,423),22.,UI.PAPER)
	draw_colored_polygon(PackedVector2Array([Vector2(-bleed.x,588),Vector2(564,588),
			bottom,Vector2(-bleed.x,bottom.y)]), UI.PANEL)
	draw_rect(Rect2(-bleed.x,586,565+bleed.x,4),UI.GOLD)
	draw_line(top,bottom,UI.INK,10.,true)
	draw_line(top-Vector2(5,0),bottom-Vector2(5,0),UI.PAPER,3.,true)
	UI.slash(self,Rect2(654,36,102,30),UI.GOLD)
	UI.stripes(self,Vector2(759,36),UI.GOLD,30.)
	UI.slash(self,Rect2(646,199,587,2),UI.EDGE,1.)
	UI.slash(self,Rect2(646,198,154,4),UI.AQUA,2.)


func _build_display() -> void:
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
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
	state.ammo = Combat.capacity(kit)
	state.cooldowns[&"battery"] = 100.
	_actor.sync_presentation(state, false)
	_rear = "PACK" if kit == &"omar" else "ROUTER"
	if kit in [&"weezly", &"akeel", &"adham"]:
		_rear = "BACK VIEW"
		_full = true
		_pull = 1.
	elif kit not in [&"omar",&"ibrahim"]:
		_rear = "REAR"
		_full = true
		_pull = 1.
		for body in _actor.find_children("*","MeshInstance3D",true,false):
			body.set_instance_shader_parameter(&"team_tint",Info.CAST[kit][3])
	_surface = Surface.new(view)
	_stage.add_child(_surface)
	_surface.frame(Rect2(4,0,600,588))
	_surface.mouse_filter = MOUSE_FILTER_STOP
	_surface.mouse_default_cursor_shape = CURSOR_DRAG
	_surface.gui_input.connect(_turn)
	UI.label(_stage, Rect2(39,595,490,33), "Drag to rotate", 18, UI.PAPER, false, HORIZONTAL_ALIGNMENT_CENTER)
	_back = UI.button(_stage, Rect2(83,637,192,44), _rear, UI.CARD)
	_back.pressed.connect(_flip)
	_zoom = UI.button(_stage, Rect2(290,637,192,44), "CLOSE UP" if _full else "FULL BODY", UI.CARD)
	_zoom.pressed.connect(_scale_view)
	_process(0.)


func _build_info() -> void:
	if kit == &"adham":
		_build_adham()
		return
	if kit == &"akeel":
		_build_akeel()
		return
	if kit == &"weezly":
		_build_weezly()
		return
	if kit not in [&"ibrahim",&"omar"]:
		_build_standard_kit()
		return
	var omer := kit == &"omar"
	UI.label(_stage, Rect2(654,35,102,30), "EGYPT" if omer else "SYRIA", 21, UI.INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(_stage, Rect2(647,63,530,92), "OMER" if omer else "IBRAHIM", 84, UI.PAPER, true)
	var intro := "The Bucket Boss   ·   Heavy" if omer else "The IT Department   ·   Light"
	UI.label(_stage, Rect2(654,154,567,34), intro + "   ·   RMB to aim   ·   R to reload early", 20, UI.DIM)
	if omer:
		_line(221, &"drumstick", "LMB", "DRUMSTICKS", "Deal 34 damage or heal an ally for 7. Auto-reload when empty.", "%d throws" % Kitchen.PORTIONS)
		_line(302, &"rush", "C", "BELLY RUSH", "Charge forward, hit for 18 and push enemies away.", "10 s")
		_line(383, &"sauce", "E", "HOT SAUCE", "For 6 s, throws burn enemies and leave a %.1f m wide trail." % (Kitchen.RADIUS * 2.), "21 s")
		_line(464, &"bucket", "F", "WHOLE BUCKET", "Knock out one visible foe within %.1f m. Refill even on a miss." % Kitchen.BUCKET_REACH, "18 s")
		_line(545, &"buffet", "V", "OPEN BUFFET", "Rapid-fire three at once for 6 s. Try adding Hot Sauce.", "105 s")
	else:
		_line(221, &"packet", "LMB", "PACKET LOSS", "Hold for a Wi-Fi beam. Auto-reload after %d cells." % Combat.capacity(kit), "26 m")
		_line(302, &"phase", "C", "LAG SPIKE", "Blink up to 5 m in your movement direction, even in midair.", "8 s")
		_line(383, &"radar", "E", "PING", "Mark the nearest enemy within 20 m. Your team hears 3 pings.", "18 s")
		_line(464, &"slap", "F", "KEYBOARD SLAP", "Hit for 24 damage and knock your opponent back.", "1.1 s")
		_line(545, &"blackout", "V", "NETWORK OUTAGE", "Jam gadgets and disrupt enemy fire within 18 m for 4 s.", "105 s")
	var passive := UI.panel(_stage, Rect2(633,636,600,46), Color("142e3d"), Color("24665d"), 3)
	Symbol.add(passive, &"meal" if omer else &"signal", Vector2(25,23), 26, UI.AQUA)
	UI.label(passive, Rect2(49,0,121,46), "FAMILY MEAL" if omer else "FULL BARS", 18, UI.AQUA, true)
	var perk := "Refills heal over 4 s. Damage stops it. 22 s cooldown." if omer else "Three beam hits on a pinged enemy cut 1.5 s off Blink."
	UI.label(passive, Rect2(159,0,430,46), perk, 17)


func _build_weezly() -> void:
	var pink: Color = Info.CAST[kit][3]
	UI.label(_stage, Rect2(654,35,102,30), "CHINA",21,UI.INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(_stage, Rect2(647,63,530,92), "WEEZLY",84,UI.PAPER,true)
	UI.label(_stage, Rect2(654,154,570,34), "Sticky combos   ·   RMB to aim   ·   R to refill the tin",20,UI.DIM)
	_line(221,&"pouch","LMB","USED POUCH","Flick a wet pouch up to 24 m. Hits deal 26 damage and stick.","6 per tin")
	_line(302,&"restock","C","TOP UP","Dash and grab two more pouches, even during a refill.","7 s")
	_line(383,&"pop_off","E","POP OFF","Pop your pouches on every tagged enemy for 16 damage each.","6 s")
	_line(464,&"double_slap","F","DOUBLE SLAP","Slap one nearby enemy for 20 damage and stick two pouches.","4 s")
	_line(545,&"full_tin","V","FULL TIN","Lob a giant can. It bursts for 52 damage and sticks three pouches.","105 s")
	var passive := UI.panel(_stage,Rect2(633,636,600,46),Color("371d38"),Color("763455"),3)
	Symbol.add(passive,&"cling",Vector2(25,23),26,pink)
	UI.label(passive,Rect2(49,0,96,46),"CLING",18,pink,true)
	UI.label(passive,Rect2(132,0,466,46),"Stack up to three per enemy. Each hit renews the 5 s timer.",17)


func _build_akeel() -> void:
	var gold: Color = Info.CAST[kit][3]
	UI.label(_stage, Rect2(654,35,102,30), "SAUDI",21,UI.INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(_stage, Rect2(647,63,530,92), "AKEEL",84,UI.PAPER,true)
	UI.label(_stage, Rect2(654,154,570,34), "Duelist   ·   RMB to fan three cards at once   ·   R to shuffle",20,UI.DIM)
	_line(221,&"card_burst","LMB","CARD BURST","Flick three cards in a straight line. Each hit deals 17 damage.","6 bursts")
	_line(302,&"side_slide","C","SIDE SLIDE","Slide 4 m left or right with A or D and throw a free fan.","7 s")
	_line(383,&"credit_limit","E","CREDIT LIMIT","Block frontal shots for 2 s. The card then flies for 45 damage.","14 s")
	_line(464,&"declined","F","CARD DECLINED","Swipe a metal card for 24 damage and knock a rival back 4 m.","3 s")
	_line(545,&"royal_flush","V","ROYAL FLUSH","Leap and hold V to aim. Release to focus nine cards on your mark.","105 s")
	var passive := UI.panel(_stage,Rect2(633,636,600,46),Color("352638"),Color("896033"),3)
	Symbol.add(passive,&"cash_back",Vector2(25,23),26,gold)
	UI.label(passive,Rect2(49,0,104,46),"CASHBACK",18,gold,true)
	UI.label(passive,Rect2(148,0,450,46),"Hit one enemy with all three to gain 15 shield for 3 s.",17)


func _build_adham() -> void:
	var heat: Color = Info.CAST[kit][3]
	UI.label(_stage,Rect2(654,35,102,30),"TÜRKİYE",21,UI.INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(_stage,Rect2(647,63,530,92),"ADHAM",84,UI.PAPER,true)
	UI.label(_stage,Rect2(654,154,570,34),"Hold RMB %.1f s, release to throw   ·   R to reload" % Combat.Adham.CHARGE,20,UI.DIM)
	_line(221,&"skewer","LMB","SKEWER",
			"Pierce enemies in a line for %d damage, or %d at full charge." % [Combat.Adham.DAMAGE, Combat.Adham.HEAVY_DAMAGE],
			"%d throws" % Combat.capacity(kit))
	_line(302,&"hot_dash","C","SIDE SEAR","Dash 4 m left or right with A or D to prime a hot skewer.","%d s" % GameContract.dash_time(kit))
	_line(383,&"ayran","E","AYRAN SPILL","Spill ayran for 4 s. Enemies slip and move 30% slower inside.","%d s" % Info.cooldown(kit))
	_line(464,&"skewer_sweep","F","SKEWER SWEEP",
			"Sweep a %d m arc for %d damage. Push enemies back %d m." % [Combat.Adham.SWEEP_REACH, Combat.Adham.SWEEP_DAMAGE, Combat.Adham.SWEEP_PUSH],
			"%d s" % Combat.Adham.SWEEP_COOLDOWN)
	_line(545,&"closing_time","V","CLOSING TIME",
			"Drop shutters for %d s. Press V again to lift or lower the middle." % Combat.Adham.SHUTTER_TIME,
			"105 s")
	var passive := UI.panel(_stage,Rect2(633,636,600,46),Color("372332"),Color("8c4629"),3)
	Symbol.add(passive,&"grill",Vector2(25,23),26,heat)
	UI.label(passive,Rect2(49,0,146,46),"HOT OFF THE GRILL",18,heat,true)
	UI.label(passive,Rect2(195,0,398,46),"Every third skewer burns for 9 extra damage.",17)


func _build_standard_kit() -> void:
	var data: Array = Info.CAST[kit]
	UI.label(_stage,Rect2(654,35,102,30),"KIT",21,UI.INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(_stage,Rect2(647,63,570,92),Info.name_for(kit).to_upper(),78,UI.PAPER,true)
	UI.label(_stage,Rect2(654,154,567,34),"Hold right mouse to aim. Reload early with R.",20,UI.DIM)
	_line(221, kit, "E", str(data[1]).to_upper(), data[2], "%d s" % Info.cooldown(kit))
	_line(319, &"gun", "LMB", "PRIMARY", "Hold to fire. Empty weapons reload automatically.",
			"%d rounds" % Combat.capacity(kit))
	_line(417, &"dash", "C", "DASH", "Dash in the direction you are moving.", "%d s" % GameContract.dash_time(kit))
	_line(515, &"shove", "F", "SHOVE", "Hit a nearby opponent and knock them back.", "%.1f s" % Combat.MELEE_COOLDOWN)


func _line(y: int, icon: StringName, key: String, title: String, tip: String, stat: String) -> void:
	var ink := UI.GOLD if key == "V" else UI.AQUA
	var keycap := UI.panel(_stage,Rect2(632,y+12,47,37),UI.GOLD if key == "V" else UI.PAPER,UI.EDGE,3)
	UI.label(keycap,Rect2(0,-1,47,37),key,19,UI.INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	Symbol.add(_stage, icon, Vector2(710,y+30), 36, ink)
	UI.label(_stage,Rect2(744,y-2,360,34),title,24,UI.PAPER,true)
	UI.label(_stage,Rect2(1123,y-2,106,34),stat,19,ink,true,HORIZONTAL_ALIGNMENT_RIGHT)
	var detail := UI.label(_stage,Rect2(744,y+32,490,47),tip,18,UI.DIM)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.vertical_alignment = VERTICAL_ALIGNMENT_TOP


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
	var radius := lerpf(4.68,5.92,_pull) if heavy else lerpf(3.04,5.15,_pull)
	if kit in [&"weezly", &"akeel", &"adham"]:
		radius = lerpf(3.42,5.78,_pull)
		target.y = lerpf(1.32,.956,_pull)
	_camera.position = target + Vector3(0.,.13, -radius)
	_camera.look_at(target)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed(&"menu") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
