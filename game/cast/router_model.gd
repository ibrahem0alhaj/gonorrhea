extends Node3D
## Local assembly tools. The keyboard, visor and router share a 45-degree bevel.
const ONYX := Color("#191829")
const CARBON := Color("#302e42")
const PLATE := Color("#49495e")
const STEEL := Color("#818198")
const AQUA := Color("#60fff0")
const TEAL := Color("#048789")
const PEARL := Color("#f7e8d4")
const SUN := Color("#ffb21c")
const RED := Color("#ff5341")
var _coats := {}
var _bevels := {}


func group(parent: Node3D, at := Vector3.ZERO) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = at
	return pivot


func mounted(socket: Node3D, at := Vector3.ZERO) -> Node3D:
	var pivot := group(socket, at)
	pivot.set_meta(&"duel_look", true)
	return pivot


func coat(ink: Color, glow := false) -> StandardMaterial3D:
	var id := ink.to_html() + str(glow)
	if not _coats.has(id):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = ink
		mat.roughness = .66
		mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		if ink.a < 1.:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.cull_mode = BaseMaterial3D.CULL_BACK
			mat.roughness = .14
		if glow:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.emission_enabled = true
			mat.emission = ink
			mat.emission_energy_multiplier = .53
		_coats[id] = mat
	return _coats[id]


