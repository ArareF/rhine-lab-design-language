class_name VtGlassPane
extends MeshInstance3D
## 带印刷的玻璃片：VtRoundedBoxMesh 加 glass_pane 配方。印的图外部传入（库里不带），wipe 从上往下揭开。原点在片的中心，正面朝 +Z。

@export var recipe: ShaderMaterial
@export var pane_size: Vector3 = Vector3(7.0, 6.5, 0.12)
@export var bevel: float = 0.05
## 印的图
@export var print_image: Texture2D
## 印的图在片上的矩形（UV，左上角、尺寸）
@export var print_rect: Vector4 = Vector4(0.0, 0.0, 1.0, 1.0)
## 揭开的进度
@export_range(0.0, 1.0) var wipe: float = 0.0:
	set(value):
		wipe = value
		if _material != null:
			_material.set_shader_parameter(&"wipe", wipe)

var _material: ShaderMaterial


func _ready() -> void:
	var box := VtRoundedBoxMesh.new()
	box.size = pane_size
	box.radius = bevel
	mesh = box
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material = recipe.duplicate() as ShaderMaterial
	_material.set_shader_parameter(&"pane_size", pane_size)
	_material.set_shader_parameter(&"print_rect", print_rect)
	_material.set_shader_parameter(&"has_print", print_image != null)
	if print_image != null:
		_material.set_shader_parameter(&"print_texture", print_image)
	_material.set_shader_parameter(&"wipe", wipe)
	material_override = _material
