class_name VtPrintSheet
extends MeshInstance3D
## 3D 平面上的一张 2D 版面：自带一张 2D 视口，元件加到 canvas 上，用像素坐标摆，透视和遮挡交给 3D。原点在面的中心，正面朝 +Z，单位是世界单位。
## FLOAT：透明、不受灯（标签条、小字）。BOARD：不透明、受灯（后面的板子，玻璃能折射到它）。

enum Mode {
	FLOAT,
	BOARD,
}

const FLOAT_SHADER := preload("res://addons/vitrine/shaders/print_sheet.gdshader")
const BOARD_SHADER := preload("res://addons/vitrine/shaders/print_board.gdshader")

@export var mode: Mode = Mode.FLOAT
## 面的尺寸（世界单位）
@export var sheet_size: Vector2 = Vector2(10.0, 10.0)
## 1 个世界单位多少像素
@export var pixels_per_unit: float = 130.0
## BOARD 的底色（反照率）
@export var base_color: Color = Color.WHITE
## 透明通道里的先后：数大的后画
@export var priority: int = 0

## 视口要不要每帧画。藏起来的版面关掉，省显存带宽
var live: bool = true:
	set(value):
		if value == live:
			return
		live = value
		if _viewport != null:
			_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if live else SubViewport.UPDATE_DISABLED

## 2D 元件加到这里，尺寸是视口像素
var canvas: Control
var _viewport: SubViewport
var _recipe: ShaderMaterial


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = sheet_size
	mesh = quad
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_viewport = SubViewport.new()
	_viewport.disable_3d = true
	_viewport.transparent_bg = mode == Mode.FLOAT
	_viewport.size = Vector2i(sheet_size * pixels_per_unit)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if live else SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	canvas = Control.new()
	canvas.size = Vector2(_viewport.size)
	_viewport.add_child(canvas)
	if mode == Mode.BOARD:
		var base := ColorRect.new()
		base.color = base_color
		base.size = canvas.size
		canvas.add_child(base)
	_recipe = ShaderMaterial.new()
	_recipe.shader = BOARD_SHADER if mode == Mode.BOARD else FLOAT_SHADER
	_recipe.render_priority = priority
	_recipe.set_shader_parameter(&"print_texture", _viewport.get_texture())
	material_override = _recipe


## BOARD：板子立在看不见的地面上（print_board.gdshader）。floor_reach 是 0 时没有地面
func set_board_floor(floor_y: float, floor_reach: float, floor_radiance: Color) -> void:
	_recipe.set_shader_parameter(&"floor_y", floor_y)
	_recipe.set_shader_parameter(&"floor_reach", floor_reach)
	_recipe.set_shader_parameter(&"floor_radiance", Vector3(floor_radiance.r, floor_radiance.g, floor_radiance.b))


## 面上的局部坐标（世界单位，原点在面的中心）换算成视口像素
func local_to_pixels(local: Vector2) -> Vector2:
	return Vector2(local.x + sheet_size.x * 0.5, sheet_size.y * 0.5 - local.y) * pixels_per_unit
