extends Control
## Local status comes from the replicated pawn. This layer never sends inputs.
const UI := preload("res://ui/match_theme.gd")
const Style := preload("res://ui/hud_style.gd")
const PORTRAIT := preload("res://ui/portrait.gdshader")
const SightMark := preload("res://ui/crosshair.gd")
const Symbol := preload("res://ui/symbols.gd")
const Info := preload("res://ui/roster.gd")
const Rules := preload("res://modes/round_rules.gd")
const Combat := preload("res://combat/combat_rules.gd")
const Router := preload("res://combat/ibrahim_kit.gd")
const Cards := preload("res://combat/akeel_kit.gd")
const Chef := preload("res://combat/omar_kit.gd")
const PlayCamera := preload("res://core/play_camera.gd")
const DARK := Color("080b20c7")
const DIM := Color("c2cadaad")
const HINT_SECONDS := 4.5
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const ZONES := ["OPEN", "BLUE HOLDS", "ORANGE HOLDS", "CONTESTED"]

var crosshair := 0
var crosshair_size := 1.
var sight: PlayCamera
var _aim := SightMark.new()
var _medal := preload("res://ui/kill_medal.gd").new()
var _sight_layer := Control.new()
var _face := TextureRect.new()
var _portrait := ShaderMaterial.new()
var _accent := UI.BLUE
var _pale := UI.PAPER
var _kit: StringName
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
var _hint_left := 0.


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_portrait.shader = PORTRAIT
	_face.material = _portrait
	_face.texture = UI.CREW
	_face.mouse_filter = MOUSE_FILTER_IGNORE
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.size = Vector2(55,55)
	_face.hide()
	add_child(_face)
	add_child(_medal)
	_sight_layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_sight_layer)
	_sight_layer.draw.connect(_reticle)
	_sight_layer.add_child(_aim)
	_feather = _make_feather()
	get_parent().resized.connect(_layout)
	_layout()
	visibility_changed.connect(func():
		if not visible:
			clear_kills()
			_last_round = -1)


func _layout() -> void:
	var bounds: Vector2 = get_parent().size
	var factor := maxf(.01,minf(bounds.x/1280.,bounds.y/720.))
	scale = Vector2.ONE * factor
	size = bounds/factor
	_face.position = Vector2(9,size.y-66)
	_medal.position = Vector2(size.x*.5,size.y-118.)
	_sight_layer.size = size
	queue_redraw()


static func _make_feather() -> ImageTexture:
	# The quiet gradient sits behind the artwork, never over the type or icons.
	var mask := Image.create(128,48,false,Image.FORMAT_LA8)
	for y in 48:
		var v := smoothstep(0.,12.,mini(y,47-y))
		for x in 128:
			var u := smoothstep(0.,23.,mini(x,127-x))
			mask.set_pixel(x,y,Color(1.,1.,1.,v*u))
	return ImageTexture.create_from_image(mask)


func _plate(box: Rect2, color := DARK) -> void:
	draw_texture_rect(_feather,box,false,color)


func _use_kit(kit: StringName) -> void:
	_kit = kit
	_accent = Style.accent(kit)
	_pale = _accent.lerp(Color.WHITE,.66)
	_face.visible = kit in [&"ibrahim",&"omar",&"weezly",&"akeel",&"adham"]
	match kit:
		&"adham": _face.texture = preload("res://ui/adham.png")
		&"akeel": _face.texture = preload("res://ui/akeel.png")
		&"weezly": _face.texture = preload("res://ui/weezly_poster.png")
		_: _face.texture = UI.CREW
	_portrait.set_shader_parameter(&"square_portrait",kit in [&"akeel",&"adham"])
	_portrait.set_shader_parameter(&"runner",kit == &"weezly")
	_portrait.set_shader_parameter(&"heavy",kit == &"omar")
	_portrait.set_shader_parameter(&"accent",_accent)
	_lost_hp = 0.


func show_kill(streak: int) -> void:
	_medal.award(streak, _accent, _reduced)


func clear_kills() -> void:
	_medal.clear()


func impact(eliminated: bool, healed: bool) -> void:
	_flash = .23 if eliminated else .135
	_hit_tint = UI.AQUA if healed else UI.RED if eliminated else _accent
	queue_redraw()


