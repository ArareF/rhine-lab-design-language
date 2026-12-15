@tool
class_name VtLabelStrip
extends Node3D
## 标签条：实验室标签语言里的反白条和描边条（docs/DESIGN.md「实验室标签语言」）。
## 一块有厚度的实心底板，或一圈细描边，加一段文字。尺寸用世界单位，原点在条的中心，正面朝 +Z。
##
## 底板和文字都受光，和场景里的其他实物一起被布光、调色。
## 文字用 Label3D，按 alpha 裁剪画在不透明通道里，所以背后、旁边的 L2 玻璃（折射、磨砂）能看到它。
## 用法：实例化 label_strip.tscn，改导出属性。

enum Style {
	FILL, ## 实心底板
	OUTLINE, ## 细描边，中间透空
}

## 墨色：DESIGN.md 的墨色方块 #29312F
const INK := Color(0.161, 0.192, 0.184)
## Label3D 的字号固定取这个值，再用 pixel_size 换算到世界单位；字号越大字形贴图越清楚
const FONT_SIZE: int = 128
## 文字浮在正面之上的距离，避免和底板深度冲突
const TEXT_LIFT: float = 0.002
## 底板、描边的粗糙度
const PLATE_ROUGHNESS: float = 0.6

## 文字，可以用换行分成多行
@export_multiline var text: String = "LABEL":
	set(value):
		text = value
		_rebuild_if_ready()
## 条的宽高（世界单位）
@export var size: Vector2 = Vector2(2.0, 0.3):
	set(value):
		size = value.max(Vector2.ZERO)
		_rebuild_if_ready()
## 填充或描边
@export var style: Style = Style.FILL:
	set(value):
		style = value
		_rebuild_if_ready()
## 底板（填充）或描边线的颜色
@export var color: Color = INK:
	set(value):
		color = value
		_rebuild_if_ready()
@export var text_color: Color = Color.WHITE:
	set(value):
		text_color = value
		_rebuild_if_ready()
## 字的 em 尺寸（世界单位）。大写字母高约为它的 0.7
@export var text_size: float = 0.16:
	set(value):
		text_size = maxf(value, 0.001)
		_rebuild_if_ready()
## 多行时额外的行距（世界单位），负值让行更紧
@export var line_spacing: float = 0.0:
	set(value):
		line_spacing = value
		_rebuild_if_ready()
@export var alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER:
	set(value):
		alignment = value
		_rebuild_if_ready()
## 左对齐、右对齐时文字离条边的距离（世界单位）
@export var padding: float = 0.1:
	set(value):
		padding = value
		_rebuild_if_ready()
## 描边线宽（世界单位），只用于描边样式
@export var outline_width: float = 0.015:
	set(value):
		outline_width = maxf(value, 0.0)
		_rebuild_if_ready()
## 底板厚度（世界单位），只用于填充样式
@export var thickness: float = 0.02:
	set(value):
		thickness = maxf(value, 0.0)
		_rebuild_if_ready()
## 字体；留空用 Godot 默认字体
@export var font: Font:
	set(value):
		font = value
		_rebuild_if_ready()

@onready var _plate: MeshInstance3D = $Plate
@onready var _text: Label3D = $Text


func _ready() -> void:
	_rebuild()


func _rebuild_if_ready() -> void:
	if is_node_ready():
		_rebuild()


func _rebuild() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = PLATE_ROUGHNESS
	var front_z := 0.0
	if style == Style.FILL:
		var box := BoxMesh.new()
		box.size = Vector3(size.x, size.y, thickness)
		_plate.mesh = box
		front_z = thickness * 0.5
	else:
		_plate.mesh = _outline_mesh()
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_plate.material_override = material
	_plate.visible = size.x > 0.0 and size.y > 0.0

	var pixel_size := text_size / FONT_SIZE
	_text.text = text
	_text.font = font
	_text.font_size = FONT_SIZE
	_text.pixel_size = pixel_size
	_text.line_spacing = line_spacing / pixel_size
	_text.modulate = text_color
	_text.outline_size = 0
	_text.shaded = true
	_text.horizontal_alignment = alignment
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	_text.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	var text_x := 0.0
	match alignment:
		HORIZONTAL_ALIGNMENT_LEFT:
			text_x = -size.x * 0.5 + padding
		HORIZONTAL_ALIGNMENT_RIGHT:
			text_x = size.x * 0.5 - padding
	_text.position = Vector3(text_x, 0.0, front_z + TEXT_LIFT)


## 描边：四条边各一个朝 +Z 的四边形
func _outline_mesh() -> ArrayMesh:
	var half := size * 0.5
	var w := minf(outline_width, minf(half.x, half.y))
	var inner_half_height := half.y - w
	var edges: Array[Rect2] = [
		Rect2(-half.x, inner_half_height, size.x, w), # 上
		Rect2(-half.x, -half.y, size.x, w), # 下
		Rect2(-half.x, -inner_half_height, w, inner_half_height * 2.0), # 左
		Rect2(half.x - w, -inner_half_height, w, inner_half_height * 2.0), # 右
	]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.BACK)
	for edge in edges:
		var bottom_left := Vector3(edge.position.x, edge.position.y, 0.0)
		var bottom_right := Vector3(edge.end.x, edge.position.y, 0.0)
		var top_right := Vector3(edge.end.x, edge.end.y, 0.0)
		var top_left := Vector3(edge.position.x, edge.end.y, 0.0)
		# Godot 的正面是顺时针绕序（从正面看）
		for vertex: Vector3 in [bottom_left, top_left, top_right, bottom_left, top_right, bottom_right]:
			surface.add_vertex(vertex)
	return surface.commit()
