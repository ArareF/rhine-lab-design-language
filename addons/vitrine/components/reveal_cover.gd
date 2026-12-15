class_name VtRevealCover
extends MeshInstance3D
## 磨砂↔清晰的盖板：一块圆角盒加 reveal_cover 配方（着色器 glass_cover）。磨砂表示加密，清晰表示已解密；clarity 从 0 到 1 自上而下羽化揭开。
## 原点在盒子中心，正面朝 +Z。盒子里面、后面的东西要是不透明材质才透得出来（玻璃读的是屏幕纹理）；贴在盖板前面的标签、墨迹不会被磨砂糊掉。
##
## 为什么要这个组件，不直接把配方挂到 VtRoundedBoxMesh 上：
##   着色器把顶点色当面标记读（r 刻线、g 窄深槽、b 左右端面）。没有顶点色的网格读到的是白，等于整块都被标成刻线、深槽和端面，透不出东西。
##     这里给网格补上顶点色：大面全黑（没有刻线、深槽），左右端面按法线标上 b。
##   揭开的范围是网格局部 y 的区间（reveal_bottom、reveal_top），跟盒子的高度走，这里按 cover_size 设。
## 磨砂抽样的噪声逐帧换：视口开 TAA 才干净，不开时贴着盖板的地方有一层织纹。

@export var recipe: ShaderMaterial
## 盒子的完整尺寸：宽、高、厚
@export var cover_size: Vector3 = Vector3(5.0, 3.333, 0.25)
@export var bevel: float = 0.04
## 揭开的进度：0 全磨砂，1 全清晰
@export_range(0.0, 1.0) var clarity: float = 0.0:
	set(value):
		clarity = value
		set_instance_shader_parameter(&"clarity", clarity)

## 法线的 x 分量从多少到多少算成左右端面
const SIDE_FACE_NORMAL := Vector2(0.5, 0.9)

var _material: ShaderMaterial


func _ready() -> void:
	var box := VtRoundedBoxMesh.new()
	box.size = cover_size
	box.radius = bevel
	var arrays := box.get_mesh_arrays()
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var marks := PackedColorArray()
	marks.resize(normals.size())
	for i in normals.size():
		marks[i] = Color(0.0, 0.0, smoothstep(SIDE_FACE_NORMAL.x, SIDE_FACE_NORMAL.y, absf(normals[i].x)), 1.0)
	arrays[Mesh.ARRAY_COLOR] = marks
	var marked := ArrayMesh.new()
	marked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = marked
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material = recipe.duplicate() as ShaderMaterial
	_material.set_shader_parameter(&"reveal_bottom", -cover_size.y * 0.5)
	_material.set_shader_parameter(&"reveal_top", cover_size.y * 0.5)
	material_override = _material
	set_instance_shader_parameter(&"clarity", clarity)
