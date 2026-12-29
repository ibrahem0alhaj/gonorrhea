extends "res://maps/college/kit.gd"
## Both wings have a zigzag route around full-height partitions and low
## props. The library's outer aisle and the simulation bays play differently.


func build() -> void:
	for s: int in SIDES:
		var wing := "ClinicalSkills" if s > 0 else "Library"
		_shell(s)
		bake(scenery, wing + "Shell", paint)
		for x: int in SIDES:
			_bays(x,s)
			bake(scenery, wing + ("West" if x < 0 else "East"), paint)
		if s < 0:
			_library()
		else:
			_simulation()
		finish(wing)


func _shell(s: int) -> void:
	var tint := TEAL if s > 0 else WALNUT
	block(Vector3(0,5.21,17.65*s),Vector3(72,.42,10.9), WHITE)
	block(Vector3(0,.47,s*23.15),Vector3(72,.94,.3), STONE, Finish.STONE)
	solid(Vector3(0,2.97,s*23.15),Vector3(72,4.06,.3))
	glazing.quad(Vector3(-36,.94,23*s), Vector3(36,.94,23*s), Vector3(36,5,23*s), Vector3(-36,5,23*s),GLASS)
	for i in range(-12,13):
		box(Vector3(i*3,3.,23*s),Vector3(.112,4.24,.29), INK, Finish.TILE)
	for y: float in [.94,3.93,4.95]:
		box(Vector3(0,y,23*s),Vector3(72,.12,.27), SLATE, Finish.TILE)
	for i in range(-6,7):
		var x := i*5.5
		for z: float in [14.65,20.64]:
			box(Vector3(x,4.96,z*s),Vector3(4.52,.12,.38), INK)
			box(Vector3(x,4.89,z*s),Vector3(4.37,.035,.28), WHITE if s>0 else LED, Finish.LAMP)
		if i%2 == 0:
			pool(Vector3(x,4.27,17.4*s), Color("c3ecff") if s > 0 else Color("ffd393"),9.8,5.6)
		box(Vector3(x,4.9,17.42*s),Vector3(5.51,.23,.2), tint, Finish.TIMBER)
	for x: int in SIDES:
		block(Vector3(36.2*x,2.5,s*17.6), Vector3(.4,5,10.8), tint)
		var panel := Vector3(35.92*x,2.62,s*17.6)
		sign_at(panel + Vector3.UP*.44,"مختبر المهارات" if s>0 else "قاعة الدراسة",.92,WHITE,-PI*.5*x,true,8.15)
		sign_at(panel - Vector3.UP*.77,"SKILLS LAB" if s>0 else "STUDY HALL",.61, LED,-PI*.5*x,false,8.15)
		for i in range(-4,5):
			box(Vector3(35.94*x,4.47,s*17.6+i),Vector3(.16,.12,.83), WHITE if i%3 else BRASS)
		planter(Vector3(34.81*x,0,21.5*s),.74,2.46)
	# A narrow stripe connects the two openings on the atrium wall.
	for x: int in SIDES:
		box(Vector3(17.75*x,.007,s*13.12),Vector3(20.5,.014,.114),tint)
		for dx: float in [7.55,27.95]:
			box(Vector3(dx*x,.007,s*12.37),Vector3(.105,.014,1.61),tint)


func _bays(x: int, s: int) -> void:
	var tint := MINT if s > 0 else SAFFRON
	# The staggered dividers stop fire down the length of the building.
	for pos: Vector2 in [Vector2(23.4,14.85),Vector2(13.9,20.38),Vector2(4.1,14.72)]:
		var p := Vector3(x*pos.x,0,s*pos.y)
		var depth := 5.3 if pos.x>20 else 5.24 if pos.x>10 else 5.04
		block(p + Vector3.UP*2.5, Vector3(.52,5,depth),WHITE,Finish.STONE)
		box(p+Vector3.UP*.66,Vector3(.55,1.32,depth+.02),INDIGO if s<0 else TEAL)
		box(p+Vector3.UP*1.17,Vector3(.56,.3,depth+.03),INK)
		box(p+Vector3.UP*1.19,Vector3(.57,.155,depth+.04),tint)
		box(p+Vector3.UP*.11,Vector3(.555,.22,depth+.03),INK)
		for side: int in SIDES:
			var art := Transform3D(Basis(Vector3.UP,side*PI*.5),p+Vector3(.269*side,3.13,0))
			_wing_print(art,s>0,depth*.5-.05)
		var front := p + Vector3.BACK * depth * .5 * (-s if pos.x==13.9 else s)
		box(front + Vector3.UP*2.5, Vector3(.64,5,.12),INK)
		box(front + Vector3.UP*2.5, Vector3(.52,5,.14),tint)
		box(front + Vector3.UP*2.67, Vector3(.144,4.22,.155), LED if s<0 else ICE, Finish.LAMP)
		var yaw := PI if (s>0) == (pos.x==13.9) else 0.
		var plate := p+Vector3(0,3.94,0)
		var dir := Vector3.BACK.rotated(Vector3.UP,yaw)
		var tag := plate + dir*(depth*.5+.115)
		box(tag,Vector3(1.62,.71,.14), INK)
		sign_at(tag+dir*.081, "SIM" if s>0 else "LIB",.39,WHITE,yaw,false,1.33)
	# Privacy screen at the outer window breaks up the long window lane.
	if s > 0:
		_curtain(Vector3(18.53*x,0,20.83))
		# Leave a walkable aisle between the headboard and the counter, and
		# another between the bed rail and the outside of the divider.
		_bed(Vector3(21.05*x,0,16.98), BLUE)
		_bed(Vector3(6.03*x,0,14.65), TEAL)
		_bed(Vector3(29.8*x,0,20.04), BLUE)
		_vitals(Vector3(23.14*x,2.31,13.72),-x)
		_vitals(Vector3(4.36*x,2.31,13.69),x)
	else:
		_stack(Vector3(21.58*x,0,-14.8),3.2)
		_stack(Vector3(6.01*x,0,-14.84),3.03)
		_stack(Vector3(26.36*x,0,-20.24),3.62)


