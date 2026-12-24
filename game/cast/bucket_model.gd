extends RefCounted
## One cached, vertex-painted mesh per prop. Coordinates in metres, Y is the handle axis.
const RED := Color("#dc3827")
const WINE := Color("#7e2327")
const MILK := Color("#fff1cf")
const GOLD := Color("#ffd47c")
const INK := Color("#3d202d")
static var _models := {}
var _st := SurfaceTool.new()
var _random := RandomNumberGenerator.new()


static func mesh(kind: StringName) -> Mesh:
	if not _models.has(kind):
		_models[kind] = new()._build(kind)
	return _models[kind]


func _build(kind: StringName) -> Mesh:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_random.seed = 1403
	match kind:
		&"bucket": _bucket()
		&"flask": _bottle()
		&"drum", &"spicy", &"medal": _chicken(kind)
		&"spill": _sauce()
	_st.generate_normals()
	_st.index()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .75
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	if kind in [&"spicy", &"spill"]:
		mat.emission_enabled = true
		mat.emission = Color("#ff2b08")
		mat.emission_energy_multiplier = .26
	_st.set_material(mat)
	return _st.commit()


func _vertex(v: Vector3, ink: Color) -> void:
	_st.set_color(ink.srgb_to_linear())
	_st.add_vertex(v)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ink: Color) -> void:
	for point: Vector3 in [a,b,c,a,c,d]:
		_vertex(point,ink)


func _ring(center: Vector3, r: float, i: int, n: int) -> Vector3:
	var angle := i * TAU / n
	return center + Vector3(cos(angle), 0., sin(angle)) * r


func _band(y: float, a: float, height: float, b: float, ink: Color, striped := false) -> void:
	var bottom := Vector3.UP * y
	var top := Vector3.UP * (y + height)
	for i in 48:
		var shade := RED if striped and i % 6 < 3 else ink
		_quad(_ring(bottom,a,i,48),_ring(bottom,a,i+1,48),_ring(top,b,i+1,48),_ring(top,b,i,48),shade)


func _oval(at: Vector3, size: Vector3, ink: Color, sides := 8, crag := false) -> void:
	var prev := PackedVector3Array()
	for j in 8:
		var angle := PI * j / 7.
		var row := PackedVector3Array()
		for i in sides:
			var t := TAU * i / sides
			var noise := _random.randf_range(.90,1.12) if crag and j > 0 and j < 7 else 1.
			row.append(at + size * Vector3(sin(angle)*cos(t), -cos(angle), sin(angle)*sin(t)) * noise)
		if j > 0:
			for i in sides:
				var k := (i+1)%sides
				var tint := ink.lightened(_random.randf_range(-.13,.17)) if crag else ink
				_quad(prev[i],prev[k],row[k],row[i],tint)
		prev = row


func _bucket() -> void:
	_band(-.151,0.,0.,.144,MILK)
	_band(-.151,.144,.014,.146,RED)
	_band(-.137,.146,.242,.194,MILK,true)
	_band(.105,.194,.011,.196,WINE)
	_band(.116,.196,.014,.2,GOLD)
	_band(.13,.2,.016,.202,MILK)
	_band(.146,.202,.005,.187,MILK)
	_band(.151,.187,-.075,.173,Color("#b57846"))
	_band(.076,.173,0.,0.,Color("#6f301d"))
	# Small crisp pieces visible in the gaps between the portions.
	for i in 13:
		_oval(_ring(Vector3.UP*.08,.12,i,13),Vector3(.051,.045,.041),Color("#df7e20"),7,true)
	for s: int in [-1,1]:
		_oval(Vector3(0.,-.004,s*.179),Vector3(.099,.099,.018),WINE,22)
		_oval(Vector3(0.,-.004,s*.184),Vector3(.091,.091,.018),GOLD,22)
		_oval(Vector3(0.,-.004,s*.191),Vector3(.08,.08,.016),RED,22)
		_oval(Vector3(.02,.013,s*.205),Vector3(.038,.04,.009),MILK,14)
		for i in 6:
			_oval(Vector3(-.042+i*.009,-.043+i*.009,s*.208),Vector3(.012,.012,.006),MILK)
		for x in [-.01,.01]:
			_oval(Vector3(-.042+x,-.043-x,s*.205),Vector3(.012,.012,.007),MILK)


func _chicken(kind: StringName) -> void:
	var crust := Color("#dc6b19") if kind != &"spicy" else Color("#dc2c0a")
	var glazed := Color("#f4a533") if kind != &"spicy" else Color("#ff6022")
	_oval(Vector3(0.,-.057,0.),Vector3(.021,.101,.021),MILK)
	for s: int in [-1,1]:
		_oval(Vector3(s*.014,-.144,0.),Vector3(.022,.024,.022),MILK)
	_oval(Vector3(0.,.077,0.),Vector3(.078,.105,.071),crust,12,true)
	_oval(Vector3(.001,.008,0.),Vector3(.055,.068,.048),crust,9,true)
	for i in 37:
		var a := i * 2.39996
		var y := -.94 + i/37.*1.95
		var radial := sqrt(1.-y*y)
		var p := Vector3(cos(a)*.08*radial,.077+.098*y,sin(a)*.073*radial)
		_oval(p,Vector3(.014,.015,.014)*_random.randf_range(.5,1.23),glazed if i%3 else crust.darkened(.21),5,true)


func _bottle() -> void:
	_band(-.136,0.,0.,.041,RED)
	_band(-.136,.041,.01,.054,RED)
	_band(-.126,.054,.19,.054,RED)
	_band(-.09,.055,.097,.055,GOLD)
	_band(.007,.055,.008,.055,WINE)
	_band(.064,.054,.051,.03,RED)
	_band(.115,.03,.021,.032,INK)
	_band(.136,.032,.051,.009,RED)
	_band(.187,.009,0.,0.,INK)


func _sauce() -> void:
	# Nearly flat, scalloped puddle with a thin bright meniscus.
	var prev := Vector3.ZERO
	for i in 33:
		var a := i * TAU / 32.
		var radius := .48 + .041*sin(7.*a) + .018*sin(11.*a)
		var p := Vector3(cos(a),0.,sin(a))*radius
		if i > 0:
			_vertex(Vector3.UP*.012, Color("#fd6012"))
			_vertex(prev, RED)
			_vertex(p, RED)
			_quad(prev,prev*1.055,p*1.055,p,GOLD)
		prev = p
	for i in 7:
		_oval(_ring(Vector3.UP*.01,.344,i,7),Vector3(.046,.012,.022),GOLD)
