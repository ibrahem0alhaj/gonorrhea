extends Control
## One draw pass for the local player's instruments. Nothing here can issue a
## gameplay action. Timers and ammo are taken from the replicated pawn state.

const UI := preload("res://ui/match_theme.gd")
const Pick := preload("res://ui/lobby_pick.gd")
const SightMark := preload("res://ui/crosshair.gd")
const Symbol := preload("res://ui/symbols.gd")
const Info := preload("res://ui/roster.gd")
const Rules := preload("res://modes/round_rules.gd")
const Pawn := preload("res://combat/pawn.gd")
const Combat := preload("res://combat/combat_rules.gd")
const INSTRUMENT_SCALE := .89
const DARK := Color("#0c0c24c9")
const RESERVED := Color("#e1deee9c")
const HINT_SECONDS := 4.5
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const ZONES := ["OPEN", "BLUE HOLDS", "ORANGE HOLDS", "CONTESTED"]

const PlayCamera := preload("res://core/play_camera.gd")
const Chef := preload("res://combat/omar_kit.gd")
var crosshair := 0
var crosshair_size := 1.
var _aim := SightMark.new()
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
var _feather: Texture2D
var _mask_uv := PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
var _hint_left := 0.


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_aim.scale = Vector2.ONE / INSTRUMENT_SCALE
	add_child(_aim)
	_feather = _make_feather()
	get_parent().resized.connect(_layout)
	_layout()
	visibility_changed.connect(func():
		if not visible:
			_last_round = -1)


func _layout() -> void:
	var bounds: Vector2 = get_parent().size
	var factor := maxf(.01, minf(bounds.x / 1280., bounds.y / 720.)) * INSTRUMENT_SCALE
	scale = Vector2.ONE * factor
	size = bounds / factor


## Bake a tiny alpha mask once. Each slanted plate then takes a single textured
## quad, with an opaque core under the lettering and soft edges on all sides.
static func _make_feather() -> ImageTexture:
	var mask := Image.create(64, 64, false, Image.FORMAT_LA8)
	for y in 64:
		var vertical := smoothstep(0., 10., mini(y, 63 - y))
		for x in 64:
			var horizontal := smoothstep(0., 7., mini(x, 63 - x))
			mask.set_pixel(x, y, Color(1., 1., 1., vertical * horizontal))
	return ImageTexture.create_from_image(mask)


func _plate(box: Rect2, lean: float, color := DARK) -> void:
	var p := box.position - Vector2(4, 4)
	var q := box.end + Vector2(4, 4)
	draw_colored_polygon(PackedVector2Array([p + Vector2(lean, 0), Vector2(q.x, p.y),
			q - Vector2(lean, 0), Vector2(p.x, q.y)]), color, _mask_uv, _feather)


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
	_aim.visible = _local != null and _local.hp > 0. and _view.phase != Rules.Phase.COUNTDOWN
	if not _local:
		return
	_match_strip()
	var center := Vector2(size.x * .5, size.y - 58.)
	_health(Vector2(22,size.y - 58.))
	_weapon(Vector2(size.x - 239.,size.y - 58.))
	var router := _local.kit == &"ibrahim"
	var chef := _local.kit == &"omar"
	var dash := &"phase" if router else &"rush" if chef else &"dash"
	var skill := &"radar" if router else &"sauce" if chef else _local.kit
	var melee := &"slap" if router else &"bucket" if chef else &"shove"
	_meter(center + Vector2(-68,0),dash,"C",&"dash",GameContract.dash_time(_local.kit))
	_meter(center,skill,"E",&"skill",Info.cooldown(_local.kit))
	_meter(center + Vector2(68,0),melee,"F",&"melee",Chef.BUCKET_COOLDOWN if chef else Combat.MELEE_COOLDOWN)
	if router or chef:
		_specials(center, chef)
	if _local.hp <= 0.:
		_banner("RESPAWNING IN %d" % ceili(_view.respawn[_local.slot]), UI.PAPER)
	elif _view.phase == Rules.Phase.COUNTDOWN:
		_banner("STARTING IN %d" % ceili(_view.seconds), UI.GOLD)
	else:
		_reticle()


