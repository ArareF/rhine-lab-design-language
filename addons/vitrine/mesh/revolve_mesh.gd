class_name VtRevolveMesh
extends RefCounted
## 把一条轮廓绕 +Z 轴转出来的网格：环、轮胎、法兰、一段弧，低分段就是多边形。和品牌无关，轮廓外部传入。
## 轮廓每个点 (半径, 高度)，z 是高度。角度从 +X 转向 +Y，from_deg 到 to_deg；不到一整圈时两头开口（要封口自己把轮廓闭合、加 cap）。
## 顶点色 r 是这个轮廓点的权重（xray_shell 当密度用），UV.x 是沿弧的比例，UV.y 是沿轮廓的比例。法线沿轮廓是平滑的，想要硬边就把同一个点写两遍。

## 整圈的容差（度）
const FULL_TURN_EPSILON := 0.01


## 转出网格。closed 表示轮廓首尾相连；weights 空时权重都是 1；cap 表示弧的两头封上（闭合的截面用）
static func build(profile: PackedVector2Array, from_deg: float, to_deg: float, segments: int, closed: bool = false, weights: PackedFloat32Array = PackedFloat32Array(), cap: bool = false) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var ring_count := profile.size()
	if ring_count < 2 or segments < 1:
		push_error("轮廓至少两个点、至少一段")
		return mesh
	var profile_normals := _profile_normals(profile, closed)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var arc_rad := deg_to_rad(to_deg - from_deg)
	for s in segments + 1:
		var u := float(s) / segments
		var angle := deg_to_rad(from_deg) + arc_rad * u
		var radial := Vector2(cos(angle), sin(angle))
		for p in ring_count:
			var point := profile[p]
			vertices.append(Vector3(radial.x * point.x, radial.y * point.x, point.y))
			var normal_2d := profile_normals[p]
			normals.append(Vector3(radial.x * normal_2d.x, radial.y * normal_2d.x, normal_2d.y))
			var weight: float = weights[p] if p < weights.size() else 1.0
			colors.append(Color(weight, 0.0, 0.0, 1.0))
			uvs.append(Vector2(u, float(p) / maxi(ring_count - 1, 1)))
	var last_edge := ring_count if closed else ring_count - 1
	for s in segments:
		var this_ring := s * ring_count
		var next_ring := (s + 1) * ring_count
		for p in last_edge:
			var q := (p + 1) % ring_count
			indices.append_array([this_ring + p, next_ring + p, next_ring + q, this_ring + p, next_ring + q, this_ring + q])
	if cap and absf(to_deg - from_deg) < 360.0 - FULL_TURN_EPSILON:
		_add_caps(profile, from_deg, to_deg, weights, vertices, normals, colors, uvs, indices)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## 矩形截面：内外半径、上下高度，闭合的四个点，每个角写两遍，棱是硬的
static func rectangle_profile(inner_radius: float, outer_radius: float, low: float, high: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(inner_radius, low), Vector2(outer_radius, low),
		Vector2(outer_radius, low), Vector2(outer_radius, high),
		Vector2(outer_radius, high), Vector2(inner_radius, high),
		Vector2(inner_radius, high), Vector2(inner_radius, low),
	])


## 轮廓每个点的法线（沿轮廓平滑）。同一个位置写两遍的点，法线各跟自己那一段走，棱是硬的
static func _profile_normals(profile: PackedVector2Array, closed: bool) -> PackedVector2Array:
	var count := profile.size()
	var normals := PackedVector2Array()
	normals.resize(count)
	for i in count:
		var before := profile[(i - 1 + count) % count] if closed or i > 0 else profile[i]
		var after := profile[(i + 1) % count] if closed or i < count - 1 else profile[i]
		if before.is_equal_approx(profile[i]):
			before = profile[i] - (after - profile[i])
		if after.is_equal_approx(profile[i]):
			after = profile[i] + (profile[i] - before)
		var tangent := (after - before).normalized()
		normals[i] = Vector2(tangent.y, -tangent.x)
	return normals


## 弧的两头封口：截面按扇形三角化（截面要是凸的，矩形够用）
static func _add_caps(profile: PackedVector2Array, from_deg: float, to_deg: float, weights: PackedFloat32Array, vertices: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, uvs: PackedVector2Array, indices: PackedInt32Array) -> void:
	for end_deg: float in [from_deg, to_deg]:
		var angle := deg_to_rad(end_deg)
		var radial := Vector2(cos(angle), sin(angle))
		var side := Vector3(-radial.y, radial.x, 0.0) * (-1.0 if end_deg == from_deg else 1.0)
		var first := vertices.size()
		for p in profile.size():
			vertices.append(Vector3(radial.x * profile[p].x, radial.y * profile[p].x, profile[p].y))
			normals.append(side)
			colors.append(Color(weights[p] if p < weights.size() else 1.0, 0.0, 0.0, 1.0))
			uvs.append(Vector2(0.0 if end_deg == from_deg else 1.0, 0.0))
		for p in range(1, profile.size() - 1):
			indices.append_array([first, first + p, first + p + 1])