func _wing_print(plane: Transform3D, clinical: bool, edge: float) -> void:
	# Extend the atrium's wayfinding icons to the cover nearest each doorway.
	var accent := MINT if clinical else SAFFRON
	decal(plane, [Vector2(-edge,-1.8),Vector2(-edge,.55),Vector2(edge,1.77),
			Vector2(edge,-.4)], INK)
	decal(plane, [Vector2(-edge,-1.55),Vector2(-edge,.55),Vector2(edge,1.77),
			Vector2(edge,-.15)], TEAL if clinical else BLUE,.007)
	for s: int in SIDES:
		var canvas := plane.rotated_local(Vector3.BACK,0. if s>0 else PI)
		decal(canvas, [Vector2(.68,.53),Vector2(edge,1.39),Vector2(edge,1.12),
				Vector2(.9,.32)], accent,.013)
		decal(canvas, [Vector2(.61,.28),Vector2(edge,.87),Vector2(edge,.72),
				Vector2(.9,.16)], ICE if clinical else WHITE,.014)
	symbol(plane.translated_local(Vector3(0,.04,.02)).scaled_local(Vector3.ONE*1.24),clinical)


func _library() -> void:
	# Alternating low study islands and tall bookcases, with a cut through the middle.
	_stack(Vector3(0,0,-20.14),4.52)
	for s: int in SIDES:
		_study(Vector3(s*29.18,0,-18.19))
		_study(Vector3(s*17.99,0,-19.53))
		couch(Vector3(s*10.09,0,-21.94),4.1,CORAL,1)
		planter(Vector3(7.15*s,0,-21.94),.61,2.07)
		_study(Vector3(s*1.65,0,-14.16))
		for i in 7:
			box(Vector3(s*(14.43+i*.57),4.78,-17.43),Vector3(.17,.42,10.61), OAK,Finish.TIMBER)
		box(Vector3(s*18.43,2.29,-12.27),Vector3(7.12,3.93,.17), INK,Finish.TIMBER)
		box(Vector3(s*18.43,2.29,-12.36),Vector3(6.83,3.66,.02), INDIGO)
		box(Vector3(s*18.43,.67,-12.38),Vector3(6.82,.4,.03),SAFFRON)
		sign_at(Vector3(s*18.43,2.91,-12.38),"قاعة المطالعة",.92,WHITE,PI,true,6.19)
		sign_at(Vector3(s*18.43,1.76,-12.38),"READING ROOM",.53,LED,PI,false,6.19)


func _stack(at: Vector3, length: float) -> void:
	var palette := [INDIGO, TEAL, WHITE, CORAL, BLUE, SAFFRON, MINT, PUNCH]
	block(at+Vector3.UP*1.32,Vector3(.79,2.64,length), INK,Finish.TIMBER)
	box(at+Vector3.UP*2.637,Vector3(.97,.095,length+.15),INK)
	for i in 6:
		var y := i*.413+.13
		box(at + Vector3.UP*y,Vector3(.91,.077,length+.052),INK,Finish.TIMBER)
		for j in int((length-.17)/.144):
			var h := .244 + .023*((i*7+j*3)%5)
			var book := at+Vector3(0,y+.038+h*.5,.16+j*.144-length*.5)
			var color: Color = palette[(j*j + i + j*3 + j%3) % palette.size()]
			box(book,Vector3(.854,h,.132),color)
			if j%3 == 0:
				box(book+Vector3.UP*h*.29, Vector3(.862,.024,.113),BRASS)
	for s: int in SIDES:
		box(at+Vector3(0,1.32,s*length*.5), Vector3(.93,2.64,.08), INK,Finish.TIMBER)
		box(at+Vector3(0,1.32,s*(length*.5+.04)), Vector3(.82,2.52,.019), SAFFRON)
		box(at+Vector3(0,2.07,s*(length*.5+.053)), Vector3(.7,.58,.044), INK)
		sign_at(at+Vector3(0,2.07,s*(length*.5+.081)), "%02d" % int(absf(at.x)+1),.38,WHITE,PI if s<0 else 0.,false,.54)


