extends Control
## Ten stable seats. Aggregate columns are per set, the round columns show K/D.

const UI := preload("res://ui/match_theme.gd")
const Style := preload("res://ui/hud_style.gd")
const Info := preload("res://ui/roster.gd")
const Pick := preload("res://ui/lobby_pick.gd")
const Symbol := preload("res://ui/symbols.gd")
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const PANEL_W := 1040.
const PITCH := 40.
const COLS := [118, 302, 434, 509, 600, 692, 792, 883, 973]
const TITLES := ["PLAYER", "CHARACTER", "KILLS", "DEATHS", "DAMAGE", "K/D", "R1", "R2", "R3"]

var rows: Array[Dictionary] = []
var _local := -1
var _mode: StringName
var _heading: String
var _subhead: String
var _wins: Array = []
var _rounds: Array = []
var _personal := UI.BLUE
var _winner := ""


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	get_parent().resized.connect(_layout)
	_layout()


func _layout() -> void:
	var bounds: Vector2 = get_parent().size
	scale = Vector2.ONE * maxf(.01, minf(bounds.x / 1280., bounds.y / 720.))
	size = bounds / scale


func render(history: Array, players: Dictionary, kills: Array, deaths: Array,
		mode: StringName, wins: Array, damage: Array = [], local_slot := -1,
		round_number := 1, winner := "") -> void:
	_mode = mode
	_local = local_slot
	_personal = Style.accent(players.get(_local,{}).get("kit",&""))
	_wins = wins
	_winner = winner
	_heading = winner.to_upper()
	_subhead = "%s    /    ROUND %d" % [str(Info.MODES[mode][0]).to_upper(), round_number]
	_rounds = history
	rows.clear()
	for slot: int in players:
		var rounds := PackedStringArray()
		var live_kills: int = kills[slot]
		var live_deaths: int = deaths[slot]
		for i in 3:
			var pair := "–"
			if i < history.size():
				var result: Dictionary = history[i]
				pair = "%d/%d" % [result.kos[slot], result.deaths[slot]]
				live_kills -= result.kos[slot]
				live_deaths -= result.deaths[slot]
			elif i + 1 == round_number:
				pair = "%d/%d" % [live_kills, live_deaths]
			rounds.append(pair)
		var row: Dictionary = players[slot]
		rows.append({"slot": slot, "name": row.name, "kit": Info.name_for(row.kit), "code": row.kit,
			"team": row.team, "kills": kills[slot], "deaths": deaths[slot],
			"damage": damage[slot] if slot < damage.size() else 0, "rounds": rounds})
	rows.sort_custom(_before)
	queue_redraw()


func _before(a: Dictionary, b: Dictionary) -> bool:
	if a.team != b.team:
		return a.team < b.team
	for stat in ["kills", "damage"]:
		if a[stat] != b[stat]:
			return a[stat] > b[stat]
	return a.slot < b.slot


func _draw() -> void:
	if rows.is_empty():
		return
	var teams := _mode != &"left_on_read" and rows.size() > 1
	if _winner.is_empty():
		_live_board(teams)
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#090921ac"))
	# Ten rows leave room below for the three match-end actions at y = 636.
	var height := 199. + PITCH * rows.size()
	var p := ((size - Vector2(PANEL_W, height)) * .5).round()
	p.y -= 41.
	var panel := Rect2(p, Vector2(PANEL_W, height))
	draw_rect(Rect2(p + Vector2(4, 6), panel.size), Color("#07071bd0"))
	draw_rect(panel, UI.INK)
	draw_rect(panel, UI.EDGE, false, 2.)
	_header(p, teams)
	UI.slash(self, Rect2(p.x + 16, p.y + 98, PANEL_W - 32, 32), UI.CARD, 6.)
	UI.slash(self, Rect2(p.x + 743, p.y + 98, 281, 32), UI.EDGE, 6.)
	for i in TITLES.size():
		var align := HORIZONTAL_ALIGNMENT_LEFT if i < 2 else CENTER
		Style.text(self, TITLES[i], p.x + COLS[i], p.y + 114, 16, UI.PAPER, true, align)
	for i in rows.size():
		_player(p + Vector2(0, 154 + PITCH * i), rows[i], i, teams)
	_footer(p + Vector2(0, height - 25), teams)


