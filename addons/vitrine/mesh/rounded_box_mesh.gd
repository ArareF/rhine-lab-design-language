@tool
class_name VtRoundedBoxMesh
extends PrimitiveMesh
## 程序化圆角盒：尺寸、倒角半径、倒角分段都可调；法线解析计算，倒角上没有折痕。
##
## 做法：六个面各铺一张规则网格，网格只在倒角带内加密，中间平面区不加密。
## 网格点 p 先落在尖角盒表面上，再投到圆角盒表面：
##     inner = clamp(p, -(h - r), h - r)    # 内缩盒上离 p 最近的点
##     n     = normalize(p - inner)         # 解析法线
##     p'    = inner + n * r
## 每个面的倒角带只负责 90° 弧的一半（0°–45°），另一半由相邻面负责。
## 三根轴的采样坐标由六个面共用，所以接缝两侧的顶点位置和法线逐位相同。

## 六个面：[朝外法线, u 增大的方向, v 增大的方向]。
## 都满足「v 方向 × u 方向 = 法线」：从面外看 u 向右、v 向下，贴图不镜像，和 BoxMesh 同约定。
const _FACES: Array = [
	[Vector3.BACK, Vector3.RIGHT, Vector3.DOWN], # +Z 正面
	[Vector3.FORWARD, Vector3.LEFT, Vector3.DOWN], # -Z 背面
	[Vector3.RIGHT, Vector3.FORWARD, Vector3.DOWN], # +X
	[Vector3.LEFT, Vector3.BACK, Vector3.DOWN], # -X
	[Vector3.UP, Vector3.RIGHT, Vector3.BACK], # +Y 顶面
	[Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD], # -Y 底面
]
const _QUARTER_PI: float = PI * 0.25
const _MIN_SIZE: float = 0.001
const _MAX_EDGE_SEGMENTS: int = 32
## 半径小于它按 0 处理（直角盒）；平面区半宽小于它按退化成一点处理。
const _EPS: float = 1.0e-5

## 盒子的完整尺寸（不是半尺寸）。
@export var size: Vector3 = Vector3.ONE:
	set(value):
		size = value.max(Vector3(_MIN_SIZE, _MIN_SIZE, _MIN_SIZE))
		request_update()

## 倒角半径。生成时钳到最短边的一半以内；属性本身保留输入值，
## 这样加载时不受属性顺序影响，尺寸缩小再放大后半径也能恢复。
@export_range(0.0, 1.0, 0.001, "or_greater") var radius: float = 0.1:
	set(value):
		radius = maxf(value, 0.0)
		request_update()

## 每条 90° 倒角弧的分段数。相邻两个面各负责一半，奇数会向上取成偶数。
@export_range(2, 32, 2) var edge_segments: int = 16:
	set(value):
		edge_segments = clampi(value, 2, _MAX_EDGE_SEGMENTS)
		request_update()


func _create_mesh_array() -> Array:
	var half: Vector3 = size * 0.5
	var r: float = minf(radius, minf(half.x, minf(half.y, half.z)))
	if r < _EPS:
		r = 0.0
	# 平面区半宽 h - r，太窄时并成一点，避免零面积三角形
	var flat := Vector3()
	for axis in 3:
		var f: float = half[axis] - r
		flat[axis] = f if f > _EPS else 0.0
	var seg_half: int = ceili(edge_segments * 0.5)
	var samples: Array[PackedFloat64Array] = []
	for axis in 3:
		samples.append(_axis_samples(half[axis], flat[axis], r, seg_half))

	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for face: Array in _FACES:
		_append_face(face[0], face[1], face[2], half, flat, r, samples,
				verts, normals, tangents, uvs, indices)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


