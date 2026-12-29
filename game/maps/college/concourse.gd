extends "res://maps/college/kit.gd"
## The ramps run along the long walls. Under both galleries there is a
## level shortcut through the doors to the library and simulation suites.

const DECK_END := 11.5
const RAMP_END := 23.5
const FRONT := 7.4
const JAMB := .18
const LINTEL := .15
const DOOR_HEIGHT := 3.5
const LIFT_FRONT := 26.
const LIFT_DEPTH := 2.8


func build() -> void:
	block(Vector3(0,-.5,0), Vector3(72,1,46), Color("e8ecff"), Finish.PAVING, "Floor")
	_inlay()
	finish("Terrazzo")
	for z: int in SIDES:
		_arcade(z)
		_balcony(z)
		for x: int in SIDES:
			_ramp(x, z)
		finish("NorthGallery" if z < 0 else "SouthGallery")
	for s: int in SIDES:
		_arrivals(s)
		finish("BlueHall" if s < 0 else "OrangeHall")
	_reception()
	_cafe()
	finish("StudentServices")
	_roof()
	_helix()
	finish("Skylight")
	_skyline()
	finish("AlHamra")
	(scenery.get_node("AlHamra") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _inlay() -> void:
	# Waterjet-cut terrazzo with a brass edge. Keep the game-mode ring
	# separate so this also reads as a heartbeat outside King of the Hill.
	var pulse := PackedVector2Array([Vector2(-5.3,0),Vector2(-3.48,0),
			Vector2(-2.73,-.73),Vector2(-2.08,0),Vector2(-1.34,0),Vector2(-.94,.94),
			Vector2(-.21,-2.67),Vector2(.54,2.26),Vector2(1.15,0),Vector2(1.94,0),
			Vector2(2.78,-1.03),Vector2(3.51,0),Vector2(5.3,0)])
	# An offset underprint keeps the pulse legible under the reflected ceiling.
	var shadow := PackedVector2Array()
	for pt in pulse:
		shadow.append(pt + Vector2(.11,.19))
	_trace(shadow,.286,.006,BLUE)
	_trace(pulse,.288,.009,INK)
	_trace(pulse,.197,.012,MINT)
	_trace(pulse,.071,.015,WHITE)
	for s: int in SIDES:
		var p := Vector3(5.3*s,0,0)
		drum(p,.56,.56,.017,INK,24)
		drum(p,.47,.47,.02,SAFFRON,24)
		drum(p,.31,.31,.023,CORAL,24)
		drum(p,.15,.15,.026,WHITE,24)
		for i in 3:
			var at := p + Vector3((1.16+i*.56)*s, .009, 0)
			var point := Vector3(.56*s, 0, 0)
			var tail := Vector3(0,0,.57*s)
			var trail := Vector3(.28*s,0,0)
			var tint: Color = [INK, BLUE, MINT][i]
			for tip: int in SIDES:
				var a := at + tail * tip
				var b := at + point
				if tip == 1:
					quad(a, a+trail, b+trail, b, tint)
				else:
					quad(a, b, b+trail, a+trail, tint)
	for s: int in SIDES:
		for z: int in SIDES:
			# Stop at the front of the lift wall, before the spawn corridor.
			var route := MINT if z > 0 else CORAL
			box(Vector3(14.825*s,.005,3.53*z), Vector3(22.35,.01,.36), INK)
			box(Vector3(14.825*s,.008,3.53*z), Vector3(22.35,.011,.21), route)
			box(Vector3(8.1*s,.006,8.14*z), Vector3(.18,.012,7.85), route)


func _trace(path: PackedVector2Array, radius: float, y: float, color: Color) -> void:
	for outline: PackedVector2Array in Geometry2D.offset_polyline(path, radius, Geometry2D.JOIN_ROUND):
		var indices := Geometry2D.triangulate_polygon(outline)
		var points := PackedVector3Array()
		for p in outline:
			points.append(Vector3(p.x,y,p.y))
		for i in range(0, indices.size(), 3):
			tri(points[indices[i]], points[indices[i+2]], points[indices[i+1]], color, Finish.PAVING)


func _entrance_sign(face: Vector3, s: int, scale: float) -> void:
	var yaw := PI if s > 0 else 0.
	var across := Vector3.RIGHT.rotated(Vector3.UP,yaw)*scale
	box(face,Vector3(5.44*scale,.95*scale,.14),INK)
	box(face+Vector3.UP*.46*scale,Vector3(5.44*scale,.075*scale,.151),MINT if s>0 else SAFFRON)
	var plate := face - Vector3.BACK*.09*s
	sign_at(plate + across*1.24,"المحاكاة" if s>0 else "المكتبة",.49*scale,WHITE,yaw,true,2.07*scale)
	sign_at(plate - across*1.14,"SIMULATION" if s>0 else "LIBRARY",.38*scale,WHITE,yaw,false,2.18*scale)
	box(plate + across*.11,Vector3(.028,.59*scale,.035),BRASS)


func _arcade(s: int) -> void:
	var z := 12. * s
	# Keep the full collision piers. Cut the visible stone back by the trim
	# width so only one surface can be seen inside each opening.
	solid(Vector3(0,2.5,z), Vector3(11,5,.4))
	box(Vector3(0,2.5,z), Vector3(11 - 2*JAMB,5,.4), WHITE)
	for x: int in SIDES:
		solid(Vector3(x * 17.5,2.5,z), Vector3(15,5,.4))
		box(Vector3(x * 17.5,2.5,z), Vector3(15 - 2*JAMB,5,.4), STONE, Finish.STONE)
		solid(Vector3(x * 33.25,2.5,z), Vector3(5.5,5,.4))
		box(Vector3(x * (33.25 + JAMB*.5),2.5,z), Vector3(5.5 - JAMB,5,.4), STONE, Finish.STONE)
		for p: Vector2 in [Vector2(7.75,4.5), Vector2(27.75,5.5)]:
			var at := Vector3(x * p.x,0,z)
			var above := 5. - DOOR_HEIGHT
			var span := p.y + 2*JAMB
			solid(at + Vector3.UP * (5. - above*.5), Vector3(p.y,above,.4))
			box(at + Vector3.UP * (5. - (above-LINTEL)*.5), Vector3(span,above-LINTEL,.4), WHITE)
			box(at + Vector3.UP * (DOOR_HEIGHT + LINTEL*.5), Vector3(span,LINTEL,.57), INK)
			for side: int in SIDES:
				var jamb := at + Vector3(side * (p.y + JAMB)*.5,DOOR_HEIGHT*.5,0)
				box(jamb, Vector3(JAMB,DOOR_HEIGHT,.57), INK)
				box(jamb - Vector3.BACK * .297 * s, Vector3(.055,DOOR_HEIGHT,.024), ICE if s > 0 else LED, Finish.LAMP)
			# Put the inner signs on the gallery fascia, clear of the glass
			# rail, directly above the two routes under the deck.
			if p.x > 20.:
				_entrance_sign(at + Vector3(0,4.16,-.27*s),s,1.)
			else:
				_entrance_sign(Vector3(at.x,4.17,(FRONT-.17)*s),s,.60)
	block(Vector3(0,8.5,z), Vector3(52,7,.4), INDIGO)
	block(Vector3(0,GALLERY-.27,s*9.6), Vector3(DECK_END*2,.54,4.4), STONE, Finish.PAVING)
	var rail := FRONT * s
	box(Vector3(0,4.09,rail), Vector3(23,.48,.20), BLUE if s<0 else TEAL)
	box(Vector3(0,4.,rail-.114*s), Vector3(23,.055,.035), MINT if s>0 else SAFFRON)
	box(Vector3(0,3.89,rail-.116*s), Vector3(22.96,.064,.04), LED, Finish.LAMP)
	for x: int in SIDES:
		for pos: float in [5.12,10.5]:
			var base := Vector3(pos*x,0,s*7.93)
			var column := CylinderShape3D.new()
			column.radius = .48
			column.height = 3.86
			collider(base + Vector3.UP*1.93, column)
			drum(base, .48, .48, 3.85, WHITE, 16, Finish.STONE)
			drum(base,.491,.491,.97,INDIGO,16)
			for y: float in [.87,3.47]:
				drum(base + Vector3.UP*y, .493,.493,.17, INK, 16)
				drum(base + Vector3.UP*(y+.029), .498,.498,.11, MINT if s>0 else SAFFRON, 16)
			drum(base + Vector3.UP*3.64, .49,.66,.25, BLUE, 16)
		# Glass guards stop short of the center so the desk is a drop route.
		_rail(Vector3(7*x,GALLERY,(FRONT+.09)*s), 9., true)
		box(Vector3(7.7*x,3.835,s*9.54), Vector3(3.4,.045,.28), WHITE, Finish.LAMP)
		pool(Vector3(7.65*x,3.34,s*9.55), ICE if s > 0 else LED, 6.2, 2.7)
		var seat := Vector3(7.35*x,0,s*5.83)
		couch(seat, 3.42, [MINT,SAFFRON,CORAL,BLUE][(x+1)+(1 if s>0 else 0)], -s)
		planter(Vector3(5.01*x,0,s*5.54), .62, 1.95)


func _rail(at: Vector3, length: float, playable: bool) -> void:
	if playable:
		solid(at + Vector3.UP * .54, Vector3(length,1.08,.115))
	box(at + Vector3.UP * .069, Vector3(length,.138,.14), SLATE, Finish.TILE)
	box(at + Vector3.UP * 1.05, Vector3(length,.071,.128), BRASS, Finish.TILE)
	var count := ceili(length / 1.84)
	var spacing := length / count
	for i in count + 1:
		var p := at + Vector3.RIGHT * (i * spacing - length * .5)
		box(p + Vector3.UP * .56, Vector3(.046,.92,.068), SLATE, Finish.TILE)
		if i < count:
			var a := p + Vector3(.031,.13,0)
			var b := a + Vector3.RIGHT * (spacing - .062)
			glazing.quad(a,b,b + Vector3.UP * .885,a + Vector3.UP * .885,GLASS)
			box((a+b)*.5 + Vector3.UP * .70, Vector3(spacing-.06,.021,.016), GLASS)


func _balcony(s: int) -> void:
	var yaw := 0. if s < 0 else PI
	var face := 11.74 * s
	# Deep reveals, warm reading lights and a second floor above the play space.
	for i in range(-6,7):
		var x := 3.8 * i
		var bay := Vector3(x,6.43,face)
		box(bay, Vector3(3.73,3.85,.15), INK)
		for side: int in SIDES:
			box(bay + Vector3(side*.89,0,-.091*s), Vector3(1.695,3.45,.061), Color("3459a1"), Finish.WINDOW)
			box(bay + Vector3(side*1.84,0,-.12*s), Vector3(.135,3.82,.32), INK)
			# The slanted reflection planes continue across each window pair.
			var pane := Transform3D(Basis(Vector3.UP,yaw), bay + Vector3(side*.89,0,-.126*s))
			decal(pane,[Vector2(-.845,.46),Vector2(.845,1.31),Vector2(.845,1.72),Vector2(-.845,.87)], AZURE)
			decal(pane,[Vector2(-.845,.22),Vector2(.845,1.07),Vector2(.845,1.16),Vector2(-.845,.31)], GLASS)
		box(bay + Vector3(0,-.57,-.129*s), Vector3(3.5,.2,.017), TEAL)
		box(Vector3(x,10.32,s*11.52), Vector3(3.66,3.04,.36), INDIGO, Finish.WINDOW)
		for j in 5:
			var p := Vector3(x + (j-2)*.693,10.25,s*11.19)
			box(p, Vector3(.105,3.14,.38), BLUE)
			if j == 2 and i % 3:
				box(p + Vector3(.345,.15,.095*s), Vector3(.54,2.86,.055), LED, Finish.LAMP)
	box(Vector3(0,8.48,9.87*s), Vector3(52,.44,4.16), INDIGO)
	box(Vector3(0,8.47,7.78*s), Vector3(52,.15,.085), MINT if s>0 else SAFFRON)
	box(Vector3(0,8.29,7.80*s), Vector3(51.9,.068,.13), LED, Finish.LAMP)
	_rail(Vector3(0,8.7,7.9*s), 51.8, false)
	for x: int in SIDES:
		for t in 5:
			leaves(Vector3((x*14.8)+t-2,8.71,s*8.51), 1.1 + .23 * (t%2))
		# Book nooks give cover from the far balcony without sealing the walkway.
		var bay := Vector3(6.4*x,GALLERY,10.79*s)
		block(bay + Vector3.UP*1.19,Vector3(2.36,2.38,1.68), OAK, Finish.TIMBER)
		var front := bay + Vector3(0,1.19,-.855*s)
		box(front,Vector3(2.08,2.1,.052),INK)
		for i in range(-5,6):
			box(front + Vector3(i*.19,0,-.049*s),Vector3(.114,2.06,.06),OAK,Finish.TIMBER)
		planter(Vector3(4.39*x,GALLERY,10.91*s),.58,.96)
		pool(Vector3(6.7*x,7.69,9.57*s), LED if s < 0 else ICE, 8.,3.)
		for i in 4:
			var under := Vector3((i*5.9 + 2.95)*x,8.24,9.72*s)
			box(under, Vector3(3.9,.08,.13), WHITE, Finish.LAMP)
	# A broad route sign with a projecting icon at each end, readable from the ramp.
	var accent := MINT if s>0 else SAFFRON
	box(Vector3(0,6.36,s*11.39), Vector3(11.18,3.77,.46), INK)
	var center := Transform3D(Basis(Vector3.UP,yaw), Vector3(0,6.36,11.15*s))
	for side: int in SIDES:
		var plate := center.translated_local(Vector3(side*4.34,.28,0))
		decal(plate,[Vector2(-1.62*side,-2.1),Vector2(-.45*side,1.53),
				Vector2(1.16*side,1.53),Vector2(1.16*side,-2.1)], TEAL if s>0 else BLUE)
		symbol(plate.translated_local(Vector3(0,0,.01)).scaled_local(Vector3.ONE*1.12),s>0)
	box(Vector3(0,5.60,11.127*s),Vector3(4.76,.10,.04),accent)
	sign_at(Vector3(0,7.13,s*11.13), "مركز المحاكاة" if s > 0 else "المكتبة الطبية", .91, WHITE, yaw,true,6.27)
	sign_at(Vector3(0,6.27,s*11.13), "SIMULATION CENTER" if s > 0 else "MEDICAL LIBRARY", .54, LED, yaw,false,6.27)


func _ramp(x: int, z: int) -> void:
	var base := Vector3(RAMP_END*x,0,9.6*z)
	var end := Vector3(DECK_END*x,GALLERY,9.6*z)
	var side := (end-base).cross(Vector3.UP).normalized()
	var edge := side * 2.2
	var heel := Vector3(end.x,0,end.z)
	var slope := ConvexPolygonShape3D.new()
	slope.margin = .001
	slope.points = PackedVector3Array([-edge,edge,heel-base-edge,heel-base+edge,end-base-edge,end-base+edge])
	collider(base, slope).add_to_group(&"timber")
	quad(base-edge,base+edge,end+edge,end-edge, OAK,Finish.TIMBER)
	tri(base+edge,heel+edge,end+edge, INDIGO)
	tri(base-edge,end-edge,heel-edge, INDIGO)
	quad(heel-edge,end-edge,end+edge,heel+edge, WALNUT,Finish.TIMBER)
	for s: int in SIDES:
		var offset := (edge - side * .17) * s + Vector3.UP * .018
		beam(base+offset,end+offset,.26,INK,.031)
		beam(base+offset+Vector3.UP*.015,end+offset+Vector3.UP*.015,.102,LED,.025)
	# Shallow nosings read like steps but the entire surface is smooth to movement.
	for i in 26:
		var p := base.lerp(end, (i+.5) / 26.)
		box(p + Vector3.UP*.012,Vector3(.039,.025,3.74), WALNUT)
	var edge_z := z * (FRONT-.018)
	rod(Vector3(base.x,0,edge_z), Vector3(end.x,GALLERY,edge_z),.14,INK)
	for i in range(1,13):
		var p := base.lerp(end, i/13.)
		var stripe := MINT if z>0 else SAFFRON
		var top := Vector3(p.x,p.y-.09,edge_z)
		var foot := Vector3(p.x+.34*x*p.y,.012,edge_z)
		rod(foot,top,.135 if i<8 else .31,stripe if i>8 else BLUE)
	pool(Vector3(17.5*x,6.3,9.57*z), LED, 8.7, 3.65)


func _lifts(s: int, color: Color) -> void:
	# Both cars open into the atrium. The same full-depth shaft provides
	# cover in the spawn hall, where only the wing directory is visible.
	var center := Vector3((LIFT_FRONT + LIFT_DEPTH*.5)*s,2.5,0)
	block(center,Vector3(LIFT_DEPTH,5,13.2), STONE, Finish.STONE)
	var front := LIFT_FRONT*s
	var back := (LIFT_FRONT + LIFT_DEPTH)*s
	var yaw := -s * PI*.5
	for z: int in SIDES:
		var door := Vector3(front,1.46,3.94*z)
		box(door + Vector3(-.03*s,0,0),Vector3(.06,2.92,2.86),INK)
		for d: int in SIDES:
			box(door + Vector3(-.082*s,-.064,.644*d),Vector3(.044,2.792,1.26),Color("b8c7ce"),Finish.TILE)
			box(door + Vector3(-.096*s,-.054,1.359*d),Vector3(.072,2.812,.105),BRASS,Finish.TILE)
		box(door + Vector3(-.096*s,1.402,0),Vector3(.072,.10,2.82),BRASS,Finish.TILE)
		box(door + Vector3(-.116*s,1.325,0),Vector3(.052,.039,2.54),LED,Finish.LAMP)
		box(door + Vector3(-.05*s,1.756,0),Vector3(.10,.38,.78),INK)
		sign_at(door + Vector3(-.12*s,1.756,0),"G",.29,ICE,yaw,false,.59)
		var button := door + Vector3(-.03*s,-.23,-1.802*z)
		box(button,Vector3(.06,.45,.213),SLATE,Finish.TILE)
		box(button + Vector3(-.04*s,0,0),Vector3(.022,.114,.114),ICE,Finish.LAMP)
		box(Vector3(front-.058*s,2.5,6.42*z),Vector3(.116,5,.29),color)
		box(Vector3(front-.13*s,2.5,6.42*z),Vector3(.028,4.92,.054),ICE,Finish.LAMP)
		# Carry the plinth and timber band all the way around the return.
		var edge := Vector3(center.x,0,6.6*z)
		box(edge + Vector3(0,.115,.023*z),Vector3(LIFT_DEPTH,.23,.046),INK)
		box(edge + Vector3(0,1.17,.022*z),Vector3(LIFT_DEPTH,.23,.044),OAK,Finish.TIMBER)
		for i in 5:
			box(Vector3(back+.045*s,2.5,(5.1+.31*i)*z),Vector3(.09,5,.19),OAK,Finish.TIMBER)
	var letter := "A" if s < 0 else "B"
	var arabic := "الجناح الغربي" if s < 0 else "الجناح الشرقي"
	var english := "WEST WING" if s < 0 else "EAST WING"
	box(Vector3(front-.058*s,2.5,0),Vector3(.116,5,3.03),color)
	sign_at(Vector3(front-.14*s,3.08,0),letter,1.82,WHITE,yaw,false,2.5)
	sign_at(Vector3(front-.14*s,1.86,0),arabic,.4,WHITE,yaw,true,2.57)
	sign_at(Vector3(front-.14*s,1.41,0),english,.31,LED,yaw,false,2.57)
	box(Vector3(back+.025*s,.115,0),Vector3(.05,.23,9.96),INK)
	box(Vector3(back+.041*s,2.53,0),Vector3(.08,2.57,9.83),INK)
	box(Vector3(back+.05*s,2.53,0),Vector3(.10,2.31,9.56),color)
	var directory := Transform3D(Basis(Vector3.UP,-yaw),Vector3(back+.11*s,2.53,0))
	for d: int in SIDES:
		# Point to the same wing from opposite spawn halls.
		var clinic := d*s<0
		var pointer := directory.translated_local(Vector3(d*3.49,0,0))
		decal(pointer,[Vector2(-.77*d,-1.15),Vector2(-.22*d,1.15),Vector2(1.29*d,1.15),
				Vector2(1.29*d,-1.15)], INK)
		decal(pointer,[Vector2(.05*d,.61),Vector2(.48*d,.61),Vector2(1.05*d,0),
				Vector2(.48*d,-.61),Vector2(.05*d,-.61),Vector2(.59*d,0)],
				MINT if clinic else SAFFRON,.007)
	sign_at(Vector3(back+.122*s,2.93,0),arabic,.68,WHITE,-yaw,true,6.36)
	sign_at(Vector3(back+.122*s,2.12,0),english,.48,LED,-yaw,false,6.36)


func _arrivals(s: int) -> void:
	var color := BLUE if s < 0 else CORAL
	var yaw := PI * .5 * s
	var outside := 36.2 * s
	block(Vector3(outside,2.6,0),Vector3(.4,5.2,24), WHITE, Finish.STONE)
	block(Vector3(31*s,5.22,0), Vector3(10,.44,24), WHITE)
	_lifts(s,color)
	for z: int in SIDES:
		for dx in 3:
			var under := Vector3((29.51+dx*2.71)*s,4.96,6*z)
			box(under,Vector3(.13,.085,10.3),LED,Finish.LAMP)
		pool(Vector3(30.7*s,4.23,5.6*z),WHITE,9.2,4.6)
		planter(Vector3(34.94*s,0,z*9.7),.8,2.81)
		box(Vector3(35.97*s,2.27,5.6*z),Vector3(.11,4.54,9.57), INDIGO if z<0 else TEAL)
		var icon := Vector3(35.87*s,2.72,5.6*z)
		var badge := Transform3D(Basis(Vector3.UP,-yaw),icon)
		symbol(badge.translated_local(Vector3(-2.74,-.39,0)).scaled_local(Vector3.ONE*1.37), z>0)
		sign_at(icon + badge.basis.x, "المحاكاة" if z > 0 else "المكتبة", .86, WHITE, -yaw,true,5.5)
		sign_at(icon + badge.basis.x - Vector3.UP*1.05, "SIMULATION" if z > 0 else "LIBRARY",.47, LED, -yaw,false,5.5)
		# Side kiosks break the angle from an entrance to the opposite spawn.
		var pod := Vector3(20.61*s,0,z*4.68)
		block(pod + Vector3.UP*1.21,Vector3(2.06,2.42,2.94),color)
		box(pod + Vector3.UP*2.41,Vector3(2.12,.12,2.98),WHITE)
		for side: int in SIDES:
			var panel := pod + Vector3(1.04*side,1.38,0)
			box(panel,Vector3(.073,1.77,2.36),INK)
			sign_at(panel + Vector3(.052*side,.43,0), "02" if z>0 else "01", .65,LED,side*PI*.5,false,2.06)
			sign_at(panel + Vector3(.052*side,-.16,0),"المحاكاة" if z>0 else "المكتبة",.37,WHITE,side*PI*.5,true,2.06)
			sign_at(panel + Vector3(.052*side,-.53,0),"SIMULATION" if z>0 else "LIBRARY",.24,WHITE,side*PI*.5,false,2.06)
		pool(Vector3(20.76*s,5.56,4.71*z),Color("ffd39c") if s>0 else ICE,9.,3.8)
	# The glazed upper wall brings sky into the low entrance and shows the skyline.
	solid(Vector3(26.22*s,8.5,0),Vector3(.32,7,24))
	for j in range(-5,6):
		box(Vector3(26.1*s,8.5,j*2.37),Vector3(.32,7,.095),SLATE,Finish.TILE)
	for y: float in [5.,8.46,11.95]:
		box(Vector3(26.1*s,y,0),Vector3(.34,.16,24),SLATE,Finish.TILE)
	glazing.quad(Vector3(26*s,5,-12),Vector3(26*s,5,12),Vector3(26*s,12,12),Vector3(26*s,12,-12),GLASS)
	# A core of walnut fins cuts the long center sightline on each approach.
	var core := Vector3(14.15*s,0,0)
	block(core+Vector3.UP*2.79,Vector3(3.65,5.58,3.92),INK,Finish.TIMBER)
	for z: int in SIDES:
		# Recessed water walls sit within the existing cover, off the running line.
		var pane := core + Vector3(0,2.91,1.99*z)
		box(pane,Vector3(3.26,4.92,.081),BRASS,Finish.TILE)
		box(pane+Vector3.BACK*.063*z,Vector3(3.09,4.78,.059),TEAL,WATER_WALL)
		box(pane+Vector3(0,2.35,.112*z),Vector3(3.08,.062,.058),ICE,Finish.LAMP)
		box(pane+Vector3(0,-2.52,.077*z),Vector3(3.36,.36,.27),INK,Finish.TILE)
		for k: int in SIDES:
			box(pane+Vector3(k*1.72,0,0),Vector3(.132,5.27,.155), OAK,Finish.TIMBER)
	for x: int in SIDES:
		var face := core+Vector3(x*1.86,2.93,0)
		box(face,Vector3(.14,4.87,3.66),color)
		box(face+Vector3(.081*x,0,0),Vector3(.05,4.64,3.36),INK)
		_corniche(Transform3D(Basis(Vector3.UP,x*PI*.5),face+Vector3(.114*x,0,0)),s)
		sign_at(face+Vector3(.127*x,1.53,0), "جدة",1.11,WHITE,x*PI*.5,true,2.96)
		sign_at(face+Vector3(.127*x,.63,0), "J E D D A H",.39,LED,x*PI*.5,false,2.96)
		for z: int in SIDES:
			box(face+Vector3(.097*x,0,z*1.73),Vector3(.045,4.67,.05),LED,Finish.LAMP)
	box(core+Vector3.UP*5.6,Vector3(3.84,.18,4.08),BRASS,Finish.TILE)
	pool(core+Vector3.UP*6.13,LED,9.,4.36)
	for z: int in SIDES:
		var low := Vector3(8.27*s,0,z*2.27)
		cornice(low,Vector3(2.65,1.04,1.26),.19, INDIGO, Finish.STONE)
		solid(low+Vector3.UP*.55,Vector3(2.72,1.1,1.33))
		cornice(low+Vector3.UP*1.02,Vector3(2.72,.085,1.33),.19,OAK,Finish.TIMBER)
		box(low+Vector3(-s*1.326,.54,0),Vector3(.022,.65,.88),color)
		stool(low + Vector3.RIGHT*1.773*s,color)


func _corniche(plane: Transform3D, s: int) -> void:
	# Two prints of the Jeddah waterfront, sunrise in the east and dusk in the west.
	var sky := CORAL if s>0 else BLUE
	var glow := SAFFRON if s>0 else MINT
	var skyline := PUNCH if s>0 else INDIGO
	var art := plane.translated_local(Vector3(0,-1.,0))
	decal(art, [Vector2(-1.59,-1.19),Vector2(1.59,-1.19),
			Vector2(1.59,1.27),Vector2(-1.59,1.08)], sky)
	disc(art.translated_local(Vector3(.41,.18,0)),.88,glow,.005)
	# Low rooftops and a stepped silhouette in front of the sun.
	var profile := PackedVector2Array([Vector2(-1.59,-.41),Vector2(-1.59,.11),
			Vector2(-1.45,.11),Vector2(-1.45,.54),Vector2(-1.19,.54),
			Vector2(-1.19,.02),Vector2(-1.07,.02),Vector2(-1.07,.22),
			Vector2(-.88,.22),Vector2(-.88,-.17),Vector2(-.43,-.17),
			Vector2(-.43,.12),Vector2(-.29,.12),Vector2(-.29,.35),Vector2(-.11,.35),
			Vector2(-.11,.07),Vector2(.09,.07),Vector2(.09,.18),Vector2(.27,.18),
			Vector2(.27,-.04),Vector2(.69,-.04),Vector2(.69,.1),Vector2(1.12,.1),
			Vector2(1.12,.52),Vector2(1.33,.34),Vector2(1.33,.02),Vector2(1.59,.02),Vector2(1.59,-.41)])
	decal(art,profile,skyline,.011)
	# A minaret, a dome and a distant jet of spray.
	disc(art.translated_local(Vector3(.55,-.23,0)),.37,INK,.018)
	decal(art, [Vector2(.92,-.4),Vector2(.92,.39),Vector2(.88,.48),Vector2(.975,.91),
			Vector2(1.07,.48),Vector2(1.03,.39),Vector2(1.03,-.4)], INK,.021)
	decal(art, [Vector2(.55,.31),Vector2(.58,.121),Vector2(.52,.121)], INK,.021)
	decal(art, [Vector2(-.73,-.38),Vector2(-.72,.4),Vector2(-.84,.82),
			Vector2(-.63,1.13),Vector2(-.42,.71),Vector2(-.58,.43),Vector2(-.61,-.38)], WHITE,.024)
	decal(art, [Vector2(-.7,-.38),Vector2(-.82,.36),Vector2(-.69,.18),
			Vector2(-.67,.87),Vector2(-.54,.22),Vector2(-.49,.31),Vector2(-.63,-.38)], GLASS,.029)
	decal(art,[Vector2(-1.59,-.3),Vector2(1.59,-.3),Vector2(1.59,-1.19),
			Vector2(-1.59,-1.19)], INK,.034)
	# Reflections taper to alternating flecks.
	for i in 5:
		var y := -.31 - i*.18
		var span := 1.28 - i*.134
		var a := -.04 + .15*sin(i*3.92)
		decal(art,[Vector2(a-span,y),Vector2(a+span,y),Vector2(a+span-.32,y-.085),
				Vector2(a-span-.15,y-.085)], MINT if i%2 else AZURE,.041)
		decal(art,[Vector2(a-.26,y),Vector2(a+.79,y),Vector2(a+.58,y-.086),
				Vector2(a-.38,y-.086)], WHITE if i%2 else glow,.045)


func _reception() -> void:
	# Building 3's raised green, yellow and orange squares around a white sign.
	var gradient := [INDIGO,BLUE,TEAL,MINT,SAFFRON,CORAL,PUNCH]
	for i in 25:
		for j in 9:
			var hue: Color = gradient[clampi(floori((i+2-j*.53)/3.66),0,6)]
			var depth := .105 + .041 * ((i*3 + j*j + i*j) % 4)
			var at := Vector3((i-12)*.43,.213 + j*.43,-11.81+depth*.5)
			box(at,Vector3(.425,.424,depth),hue)
	var plaque := Transform3D(Basis.IDENTITY,Vector3(0,2.49,-11.53))
	var shape := PackedVector2Array([Vector2(-4.71,-.88),Vector2(4.08,-.88),
			Vector2(4.71,.88),Vector2(-4.08,.88)])
	decal(plaque.translated(Vector3(.12,-.11,0)), shape, INK)
	decal(plaque,shape,WHITE,.022)
	sign_at(Vector3(0,2.79,-11.435),"كلية فقيه للعلوم الطبية",.71,INK,0.,true,7.22)
	sign_at(Vector3(0,2.18,-11.435),"Fakeeh College for Medical Sciences",.407,INDIGO,0.,false,7.22)
	# A floating stone lip wraps the fluted reception counter.
	var base := Vector3(0,0,-8.17)
	solid(base + Vector3.UP*.565,Vector3(6.42,1.13,1.47))
	cornice(base,Vector3(6.2,.19,1.31),.35,INK)
	cornice(base+Vector3.UP*.16,Vector3(6.37,.86,1.41),.39,BLUE)
	for side: int in SIDES:
		for i in 3:
			box(base+Vector3((2.02+.29*i)*side,.56,.717),Vector3(.21,.72,.034),
					MINT if i==0 else AZURE,Finish.PAINT,Basis(Vector3.BACK,-.32))
	cornice(base+Vector3.UP*.94,Vector3(6.43,.055,1.49),.39,LED,Finish.LAMP)
	cornice(base+Vector3.UP*.99,Vector3(6.49,.14,1.54),.39,WHITE,Finish.STONE)
	box(base+Vector3(0,.56,.782),Vector3(3.67,.53,.066),INK)
	sign_at(base+Vector3(.89,.555,.827),"الاستعلامات",.27,WHITE,0.,true,1.5)
	sign_at(base+Vector3(-.87,.559,.827),"INFORMATION",.22,WHITE,0.,false,1.5)
	for s: int in SIDES:
		workstation(base+Vector3(2.34*s,1.13,0),true)
		planter(Vector3(4.34*s,0,-10.53),.55,2.12)
		pool(Vector3(2.55*s,3.58,-9.99), Color("ffe0b2"),5.4,3.8)
		box(Vector3(2.55*s,3.83,-10.1),Vector3(4.87,.067,.18),LED,Finish.LAMP)


func _cafe() -> void:
	var base := Vector3(0,0,8.25)
	block(base+Vector3.UP*.57,Vector3(6.8,1.14,1.36),INDIGO)
	for s: int in SIDES:
		for i in 4:
			box(base+Vector3((2.78-i*.37)*s,.52,-.69),Vector3(.28,.80,.021),
					SAFFRON if i==3 else CORAL,Finish.PAINT,Basis(Vector3.BACK,.34))
	box(base+Vector3.UP*1.13,Vector3(6.9,.11,1.46), OAK,Finish.TIMBER)
	box(base+Vector3(0,.97,-.69),Vector3(6.8,.075,.035),LED,Finish.LAMP)
	for i in range(-14,15):
		box(Vector3(i*.36,1.91,11.71), Vector3(.32,3.81,.19), WALNUT,Finish.TIMBER)
	box(Vector3(0,2.37,11.53),Vector3(4.74,2.64,.19),INK)
	sign_at(Vector3(0,2.59,11.41),"مقهى الكلية",.74,LED,PI,true,3.83)
	sign_at(Vector3(0,1.83,11.41),"CAMPUS CAFÉ",.43,WHITE,PI,false,3.83)
	for s: int in SIDES:
		stool(base + Vector3(.64*s,0,-1.14),SAFFRON)
		stool(base + Vector3(1.93*s,0,-1.14),CORAL)
		planter(Vector3(4.47*s,0,10.41),.63,1.92)
		for i in 3:
			var p := Vector3((i*.61+2.3)*s,3.03+i*.16,8.48)
			rod(p,Vector3(p.x,3.85,p.z),.024,INK)
			drum(p-Vector3.UP*.21,.255,.114,.29, BRASS,12,Finish.TILE)
			drum(p-Vector3.UP*.252,.22,.22,.045, LED,12,Finish.LAMP)
		pool(Vector3(2.21*s,2.71,8.98), Color("ffb65c"),6.38,4.95)
		var shelf := Vector3(3.61*s,1.68,11.37)
		for i in 3:
			var at := shelf+Vector3.UP*i*.47
			box(at, Vector3(2.13,.085,.55),OAK,Finish.TIMBER)
			for j in 7:
				drum(at+Vector3((j-3)*.263,.045,-.07), .082,.105,.21,WHITE if (i+j)%2 else SAFFRON,8)
	# Coffee machine and cups.
	var brewer := base + Vector3(2.22,1.51,0)
	block(brewer,Vector3(1.26,.65,.72),SLATE,Finish.TILE)
	box(brewer+Vector3(0,.13,-.38),Vector3(1.19,.26,.095), INK)
	for i in 5:
		box(brewer+Vector3((i-2)*.197,.13,-.44),Vector3(.074,.065,.025),LED,Finish.LAMP)
		var cup := base + Vector3(-2.87 + i * .253,1.185,-.06)
		drum(cup,.077,.103,.23,WHITE,10)
		drum(cup + Vector3.UP*.219,.11,.108,.038,INK,10)


func _roof() -> void:
	# The frame casts real shadows. A single transparent canopy keeps the sun
	# and moon visible, with a continuous physical ceiling above both galleries.
	solid(Vector3(0,14.97,0),Vector3(52,.26,24))
	for s: int in SIDES:
		box(Vector3(0,12.03,10.24*s),Vector3(52.4,.34,3.93),WHITE)
		box(Vector3(0,11.89,8.26*s),Vector3(52.4,.13,.17),LED,Finish.LAMP)
	for i in range(-7,8):
		var x := i * 3.7
		for j in range(-4,4):
			var a := Vector3(x,14.67-.16*j*j,2.1*j)
			var b := Vector3(x,14.67-.16*(j+1)*(j+1),2.1*(j+1))
			rod(a,b,.21 if i%2==0 else .098, WHITE)
			if i < 7:
				glazing.quad(a,b,b+Vector3.RIGHT*3.7,a+Vector3.RIGHT*3.7,GLASS)
		if i%2 == 0:
			for side: int in SIDES:
				rod(Vector3(x,11.93,8.43*side),Vector3(x,14.03,4.2*side),.12,BRASS,Finish.TILE)
				rod(Vector3(x,12.98,6.3*side),Vector3(x,13.23,6.3*side),.075,WHITE)
	for i in range(-4,5):
		box(Vector3(0,14.67-.16*i*i,2.1*i),Vector3(52,.14,.121),SLATE,Finish.TILE)


func _helix() -> void:
	# Raised above the camera and objective marker. Two opposite strands
	# share the same rung endpoints, suspended from the central roof truss.
	for i in 3:
		var r := 2.55 + i*.68
		var y := 7.12 + i*1.54
		hoop(Vector3.UP*y, r,.13,BRASS, Finish.TILE,64)
		hoop(Vector3.UP*(y-.073),r,.076,LED,Finish.LAMP,64)
		for j in 3:
			var theta := TAU*j/3. + i*.36
			var p := Vector3(cos(theta)*r,y,sin(theta)*r)
			rod(p,Vector3(p.x,14.67-.16*pow(p.z/2.1,2),p.z),.018,SLATE)
	for i in 72:
		var t := i / 72.
		var p := Vector3.UP * (5.42 + t*8.92)
		var delta := Vector3.UP * (8.92/72.)
		var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*t*1.69)*1.24
		var b := a.rotated(Vector3.UP,TAU*1.69/72.)
		rod(p+a,p+delta+b,.246, MINT,Finish.BULB)
		rod(p-a,p+delta-b,.246, CORAL,Finish.BULB)
		if i%3 == 0:
			rod(p-a,p+a,.067,WHITE,Finish.BULB)
			for s: int in SIDES:
				drum(p+a*s-Vector3.UP*.108,.128,.128,.216, BRASS,10,Finish.TILE)
	hoop(Vector3.UP*5.38,1.29,.095,LED,Finish.LAMP)
	hoop(Vector3.UP*14.31,1.31,.1,BRASS,Finish.TILE)
	pool(Vector3.UP*5.91, Color("8ee7ff"), 10.5,5.2)
	for s: int in SIDES:
		pool(Vector3(7.5*s,5.85,0),Color("ffd098"),10.8,4.4)


