extends Control
## One draw pass for the local player's instruments. Nothing here can issue a
## gameplay action. Timers and ammo are taken from the replicated pawn state.

const UI := preload("res://ui/match_theme.gd")
const Symbol := preload("res://ui/symbols.gd")
const Info := preload("res://ui/roster.gd")
const Rules := preload("res://modes/round_rules.gd")
const Pawn := preload("res://combat/pawn.gd")
const Combat := preload("res://combat/combat_rules.gd")
const DARK := Color("#110d26eb")
const RESERVED := Color("#e1deee9c")
const HINT_SECONDS := 4.5
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const ZONES := ["OPEN", "BLUE HOLDS", "ORANGE HOLDS", "CONTESTED"]

const PlayCamera := preload("res://core/play_camera.gd")
const Chef := preload("res://combat/omar_kit.gd")
var sight: PlayCamera
var _hit_tint := UI.GOLD
var _view: Dictionary
var _local: PawnState
var _flash := 0.
var _lost_hp := 0.
var _last_round := -1
var _last_damage := 0
var _last_hp := 0.
var _reduced := false
var _bars := UI.surface(DARK, Color("#ffffff33"), 10)
var _strip := UI.surface(Color("#130e28da"), Color("#ffffff22"), 6)
var _hint_left := 0.
var _shade := GradientTexture2D.new()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	# Feather the edges over bright paving without boxing in every readout.
	_shade.fill = GradientTexture2D.FILL_RADIAL
	_shade.fill_from = Vector2(.5, .5)
	_shade.fill_to = Vector2(1., .5)
	_shade.width = 512
	_shade.height = 128
	_shade.gradient = Gradient.new()
	_shade.gradient.offsets = PackedFloat32Array([0., .49, .68, 1.])
	_shade.gradient.colors = PackedColorArray([Color("101124cf"), Color("101124bf"),
			Color("10112491"), Color("10112400")])
	get_parent().resized.connect(_layout)
	_layout()
	visibility_changed.connect(func():
		if not visible:
			_last_round = -1)


func _layout() -> void:
	var bounds: Vector2 = get_parent().size
	var factor := maxf(.01, minf(bounds.x / 1280., bounds.y / 720.))
	scale = Vector2.ONE * factor
	size = bounds / factor


func impact(eliminated: bool, healed: bool) -> void:
	_flash = .23 if eliminated else .135
	_hit_tint = UI.AQUA if healed else UI.RED if eliminated else UI.GOLD
	queue_redraw()


func present(view: Dictionary, state: PawnState, reduced: bool) -> void:
	_view = view
	_local = state
	_reduced = reduced
	var damage: int = view.damage[state.slot]
	if _last_round < 0:
		_hint_left = HINT_SECONDS
	if _last_round == view.round:
		if damage > _last_damage and _flash <= 0.:
			impact(false,false)
		if state.hp < _last_hp:
			_lost_hp = maxf(_lost_hp, _last_hp)
	else:
		_flash = 0.
		_lost_hp = 0.
		_last_round = view.round
	_last_damage = damage
	_last_hp = state.hp
	queue_redraw()


func _process(delta: float) -> void:
	if visible and _local:
		_hint_left = maxf(0., _hint_left - delta)
		_flash = maxf(0., _flash - delta)
		_lost_hp = move_toward(_lost_hp, _last_hp, delta * GameContract.max_health(_local.kit)*.85)
		if _lost_hp <= _last_hp:
			_lost_hp = 0.
		queue_redraw()


func _draw() -> void:
	if not _local:
		return
	_match_strip()
	var center := Vector2(size.x * .5, size.y - 42.)
	draw_texture_rect(_shade, Rect2(center - Vector2(376, 70), Vector2(752, 196)), false)
	_health(center + Vector2(-270, 3))
	_weapon(center + Vector2(152, 2))
	for side: int in [-1, 1]:
		var x := center.x + 136 * side
		draw_line(Vector2(x+2, center.y-12), Vector2(x-2, center.y+18), Color("#ffffff51"), 1., true)
	var router := _local.kit == &"ibrahim"
	var chef := _local.kit == &"omar"
	if router or chef:
		_specials(center, chef)
	else:
		_reserved(center + Vector2(-103, 0), &"item", "ITEM")
		_reserved(center + Vector2(103, 0), &"ultimate", "ULT")
	var dash := &"phase" if router else &"rush" if chef else &"dash"
	var skill := &"radar" if router else &"sauce" if chef else &"skill"
	var melee := &"slap" if router else &"bucket" if chef else &"shove"
	_meter(center + Vector2(-51, 0), dash, "C", &"dash", GameContract.dash_time(_local.kit))
	_meter(center, skill, "E", &"skill", Info.cooldown(_local.kit))
	_meter(center + Vector2(51, 0), melee, "F", &"melee", Chef.BUCKET_COOLDOWN if chef else Combat.MELEE_COOLDOWN)
	if _local.hp <= 0.:
		var left := ceili(_view.respawn[_local.slot])
		_banner("RESPAWNING IN %d" % left, UI.PAPER)
	elif _view.phase == Rules.Phase.COUNTDOWN:
		_banner("STARTING IN %d" % ceili(_view.seconds), UI.GOLD)
	else:
		_reticle()