func present(view: Dictionary, state: PawnState, reduced: bool) -> void:
	_view = view
	_local = state
	if _kit != state.kit:
		_use_kit(state.kit)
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
		# Keep the sight and trajectory at display rate. The rest of the
		# HUD can retain its drawing between snapshots unless a fade is active.
		_sight_layer.queue_redraw()
		if (_hint_left > 0. and _hint_left - delta < .45) or _lost_hp > 0.:
			queue_redraw()
		_hint_left = maxf(0., _hint_left - delta)
		_flash = maxf(0., _flash - delta)
		_lost_hp = move_toward(_lost_hp, _last_hp, delta * GameContract.max_health(_local.kit)*.85)
		if _lost_hp <= _last_hp:
			_lost_hp = 0.


func _draw() -> void:
	_sight_layer.visible = _local != null and _local.hp > 0. and _view.phase != Rules.Phase.COUNTDOWN
	if not _local:
		return
	_match_strip()
	var baseline := size.y-34.
	_health(Vector2(63,baseline))
	_weapon(Vector2(size.x-152.,baseline))
	_abilities(Vector2(size.x*.5,baseline))
	if _local.hp <= 0.:
		_banner("RESPAWNING IN %d" % ceili(_view.respawn[_local.slot]),_accent)
	elif _view.phase == Rules.Phase.COUNTDOWN:
		_banner("STARTING IN %d" % ceili(_view.seconds),_accent)


func _health(p: Vector2) -> void:
	var cap := GameContract.max_health(_kit)
	var ratio := clampf(_local.hp/cap,0.,1.)
	_plate(Rect2(p.x-57,p.y-29,209,53))
	if not _face.visible:
		Symbol.paint(self,_kit,p+Vector2(-26,-3),31.,_accent)
	Style.text(self,Info.name_for(_kit).to_upper(),p.x,p.y-9,16,UI.PAPER,true)
	if _kit == &"weezly":
		var stacks := int(_local.cooldowns.get(&"stuck",0.))
		Symbol.paint(self,&"cling",p+Vector2(96,-10),15.,Color("d1d3dbad"))
		for i in Combat.Weezly.LIMIT:
			var ink := UI.GOLD if i < stacks else Color("d1d3db59")
			UI.slash(self,Rect2(p.x+106+i*6,p.y-14,5,9),ink,1.5)
	elif _kit == &"akeel":
		var coin := _pale if _local.shield > 0. else Color("d1d3dbad")
		Symbol.paint(self,&"cash_back",p+Vector2(117,-9),17.,coin)
	elif _kit == &"adham":
		var heat := int(_local.cooldowns.get(&"grill",0.))
		for i in 2:
			UI.slash(self,Rect2(p.x+92+i*7,p.y-14,5,9),_accent if i < heat else Color("d1d3db59"),1.5)
		Symbol.paint(self,&"grill",p+Vector2(117,-10),18.,_accent if heat == 2 else Color("d1d3dbad"))
	elif _face.visible:
		var meal := _kit == &"omar"
		var dim: bool = _local.cooldowns.get(&"meal_lock",0.)>0. if meal else _local.cooldowns.get(&"link",0.)<=0.
		Symbol.paint(self,&"meal" if meal else &"signal",p+Vector2(117,-9),17.,Color("d1d3db",.44 if dim else .76))
	var start := p + Vector2(-1,3)
	var width := 125.
	# The bar is the health readout. Keep empty segments visible in sunlight.
	UI.slash(self,Rect2(start-Vector2.ONE,Vector2(width+2.,11)),Color("070b1fdf"),3.)
	UI.slash(self,Rect2(start,Vector2(width,9)),Color("444a5c"),3.)
	if not _reduced and _lost_hp > _local.hp:
		_fill(start,width,9.,_lost_hp/cap,Color("ffe4d1"))
	_fill(start,width,9.,ratio,_accent)
	if ratio > 0. and ratio < .28:
		# A bright cap stays distinct even on Omer's red health bar.
		var end := start + Vector2(maxf(2.,width*ratio-2.),0.)
		draw_line(end,end+Vector2(-2,9),UI.PAPER,2.,true)
	for i in range(1,5):
		var cut := start + Vector2(width*.2*i,0)
		draw_line(cut+Vector2(2,0),cut+Vector2(-1,9),Color("091027bf"),1.,true)
	if _local.shield > 0.:
		_fill(start-Vector2(0,4),width,2.,_local.shield/Cards.CASHBACK,_pale)
	_status(Vector2(14,p.y-45.))


func _fill(at: Vector2, width: float, height: float, fraction: float, color: Color) -> void:
	if fraction > 0.:
		UI.slash(self,Rect2(at,Vector2(maxf(1.,width*minf(fraction,1.)),height)),color,minf(3.,height*.4))


