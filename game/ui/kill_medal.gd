extends Control
## Only the latest host-confirmed elimination owns the badge. Rapid KOs advance
## the same five marks, so the sight stays clear and banners never stack.
const UI := preload("res://ui/match_theme.gd")
const Style := preload("res://ui/hud_style.gd")
const LABELS := ["KILL", "DOUBLE KILL", "TRIPLE KILL", "QUAD KILL", "ACE"]
const CENTER := HORIZONTAL_ALIGNMENT_CENTER

var streak := 0
var _age := 0.
var _duration := 0.
var _accent := UI.AQUA
var _reduced := false


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clear()


func clear() -> void:
	streak = 0
	hide()
	set_process(false)


func award(count: int, accent: Color, reduced: bool) -> void:
	if count <= 0:
		clear()
		return
	streak = count
	_age = 0.
	_duration = 2.25 if streak == 5 else 1.5
	_accent = UI.GOLD if streak == 5 else accent
	_reduced = reduced
	show()
	set_process(true)
	_process(0.)


func _process(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		clear()
		return
	modulate.a = lerpf(.35,1.,smoothstep(0.,.06,_age)) * smoothstep(0.,.25,_duration-_age)
	if _age - delta < .5:
		queue_redraw()


func _draw() -> void:
	if not streak:
		return
	var ace := streak == 5
	var title: String = LABELS[streak-1 if streak <= 5 else 0]
	var time := .5 if _reduced else _age
	var settle := smoothstep(.08,.22,time)
	var pop := lerpf(.65,1.1,smoothstep(0.,.08,time)) - .1*settle
	var sweep := smoothstep(.015,.24,time)
	var ink := _accent.lerp(UI.PAPER,.4)
	var flash := 1.-smoothstep(.08,.37,time)
	var radius := 25. if ace else 22.
	# The seal snaps open while its wings unfold. Keep text on the pixel grid.
	for side: float in [-1.,1.]:
		draw_set_transform(Vector2.ZERO,0.,Vector2(side,1.)*pop)
		_wing(radius,sweep,flash)
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*pop)
	draw_circle(Vector2.ZERO,radius+2.,UI.INK,true,-1.,true)
	draw_circle(Vector2.ZERO,radius,_accent,true,-1.,true)
	draw_circle(Vector2.ZERO,radius-2.,UI.INK,true,-1.,true)
	draw_arc(Vector2.ZERO,radius-2.,-2.75,-.73,24,ink,2.,true)
	_skull(ace)
	if ace:
		UI.star(self,Vector2(30,-22),4.+flash*3.,UI.PAPER)
		UI.star(self,Vector2(-34,-17),3.+flash*2.,UI.PAPER)
	draw_set_transform(Vector2.ZERO)
	var w := 112. if ace else maxf(95.,UI.TITLE.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+34.)
	var band := Rect2(-w*.5,15,w,27)
	UI.slash(self,band.grow(2.),UI.INK,6.)
	UI.slash(self,band,UI.GOLD if ace else UI.PANEL,5.)
	Style.text(self,title,0.,28,23 if ace else 19,UI.INK if ace else UI.PAPER,true,CENTER,get_parent().scale.x)
	var marks := streak if streak <= 5 else 1
	for i in 5:
		var box := Rect2(-40.+i*16.,42.,15.,5.)
		var tint := _accent if i < marks else UI.EDGE
		if i == marks-1:
			tint = tint.lerp(UI.PAPER,flash)
		UI.slash(self,box.grow(1.5),UI.INK,2.)
		UI.slash(self,box,tint,2.)


func _wing(r: float, sweep: float, flash: float) -> void:
	var reach := r + (48.+mini(5,streak)*3.)*sweep
	var tint := _accent.lerp(UI.PAPER,flash*.3)
	var edge := Vector2(reach,-19.)
	var base := Vector2(r-10.,-5.)
	draw_line(base,edge,UI.INK,9.,true)
	draw_line(base,edge,tint,5.,true)
	draw_line(Vector2(r-8.,4.),edge*.79+Vector2(0,8),UI.INK,7.,true)
	draw_line(Vector2(r-8.,4.),edge*.79+Vector2(0,8),tint,3.,true)
	if flash > 0.:
		var dash := Vector2(17.+(1.-flash)*45.,-21.-(1.-flash)*17.)
		draw_line(dash,dash+Vector2(12,-7)*flash,Color(tint,flash),2.,true)


func _skull(ace: bool) -> void:
	var paper := UI.GOLD if ace else UI.PAPER
	draw_colored_polygon(PackedVector2Array([
		Vector2(-13,-7),Vector2(-8,-13),Vector2(7,-13),Vector2(13,-7),
		Vector2(12,3),Vector2(7,6),Vector2(6,11),Vector2(-6,11),Vector2(-7,6),Vector2(-12,3)
	]),paper)
	for side: float in [-1.,1.]:
		draw_line(Vector2(side*8,-4),Vector2(side*3,0),UI.INK,5.,true)
		draw_line(Vector2(side*2,7),Vector2(side*2,12),UI.INK,1.65,true)
	if ace:
		var crown := PackedVector2Array([
			Vector2(-14,-25),Vector2(-6,-21),Vector2(0,-31),
			Vector2(6,-21),Vector2(14,-25),Vector2(10,-15),Vector2(-10,-15)
		])
		draw_colored_polygon(crown,UI.GOLD)
		draw_polyline(crown,UI.INK,2.,true)
		UI.star(self,Vector2(0,-21),3.5,UI.INK)
