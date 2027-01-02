extends Control
## Crisp single-ink markings shared by the lobby, match HUD and scoreboard.

const GLYPHS := {
	&"closing_time": preload("res://ui/icons/closing_time.svg"),
	&"shutter_lift": preload("res://ui/icons/shutter_lift.svg"),
	&"shutter_drop": preload("res://ui/icons/shutter_drop.svg"),
	&"skewer": preload("res://ui/icons/skewer.svg"),
	&"grill": preload("res://ui/icons/grill.svg"),
	&"hot_dash": preload("res://ui/icons/hot_dash.svg"),
	&"ayran": preload("res://ui/icons/ayran.svg"),
	&"skewer_sweep": preload("res://ui/icons/skewer_sweep.svg"),
	&"card_burst": preload("res://ui/icons/card_burst.svg"),
	&"cash_back": preload("res://ui/icons/cash_back.svg"),
	&"side_slide": preload("res://ui/icons/side_slide.svg"),
	&"credit_limit": preload("res://ui/icons/credit_limit.svg"),
	&"declined": preload("res://ui/icons/declined.svg"),
	&"royal_flush": preload("res://ui/icons/royal_flush.svg"),
	&"pouch": preload("res://ui/icons/pouch.svg"),
	&"restock": preload("res://ui/icons/restock.svg"),
	&"pop_off": preload("res://ui/icons/pop_off.svg"),
	&"double_slap": preload("res://ui/icons/double_slap.svg"),
	&"full_tin": preload("res://ui/icons/full_tin.svg"),
	&"cling": preload("res://ui/icons/cling.svg"),
	&"drumstick": preload("res://ui/icons/drumstick.svg"),
	&"rush": preload("res://ui/icons/rush.svg"),
	&"sauce": preload("res://ui/icons/sauce.svg"),
	&"bucket": preload("res://ui/icons/bucket.svg"),
	&"buffet": preload("res://ui/icons/buffet.svg"),
	&"meal": preload("res://ui/icons/meal.svg"),
	&"packet": preload("res://ui/icons/packet.svg"),
	&"phase": preload("res://ui/icons/phase.svg"),
	&"radar": preload("res://ui/icons/radar.svg"),
	&"slap": preload("res://ui/icons/slap.svg"),
	&"blackout": preload("res://ui/icons/blackout.svg"),
	&"signal": preload("res://ui/icons/signal.svg"),
	&"moon": preload("res://ui/icons/moon.svg"),
}

var kind: StringName
var ink: Color


static func add(parent: Node, symbol: StringName, center: Vector2, pixels: float, tint: Color) -> Control:
	var mark := new()
	mark.kind = symbol
	mark.ink = tint
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.position = center - Vector2.ONE * pixels * .5
	mark.size = Vector2.ONE * pixels
	parent.add_child(mark)
	return mark


func _draw() -> void:
	paint(self, kind, size * .5, size.x, ink)