func _status(p: Vector2) -> void:
	var y := p.y
	for timer in [&"hot",&"buffet",&"scorch",&"outage",&"pinged",&"emp_boot",&"no_signal",&"full_bars",&"target_blocked",&"credit_limit",&"royal", &"ayran_slow", &"charge_windup", &"charge_active"]:
		var left: float = _local.cooldowns.get(timer, 0.)
		if left <= 0.:
			continue
		var text := ""
		var tint := _pale
		match timer:
			&"hot":
				text = "HOT SAUCE   %.1fs" % left
				tint = _pale
			&"buffet":
				text = "OPEN BUFFET   %.1fs" % left
				tint = _pale
			&"scorch":
				text = "BURNING"
				tint = UI.RED
			&"outage":
				text = "EMP   %.1fs   ·   Gadgets offline" % left
				tint = UI.RED
			&"pinged":
				text = "PINGED   %.1fs" % left
				tint = _pale
			&"emp_boot": text = "EMP   ·   Charging"
			&"no_signal": text = "No enemy within 20 m"
			&"target_blocked":
				text = "Doorway blocked" if _local.cooldowns.get(&"shutters",0.) > 0. else "Find an open lane"
			&"full_bars": text = "Full Bars   ·   Blink −1.5s"
			&"credit_limit": text = "BLOCKING   ·   Throw in %.1fs" % left
			&"royal": text = "ROYAL FLUSH   ·   Release V   %.1fs" % left
			&"ayran_slow":
				text = "Slowed   ·   Dash to escape"
				tint = _pale
			&"charge_windup": text = "Winding up"
			&"charge_active": text = "Charging"
		var w := UI.BODY.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
		_plate(Rect2(p.x-10,y-15,w+52,31))
		UI.slash(self,Rect2(p.x+4,y-6,4,13),_accent,1.)
		Style.text(self,text,p.x+13,y,14,tint)
		y -= 25.


func _weapon(p: Vector2) -> void:
	var remaining: float = _local.cooldowns.get(&"reload",0.)
	var capacity := Combat.capacity(_kit)
	var infinite: bool = _local.cooldowns.get(&"buffet",0.) > 0.
	var hot: bool = _kit == &"adham" and _local.cooldowns.get(&"grill",0.) >= 2.
	var icon := &"packet" if _kit == &"ibrahim" else &"drumstick" if _kit == &"omar" else &"gun"
	var title := "PACKET LOSS" if _kit == &"ibrahim" else "DRUMSTICKS" if _kit == &"omar" else "PRIMARY"
	if _kit == &"weezly":
		icon = &"pouch"
		title = "USED POUCH"
	elif _kit == &"akeel":
		icon = &"card_burst"
		title = "CARD BURST"
	elif _kit == &"adham":
		icon = &"skewer"
		title = "HOT SKEWER" if hot else "SKEWER"
	if infinite:
		title = "OPEN BUFFET"
	elif remaining > 0.:
		title = "RELOADING"
	elif not hot and _local.ammo <= ceili(capacity*.18):
		title = "R   RELOAD"
	_plate(Rect2(p.x-24,p.y-29,175,53))
	Style.text(self,title,p.x+100,p.y-9,14,UI.PAPER,true,RIGHT)
	Symbol.paint(self,icon,p+Vector2(118,-1),27.,_accent if hot else _pale)
	# Omer gets one bar per portion. The beam groups five cells per bar,
	# with a partial segment for its last few shots.
	var count := 10 if _kit == &"ibrahim" else capacity
	if _kit == &"akeel":
		count = int(capacity / float(Cards.COST))
	var amount := float(count) if infinite else float(_local.ammo)*count/capacity
	var step := 102./float(count)
	for i in count:
		var at := p + Vector2(step*i,2)
		var width := step-1.2
		UI.slash(self,Rect2(at-Vector2(.5,.75),Vector2(width+1.,11.5)),Color("101329ec"),2.25)
		UI.slash(self,Rect2(at,Vector2(width,10)),Color("43495d"),2.25)
		_fill(at,width,10.,amount-i,_pale if infinite else _accent)