func _slug(p: Vector2, w: float, h: float, ink: Color) -> void:
	if w <= .01:
		return
	var rake := h * .32
	draw_colored_polygon(PackedVector2Array([p+Vector2(rake,0.),p+Vector2(w+rake,0.),
			p+Vector2(w,h),p+Vector2(0,h)]),ink)


func _health(p: Vector2) -> void:
	var cap := GameContract.max_health(_local.kit)
	var ratio := clampf(_local.hp / cap,0.,1.)
	var ink := UI.RED if ratio <= .28 else Color("#ffce69") if ratio <= .48 else Color("#69f7d3")
	Symbol.paint(self, &"cross", p + Vector2(8, 0), 15, ink)
	var start := p + Vector2(21,-5)
	_slug(start-Vector2(2,2), 104.,14.,Color("#121328df"))
	_slug(start, 100.,10.,Color("#57576c"))
	if not _reduced and _lost_hp > _local.hp:
		_slug(start,100.*minf(1.,_lost_hp/cap),10.,UI.RED)
	_slug(start, 100.*ratio,10.,ink)
	_slug(start+Vector2(2.6,0),100.*ratio,1.6,ink.lightened(.55))
	for i in range(1,5):
		var cut := start + Vector2(20*i,0)
		draw_line(cut+Vector2(3,0),cut+Vector2(0,10),Color("#14142d99"),1.,true)
	var shield := _local.shield
	var y := p.y - 31
	if shield > 0.:
		_slug(start + Vector2(4,-7),100.*clampf(shield/30.,0.,1.),3., UI.BLUE)
	for timer in [&"hot",&"buffet",&"scorch",&"outage",&"pinged",&"emp_boot",&"no_signal",&"full_bars",&"target_blocked",&"credit_limit", &"sole_mate", &"ayran_slow", &"charge_windup", &"charge_active"]:
		var left: float = _local.cooldowns.get(timer, 0.)
		if left <= 0.:
			continue
		var text := ""
		var tint := UI.AQUA
		match timer:
			&"hot":
				text = "HOT SAUCE   %.1fs" % left
				tint = UI.ORANGE
			&"buffet":
				text = "OPEN BUFFET   %.1fs" % left
				tint = UI.GOLD
			&"scorch":
				text = "BURNING"
				tint = UI.RED
			&"outage":
				text = "EMP   %.1fs   ·   Gadgets offline" % left
				tint = UI.RED
			&"pinged":
				text = "PINGED   %.1fs" % left
				tint = UI.ORANGE
			&"emp_boot": text = "EMP   ·   Charging"
			&"no_signal": text = "No enemy within 20 m"
			&"target_blocked": text = "Find an open lane"
			&"full_bars": text = "Full Bars   ·   Blink −1.5s"
			&"credit_limit":
				if shield <= 0.: continue
				text = "Shield   %.1fs" % left
				tint = UI.BLUE
			&"sole_mate": text = "Speed boost   %.1fs" % left
			&"ayran_slow":
				text = "Slowed   ·   Dash to escape"
				tint = UI.GOLD
			&"charge_windup": text = "Winding up"
			&"charge_active": text = "Charging"
		draw_style_box(_strip, Rect2(p.x, y-14, UI.BODY.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+30, 28))
		UI.text(self, text, p.x+14, y, 17, tint)
		y -= 32


