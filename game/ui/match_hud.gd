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
const MID := Color("#3b3656")
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const ZONES := ["OPEN", "BLUE HOLDS", "ORANGE HOLDS", "CONTESTED"]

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
var _key := UI.surface(Color("#3d3857"), Color("#aca7c5"), 4)


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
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


func present(view: Dictionary, state: PawnState, reduced: bool) -> void:
	_view = view
	_local = state
	_reduced = reduced
	var damage: int = view.damage[state.slot]
	if _last_round == view.round:
		if damage > _last_damage:
			_flash = .18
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
	if visible and (_flash > 0. or _lost_hp > 0.):
		_flash = maxf(0., _flash - delta)
		_lost_hp = move_toward(_lost_hp, _last_hp, delta * 41.)
		if _lost_hp <= _last_hp:
			_lost_hp = 0.
		queue_redraw()


func _draw() -> void:
	if not _local:
		return
	_match_strip()
	_health()
	_weapon()
	var center := size.x * .5
	var timers := _local.cooldowns
	var kit := _local.kit
	var signature: String = Info.CAST[kit][1] if Info.CAST.has(kit) else "Skill"
	_meter(Vector2(center - 132, size.y - 66), &"dash", "SHIFT", "DASH",
			timers.get(&"dash", 0.), Pawn.DASH_COOLDOWN)
	_meter(Vector2(center, size.y - 77), &"skill", "E", signature.to_upper(),
			timers.get(&"skill", 0.), Info.cooldown(kit))
	_meter(Vector2(center + 132, size.y - 66), &"shove", "F  SHOVE", Info.GEAR.get(kit, "SHOVE"),
			timers.get(&"melee", 0.), Combat.MELEE_COOLDOWN)
	if _local.hp <= 0.:
		var left := ceili(_view.respawn[_local.slot])
		_banner("RESPAWNING IN %d" % left, UI.PAPER)
	elif _view.phase == Rules.Phase.COUNTDOWN:
		_banner("STARTING IN %d" % ceili(_view.seconds), UI.GOLD)
	else:
		_reticle()


func _health() -> void:
	var p := Vector2(26, size.y - 108)
	var team := UI.team_color(_local.team)
	var hp := _local.hp
	var cap := Combat.MAX_HP
	var ink := UI.RED if hp <= cap * .3 else UI.AQUA
	draw_style_box(_bars, Rect2(p,Vector2(282,85)))
	draw_style_box(UI.surface(team, Color.TRANSPARENT, 2),Rect2(p + Vector2(0,11),Vector2(5,63)))
	Symbol.paint(self, &"cross", p + Vector2(29,27), 22, ink)
	UI.text(self, str(ceili(hp)), p.x+48, p.y+24, 38, UI.PAPER, true)
	var who := str(_local.kit).to_upper()
	UI.text(self, who, p.x+264, p.y+24, 21, UI.PAPER, true, RIGHT)
	var offset := p + Vector2(18,49)
	for i in 10:
		var rect := Rect2(offset + Vector2(25*i,0), Vector2(22,18))
		draw_rect(rect, MID)
		if not _reduced and _lost_hp > hp:
			draw_rect(Rect2(rect.position, Vector2(22 * clampf(_lost_hp / cap * 10. - i,0.,1.),18)), UI.RED)
		draw_rect(Rect2(rect.position, Vector2(22 * clampf(hp / cap * 10. - i,0.,1.),18)), ink)
	var shield := _local.shield
	if shield > 0.:
		Symbol.paint(self, &"shield", p + Vector2(132,27), 17, UI.BLUE)
		UI.text(self, "+%d" % ceili(shield), p.x+143, p.y+26, 20, UI.BLUE, true)
	var y := p.y - 20
	for timer in [&"credit_limit", &"sole_mate", &"ayran_slow", &"charge_windup", &"charge_active"]:
		var left: float = _local.cooldowns.get(timer, 0.)
		if left <= 0.:
			continue
		var text := ""
		var tint := UI.AQUA
		match timer:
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


