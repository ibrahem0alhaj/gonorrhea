extends Control
## Compose the cast in layers behind the foreground duo.
## Each drawing has its own slot and silhouette, ready for a finished kit portrait.
const UI := preload("res://ui/match_theme.gd")
const AKEEL := preload("res://ui/akeel_poster.png")
const WEEZLY := preload("res://ui/weezly_poster.png")
const BACK := [
	[&"adham", 631,84,1.07,-.06,1],
	[&"muath", 794,42,1.05,-.035,1],
	[&"bajunaid", 962,40,1.12,.04,-1],
	[&"osama", 1117,82,1.14,.075,-1],
]
const MIDDLE := [
	[&"meshari", 554,192,1.26,-.14,1],
	[&"akeel", 735,125,1.32,-.046,1],
	[&"weezly", 930,128,1.35,.04,1],
	[&"abdulaziz", 1156,192,1.32,.12,-1],
]
const INK := Color("17162f")
const DARK := Color("3d3d56")
const RIM := Color("ece7e1")
# An individual portrait uses the same silhouette as its slot on the homepage.
var portrait: StringName
var tint: Color
var _base: Color
var _light: Color
var _shade: Color


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	if portrait:
		_base = Color("9298b2").lerp(tint,.22)
		_light = Color("c0c5d5").lerp(tint,.16)
		_shade = Color("555a77").lerp(tint,.14)
		var mirror := -1. if portrait in [&"bajunaid",&"weezly",&"adham",&"abdulaziz"] else 1.
		var zoom := size.x / 165.
		draw_set_transform(Vector2(size.x*.5,23),0.,Vector2(mirror,1.) * zoom)
		_standin(portrait)
		draw_set_transform(Vector2.ZERO)
		return
	for layer in [BACK,MIDDLE]:
		var behind: bool = layer == BACK
		_base = Color("9298b2") if behind else Color("646982")
		_light = Color("c0c5d5") if behind else Color("a3a7bf")
		_shade = Color("646784") if behind else Color("454965")
		for slot in layer:
			var zoom: float = slot[3]
			draw_set_transform(Vector2(slot[1],slot[2]),slot[4],Vector2(zoom*slot[5],zoom))
			_standin(slot[0])
	draw_set_transform(Vector2.ZERO)


func _shape(points: Array, color: Color, outline := 0.) -> void:
	var curve := PackedVector2Array()
	for i in range(0,points.size(),2):
		curve.append(Vector2(points[i],points[i+1]))
	if outline:
		curve.append(curve[0])
		draw_polyline(curve,RIM,outline+3.3,true)
		draw_polyline(curve,INK,outline,true)
		curve.resize(curve.size()-1)
	draw_colored_polygon(curve,color)


func _standin(kit: StringName) -> void:
	if kit == &"akeel":
		draw_texture_rect(AKEEL, Rect2(-161,-10,328,418),false)
		return
	if kit == &"weezly":
		draw_texture_rect(WEEZLY, Rect2(-164,-11,305,421),false)
		return
	# High collars and a shoulder line carry down behind the two foreground poses.
	_shape([-23,66,23,66,25,91,66,102,84,118,102,184,92,220,75,230,
		66,404,-53,411,-63,291,-89,274,-98,233,-91,145,-78,115,-46,101,-26,92],_shade,6.)
	_shape([-17,74,22,72,26,98,6,126,-26,97],DARK)
	_shape([-78,116,-38,99,-17,108,-52,124,-79,161,-87,204,-89,146],_light)
	_shape([-78,116,-46,101,-64,112,-83,135,-89,163,-89,145],RIM)
	_shape([-52,145,-20,109,4,131,39,101,59,127,43,223,-38,232],_base)
	_shape([21,119,37,96,69,105,81,118,51,111,31,127],_light)
	_shape([-77,186,-63,155,-55,200,-62,270,-80,257],DARK)
	_shape([-69,138,-61,127,-48,126,-54,130,-64,160],_shade)
	_shape([-30,92,-10,109,14,120,15,133,-18,121,-45,98],DARK)
	if kit in [&"meshari",&"bajunaid"]:
		_shape([-50,73,-65,70,-70,85,-56,107,-21,115,13,136,45,106,56,78,31,72],_base,5.)
		_shape([-59,80,-17,95,8,117,40,86,31,109,13,128,-22,108,-51,102],_shade)
		_shape([-66,78,-51,77,-23,95,-48,87,-63,88],_light)
		_shape([3,129,7,130,2,169,-1,170],RIM)
		_shape([18,129,21,126,27,153,25,157],RIM)
	# Faceted head, turned into the group. Keep faces neutral until the art exists.
	_shape([-41,36,-36,15,-12,4,25,11,42,33,42,55,48,64,43,67,39,84,22,96,0,92,-21,79,
		-33,65,-41,63,-46,53,-41,48],_base,5.)
	_shape([-36,17,-10,14,12,22,-18,43,-19,61,0,89,-20,77,-32,61,-41,58,-41,45],_shade)
	_shape([25,22,40,36,40,55,45,63,37,64,35,78,23,88,31,73,32,55,21,38],_light)
	_shape([-32,48,-24,47,-21,55,-25,61,-32,56],_light)
	_shape([0,86,20,91,33,84,25,93,15,94],_light)
	# Screen-printed shadow across the back plane of the face.
	for j in 5:
		for i in 5-j:
			draw_circle(Vector2(-12+i*5+j*2+(j%2)*2,47+j*5),1.38-.19*i,Color(INK,.34))
	_hair(kit)
	if kit == &"muath":
		_shape([-33,40,-40,52,-37,70,-20,75,-11,70,-11,49,-18,42],DARK,4.)
		_shape([-32,47,-25,44,-17,49,-16,65,-25,70,-33,65],_light)
		_shape([-31,48,-25,48,-24,65,-32,61],_shade)