func _weapon(p: Vector2) -> void:
	var ammo := _local.ammo
	var remaining: float = _local.cooldowns.get(&"reload", 0.)
	var capacity := Combat.capacity(_local.kit)
	var low := ammo <= ceili(capacity*.18)
	var infinite: bool = _local.cooldowns.get(&"buffet",0.) > 0.
	var ink := UI.AQUA if remaining > 0. else UI.RED if low else UI.PAPER
	var icon := &"packet" if _local.kit == &"ibrahim" else &"drumstick" if _local.kit == &"omar" else &"gun"
	Symbol.paint(self, icon, p + Vector2(15, 0), 30, UI.ORANGE if _local.cooldowns.get(&"hot",0.) > 0. else UI.PAPER)
	if infinite:
		for s in [-1,1]:
			draw_arc(p+Vector2(59+s*7,0),7.,0.,TAU,24,UI.GOLD,3.,true)
		return
	UI.text(self, str(ammo), p.x + 68, p.y - 1, 28, ink, true, RIGHT)
	UI.text(self, "/ %d" % capacity, p.x + 72, p.y + 2, 16, Color("#e6e4ef"))
	if remaining > 0. or low:
		var hint := "Reload  %.1fs" % remaining if remaining > 0. else "R   RELOAD"
		UI.text(self, hint, p.x + 54, p.y + 20, 13, UI.AQUA if remaining > 0. else UI.GOLD, false, CENTER)


func _reserved(at: Vector2, icon: StringName, label: String) -> void:
	Symbol.paint(self, icon, at, 18., RESERVED)
	UI.text(self, label, at.x, at.y + 23, 11, RESERVED, false, CENTER)


func _meter(at: Vector2, icon: StringName, key: String, timer: StringName, duration: float) -> void:
	var seconds: float = _local.cooldowns.get(timer, 0.)
	var signature := timer == &"skill"
	var ink := UI.GOLD if signature else UI.AQUA
	if icon == &"bucket" and seconds <= 0. and not Chef.bucket_ready(_local):
		Symbol.paint(self,icon,at,23.,RESERVED)
		UI.text(self,key,at.x,at.y+23,12,RESERVED,false,CENTER)
		return
	if _local.cooldowns.get(&"outage", 0.) > 0. and (signature or icon == &"phase"):
		Symbol.paint(self,&"lock",at,17.,UI.RED)
		UI.text(self,key,at.x,at.y+23,12,UI.RED,false,CENTER)
		return
	if seconds <= 0.:
		Symbol.paint(self, icon, at, 26. if signature else 24., ink if signature else UI.PAPER)
		draw_arc(at, 15., PI * .27, PI * .73, 18, ink, 1.8, true)
	else:
		var progress := clampf(1. - seconds / maxf(.001, duration), 0., 1.)
		draw_arc(at, 15., 0., TAU, 48, Color("#ffffff44"), 1.5, true)
		if progress > .001:
			draw_arc(at, 15., -PI*.5, TAU*progress - PI*.5, 48, ink, 2., true)
		var value := "%.1f" % (ceilf(seconds * 10.) / 10.)
		UI.text(self, value, at.x, at.y, 13 if seconds >= 10. else 15, UI.PAPER, false, CENTER)
	UI.text(self, key, at.x, at.y + 23, 12, UI.PAPER, false, CENTER)


func _match_strip() -> void:
	var mid := size.x * .5
	if not _view.practice and _view.lobby.players.size() > 1:
		_scores(mid)
	if _hint_left > 0.:
		var alpha := minf(1., _hint_left / .45)
		if _view.practice:
			_tab(size.x - 94, 45, 165, 26, alpha)
			UI.text(self,"T    Place practice target",size.x - 94,58,14,Color(UI.AQUA,alpha),false,CENTER)
		_tab(size.x - 90, 12, 157, 27, alpha)
		UI.text(self, "TAB   Stats      ESC   Menu", size.x - 90, 25, 14, Color(UI.PAPER, alpha), false, CENTER)


func _tab(x: float, y: float, width: float, height: float, alpha := 1.) -> void:
	var half := width * .5
	draw_colored_polygon(PackedVector2Array([Vector2(x-half, y), Vector2(x+half, y),
			Vector2(x+half-7, y+height), Vector2(x-half+7, y+height)]), Color(DARK, .78 * alpha))