func _weapon() -> void:
	var p := Vector2(size.x - 278, size.y - 108)
	var ammo := _local.ammo
	var cap := Combat.MAGAZINE
	var reload_left: float = _local.cooldowns.get(&"reload", 0.)
	var color := UI.AQUA if reload_left > 0. else UI.RED if ammo <= 4 else UI.GOLD
	draw_style_box(_bars, Rect2(p,Vector2(252,85)))
	Symbol.paint(self, &"gun", p + Vector2(32,26), 32, UI.PAPER)
	UI.text(self, "FOAM BLASTER", p.x+54, p.y+25, 18, UI.PAPER, true)
	UI.text(self, str(ammo), p.x+201, p.y+23, 38, color, true, RIGHT)
	UI.text(self, "/ %d" % cap, p.x+206, p.y+29, 16, UI.DIM)
	for i in cap:
		var ink := color if i < ammo else MID
		var x := p.x + 18 + i * (216. / cap)
		draw_rect(Rect2(x,p.y+49,216. / cap - 3.,18), ink)
	if reload_left > 0. or ammo <= 4:
		var bar := Rect2(p.x+33, p.y-40, 219,33)
		draw_style_box(_strip, bar)
		if reload_left > 0.:
			UI.text(self, "RELOADING    %.1fs" % reload_left, bar.get_center().x, bar.position.y+14, 16, UI.AQUA, true, CENTER)
			draw_rect(Rect2(p.x+39,p.y-13,207 * clampf(1. - reload_left / Combat.RELOAD_TIME, 0., 1.),3), UI.AQUA)
		else:
			UI.text(self, "R    RELOAD", bar.get_center().x, bar.position.y+16, 17, UI.GOLD, true, CENTER)


func _meter(at: Vector2, icon: StringName, key: String, title: String, seconds: float, duration: float) -> void:
	var signature := icon == &"skill"
	var radius := 37. if signature else 29.
	var ink := UI.GOLD if signature else UI.AQUA
	var ready := seconds <= 0.
	var progress := clampf(1. - seconds / maxf(.001, duration), 0., 1.)
	var chip := 148 if signature else 100
	var base := size.y - 26
	draw_style_box(_bars, Rect2(at.x - chip*.5, base-18, chip,35))
	draw_circle(at, radius + 5., DARK, true, -1., true)
	draw_arc(at, radius, 0., TAU, 72, MID, 4., true)
	if progress > .001:
		draw_arc(at, radius, -PI*.5, TAU*progress - PI*.5, 72, ink, 4., true)
	if ready:
		if signature:
			draw_circle(at, radius - 5., UI.GOLD, true, -1., true)
		Symbol.paint(self, icon, at, radius, UI.INK if signature else UI.PAPER)
	else:
		var value := "%.1f" % (ceilf(seconds * 10.) / 10.)
		UI.text(self, value, at.x, at.y, 26 if signature else 22, UI.PAPER, true, CENTER)
	var w := 64 if icon == &"shove" else 48 if key == "SHIFT" else 25
	draw_style_box(_key, Rect2(at.x - w*.5, at.y - radius - 16, w, 21))
	UI.text(self, key, at.x, at.y-radius-6, 14, UI.PAPER, true, CENTER)
	UI.text(self, title, at.x, base+2, 16, ink if ready else UI.DIM, true, CENTER)