func _abilities(at: Vector2) -> void:
	var dash := &"dash"
	var skill := _kit
	var melee := &"shove"
	var melee_cd := Combat.MELEE_COOLDOWN
	var ultimate: StringName
	match _kit:
		&"ibrahim":
			dash = &"phase"
			skill = &"radar"
			melee = &"slap"
			ultimate = &"blackout"
		&"omar":
			dash = &"rush"
			skill = &"sauce"
			melee = &"bucket"
			melee_cd = Chef.BUCKET_COOLDOWN
			ultimate = &"buffet"
		&"weezly":
			dash = &"restock"
			skill = &"pop_off"
			melee = &"double_slap"
			melee_cd = Combat.Weezly.SLAP_COOLDOWN
			ultimate = &"full_tin"
		&"akeel":
			dash = &"side_slide"
			skill = &"credit_limit"
			melee = &"declined"
			melee_cd = Cards.SWIPE_COOLDOWN
			ultimate = &"royal_flush"
		&"adham":
			dash = &"hot_dash"
			skill = &"ayran"
			melee = &"skewer_sweep"
			melee_cd = Combat.Adham.SWEEP_COOLDOWN
			ultimate = &"closing_time"
	var first := at - Vector2(69. if ultimate else 46.,0)
	var spacing := Vector2(46,0)
	_meter(first,dash,"C",&"dash",GameContract.dash_time(_kit))
	_meter(first+spacing,skill,"E",&"skill",Info.cooldown(_kit))
	_meter(first+spacing*2.,melee,"F",&"melee",melee_cd)
	if ultimate:
		var cd := _local.cooldowns
		var power: float = cd.get(&"battery",0.)/100.
		var lock: float = cd.get(&"ult_lock",0.)
		var active: bool = cd.get(&"buffet",0.)>0. or cd.get(&"emp_boot",0.)>0. or cd.get(&"royal",0.)>0.
		var blocked: bool = cd.get(&"outage",0.)>0.
		var shutters: float = cd.get(&"shutters",0.)
		if shutters > 0.:
			# Show the next action. The bottom stripe tracks time left on the wall.
			var action := &"shutter_drop" if cd.get(&"door_open",0.) > 0. else &"shutter_lift"
			_tile(first+spacing*3.,action,"V",shutters/Combat.Adham.SHUTTER_TIME,
					blocked,cd.get(&"toggle",0.) > 0.,true)
			return
		var duration := 12. if _view.practice else Router.MIN_ULT_TIME
		var progress := minf(power,1.-lock/duration)
		_tile(first+spacing*3.,ultimate,"V",1. if active else progress,blocked)


func _meter(at: Vector2, icon: StringName, key: String, timer: StringName, duration: float) -> void:
	var seconds: float = _local.cooldowns.get(timer,0.)
	var blocked: bool = _local.cooldowns.get(&"outage",0.)>0. and (timer==&"skill" or icon in [&"phase",&"side_slide",&"hot_dash"])
	var unavailable := icon==&"bucket" and seconds<=0. and not Chef.bucket_ready(_local)
	if icon == &"pop_off" and _local.cooldowns.get(&"stuck",0.) <= 0.:
		unavailable = true
	var progress := clampf(1.-seconds/maxf(.001,duration),0.,1.)
	_tile(at,icon,key,progress,blocked,unavailable)


func _tile(at: Vector2, icon: StringName, key: String, progress: float, blocked := false,
		unavailable := false, active := false) -> void:
	var ready := not blocked and not unavailable and (active or progress>=1.)
	var back := Color(UI.INK.lerp(_accent,.15),.84) if ready else Color("0c1024b8")
	# Keep the icon in place while recharging. A single bottom line carries
	# charge, cooldown or lockout, including the ultimate's minimum wait.
	UI.slash(self,Rect2(at.x-21,at.y-20,43,36),back,4.)
	var mark := at+Vector2(4,-5)
	Symbol.paint(self,&"lock" if blocked else icon,mark,23.,_pale if ready else DIM)
	Style.text(self,key,at.x-12,at.y+5,11,UI.PAPER if ready else UI.DIM,true,CENTER)
	var line := at+Vector2(-21,13)
	UI.slash(self,Rect2(line,Vector2(39,3)),Color("4b5064"),1.)
	if not blocked:
		_fill(line,39.,3.,progress,_accent if not unavailable else UI.DIM)