func _scores(mid: float) -> void:
	var scores: Array = _view.scores
	var seconds := maxi(0, ceili(_view.seconds))
	var live: bool = _view.phase == Rules.Phase.LIVE
	var clock := "%d:%02d" % [floori(seconds / 60.), seconds % 60] if live else "–:––"
	var ffa: bool = _view.mode == &"left_on_read"
	var best := 0
	if ffa:
		for slot in _view.lobby.players:
			if slot != _local.slot:
				best = maxi(best, scores[slot])
	_tab(mid, 7, 218, 27)
	for i in 2:
		var side := -1 if i == 0 else 1
		var accent := UI.team_color(i) if not ffa else UI.AQUA if i == 0 else UI.GOLD
		var label := "BLUE" if i == 0 else "ORANGE"
		var points: int = scores[i]
		if ffa:
			label = "YOU" if i == 0 else "RIVAL"
			points = scores[_local.slot] if i == 0 else best
		UI.text(self, label, mid + 79 * side, 20, 11, accent, false, CENTER)
		UI.text(self, str(points), mid + 42 * side, 19, 19, UI.PAPER, true, CENTER)
		var own: bool = i == (0 if ffa else _local.team)
		draw_line(Vector2(mid+31*side, 33), Vector2(mid+101*side, 33), accent, 2. if own else 1.)
		if own:
			draw_colored_polygon(PackedVector2Array([Vector2(mid+73*side, 33), Vector2(mid+85*side, 33),
					Vector2(mid+79*side, 37)]), accent)
	UI.text(self, clock, mid, 19, 18, UI.RED if live and seconds <= 10 else UI.PAPER, true, CENTER)
	if _view.sudden_death:
		_tab(mid, 35, 113, 19)
		UI.text(self, "SUDDEN DEATH", mid, 44, 12, UI.GOLD, true, CENTER)
	if _view.mode == &"hotspot":
		var zone: Vector2 = _view.objective
		var state := int(zone.x)
		var status: String = ZONES[state]
		if state == 3:
			status += "   %.1fs" % zone.y
		var ink: Color = [UI.PAPER, UI.BLUE, UI.ORANGE, UI.GOLD][state]
		var y := 55 if _view.sudden_death else 35
		_tab(mid, y, 127, 20)
		Symbol.paint(self, &"hotspot", Vector2(mid-45, y+10), 13, ink)
		UI.text(self, status, mid+8, y+10, 12, ink, true, CENTER)


func _banner(message: String, ink: Color) -> void:
	var p := Vector2(size.x * .5, size.y * .32)
	draw_style_box(_bars, Rect2(p - Vector2(152,27),Vector2(304,54)))
	UI.text(self, message, p.x,p.y,30,ink,true,CENTER)


func _tick(at: Vector2, axis: Vector2, start: float, length: float, color: Color, width := 1.55) -> void:
	var a := at + axis*start
	var b := a + axis*length
	draw_line(a-axis*.65,b+axis*.65,Color("#101126ee"),width+1.55,true)
	draw_line(a,b,color,width,true)