static func paint(c: CanvasItem, symbol: StringName, at: Vector2, width: float, color: Color) -> void:
	if GLYPHS.has(symbol):
		c.draw_texture_rect(GLYPHS[symbol],Rect2(at - Vector2.ONE*width*.5,Vector2.ONE*width),false,color)
		return
	c.draw_set_transform(at, 0., Vector2.ONE * width / 24.)
	match symbol:
		&"akeel":
			# Gold card
			c.draw_rect(Rect2(-11,-7,22,15),color,false,2.1,true)
			c.draw_line(Vector2(-10,-2),Vector2(10,-2),color,2.6,true)
			c.draw_rect(Rect2(-7,2,6,2),color)
			c.draw_circle(Vector2(6,3),1.7,color)
		&"bajunaid":
			c.draw_arc(Vector2(-2,0),8.5,0.,TAU,30,color,3.,true)
			c.draw_arc(Vector2(-2,0),3.7,0.,TAU,22,color,1.4,true)
			c.draw_polyline(PackedVector2Array([Vector2(-2,8.5),Vector2(10,8.5),Vector2(10,4)]),color,2.6,true)
		&"weezly":
			c.draw_polyline(PackedVector2Array([Vector2(-10,5), Vector2(-9,-8), Vector2(-4,-6),
					Vector2(0,-7), Vector2(3,-2), Vector2(10,2), Vector2(10,6), Vector2(-10,6)]),color,2.4,true)
			c.draw_line(Vector2(-8,2), Vector2(9,2),color,1.6,true)
			for i in 2:
				c.draw_line(Vector2(-3+3*i,-1),Vector2(-1+3*i,-4),color,1.8,true)
		&"muath":
			c.draw_rect(Rect2(-10,-6,20,15),color,false,2.3,true)
			c.draw_rect(Rect2(-4,-10,8,4),color,false,2.,true)
			c.draw_line(Vector2(-5,1),Vector2(5,1),color,3.,true)
			c.draw_line(Vector2(0,-3),Vector2(0,6),color,3.,true)
		&"adham":
			c.draw_polyline(PackedVector2Array([Vector2(-8,-6),Vector2(-5,10),Vector2(5,10),
					Vector2(8,-6)]),color,2.5,true)
			c.draw_line(Vector2(-10,-6),Vector2(10,-6),color,2.5,true)
			c.draw_line(Vector2(1,-6),Vector2(5,-11),color,2.5,true)
			c.draw_arc(Vector2(0,1),3.,0.,TAU,18,color,1.7,true)
		&"osama":
			var pivot := Vector2(0,9)
			for i in 7:
				var tip := pivot + Vector2.UP.rotated((i-3)*.34)*18.
				c.draw_line(pivot,tip,color,1.6,true)
			c.draw_arc(pivot,18.,-PI*.5-1.02,-PI*.5+1.02,26,color,2.5,true)
			c.draw_arc(pivot,13.,-PI*.5-1.02,-PI*.5+1.02,26,color,1.7,true)
		&"meshari":
			c.draw_arc(Vector2.ZERO,9.7,0.,TAU,32,color,2.6,true)
			c.draw_circle(Vector2.ZERO,3.,color)
			for i in 3:
				c.draw_line(Vector2.ZERO,Vector2.DOWN.rotated(i*TAU/3.)*9.,color,2.8,true)
		&"abdulaziz":
			c.draw_circle(Vector2(3,-4),6.,color,false,2.4,true)
			c.draw_polyline(PackedVector2Array([Vector2(-3,-3),Vector2(-10,7),
					Vector2(-7,10),Vector2(3,2)]),color,2.3,true)
			c.draw_line(Vector2(0,-9),Vector2(8,-1),color,1.7,true)
		&"sun":
			c.draw_circle(Vector2.ZERO, 5.4, color)
			for i in 8:
				var ray := Vector2.RIGHT.rotated(i * PI / 4.)
				c.draw_line(ray * 7.6, ray * 11.5, color, 2., true)
		&"ready":
			c.draw_polyline(PackedVector2Array([Vector2(-9, 0), Vector2(-3, 6), Vector2(9, -7)]), color, 3.5, true)
		&"lock":
			c.draw_arc(Vector2(0, -3), 5, PI, TAU, 16, color, 2.8, true)
			c.draw_rect(Rect2(-8, -3, 16, 12), color)
		&"host":
			c.draw_colored_polygon(PackedVector2Array([Vector2(-11,-6),Vector2(-4,0),Vector2(0,-9),
				Vector2(4,0),Vector2(11,-6),Vector2(8,6),Vector2(-8,6)]), color)
			c.draw_line(Vector2(-8,9),Vector2(8,9),color,2.,true)
		&"receipts":
			for s: int in [-1, 1]:
				c.draw_line(Vector2(-8*s,9), Vector2(8*s,-8), color, 3., true)
				c.draw_line(Vector2(-9*s,2), Vector2(-2*s,9), color, 2.5, true)
		&"left_on_read":
			c.draw_arc(Vector2.ZERO, 8., 0., TAU, 32, color, 2., true)
			c.draw_circle(Vector2.ZERO, 2., color)
			for i in 4:
				var ray := Vector2.RIGHT.rotated(i * PI * .5)
				c.draw_line(ray * 5., ray * 12., color, 2., true)
		&"hotspot":
			for i in 3:
				c.draw_arc(Vector2(0, 8), 5. + i * 5., -2.4, -.74, 18, color, 2.6, true)
			c.draw_circle(Vector2(0, 8), 1.9, color)
		&"shield":
			c.draw_colored_polygon(PackedVector2Array([Vector2(0,-11),Vector2(9,-7),Vector2(7,4),
				Vector2(0,11),Vector2(-7,4),Vector2(-9,-7)]),color)
		&"time":
			c.draw_arc(Vector2.ZERO, 9.5, 0., TAU, 32, color, 2., true)
			c.draw_polyline(PackedVector2Array([Vector2(0,-6),Vector2.ZERO,Vector2(5,2.4)]),color,2.,true)
		&"cross":
			c.draw_rect(Rect2(-3.2,-10,6.4,20),color)
			c.draw_rect(Rect2(-10,-3.2,20,6.4),color)
		&"keyboard":
			c.draw_rect(Rect2(-11,-7,22,14),color,false,2.,true)
			for i in 5:
				for j in 2:
					c.draw_rect(Rect2(-8.6+i*3.8,-4.2+j*3.45,2.35,2.),color)
			c.draw_rect(Rect2(-5,3.,10,1.8),color)
		&"outage":
			for i in 8:
				var v := Vector2.RIGHT.rotated((i+.5)*PI*.25)
				c.draw_line(v*6.,v*11.,color,2.5,true)
			c.draw_circle(Vector2.ZERO,3.6,color)
		&"blink":
			for i in 3:
				c.draw_line(Vector2(-11.+i*6,7.),Vector2(-4.+i*6,-7.),color,2.+i,true)
			c.draw_circle(Vector2(9.,5.),1.65,color)
		&"beam":
			c.draw_line(Vector2(-11,4),Vector2(10,-5),color,2.9,true)
			for i in 3:
				var v := Vector2(-6.+i*6,2.-i*2.5)
				c.draw_arc(v,4.,-1.85,1.02,12,color,1.5,true)
		&"dash":
			for x in [-4., 5.]:
				c.draw_polyline(PackedVector2Array([Vector2(x-4,-7),Vector2(x+3,0),Vector2(x-4,7)]),color,3.8,true)
		&"skill":
			# Generic signature slot until each character gets final art.
			c.draw_colored_polygon(PackedVector2Array([Vector2(-1,-11),Vector2(9,-11),
				Vector2(2,-2),Vector2(9,-2),Vector2(-5,12),Vector2(-2,2),Vector2(-9,2)]),color)
		&"shove":
			for i in 4:
				c.draw_rect(Rect2(-7 + i * 4.3, -10 + absf(1.3 - i) * 1.6, 3.5, 10.),color)
			c.draw_colored_polygon(PackedVector2Array([Vector2(-11,-2),Vector2(-8,-4),Vector2(-5,0),
				Vector2(9,0),Vector2(6,10),Vector2(-5,10)]),color)
		&"ultimate":
			c.draw_polyline(PackedVector2Array([Vector2(0,-11),Vector2(3,-3),Vector2(10,0),
				Vector2(3,3),Vector2(0,11),Vector2(-3,3),Vector2(-10,0),Vector2(-3,-3),
				Vector2(0,-11)]), color, 1.9, true)
		&"item":
			c.draw_polyline(PackedVector2Array([Vector2(0,-10),Vector2(9,-5),Vector2(9,5),
				Vector2(0,10),Vector2(-9,5),Vector2(-9,-5),Vector2(0,-10)]), color, 1.8, true)
			c.draw_polyline(PackedVector2Array([Vector2(-9,-5),Vector2.ZERO,Vector2(9,-5)]),color,1.7,true)
			c.draw_line(Vector2.ZERO,Vector2(0,9),color,1.7,true)
		&"gun":
			c.draw_colored_polygon(PackedVector2Array([Vector2(-11,-6),Vector2(11,-6),Vector2(10,0),
				Vector2(-2,0),Vector2(-5,8),Vector2(-11,8),Vector2(-8,0),Vector2(-12,0)]),color)
			c.draw_line(Vector2(2,0),Vector2(0,4),color,1.5,true)
			c.draw_line(Vector2(0,4),Vector2(-4,4),color,1.5,true)
		&"party":
			for i in [-1,1]:
				c.draw_circle(Vector2(6 * i,-3),3.,color)
				c.draw_arc(Vector2(6 * i,7),4.2,PI,TAU,12,color,3.,true)
			c.draw_circle(Vector2(0,-6),4.,color)
			c.draw_arc(Vector2(0,7),5.,PI,TAU,16,color,5.,true)
	c.draw_set_transform(Vector2.ZERO)