func piece(parent: Node3D, geom: Mesh, at: Vector3, ink: Color, glow := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = geom
	node.material_override = coat(ink, glow)
	if glow or ink.a < 1.:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position = at
	return node


func panel(parent: Node3D, at: Vector3, size: Vector3, ink: Color, corner := .006, glow := false) -> MeshInstance3D:
	return piece(parent, bevel(size, corner), at, ink, glow)


func bevel(size: Vector3, corner: float) -> Mesh:
	var id := Vector4(size.x, size.y, size.z, corner)
	if _bevels.has(id):
		return _bevels[id]
	var x := size.x * .5
	var y := size.y * .5
	var z := size.z * .5
	var b := minf(corner, minf(x,y) * .94)
	var r := minf(.003, minf(z*.42,b*.45))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := PackedVector3Array()
	for k in 4:
		var dz: float = [-z,-z+r,z-r,z][k]
		var pad := r if k == 0 or k == 3 else 0.
		var pts := PackedVector3Array([
			Vector3(-x+b,y-pad,dz),Vector3(x-b,y-pad,dz),
			Vector3(x-pad,y-b,dz),Vector3(x-pad,-y+b,dz),
			Vector3(x-b,-y+pad,dz),Vector3(-x+b,-y+pad,dz),
			Vector3(-x+pad,-y+b,dz),Vector3(-x+pad,y-b,dz)])
		for j in 8:
			var u := (j+1)%8
			if k > 0:
				for p in [prev[j],prev[u],pts[u],prev[j],pts[u],pts[j]]:
					st.add_vertex(p)
			if k == 0 or k == 3:
				st.add_vertex(Vector3(0.,0.,dz))
				st.add_vertex(pts[j if k==3 else u])
				st.add_vertex(pts[u if k==3 else j])
		prev = pts
	st.generate_normals()
	var result := st.commit()
	_bevels[id] = result
	return result


func strip(parent: Node3D, start: Vector3, end: Vector3, width: float, ink: Color, glow := false) -> MeshInstance3D:
	var v := end - start
	var mesh := panel(parent, (start + end)*.5, Vector3(width,v.length()+width*.44,width), ink, width*.26, glow)
	mesh.quaternion = Quaternion(Vector3.UP, v.normalized())
	return mesh


func visor(head: Node3D) -> void:
	var root := mounted(head, Vector3(0.,-.19,-.154))
	root.name = "Visor"
	panel(root,Vector3(0.,.017,0.),Vector3(.047,.014,.015),TEAL)
	for s: int in [-1,1]:
		var eye := group(root, Vector3(.078*s,0.,.005))
		eye.rotation.y = -.21*s
		panel(eye,Vector3.ZERO,Vector3(.139,.066,.005),Color("#07848b39"),.015)
		var a := [Vector2(-.069,.024),Vector2(-.058,.036),Vector2(.058,.036),Vector2(.071,.023),
				Vector2(.07,-.022),Vector2(.058,-.034),Vector2(-.054,-.032),Vector2(-.068,-.017)]
		for i in a.size():
			var p: Vector2 = a[i]
			var q: Vector2 = a[(i+1)%a.size()]
			strip(eye, Vector3(p.x,p.y,0.), Vector3(q.x,q.y,0.), .007, TEAL if i in [4,5,6] else CARBON)
		strip(eye,Vector3(-.054,.029,-.004),Vector3(.052,.029,-.004),.0025,AQUA,true)
		strip(eye,Vector3(.031*s,.026,-.004),Vector3(.013*s,-.022,-.004),.005,Color("#b1fff948"))
		panel(root, Vector3(.153*s,.012,.073),Vector3(.021,.03,.123),CARBON,.007)
		panel(root, Vector3(.164*s,.012,.063),Vector3(.004,.01,.053),AQUA,.002,true)


func backpack(back: Node3D) -> Node3D:
	var root := mounted(back, Vector3(0.,-.102,.063))
	root.name = "SpiderRouter"
	panel(root,Vector3(0.,0.,-.014),Vector3(.342,.383,.126),ONYX,.071)
	panel(root,Vector3(0.,0.,.041),Vector3(.379,.342,.067),PLATE,.081)
	panel(root,Vector3(0.,0.,.075),Vector3(.358,.331,.034),ONYX,.078)
	var chassis := ShaderMaterial.new()
	chassis.shader = preload("res://cast/carbon.gdshader")
	chassis.set_shader_parameter(&"panels", preload("res://cast/ibrahim_materials.png"))
	var cover := panel(root,Vector3(0.,0.,.095),Vector3(.303,.284,.029),CARBON,.088)
	cover.material_override = chassis
	for s: int in [-1,1]:
		for t: int in [-1,1]:
			var brace := group(root,Vector3(.074*s,.13*t,.117))
			brace.rotation.z = -.54*s*t
			panel(brace,Vector3.ZERO,Vector3(.047,.057,.008),ONYX,.006)
			for i in 4:
				panel(brace,Vector3(.009*s,(i-1.5)*.012,.006),Vector3(.026,.005,.006),STEEL,.002)
			var anchor := Vector3(.155*s,.069*t,.115)
			panel(root,anchor,Vector3(.02,.02,.009),STEEL,.008)
			panel(root,anchor+Vector3(0.,0.,.006),Vector3(.012,.004,.005),ONYX,.001).rotation.z = .54*s*t
		for x in 7:
			panel(root,Vector3((x-3.)*.015,s*.144,.102),Vector3(.009,.032,.014),ONYX,.001)
		panel(root,Vector3(0.,s*.161,.097),Vector3(.093,.009,.021),PLATE,.003)
		for x in 3:
			panel(root,Vector3((x-1.)*.022,s*.161,.11),Vector3(.011,.005,.006),AQUA if x!=2 else SUN,.002,true)
	for s: int in [-1,1]:
		for t: int in [-1,1]:
			var rib := panel(root,Vector3(s*.105,t*.094,.104),Vector3(.056,.16,.034),PLATE,.017)
			rib.rotation.z = -.85*s*t
			var light := panel(root,Vector3(s*.105,t*.094,.123),Vector3(.008,.119,.006),RED,.002,true)
			light.rotation.z = rib.rotation.z
		for i in 6:
			panel(root,Vector3(.154*s,.048-i*.019,.104),Vector3(.05,.009,.016),ONYX,.004).rotation.z = -.24*s
	var core := panel(root,Vector3(0,0,.123),Vector3(.157,.157,.033),TEAL,.028)
	core.rotation.z = PI*.25
	core = panel(root,Vector3(0,0,.136),Vector3(.148,.148,.029),ONYX,.028)
	core.rotation.z = PI*.25
	for s: int in [-1,1]:
		for i in 4:
			var arm := group(root, Vector3(s*(.09 if i in [0,3] else .159),[.157,.083,-.048,-.138][i],.06))
			arm.name = "Spine%d_%d" % [s,i]
			var length: float = [.226,.195,.148,.152][i]
			panel(arm,Vector3.ZERO,Vector3(.055,.05,.063),STEEL,.016)
			panel(arm,Vector3(0.,length*.51,0.),Vector3(.039,length,.04),ONYX,.011)
			panel(arm,Vector3(.012*s,length*.58,.0),Vector3(.015,length*.67,.032),CARBON,.006).rotation.z = -.087*s
			panel(arm,Vector3(-.006*s,length*.61,.019),Vector3(.023,length*.71,.009),PLATE,.007)
			panel(arm,Vector3(-.009*s,length*.70,.025),Vector3(.006,length*.44,.004),RED,.002,true)
			for j in 3:
				panel(arm,Vector3(.012*s,.036+.011*j,.022),Vector3(.02,.004,.006),STEEL,.001)
			panel(arm,Vector3(0.,length,.001),Vector3(.035,.015,.036),AQUA,.005,true)
	return root