func _skyline() -> void:
	# A separate, non-colliding district seen only through the curtain walls.
	var rng := RandomNumberGenerator.new()
	rng.seed = 214
	for s: int in SIDES:
		box(Vector3(0,-4.4,42*s),Vector3(156,.2,40),STONE)
		for i in range(-8,9):
			var height := rng.randf_range(9.,33.)
			var base := Vector3(i*8.8,-4, s*rng.randf_range(42.,64.))
			var tint: Color = [STONE,Color("ccb198"),Color("80a6bd"),WHITE][rng.randi_range(0,3)]
			box(base+Vector3.UP*(height*.5),Vector3(8.6,height,9.),tint)
			box(base+Vector3.UP*(height+.82),Vector3(4.3,1.64,5.3),tint.darkened(.18))
			for j in range(1,int(height / 2.42)):
				for k in 4:
					var p := base + Vector3((k-1.5)*2., j*2.42,-4.52*s)
					var pane := LED if rng.randf() < .23 else Color("436784")
					box(p, Vector3(1.27,1.22,.066),pane, Finish.WINDOW)
		for i in range(-4,5):
			var p := Vector3(i*8.45,-3.8,s*rng.randf_range(29.,37.))
			var h := rng.randf_range(8.,13.)
			drum(p,.32,.19,h,WALNUT,8,Finish.TIMBER)
			for j in 13:
				var d := Vector3.RIGHT.rotated(Vector3.UP,j*2.399)
				var a := p + Vector3.UP*h
				var b := a + d*1.83 + Vector3.UP*(.3 + j%4*.46)
				var c := a+d*(2.6+j%3*.45) - Vector3.UP*(1.5-j%3*.65)
				var w := d.cross(Vector3.UP)*.58
				var green := Color("288066") if j%2 else Color("799740")
				for face: int in SIDES:
					tri(a,b+w*face,b-w*face,green,Finish.FROND)
					tri(b-w*face,b+w*face,c,green,Finish.FROND)