func _health(p: Vector2) -> void:
	var cap := GameContract.max_health(_local.kit)
	var ratio := clampf(_local.hp / cap,0.,1.)
	var ink := UI.RED if ratio <= .28 else UI.ORANGE if ratio <= .48 else UI.AQUA
	var portrait := _local.kit in [&"ibrahim",&"omar"]
	var shield := _local.shield
	_plate(Rect2(p.x,p.y-30,295,62),10.)
	_plate(Rect2(p.x+2,p.y-30,74,62),10.,Color(ink,.83))
	if portrait:
		draw_texture_rect(Pick.OMER if _local.kit == &"omar" else Pick.FACE, Rect2(p.x+1,p.y-38,70,70),false)
	else:
		Symbol.paint(self,_local.kit,p+Vector2(39,1),36.,UI.INK)
	UI.text(self,Info.name_for(_local.kit).to_upper(),p.x+87,p.y-12,21,UI.PAPER,true)
	Symbol.paint(self,&"cross",p+Vector2(222,-11),13,ink)
	UI.text(self,str(ceili(maxf(_local.hp,0.))),p.x+266,p.y-12,21,ink,true,RIGHT)
	var start := p + Vector2(84,6)
	UI.slash(self,Rect2(start,Vector2(178,13)),Color("4c506b"),4.)
	if not _reduced and _lost_hp > _local.hp:
		UI.slash(self,Rect2(start,Vector2(4.+174.*minf(1.,_lost_hp/cap),13)),UI.RED,4.)
	if ratio > 0.:
		UI.slash(self,Rect2(start,Vector2(4.+174.*ratio,13)),ink,4.)
		draw_line(start+Vector2(4,1),start+Vector2(4.+174.*ratio,1),ink.lightened(.54),1.6)
	for i in range(1,5):
		var cut := start + Vector2(34.8*i,0)
		draw_line(cut+Vector2(4,0),cut+Vector2(0,13),Color("14142da8"),1.5,true)
	if shield > 0.:
		UI.slash(self,Rect2(start+Vector2(3,-6),Vector2(2.+174.*clampf(shield/30.,0.,1.),4)),UI.BLUE,1.)
	var y := p.y - 58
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
		_plate(Rect2(p.x, y-14, UI.BODY.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+30, 28), 4.)
		UI.text(self, text, p.x+14, y, 17, tint)
		y -= 32


func _weapon(p: Vector2) -> void:
	var ammo := _local.ammo
	var remaining: float = _local.cooldowns.get(&"reload", 0.)
	var capacity := Combat.capacity(_local.kit)
	var low := ammo <= ceili(capacity*.18)
	var infinite: bool = _local.cooldowns.get(&"buffet",0.) > 0.
	var hot: bool = _local.cooldowns.get(&"hot",0.) > 0.
	var accent := UI.AQUA if remaining > 0. else UI.GOLD if infinite else UI.RED if low else UI.ORANGE if hot else UI.PAPER
	var icon := &"packet" if _local.kit == &"ibrahim" else &"drumstick" if _local.kit == &"omar" else &"gun"
	var title := "PACKET LOSS" if icon == &"packet" else "DRUMSTICKS" if icon == &"drumstick" else "PRIMARY"
	_plate(Rect2(p.x-6,p.y-30,222,62),10.)
	UI.slash(self,Rect2(p.x+205,p.y-30,15,62),Color(accent,.85),10.)
	Symbol.paint(self,icon,p+Vector2(37,-4),36,accent)
	if infinite:
		for s in [-1,1]:
			draw_arc(p+Vector2(95+s*10,-6),10.,0.,TAU,26,UI.GOLD,4.,true)
	else:
		UI.text(self,str(ammo),p.x+104,p.y-5,38,accent,true,RIGHT)
		UI.text(self,"/ %d" % capacity,p.x+111,p.y,18,UI.DIM)
	var label := "OPEN BUFFET" if infinite else "R   RELOAD" if low else title
	if remaining > 0.:
		label = "RELOADING   %.1fs" % remaining
	UI.text(self,label,p.x+105,p.y+19,14,accent,true,CENTER)
	var amount := 1. - remaining / Combat.reload_time(_local.kit) if remaining > 0. else float(ammo) / capacity
	var h := p+Vector2(165,-19)
	for i in 5:
		var lit := amount*5. > i
		UI.slash(self,Rect2(h+Vector2(-i,6*i),Vector2(24,4)),accent if lit else UI.EDGE,2.)