## 单根轴上的采样坐标：从 -half 升序到 +half，严格关于 0 对称（正半边算好后取负镜像）。
## 倒角带内第 k 个点取 flat + r·tan(45°·k/seg_half)，投到弧上后每段角度相等；
## 平面区不加密，只有 ±flat 两个端点，退化时只留一个 0。
static func _axis_samples(half: float, flat: float, r: float, seg_half: int) -> PackedFloat64Array:
	if r <= 0.0:
		return PackedFloat64Array([-half, half])
	var outer := PackedFloat64Array() # 正半边，由内向外
	if flat > 0.0:
		outer.append(flat)
	for k in range(1, seg_half):
		outer.append(flat + r * tan(_QUARTER_PI * float(k) / float(seg_half)))
	# 最外一点直接取 half：tan(45°) 的浮点值略小于 1，不能用它算，否则两侧面的接缝会差一位
	outer.append(half)
	var out := PackedFloat64Array()
	for k in range(outer.size() - 1, -1, -1):
		out.append(-outer[k])
	if flat <= 0.0:
		out.append(0.0)
	out.append_array(outer)
	return out


## 生成一个面的网格，追加到各数组末尾。
static func _append_face(normal: Vector3, u_dir: Vector3, v_dir: Vector3, half: Vector3,
		flat: Vector3, r: float, samples: Array[PackedFloat64Array],
		verts: PackedVector3Array, normals: PackedVector3Array, tangents: PackedFloat32Array,
		uvs: PackedVector2Array, indices: PackedInt32Array) -> void:
	var n_axis: int = normal.abs().max_axis_index()
	var u_axis: int = u_dir.abs().max_axis_index()
	var v_axis: int = v_dir.abs().max_axis_index()
	var u_samples: PackedFloat64Array = samples[u_axis]
	var v_samples: PackedFloat64Array = samples[v_axis]
	var u_count: int = u_samples.size()
	var v_count: int = v_samples.size()
	var base: int = verts.size()

	for j in v_count:
		for i in u_count:
			# 尖角盒表面上的点：法线轴贴在 ±half 上，u、v 两轴取共用采样坐标
			var p := Vector3()
			p[n_axis] = normal[n_axis] * half[n_axis]
			p[u_axis] = u_dir[u_axis] * u_samples[i]
			p[v_axis] = v_dir[v_axis] * v_samples[j]
			var inner: Vector3 = p.clamp(-flat, flat)
			var offset: Vector3 = p - inner
			# r = 0 时 offset 为零向量，退回面法线（直角盒）
			var n: Vector3 = offset.normalized() if offset.length_squared() > 0.0 else normal
			verts.append(inner + n * r)
			normals.append(n)
			# 切线取 u 方向在切平面上的投影，正好是 dP/du 的方向；w = 1 与 BoxMesh 同约定
			var t: Vector3 = (u_dir - n * n.dot(u_dir)).normalized()
			tangents.append(t.x)
			tangents.append(t.y)
			tangents.append(t.z)
			tangents.append(1.0)
			# UV：按尖角盒的面做平面投影，整面铺满 0–1
			uvs.append(Vector2(
					(u_samples[i] + half[u_axis]) / (2.0 * half[u_axis]),
					(v_samples[j] + half[v_axis]) / (2.0 * half[v_axis])))

	# 对角线从面中心朝四角放射，四个象限互为镜像，倒角高光左右对称
	var u_mid: float = (u_count - 2) * 0.5
	var v_mid: float = (v_count - 2) * 0.5
	for j in v_count - 1:
		for i in u_count - 1:
			var tl: int = base + j * u_count + i
			var tr: int = tl + 1
			var bl: int = tl + u_count
			var br: int = bl + 1
			if (i < u_mid) == (j < v_mid):
				_append_tri(tl, tr, br, verts, normals, indices)
				_append_tri(tl, br, bl, verts, normals, indices)
			else:
				_append_tri(tl, tr, bl, verts, normals, indices)
				_append_tri(tr, br, bl, verts, normals, indices)


## 追加一个三角形。Godot 以顺时针为正面：从外面看 a→b→c 顺时针时，(b - a) × (c - a) 指向里面。
## 拿几何法线和期望朝外的方向（三个顶点解析法线之和）比对，反了就交换 b、c。
static func _append_tri(a: int, b: int, c: int, verts: PackedVector3Array,
		normals: PackedVector3Array, indices: PackedInt32Array) -> void:
	var geometric: Vector3 = (verts[b] - verts[a]).cross(verts[c] - verts[a])
	var outward: Vector3 = normals[a] + normals[b] + normals[c]
	indices.append(a)
	if geometric.dot(outward) > 0.0:
		indices.append(c)
		indices.append(b)
	else:
		indices.append(b)
		indices.append(c)