func _reticle() -> void:
	var at := size * .5
	var aimed := sight.focus if sight else 0.
	var target := sight.target if sight else PlayCamera.Target.CLEAR
	var chef := _local.kit == &"omar"
	var ink := UI.PAPER
	match target:
		PlayCamera.Target.ENEMY: ink = Color("#ff7372")
		PlayCamera.Target.HEAL: ink = Color("#74ffc4")
		PlayCamera.Target.FRIEND: ink = UI.BLUE
		PlayCamera.Target.BLOCKED: ink = UI.ORANGE
		PlayCamera.Target.FAR: ink = Color("#cec8da")
	var move := clampf(Vector2(_local.velocity.x,_local.velocity.z).length()*.1,0.,1.)
	var recover := clampf(float(_local.cooldowns.get(&"fire",0.))/.4,0.,1.)
	var gap := lerpf(5.4 + move*1.4,3.5,aimed) + (2.9*recover if chef else 0.)
	if chef and sight and aimed > .18:
		var prev := Vector2.INF
		for pt in sight.arc:
			if sight.is_position_behind(pt):
				continue
			var pix := sight.unproject_position(pt) / scale
			if pix.distance_to(at) > 12. and pix.distance_to(prev) > 5.:
				draw_circle(pix,1.85,Color(UI.INK,.64*aimed))
				draw_circle(pix,1.12,Color(ink,.90*aimed))
				prev = pix
	if target == PlayCamera.Target.HEAL:
		Symbol.paint(self,&"cross",at,9.,UI.INK)
		Symbol.paint(self,&"cross",at,7.,ink)
	else:
		draw_circle(at,2.0,UI.INK,true,-1.,true)
		draw_circle(at,1.16,ink,true,-1.,true)
	if chef:
		for i in 3:
			var a := -PI*.5 + i*TAU/3.
			draw_arc(at, gap+1.5,a-.43,a+.43,14,UI.INK,3.35,true)
			draw_arc(at, gap+1.5,a-.43,a+.43,14,ink,1.55,true)
	elif _local.kit == &"ibrahim":
		for s in [-1,1]:
			var a := 0. if s == 1 else PI
			draw_arc(at,gap+.5,a-.76,a+.76,15,UI.INK,3.,true)
			draw_arc(at,gap+.5,a-.76,a+.76,15,ink,1.45,true)
			_tick(at,Vector2.UP*s,gap,lerpf(4.,2.5,aimed),ink,1.35)
	else:
		for i in 4:
			_tick(at,Vector2.RIGHT.rotated(i*PI*.5),gap,4.,ink)
	if chef and sight and sight.bucket_close:
		var hint := at + Vector2(0.,24.)
		draw_circle(hint,8.,UI.INK)
		draw_arc(hint,8.,0.,TAU,24,UI.GOLD,1.35,true)
		UI.text(self,"F",hint.x,hint.y,12,UI.GOLD,true,CENTER)
	if target == PlayCamera.Target.BLOCKED:
		_tick(at,Vector2(1,-1).normalized(),-9.,18.,UI.ORANGE,2.)
	elif target == PlayCamera.Target.FAR:
		_tick(at,Vector2.RIGHT,-3.,6.,ink,1.)
	var reload_left: float = _local.cooldowns.get(&"reload",0.)
	var wind: float = _local.cooldowns.get(&"melee_windup",0.) if chef else 0.
	if reload_left > 0. or wind > 0.:
		var amount := 1. - (wind/Chef.BUCKET_TIME if wind>0. else reload_left/Combat.reload_time(_local.kit))
		draw_arc(at,14.,0.,TAU,42,Color("#130f28aa"),3.8,true)
		draw_arc(at,14.,-PI*.5,TAU*amount-PI*.5,42,UI.ORANGE if wind>0. else UI.AQUA,2.,true)
	if _flash > 0.:
		for i in 4:
			_tick(at, Vector2.RIGHT.rotated(i*PI*.5+PI*.25),10.+_flash*12.,5.,_hit_tint,2.)


func _specials(center: Vector2, chef: bool) -> void:
	var at := center + Vector2(103,0)
	var cd := _local.cooldowns
	var power: float = cd.get(&"battery",0.)
	var lock: float = cd.get(&"ult_lock",0.)
	var active: bool = cd.get(&"buffet",0.) > 0. or cd.get(&"emp_boot",0.) > 0.
	var ready: bool = power >= 100. and lock <= 0. and cd.get(&"outage",0.) <= 0.
	var ink := UI.GOLD if ready or active else UI.AQUA
	draw_arc(at,18.,0.,TAU,48,Color("#ffffff44"),1.5,true)
	if power > 0.:
		draw_arc(at,18.,-PI*.5,power*TAU/100.-PI*.5,48,ink,2.2,true)
	Symbol.paint(self,&"buffet" if chef else &"blackout",at,26.,UI.GOLD if ready or active else UI.PAPER)
	var hint := "V"
	if not ready and not active:
		hint = "V  %ds" % ceili(lock) if lock>0. and power>=100. else "V  %d%%" % floori(power)
	UI.text(self,hint,at.x,at.y+26,12,ink,false,CENTER)
	var passive := center + Vector2(-103,0)
	var meal: float = cd.get(&"meal_lock",0.)
	if chef:
		Symbol.paint(self,&"meal",passive,24.,UI.AQUA if meal<=0. else RESERVED)
		if meal > 0.:
			draw_arc(passive,15.,-PI*.5,TAU*(1.-meal/Chef.MEAL_COOLDOWN)-PI*.5,44,UI.AQUA,1.6,true)
	else:
		var contacts := int(cd.get(&"link",0.))
		Symbol.paint(self,&"signal",passive,21.,RESERVED)
		for i in contacts:
			var h := 4.+4.*i
			draw_rect(Rect2(passive.x-8+i*5,passive.y+8-h,3,h),UI.AQUA)
	var status := "PASSIVE" if meal<=0. else "%ds" % ceili(meal)
	UI.text(self,status,passive.x,passive.y+23,10,RESERVED,false,CENTER)
