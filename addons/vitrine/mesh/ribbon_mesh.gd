class_name VtRibbonMesh
extends RefCounted
## 沿一条路径的带子：路径是一串点（每个点带高度，z 是高度），带子在 xy 平面里朝路径两侧展开，宽度外部传入。和品牌无关。
## 路径先按 Catmull-Rom 插值变平滑。顶点色 r 是 1（xray_shell 的权重）。offset_path 取带子两条边的路径，描边用。

## 每两个控制点之间插几段
const SUBDIVISIONS := 12


## 平滑后的路径
static func smooth_path(points: PackedVector3Array) -> PackedVector3Array:
	var result := PackedVector3Array()
	var count := points.size()
	for i in count - 1:
		var p0 := points[maxi(i - 1, 0)]
		var p1 := points[i]
		var p2 := points[i + 1]
		var p3 := points[mini(i + 2, count - 1)]
		for s in SUBDIVISIONS:
			result.append(p1.cubic_interpolate(p2, p0, p3, float(s) / SUBDIVISIONS))
	result.append(points[count - 1])
	return result


## 带子的网格。path 是平滑后的路径，half_width 是半宽
static func build(path: PackedVector3Array, half_width: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var last := path.size() - 1
	for i in path.size():
		var side := _side(path, i)
		var along := float(i) / maxi(last, 1)
		for sign_value: float in [-1.0, 1.0]:
			vertices.append(path[i] + side * half_width * sign_value)
			normals.append(Vector3.BACK)
			colors.append(Color(1.0, 0.0, 0.0, 1.0))
			uvs.append(Vector2(along, (sign_value + 1.0) * 0.5))
		if i < last:
			var a := i * 2
			indices.append_array([a, a + 2, a + 3, a, a + 3, a + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## 路径往一侧平移 offset 以后的路径（带子的边）
static func offset_path(path: PackedVector3Array, offset: float) -> PackedVector3Array:
	var result := PackedVector3Array()
	for i in path.size():
		result.append(path[i] + _side(path, i) * offset)
	return result


static func _side(path: PackedVector3Array, i: int) -> Vector3:
	var before := path[maxi(i - 1, 0)]
	var after := path[mini(i + 1, path.size() - 1)]
	var tangent := Vector2(after.x - before.x, after.y - before.y).normalized()
	return Vector3(-tangent.y, tangent.x, 0.0)
