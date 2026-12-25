extends RefCounted
## Static low-poly scenery. Batch by district instead of allocating a node for
## every stone, shutter or pennant. Faces are specified counterclockwise here.

enum Finish { PAINT, STONE, PAVING, TIMBER, STUCCO, TILE, CLOTH, GULL, FROND, LAMP, WINDOW, BULB }

var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var finishes := PackedVector2Array()


func bake(parent: Node3D, title: String, material: Material) -> void:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_TEX_UV] = finishes
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	var piece := MeshInstance3D.new()
	piece.name = title
	piece.mesh = mesh
	piece.material_override = material
	parent.add_child(piece)
	vertices.clear()
	normals.clear()
	colors.clear()
	finishes.clear()


func tri(a: Vector3, b: Vector3, c: Vector3, color: Color, finish := Finish.PAINT) -> void:
	var n := (b - a).cross(c - a).normalized()
	for v: Vector3 in [a, c, b]:
		vertices.append(v)
		normals.append(n)
		colors.append(color)
		finishes.append(Vector2(finish, 0))


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, finish := Finish.PAINT) -> void:
	tri(a, b, c, color, finish)
	tri(a, c, d, color, finish)


func box(center: Vector3, size: Vector3, color: Color, finish := Finish.PAINT, basis := Basis.IDENTITY) -> void:
	var u := basis.x * size.x * 0.5
	var v := basis.y * size.y * 0.5
	var w := basis.z * size.z * 0.5
	for sign_x in [-1.0, 1.0]:
		var x: Vector3 = u * sign_x
		var y: Vector3 = v * sign_x
		var z: Vector3 = w * sign_x
		quad(center + z - x - v, center + z + x - v, center + z + x + v, center + z - x + v, color, finish)
		quad(center + x + z - v, center + x - z - v, center + x - z + v, center + x + z + v, color, finish)
		quad(center + y - u + z, center + y + u + z, center + y + u - z, center + y - u - z, color, finish)


func beam(a: Vector3, b: Vector3, width: float, color: Color, height := 0.0) -> void:
	var axis := (b - a).normalized()
	var across := axis.cross(Vector3.UP)
	if across.length_squared() < 0.0001:
		across = Vector3.RIGHT
	across = across.normalized()
	box((a + b) * 0.5, Vector3(width, height if height > 0 else width, a.distance_to(b)),
		color, Finish.PAINT, Basis(across, axis.cross(across), axis))


func drum(base: Vector3, radius: float, top: float, height: float, color: Color, sides := 12, finish := Finish.PAINT) -> void:
	var peak := base + Vector3.UP * height
	for i in sides:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / sides)
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / sides)
		quad(base + a * radius, base + b * radius, peak + b * top, peak + a * top, color, finish)
		tri(peak, peak + a * top, peak + b * top, color, finish)
		tri(base, base + b * radius, base + a * radius, color, finish)


func band(center: Vector3, inner: float, outer: float, color: Color, sides := 48) -> void:
	for i in sides:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / sides)
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / sides)
		quad(center + a * inner, center + a * outer, center + b * outer, center + b * inner, color)


## Round the footprint of dressed stone and plaster, with a narrow bevel
## catching the light around the upper lip. The center is the bottom face.
func cornice(at: Vector3, size: Vector3, radius: float, color: Color, finish := Finish.PAINT) -> void:
	var r := minf(radius, minf(size.x, size.z) * .49)
	var bevel := minf(minf(size.y * .2, r * .45), .045)
	var rim := Vector3.UP * (size.y - bevel)
	var cap := at + Vector3.UP * size.y
	var points := PackedVector3Array()
	var lip := PackedVector3Array()
	for corner in 4:
		var center := at + Vector3((size.x * .5 - r) * (1 if corner in [0, 3] else -1),
			0, (size.z * .5 - r) * (-1 if corner < 2 else 1))
		for j in 4:
			var normal := Vector3.RIGHT.rotated(Vector3.UP, (corner + j / 3.0) * PI * .5)
			points.append(center + normal * r)
			lip.append(center + normal * (r - bevel) + Vector3.UP * size.y)
	for i in points.size():
		var a := points[i - 1]
		var b := points[i]
		quad(a, b, b + rim, a + rim, color, finish)
		quad(a + rim, b + rim, lip[i], lip[i - 1], color, finish)
		tri(cap, lip[i - 1], lip[i], color, finish)
		tri(at, b, a, color, finish)