# Live Tab is a glance at the match. Keep the game visible around and
# through it. Round results retain the larger banner and action area.
func _live_board(teams: bool) -> void:
	const WIDTH := 770.
	const ROW := 31.
	const X := [55,211,340,401,467,531,600,661,721]
	var h := 82.+rows.size()*ROW
	var p := Vector2((size.x-WIDTH)*.5,(size.y-h)*.43).round()
	var ink := _personal
	var panel := Rect2(p,Vector2(WIDTH,h))
	draw_rect(panel,Color("080b20b9"))
	draw_rect(Rect2(p,Vector2(WIDTH,2)),Color(ink,.9))
	Symbol.paint(self,_mode,p+Vector2(25,23),20.,ink)
	Style.text(self,_subhead,p.x+45,p.y+22,17,Color.WHITE,true)
	if teams:
		Style.text(self,"BLUE    %d" % _wins[0],p.x+561,p.y+22,16,UI.BLUE,true,CENTER)
		Style.text(self,"ROUND WINS",p.x+638,p.y+22,12,UI.DIM,false,CENTER)
		Style.text(self,"%d    ORANGE" % _wins[1],p.x+715,p.y+22,16,UI.ORANGE,true,CENTER)
	else:
		var hint := "PRACTICE" if rows.size()==1 else "%d PLAYERS" % rows.size()
		Style.text(self,hint,p.x+WIDTH-19,p.y+22,15,ink,true,RIGHT)
	draw_rect(Rect2(p+Vector2(9,42),Vector2(WIDTH-18.,23)),Color("070b21a4"))
	for i in X.size():
		var align := HORIZONTAL_ALIGNMENT_LEFT if i<2 else CENTER
		Style.text(self,TITLES[i],p.x+X[i],p.y+53,13,UI.DIM,true,align)
	for index in rows.size():
		var row := rows[index]
		var local: bool = row.slot==_local
		var y := p.y+82.+ROW*index
		var box := Rect2(p.x+9,y-14,WIDTH-18.,28.)
		draw_rect(box,Color(ink,.19) if local else Color(UI.CARD,.26 if index%2==0 else .09))
		if local:
			draw_rect(Rect2(box.position,Vector2(3.,28.)),ink)
		var team_ink := UI.team_color(row.team) if teams else Style.accent(row.code)
		if row.slot==0:
			Symbol.paint(self,&"host",Vector2(p.x+24,y),14.,UI.GOLD)
		if teams:
			Style.text(self,"B" if row.team==0 else "O",p.x+41,y,13,team_ink,true,CENTER)
		var id := UI.short_name(row.name,92 if local else 118,15)
		Style.text(self,id,p.x+X[0],y,15,Color.WHITE,local)
		if local:
			Style.text(self,"YOU",p.x+165,y,12,ink,true,CENTER)
		if row.code in [&"ibrahim",&"omar"]:
			var art := Pick.OMER if row.code==&"omar" else Pick.FACE
			draw_texture_rect(art,Rect2(p.x+182,y-11,22,22),false)
		else:
			Symbol.paint(self,row.code,Vector2(p.x+193,y),18.,team_ink)
		Style.text(self,row.kit,p.x+X[1],y,15,team_ink)
		var kd := "%.2f" % (float(row.kills)/maxi(1,row.deaths))
		var values := [str(row.kills),str(row.deaths),str(row.damage),kd]
		for i in 4:
			Style.text(self,values[i],p.x+X[i+2],y,15,UI.PAPER,i<3,CENTER)
		for i in 3:
			Style.text(self,row.rounds[i],p.x+X[i+6],y,14,UI.DIM,false,CENTER)


