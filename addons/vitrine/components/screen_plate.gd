class_name VtScreenPlate
extends MeshInstance3D
## 全屏底板：把一张 2D 视口（平面层）铺满屏幕、放在所有 3D 物体后面，经过同一条后期。3D 物体要挡住平面层、或者半透明透出平面层时用。
## 默认给 tone_bypass 的镜头用（颜色是显示值）。走调色管线的镜头开 scene_referred，颜色先换算成场景值，经 film_finish 还原。warp、zoom_blur 给转场用。

const PLATE_SHADER := preload("res://addons/vitrine/shaders/screen_plate.gdshader")
## 全屏画在裁剪空间里，不做视锥剔除
const CULL_MARGIN := 16384.0

## 铺上去的 2D 视口
@export var source: SubViewport
## 镜头走调色管线（没有开 tone_bypass）时打开
@export var scene_referred: bool = false
## 枕形畸变
@export var warp: float = 0.0:
	set(value):
		warp = value
		_push(&"warp", warp)
## 径向模糊
@export var zoom_blur: float = 0.0:
	set(value):
		zoom_blur = value
		_push(&"zoom_blur", zoom_blur)

var _recipe: ShaderMaterial = null


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	mesh = quad
	extra_cull_margin = CULL_MARGIN
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_recipe = ShaderMaterial.new()
	_recipe.shader = PLATE_SHADER
	material_override = _recipe
	if source == null:
		push_error("全屏底板没有接 2D 视口：%s" % get_path())
		return
	_recipe.set_shader_parameter(&"plate_texture", source.get_texture())
	_recipe.set_shader_parameter(&"scene_referred", scene_referred)
	_push(&"warp", warp)
	_push(&"zoom_blur", zoom_blur)


func _push(parameter: StringName, value: Variant) -> void:
	if _recipe != null:
		_recipe.set_shader_parameter(parameter, value)
