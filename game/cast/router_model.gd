extends Node3D
## Shared assembly helpers for animated props and effects.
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