func _hair(kit: StringName) -> void:
	match kit:
		&"abdulaziz":
			# Backwards cap.
			_shape([-46,44,-45,25,-27,7,-7,2,22,6,38,20,43,41,-6,31,-30,47],_shade,5.)
			_shape([-43,28,-29,10,-7,5,11,7,-17,12,-33,31],_light)
			_shape([-66,45,-44,29,-28,36,-28,44,-61,50],DARK,5.)
			_shape([-43,35,-13,25,23,28,42,36,42,44,18,37,-18,35,-37,47],DARK)
			_shape([12,32,18,29,29,32,32,39,12,36],_light)
		&"adham":
			_shape([-45,54,-57,27,-51,20,-46,20,-50,6,-36,10,-26,0,-21,3,-4,-4,9,2,20,-2,31,5,38,4,53,17,
				46,29,36,29,24,34,12,29,-5,33,-15,28,-25,46,-34,40],DARK,6.)
			_shape([-53,29,-36,21,-45,16,-27,16,-19,7,-13,13,2,4,16,11,-6,12,-23,21,-31,19,-44,33],_base)
		&"muath":
			_shape([-47,53,-50,26,-40,6,-11,-1,24,4,38,20,41,31,-20,31,-31,50],_shade,5.)
			_shape([-46,28,-35,9,-11,2,7,5,-24,12,-34,27],_light)
			_shape([-51,37,-24,21,22,22,45,30,46,45,10,38,-19,40,-48,55],DARK,5.)
			_shape([-47,38,-25,24,20,25,39,31,15,29,-18,30,-47,49],_base)
			_shape([-30,38,-26,11,-15,-1,-8,-1,-20,16,-21,46],INK)
			_shape([-28,36,-24,15,-17,5,-22,17,-24,40],_light)
		&"osama":
			_shape([-36,48,-53,31,-44,9,-17,-1,4,4,44,-7,35,4,50,0,46,18,26,31,13,32,
				21,21,-15,36,-22,31,-27,49],DARK,5.)
			_shape([-49,29,-41,11,-20,3,-6,9,-29,11,-39,25,-25,20,-31,32],_base)
		&"meshari":
			_shape([-40,64,-56,49,-53,21,-37,4,-27,7,-8,-2,15,0,24,9,39,8,54,24,47,37,33,42,
				18,35,9,42,-7,36,-12,27,-22,43,-32,41],DARK,6.)
			_shape([-52,33,-48,20,-38,9,-26,12,-18,8,-6,3,5,5,-11,10,-21,23,-34,16,-45,37],_base)
			_shape([-5,6,9,4,20,13,34,12,41,22,28,17,17,21,14,13],_shade)
		&"bajunaid":
			_shape([-38,71,-55,48,-47,23,-54,12,-41,17,-43,1,-23,6,1,-3,30,6,45,1,43,14,57,18,
				40,33,16,26,-9,41,-9,32,-28,51,-34,44],DARK,5.)
			_shape([-50,45,-42,23,-43,17,-38,19,-39,7,-21,10,-3,3,13,6,-10,10,-25,21,-29,16],_base)