func _match_strip() -> void:
	var mid := size.x * .5
	var scores: Array = _view.scores
	var round_num: int = _view.number
	var seconds := maxi(0,ceili(_view.seconds))
	var clock := "%d:%02d" % [floori(seconds / 60.),seconds % 60]
	var mode: String = Info.MODES[_view.mode][0].to_upper()
	var practice: bool = _view.practice or _view.lobby.players.size() == 1
	if practice:
		draw_style_box(_bars, Rect2(mid-93,18,186,38))
		UI.text(self, "SOLO PRACTICE", mid,36,21,UI.PAPER,true,CENTER)
	else:
		var ffa: bool = _view.mode == &"left_on_read"
		draw_style_box(_bars, Rect2(mid-154,16,308,60))
		var best := 0
		if ffa:
			for slot in _view.lobby.players:
				if slot != _local.slot:
					best = maxi(best, scores[slot])
		for i in 2:
			var pos := mid - 97 + i * 194
			var accent := UI.team_color(i) if not ffa else UI.AQUA if i == 0 else UI.GOLD
			var label := "BLUE" if i == 0 else "ORANGE"
			var points: int = scores[i]
			if ffa:
				label = "YOU" if i == 0 else "RIVAL"
				points = scores[_local.slot] if i == 0 else best
			if not ffa and i == _local.team:
				var x := pos - 17 if i == 0 else pos + 17
				UI.text(self, "YOU", x, 30, 11, UI.PAPER, true, CENTER)
				UI.text(self, label, x, 51, 15, accent, true, CENTER)
			else:
				UI.text(self, label, pos - 17 if i == 0 else pos + 17, 46, 15, accent,true,CENTER)
			UI.text(self, str(points), pos + 24 if i == 0 else pos-24, 44, 31, UI.PAPER,true,CENTER)
			draw_rect(Rect2(pos-46, 70, 92, 4),accent)
		draw_style_box(UI.surface(UI.INK,UI.EDGE,6),Rect2(mid-47,10,94,63))
		var timer_color := UI.RED if seconds <= 10 and _view.phase == Rules.Phase.LIVE else UI.PAPER
		UI.text(self, clock if _view.phase == Rules.Phase.LIVE else "–:––", mid, 29, 29, timer_color, true,CENTER)
		UI.text(self, "ROUND %d" % round_num if not _view.sudden_death else "SUDDEN", mid, 57, 14,UI.GOLD,true,CENTER)
		var detail := "%s    ·    FIRST TO %d" % [mode,_view.limit]
		if _view.sudden_death:
			detail = "SUDDEN DEATH"
		draw_style_box(_strip,Rect2(mid-110,80,220,27))
		UI.text(self,detail,mid,93,15,UI.PAPER,true,CENTER)
		if _view.mode == &"hotspot":
			var zone: Vector2 = _view.objective
			var state := int(zone.x)
			var label: String = ZONES[state]
			if state == 3:
				label += "    %.1fs" % zone.y
			var ink: Color = [UI.PAPER,UI.BLUE,UI.ORANGE,UI.GOLD][state]
			draw_style_box(_strip, Rect2(mid-96,111,192,31))
			Symbol.paint(self,&"hotspot",Vector2(mid-75,126),19,ink)
			UI.text(self,label,mid+7,126,17,ink,true,CENTER)
	draw_style_box(_strip,Rect2(size.x-215,19,189,34))
	for row in [["TAB", "Stats", size.x-204], ["ESC", "Menu", size.x-116]]:
		draw_style_box(_key,Rect2(row[2],25,35,22))
		UI.text(self,row[0],row[2]+17,36,14,UI.PAPER,true,CENTER)
		UI.text(self,row[1],row[2]+42,36,16,UI.PAPER)


func _banner(message: String, ink: Color) -> void:
	var p := Vector2(size.x * .5, size.y * .32)
	draw_style_box(_bars, Rect2(p - Vector2(152,27),Vector2(304,54)))
	UI.text(self, message, p.x,p.y,30,ink,true,CENTER)


func _reticle() -> void:
	var at := size * .5
	draw_circle(at, 2.6, UI.INK)
	draw_circle(at, 1.55, UI.PAPER)
	for i in 4:
		var dir := Vector2.RIGHT.rotated(i * PI * .5)
		draw_line(at + dir * 5., at + dir * 11., Color("#130f28cc"), 3.7, true)
		draw_line(at + dir * 5., at + dir * 11., UI.PAPER, 1.8, true)
		if _flash > 0.:
			var diagonal := dir.rotated(PI*.25)
			draw_line(at + diagonal * 9., at + diagonal * 17., UI.INK, 4., true)
			draw_line(at + diagonal * 9., at + diagonal * 17., UI.GOLD, 2.5, true)