func _study(base: Vector3) -> void:
	# Two drawer units leave knee room on the reader's side.
	block(base + Vector3.UP*.83,Vector3(2.89,.10,1.42),WHITE)
	block(base + Vector3(0,.445,.537),Vector3(1.71,.67,.104),OAK,Finish.TIMBER)
	workstation(base + Vector3.UP*.88)
	for s: int in SIDES:
		var unit := base + Vector3(1.115*s,.39,0)
		block(unit,Vector3(.52,.78,1.29),OAK,Finish.TIMBER)
		for row in 3:
			var drawer := unit + Vector3(0,.235*(row-1),-.653)
			box(drawer,Vector3(.474,.211,.024),WALNUT,Finish.TIMBER)
			box(drawer + Vector3(0,.051,-.024),Vector3(.173,.023,.03),BRASS,Finish.TILE)
		drum(base+Vector3(s*.96,.88,.233),.111,.118,.22,CORAL,10)
		rod(base+Vector3(s*.96,1.04,.233),base+Vector3(s*1.02,1.27,.26),.028,INK)
		var book := base + Vector3(1.03*s,.913,-.237)
		box(book,Vector3(.465,.066,.346),TEAL)
		box(book - Vector3.BACK*.009,Vector3(.451,.039,.337),WHITE)
	var p := base + Vector3.UP*3.11
	rod(p,base+Vector3.UP*5,.042, INK)
	drum(p,.49,.21,.265, TEAL,16)
	drum(p-Vector3.UP*.035,.445,.445,.045,LED,16,Finish.LAMP)


func _simulation() -> void:
	_curtain(Vector3(0,0,20.76))
	for s: int in SIDES:
		# Keep worktops clear of the training beds.
		var counter := Vector3(s*16.59,0,12.99)
		block(counter+Vector3.UP*.54,Vector3(9.42,1.08,1.47),TEAL)
		box(counter+Vector3.UP*1.08,Vector3(9.54,.08,1.56),WHITE)
		stool(counter + Vector3.BACK*1.195,TEAL)
		for i in range(-4,5):
			var door := counter + Vector3(i*1.025,.54,.747)
			box(door, Vector3(.993,.865,.051),WHITE)
			box(door + Vector3(0,.27,.047),Vector3(.32,.044,.067),SLATE)
			box(door + Vector3(0,2.61,-1.43),Vector3(.994,1.19,.58), INK)
			box(door + Vector3(0,2.58,-1.13), Vector3(.811,.89,.042), GLASS,Finish.WINDOW)
		for side: int in SIDES:
			var tray := counter + Vector3(2.31*side,1.12,-.18)
			cornice(tray,Vector3(.79,.05,.48),.06,SLATE,Finish.TILE)
			cornice(tray+Vector3(-.13,.05,0),Vector3(.39,.17,.32),.04,WHITE)
			box(tray+Vector3(-.13,.153,.161),Vector3(.38,.04,.005),TEAL)
			var bottle := tray+Vector3(.21,.05,0)
			drum(bottle,.104,.09,.26,GLASS,12)
			drum(bottle+Vector3.UP*.26,.091,.046,.04,WHITE,12)
			drum(bottle+Vector3.UP*.30,.038,.038,.082,SLATE,10)
			box(bottle+Vector3(.044,.39,0),Vector3(.18,.035,.075),WHITE)
		_bed(Vector3(s*10.28,0,20.04),TEAL)
		_curtain(Vector3(s*26.58,0,16.36))
		planter(Vector3(s*12.47,0,21.8),.64,1.72)
	# The two returns leave 7.68 m of wall. Align both lines to the counter
	# with room for an oblique approach from either side of the lab.
	sign_at(Vector3(0,2.96,12.25),"مركز المهارات السريرية",.63,TEAL,0.,true,5.76)
	sign_at(Vector3(0,2.21,12.25),"CLINICAL SKILLS CENTER",.44,INK,0.,false,5.18)
	block(Vector3(0,.52,13.23),Vector3(5.51,1.04,1.84), TEAL)
	box(Vector3(0,1.06,13.23), Vector3(5.62,.14,1.89), WHITE)
	for s: int in SIDES:
		stool(Vector3(1.42*s,0,14.568),BLUE)