func _header(p: Vector2, teams: bool) -> void:
	var banner := UI.GOLD
	var ink := UI.INK
	var accent := UI.BERRY
	UI.slash(self, Rect2(p.x - 6, p.y + 12, 633, 79), accent, 19.)
	UI.slash(self, Rect2(p.x - 10, p.y + 8, 633, 79), banner, 19.)
	# Comic halftone ending in a short run of racing stripes.
	for y in 7:
		for x in 8:
			var at := p + Vector2(531 + 10 * x - 2.5 * y, 17 + 10 * y)
			draw_circle(at, 1. + x * .33, Color(UI.INK, .25))
	UI.stripes(self, p + Vector2(555, 30), ink, 33.)
	UI.star(self, p + Vector2(535, 63), 10., ink)
	var px := 42
	while px > 21 and UI.TITLE.get_string_size(_heading, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 494.:
		px -= 1
	var label := _heading
	if px == 21:
		label = UI.short_name(_heading.trim_suffix(" WINS"), 395, px) + " WINS"
	Style.text(self, label, p.x + 29, p.y + 34, px, ink, true)
	Symbol.paint(self, _mode, p + Vector2(38, 68), 18., ink)
	Style.text(self, _subhead, p.x + 55, p.y + 68, 17, ink, true)
	if teams:
		Style.text(self, "ROUND WINS", p.x + 828, p.y + 23, 16, UI.DIM, true, CENTER)
		for i in 2:
			var x := p.x + 648 + i * 182
			var team := UI.team_color(i)
			UI.slash(self, Rect2(x, p.y + 37, 179, 44), UI.CARD)
			UI.slash(self, Rect2(x + 113 * (1 - i), p.y + 37, 66, 44), team)
			Style.text(self, str(_wins[i]), x + 146 - i * 113, p.y + 58, 32, UI.INK, true, CENTER)
			Style.text(self, "BLUE" if i == 0 else "ORANGE", x + 59 + 61 * i, p.y + 58, 21, team, true, CENTER)
	else:
		var count := "%d / 10 PLAYERS" % rows.size()
		Symbol.paint(self, &"party", p + Vector2(716, 48), 33., _personal)
		Style.text(self, count, p.x + 854, p.y + 48, 29, _personal, true, CENTER)


func _footer(p: Vector2, teams: bool) -> void:
	draw_rect(Rect2(p.x + 22, p.y - 21, PANEL_W - 44, 1), UI.EDGE)
	var summary := PackedStringArray()
	if teams:
		for i in mini(3, _rounds.size()):
			var score: Array = _rounds[i].scores
			summary.append("R%d   %d–%d" % [i + 1, score[0], score[1]])
	var hint := "     /     ".join(summary) if summary else "Damage includes shields. Overkill is excluded."
	Style.text(self, hint, p.x + 26, p.y, 16, UI.DIM)
	Style.text(self, "R1 – R3    ·    Kills / deaths", p.x + PANEL_W - 26, p.y, 16, UI.DIM, false, RIGHT)


func _player(p: Vector2, row: Dictionary, index: int, teams: bool) -> void:
	var is_local: bool = _local == row.slot
	var accent := UI.team_color(row.team) if teams else Style.accent(row.code)
	var fill := UI.PANEL if index % 2 == 0 else Color("#212246")
	var box := Rect2(p + Vector2(16, -18), Vector2(PANEL_W - 32, 36))
	if is_local:
		UI.slash(self, box, _personal, 6.)
		fill = UI.INK.lerp(_personal,.2)
		box = box.grow(-2.)
	UI.slash(self, box, fill, 6.)
	UI.slash(self, Rect2(p.x + 743, p.y - 16, 273, 32), Color(UI.LIGHT, .1), 6.)
	# Keep team names as well as ink colours so the two sides read in monochrome.
	UI.slash(self, Rect2(p.x + 16, p.y - 18, 77, 36), accent, 6.)
	if teams:
		Style.text(self, "BLUE" if row.team == 0 else "ORANGE", p.x + 55, p.y, 16, UI.INK, true, CENTER)
	else:
		Symbol.paint(self, &"left_on_read", p + Vector2(55, 0), 23., UI.INK)
	if row.slot == 0:
		Symbol.paint(self, &"host", p + Vector2(104, 0), 17., UI.GOLD)
	Style.text(self, UI.short_name(row.name, 92 if is_local else 136, 18), p.x + COLS[0], p.y, 18, UI.PAPER)
	if is_local:
		UI.slash(self, Rect2(p.x + 214, p.y - 10, 41, 21), _personal, 4.)
		Style.text(self, "YOU", p.x + 235, p.y, 14, UI.INK, true, CENTER)
	if row.code in [&"omar", &"ibrahim"]:
		var art := Pick.OMER if row.code == &"omar" else Pick.FACE
		draw_texture_rect(art, Rect2(p.x + 264, p.y - 16, 32, 32), false)
	else:
		Symbol.paint(self, row.code, p + Vector2(280, 0), 22., accent)
	Style.text(self, row.kit, p.x + COLS[1], p.y, 18, accent)
	var ratio := "%.2f" % (float(row.kills) / maxi(1, row.deaths))
	var values := [str(row.kills), str(row.deaths), str(row.damage), ratio]
	for i in 4:
		Style.text(self, values[i], p.x + COLS[2+i], p.y, 20, UI.GOLD if i == 2 else UI.PAPER, i < 3, CENTER)
	for i in 3:
		var color := UI.DIM if row.rounds[i] == "–" else UI.PAPER
		Style.text(self, row.rounds[i], p.x + COLS[6+i], p.y, 17, color, false, CENTER)
