extends Control
## Ten stable seats. Aggregate columns are per set, the round columns show K/D.

const UI := preload("res://ui/match_theme.gd")
const Info := preload("res://ui/roster.gd")
const Symbol := preload("res://ui/symbols.gd")
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const PANEL_W := 952.
const PITCH := 40.
const COLS := [50, 179, 322, 418, 519, 622, 726, 814, 900]
const TITLES := ["PLAYER", "CHARACTER", "KILLS", "DEATHS", "DAMAGE", "K/D", "R1", "R2", "R3"]

var rows: Array[Dictionary] = []
var _local := -1
var _mode: StringName
var _heading: String
var _subhead: String
var _wins: Array = []
var _rounds: Array = []
var _winner := ""


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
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
	_wins = wins
	_winner = winner
	_heading = winner.to_upper() if winner else "SCOREBOARD"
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
		rows.append({"slot": slot, "name": row.name, "kit": str(row.kit).capitalize(),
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
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0a07208c"))
	var height := 199. + PITCH * rows.size()
	var p := ((size - Vector2(PANEL_W, height)) * .5).round()
	if _winner:
		p.y -= 41
	draw_style_box(UI.surface(Color("#18142dfc"), UI.EDGE, 13, 2),Rect2(p,Vector2(PANEL_W,height)))
	draw_rect(Rect2(p + Vector2(20,0),Vector2(116,5)), UI.GOLD)
	UI.text(self,_heading,p.x+24,p.y+36,37,UI.PAPER,true)
	UI.text(self,_subhead,p.x+25,p.y+73,17,UI.DIM,true)
	var ffa := _mode == &"left_on_read"
	if not ffa and rows.size() > 1:
		UI.text(self, "ROUND WINS", p.x+925,p.y+22,15,UI.DIM,true,RIGHT)
		UI.text(self, "BLUE   %d" % _wins[0],p.x+782,p.y+53,24,UI.BLUE,true,RIGHT)
		UI.text(self, "%d   ORANGE" % _wins[1],p.x+805,p.y+53,24,UI.ORANGE,true)
	else:
		UI.text(self, "%d / 10 PLAYERS" % rows.size(),p.x+925,p.y+48,20,UI.AQUA,true,RIGHT)
	draw_style_box(UI.surface(UI.CARD,Color.TRANSPARENT,5),Rect2(p+Vector2(16,98),Vector2(PANEL_W-32,32)))
	for i in TITLES.size():
		var col: int = COLS[i]
		UI.text(self,TITLES[i],p.x+col,p.y+114,15,UI.DIM,true,HORIZONTAL_ALIGNMENT_LEFT if i < 2 else CENTER)
	for i in rows.size():
		_player(p + Vector2(0,154 + PITCH * i), rows[i], i)
	var y := p.y + height - 26
	var summary := PackedStringArray()
	if not ffa and rows.size() > 1:
		for i in mini(3,_rounds.size()):
			var score: Array = _rounds[i].scores
			summary.append("R%d   %d–%d" % [i+1,score[0],score[1]])
	UI.text(self,"     /     ".join(summary) if summary else "Damage includes shields. Overkill is excluded.",
			p.x+26,y,16,UI.DIM)
	UI.text(self,"R1 – R3    ·    Kills / deaths",p.x+925,y,16,UI.DIM,false,RIGHT)


func _player(p: Vector2, row: Dictionary, rank: int) -> void:
	var is_local: bool = _local == row.slot
	var accent := UI.team_color(row.team)
	var fill := Color("#2b424f") if is_local else UI.PANEL if rank % 2 == 0 else Color("#1f1a39")
	draw_style_box(UI.surface(fill, UI.AQUA if is_local else Color.TRANSPARENT, 5),
			Rect2(p + Vector2(16,-18),Vector2(PANEL_W-32,36)))
	draw_rect(Rect2(p.x+20,p.y-12,4,24),accent)
	if row.slot == 0:
		Symbol.paint(self,&"host",p+Vector2(36,0),15,UI.GOLD)
	UI.text(self,UI.short_name(row.name,74 if is_local else 117,18),p.x+COLS[0],p.y,18,UI.PAPER)
	if is_local:
		UI.text(self,"YOU",p.x+131,p.y,13,UI.AQUA,true)
	UI.text(self,row.kit,p.x+COLS[1],p.y,17,accent)
	var ratio := "%.2f" % (float(row.kills) / maxi(1,row.deaths))
	var values := [str(row.kills),str(row.deaths),str(row.damage),ratio]
	for i in 4:
		UI.text(self,values[i],p.x+COLS[2+i],p.y,19,UI.GOLD if i == 2 else UI.PAPER,i < 3,CENTER)
	for i in 3:
		UI.text(self,row.rounds[i],p.x+COLS[6+i],p.y,17,UI.DIM,false,CENTER)