func _curtain(at: Vector3) -> void:
	solid(at+Vector3.UP*1.21, Vector3(.32,2.42,3.82))
	box(at+Vector3.UP*2.48,Vector3(.15,.12,3.95),SLATE)
	for s: int in SIDES:
		var p := at + Vector3.BACK*s*1.89
		rod(p,p+Vector3.UP*2.52,.068,SLATE)
		box(p+Vector3.UP*.047,Vector3(.56,.094,.141),INK)
	for i in 20:
		var strip := at + Vector3(.063 if i%2 else -.063,1.25,(i-9.5)*.185)
		box(strip,Vector3(.18,2.36,.201),TEAL if i%2 else MINT,Finish.CLOTH)
		box(strip+Vector3.UP*.79,Vector3(.19,.34,.202),INDIGO)
		box(strip+Vector3.UP*.8,Vector3(.198,.132,.202),WHITE)


func _vitals(wall: Vector3, facing: int) -> void:
	# Shallow wall mounts above head height leave the walking lane clear.
	var yaw := facing * PI * .5
	var out := Vector3.RIGHT * facing
	var across := Vector3.FORWARD * facing
	box(wall+out*.04,Vector3(.09,.34,.51),SLATE)
	box(wall+out*.125,Vector3(.125,.63,.93),WHITE)
	box(wall+out*.19,Vector3(.027,.51,.83),Color("081f29"))
	var face := wall+out*.212
	var trace := [0.,.0,.039,0.,0.,-.04,.114,-.08,0.,0.,.03,.0,.0]
	for row in 2:
		var color := Color("78ffac") if row == 0 else ICE
		var line := face+Vector3.UP*(.11-row*.22)
		sign_at(line+across*.262,"78" if row == 0 else "98",.167,color,yaw,false,.23)
		var previous := line-across*.37
		for j in range(1,trace.size()):
			var y: float = trace[j] if row == 0 else .042*sin(j * PI / 3.)
			var point := line+across*(j*.04-.37)+Vector3.UP*y
			rod(previous,point,.014,color,Finish.LAMP)
			previous = point


func _bed(at: Vector3, tint: Color) -> void:
	ContactShadow.attach(scenery,at,true)
	for z: int in SIDES:
		box(at+Vector3(0,.24,.95*z),Vector3(1.11,.14,.2),SLATE,Finish.TILE)
		for x: int in SIDES:
			drum(at+Vector3(.46*x,0,.95*z),.121,.121,.21, INK,10)
	box(at+Vector3.UP*.41,Vector3(.61,.59,1.78),SLATE,Finish.TILE)
	box(at+Vector3.UP*.66,Vector3(1.44,.15,2.85),INK)
	cornice(at + Vector3.UP*.72,Vector3(1.39,.23,2.73),.16,WHITE)
	cornice(at + Vector3(0,.935,-.91),Vector3(1.09,.19,.58),.17,Color("cde3ee"))
	cornice(at + Vector3(0,.932,.47),Vector3(1.4,.071,1.64),.08,tint,Finish.CLOTH)
	solid(at+Vector3.UP*.5, Vector3(1.45,1.,2.86))
	for s: int in SIDES:
		var rail := at+Vector3(.666*s,1.01,.29)
		box(rail,Vector3(.09,.31,1.74),WHITE)
		box(rail+Vector3.UP*.151,Vector3(.094,.092,1.73),MINT)
	var head := at + Vector3(0,.72,-1.37)
	cornice(head,Vector3(1.41,.39,.13),.059,WHITE)
	for side: int in SIDES:
		cornice(head+Vector3(.47*side,.36,0),Vector3(.46,.18,.13),.059,WHITE)
	cornice(head+Vector3(0,.507,0),Vector3(1.39,.084,.13),.055,MINT)
	var pole := at+Vector3(-.6,.88,-1.25)
	box(pole,Vector3(.13,.11,.17),SLATE)
	pole.y += .24
	rod(pole-Vector3.UP*.24,pole+Vector3.UP*1.2,.038,SLATE)
	rod(pole+Vector3.UP*1.2,pole+Vector3(.26,1.2,0),.033,SLATE)
	rod(pole+Vector3(.21,1.2,0),pole+Vector3(.21,1.15,0),.022,SLATE)
	box(pole+Vector3(.21,.99,0),Vector3(.17,.35,.08),GLASS)
	box(pole+Vector3(.21,1.02,.048),Vector3(.13,.11,.022),WHITE)
	var lamp := at + Vector3.UP*3.25
	rod(lamp,at+Vector3.UP*5,.07,SLATE)
	drum(lamp,.53,.27,.24,WHITE,12)
	drum(lamp-Vector3.UP*.04,.48,.48,.05,ICE,12,Finish.LAMP)