func _match_strip() -> void:
	if not _view.practice and _view.lobby.players.size()>1:
		_scores(size.x*.5)
	if _hint_left <= 0.:
		return
	var opacity := minf(1.,_hint_left/.45)
	var p := Vector2(size.x-90.,19.)
	_plate(Rect2(p.x-91,3,182,32),Color(DARK,DARK.a*opacity))
	Style.text(self,"Hold TAB   Stats    ESC   Menu",p.x,p.y,12,Color(UI.PAPER,opacity),false,CENTER)
	if _view.practice:
		_plate(Rect2(p.x-91,28,182,30),Color(DARK,DARK.a*opacity))
		Style.text(self,"T   Place practice target",p.x,43,12,Color(_pale,opacity),false,CENTER)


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
	_plate(Rect2(mid-159,1,318,47))
	for i in 2:
		var side := -1 if i==0 else 1
		var ink := UI.team_color(i) if not ffa else _accent if i==0 else UI.DIM
		var side_name := "BLUE" if i==0 else "ORANGE"
		var points: int = scores[i]
		if ffa:
			side_name = "YOU" if i==0 else "RIVAL"
			points = scores[_local.slot] if i==0 else best
		Style.text(self,side_name,mid+side*92,24,13,ink,true,CENTER)
		Style.text(self,str(points),mid+side*50,23,20,UI.PAPER,true,CENTER)
		if i == (0 if ffa else _local.team):
			UI.slash(self,Rect2(mid+side*92-21,36,42,2),_accent,1.)
	Style.text(self,clock,mid,23,21,UI.RED if live and seconds<=10 else _pale,true,CENTER)
	var y := 45.
	if _view.sudden_death:
		UI.slash(self,Rect2(mid-56,y,112,20),_accent,4.)
		Style.text(self,"SUDDEN DEATH",mid,y+10,13,UI.INK,true,CENTER)
		y += 23.
	if _view.mode == &"hotspot":
		var zone: Vector2 = _view.objective
		var state := int(zone.x)
		var status: String = ZONES[state]
		if state == 3:
			status += "   %.1fs" % zone.y
		var ink: Color = [UI.PAPER,UI.BLUE,UI.ORANGE,UI.GOLD][state]
		_plate(Rect2(mid-83,y-4,166,30))
		Symbol.paint(self,&"hotspot",Vector2(mid-49,y+11),14,ink)
		Style.text(self,status,mid+9,y+11,13,ink,true,CENTER)


func _banner(message: String, ink: Color) -> void:
	var p := Vector2(size.x*.5,size.y*.31)
	UI.slash(self,Rect2(p-Vector2(131,20),Vector2(256,42)),ink,8.)
	UI.slash(self,Rect2(p-Vector2(126,23),Vector2(256,42)),DARK,8.)
	Style.text(self,message,p.x,p.y-3,24,UI.PAPER,true,CENTER)


func _reticle() -> void:
	if not _local:
		return
	var at := size*.5
	var aimed := sight.focus if sight else 0.
	var target := sight.target if sight else PlayCamera.Target.CLEAR
	var chef := _local.kit == &"omar"
	var ink := _accent.lerp(UI.PAPER,.86)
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
	if (chef or _kit == &"weezly") and sight and aimed > .18:
		var prev := Vector2.INF
		for pt in sight.arc:
			if sight.is_position_behind(pt):
				continue
			var pix := sight.unproject_position(pt) / scale
			if pix.distance_to(at)>16. and pix.distance_to(prev)>5.:
				_sight_layer.draw_circle(pix,2.25,Color(UI.INK,.58*aimed),true,-1.,true)
				_sight_layer.draw_circle(pix,1.3,Color(ink,.93*aimed),true,-1.,true)
				prev = pix
	var healing := target == PlayCamera.Target.HEAL
	_aim.paint(size * .5, crosshair, crosshair_size, _local.kit, gap, ink, healing)
	var radius_hit := 13. * crosshair_size + _flash * 19. if _flash > 0. else 0.
	if chef and sight and sight.bucket_close:
		var hint := at + Vector2(0,23+11*crosshair_size)
		UI.slash(_sight_layer,Rect2(hint-Vector2(16,11),Vector2(32,22)),UI.INK,4.)
		UI.slash(_sight_layer,Rect2(hint-Vector2(13,9),Vector2(26,18)),_accent,3.)
		Style.text(_sight_layer,"F",hint.x,hint.y,14,UI.INK,true,CENTER,scale.x)
	var reload_left: float = _local.cooldowns.get(&"reload",0.)
	var wind: float = _local.cooldowns.get(&"melee_windup",0.) if chef else 0.
	var progress := -1.
	var charge := -1.
	if wind > 0.:
		progress = 1. - wind / Chef.BUCKET_TIME
	elif reload_left > 0.:
		progress = 1. - reload_left / Combat.reload_time(_kit)
	elif _kit == &"adham":
		charge = _local.cooldowns.get(&"skewer_charge",-1.)
	_aim.feedback(target == PlayCamera.Target.BLOCKED, target == PlayCamera.Target.FAR,
			radius_hit, _hit_tint, progress, _pale if wind > 0. else _accent, charge)