func _tile(at: Vector2, key: String, color: Color, pct: float, label := "") -> void:
	_plate(Rect2(at.x-30,at.y-28,60,53),6.)
	UI.slash(self,Rect2(at.x-30,at.y-28,60,3),UI.EDGE,1.)
	if pct > .005:
		UI.slash(self,Rect2(at.x-25,at.y-28,55*clampf(pct,0.,1.),3),color,1.)
	var legend := key if label.is_empty() else label
	var w := maxf(28.,UI.TITLE.get_string_size(legend,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+11)
	UI.slash(self,Rect2(at.x-w*.5-2.,at.y+17,w+4,21),DARK,3.)
	UI.slash(self,Rect2(at.x-w*.5,at.y+18,w,18),Color(color,.93),3.)
	UI.text(self,legend,at.x,at.y+26.,15,UI.INK,true,CENTER)


func _meter(at: Vector2, icon: StringName, key: String, timer: StringName, duration: float) -> void:
	var seconds: float = _local.cooldowns.get(timer,0.)
	var blocked: bool = _local.cooldowns.get(&"outage",0.) > 0. and (timer == &"skill" or icon == &"phase")
	var unavailable := icon == &"bucket" and not Chef.bucket_ready(_local)
	var accent := UI.GOLD if timer == &"skill" else UI.AQUA
	var progress := clampf(1.-seconds/maxf(.001,duration),0.,1.)
	_tile(at,key,UI.RED if blocked else UI.DIM if seconds>0. or unavailable else accent,progress)
	var aim := at + Vector2(0,-4)
	if blocked:
		Symbol.paint(self,&"lock",aim,23.,UI.RED)
	elif seconds > 0.:
		draw_arc(aim,17.,0.,TAU,40,UI.EDGE,2.,true)
		if progress>.001:
			draw_arc(aim,17.,-PI*.5,TAU*progress-PI*.5,40,accent,2.3,true)
		var value := "%.1f" % (ceilf(seconds*10.)/10.)
		UI.text(self,value,aim.x,aim.y,15 if seconds>=10. else 17,UI.PAPER,true,CENTER)
	else:
		Symbol.paint(self,icon,aim,31.,RESERVED if unavailable else accent if timer==&"skill" else UI.PAPER)


func _match_strip() -> void:
	var mid := size.x*.5
	if not _view.practice and _view.lobby.players.size()>1:
		_scores(mid)
	if _hint_left > 0.:
		var opacity := minf(1.,_hint_left/.45)
		var p := Vector2(size.x-201.,16.)
		_plate(Rect2(p,Vector2(185,30)),6.,Color(DARK,DARK.a*opacity))
		UI.text(self,"TAB   Stats     ESC   Menu",p.x+92,p.y+14,15,Color(UI.PAPER,opacity),false,CENTER)
		if _view.practice:
			_plate(Rect2(p+Vector2(-7,34),Vector2(185,28)),6.,Color(DARK,DARK.a*opacity))
			UI.text(self,"T    Place practice target",p.x+85,p.y+47,15,Color(UI.AQUA,opacity),false,CENTER)


func _scores(mid: float) -> void:
	var scores: Array = _view.scores
	var seconds := maxi(0,ceili(_view.seconds))
	var live: bool = _view.phase == Rules.Phase.LIVE
	var clock := "%d:%02d" % [floori(seconds/60.),seconds%60] if live else "–:––"
	var ffa: bool = _view.mode == &"left_on_read"
	var best := 0
	if ffa:
		for slot in _view.lobby.players:
			if slot != _local.slot:
				best = maxi(best,scores[slot])
	for i in 2:
		var side := -1 if i==0 else 1
		var accent := UI.team_color(i) if not ffa else UI.AQUA if i==0 else UI.GOLD
		var side_name := "BLUE" if i==0 else "ORANGE"
		var points: int = scores[i]
		if ffa:
			side_name = "YOU" if i==0 else "RIVAL"
			points = scores[_local.slot] if i==0 else best
		var left := mid-169. if i==0 else mid+32.
		_plate(Rect2(left,14,137,37),8.)
		UI.slash(self,Rect2(mid+side*68-25,14,50,37),accent,8.)
		UI.text(self,side_name,mid+side*124,32,16,accent,true,CENTER)
		UI.text(self,str(points),mid+side*68,31,26,UI.INK,true,CENTER)
		if i == (0 if ffa else _local.team):
			UI.slash(self,Rect2(mid+side*124-29,50,58,3),accent,1.)
	_plate(Rect2(mid-48,9,96,47),9.,Color(UI.INK,.92))
	UI.text(self,clock,mid,31,26,UI.RED if live and seconds<=10 else UI.PAPER,true,CENTER)
	var y := 59.
	if _view.sudden_death:
		UI.slash(self,Rect2(mid-65,y,130,23),UI.GOLD,4.)
		UI.text(self,"SUDDEN DEATH",mid,y+11,14,UI.INK,true,CENTER)
		y += 26.
	if _view.mode == &"hotspot":
		var zone: Vector2 = _view.objective
		var state := int(zone.x)
		var status: String = ZONES[state]
		if state == 3:
			status += "   %.1fs" % zone.y
		var ink: Color = [UI.PAPER,UI.BLUE,UI.ORANGE,UI.GOLD][state]
		_plate(Rect2(mid-83,y,166,24),5.)
		Symbol.paint(self,&"hotspot",Vector2(mid-60,y+12),16,ink)
		UI.text(self,status,mid+10,y+12,14,ink,true,CENTER)


func _banner(message: String, ink: Color) -> void:
	var p := Vector2(size.x*.5,size.y*.31)
	UI.slash(self,Rect2(p-Vector2(162,25),Vector2(316,55)),ink,12.)
	UI.slash(self,Rect2(p-Vector2(155,29),Vector2(316,55)),DARK,12.)
	UI.text(self,message,p.x,p.y-3,30,ink,true,CENTER)


func _reticle() -> void:
	# Keep the aimed point and world-space throw arc at their original scale.
	draw_set_transform(Vector2.ZERO, 0., Vector2.ONE / INSTRUMENT_SCALE)
	var at := size * .5 * INSTRUMENT_SCALE
	var aimed := sight.focus if sight else 0.
	var target := sight.target if sight else PlayCamera.Target.CLEAR
	var chef := _local.kit == &"omar"
	var ink := UI.PAPER
	match target:
		PlayCamera.Target.ENEMY: ink = Color("ff494f")
		PlayCamera.Target.HEAL: ink = Color("67ffb2")
		PlayCamera.Target.FRIEND: ink = Color("59c5ff")
		PlayCamera.Target.BLOCKED: ink = Color("ffa033")
		PlayCamera.Target.FAR: ink = UI.DIM
	var move := clampf(Vector2(_local.velocity.x,_local.velocity.z).length()*.1,0.,1.)
	var recovery := clampf(float(_local.cooldowns.get(&"fire",0.))/.4,0.,1.)
	var gap := lerpf(6.5+move*1.4,4.,aimed)
	if not _reduced:
		gap += recovery * (3. if chef else 1.5)
	if chef and sight and aimed > .18:
		var prev := Vector2.INF
		for pt in sight.arc:
			if sight.is_position_behind(pt):
				continue
			var pix := sight.unproject_position(pt) / scale * INSTRUMENT_SCALE
			if pix.distance_to(at)>16. and pix.distance_to(prev)>5.:
				draw_circle(pix,2.25,Color(UI.INK,.58*aimed),true,-1.,true)
				draw_circle(pix,1.3,Color(ink,.93*aimed),true,-1.,true)
				prev = pix
	var healing := target == PlayCamera.Target.HEAL
	_aim.paint(size * .5, crosshair, crosshair_size, _local.kit, gap, ink, healing)
	var radius_hit := 13. * crosshair_size + _flash * 19. if _flash > 0. else 0.
	_aim.feedback(target == PlayCamera.Target.BLOCKED, target == PlayCamera.Target.FAR, radius_hit, _hit_tint)
	if chef and sight and sight.bucket_close:
		var hint := at + Vector2(0,23+11*crosshair_size)
		UI.slash(self,Rect2(hint-Vector2(16,11),Vector2(32,22)),UI.INK,4.)
		UI.slash(self,Rect2(hint-Vector2(13,9),Vector2(26,18)),UI.GOLD,3.)
		UI.text(self,"F",hint.x,hint.y,14,UI.INK,true,CENTER)
	var reload_left: float = _local.cooldowns.get(&"reload",0.)
	var wind: float = _local.cooldowns.get(&"melee_windup",0.) if chef else 0.
	if reload_left>0. or wind>0.:
		var radius := 15.*crosshair_size+5.
		var fraction := 1.-(wind/Chef.BUCKET_TIME if wind>0. else reload_left/Combat.reload_time(_local.kit))
		draw_arc(at,radius,0.,TAU,64,Color("100d2ba3"),4.4,true)
		draw_arc(at,radius,-PI*.5,TAU*fraction-PI*.5,64,UI.ORANGE if wind>0. else UI.AQUA,2.1,true)
	draw_set_transform(Vector2.ZERO)


func _specials(center: Vector2, chef: bool) -> void:
	var at := center + Vector2(136,0)
	var cd := _local.cooldowns
	var power: float = cd.get(&"battery",0.)
	var lock: float = cd.get(&"ult_lock",0.)
	var active: bool = cd.get(&"buffet",0.)>0. or cd.get(&"emp_boot",0.)>0.
	var ready: bool = power>=100. and lock<=0. and cd.get(&"outage",0.)<=0.
	var ink := UI.GOLD if ready or active else UI.AQUA
	var hint := "V"
	if not ready and not active:
		hint = "V  %ds" % ceili(lock) if lock>0. and power>=100. else "V  %d%%" % floori(power)
	_tile(at,"V",ink,1. if ready or active else power/100.,hint)
	at.y -= 4.
	draw_arc(at,18.,0.,TAU,48,UI.EDGE,2.,true)
	if power>0.:
		draw_arc(at,18.,-PI*.5,power*TAU/100.-PI*.5,48,ink,2.4,true)
	Symbol.paint(self,&"buffet" if chef else &"blackout",at,25.,UI.GOLD if ready or active else UI.PAPER)
	var passive := center-Vector2(136,0)
	var meal: float = cd.get(&"meal_lock",0.)
	var contacts := int(cd.get(&"link",0.))
	var pct := 1.-meal/Chef.MEAL_COOLDOWN if chef else contacts/3.
	_tile(passive,"",UI.DIM if meal>0. else UI.AQUA,pct,"PASSIVE" if meal<=0. else "%ds" % ceili(meal))
	passive.y -= 4.
	if chef:
		Symbol.paint(self,&"meal",passive,28.,UI.AQUA if meal<=0. else RESERVED)
		if meal>0.:
			draw_arc(passive,17.,-PI*.5,TAU*pct-PI*.5,44,UI.AQUA,2.,true)
	else:
		Symbol.paint(self,&"signal",passive,27.,UI.AQUA if contacts else UI.PAPER)
