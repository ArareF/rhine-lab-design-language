class_name VtStrokeBandMesh
extends RefCounted
## 把一条闭合折线做成平的带子：路径在 xy 平面（y 向上），法线朝 +z。
## UV.x 是沿路径的比例（0–1，闭合处接回 0），材质可以按它切一段缺口。路径外部给，库里不放图形。


## points 闭合折线（首尾不重复），width 带宽
static func build(points: PackedVector2Array, width: float) -> ArrayMesh:
	var count := points.size()
	var half_width := width * 0.5
	var total := 0.0
	for i in count:
		total += points[i].distance_to(points[(i + 1) % count])
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var running := 0.0
	for i in count + 1:
		var at := points[i % count]
		var after := points[(i + 1) % count]
		var tangent := (after - points[(i - 1 + count) % count]).normalized()
		var side := Vector2(-tangent.y, tangent.x)
		for sign_side: float in [-1.0, 1.0]:
			var corner := at + side * half_width * sign_side
			vertices.append(Vector3(corner.x, corner.y, 0.0))
			normals.append(Vector3.BACK)
			uvs.append(Vector2(running / total, sign_side * 0.5 + 0.5))
		running += at.distance_to(after)
	for i in count:
		var a := i * 2
		indices.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
