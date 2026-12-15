class_name VtGlassStack
extends Node3D
## 斜放的多层玻璃面板：最后面一块受光的板（印模糊的大字、底纹）、一块厚玻璃板（蚀刻、倒角高光）、贴着玻璃板的一层磨砂膜、最前面一层悬浮的印刷（标签条、小字）、整组淡入淡出的面纱。原点在玻璃板中心，正面朝 +Z。材质外部传入。
## 3D 物体（分子之类）放在 content 下面，夹在玻璃板和悬浮印刷之间。

## 玻璃板：尺寸、倒角、配方
@export var slab_size: Vector3 = Vector3(14.8, 10.0, 0.2)
@export var slab_bevel: float = 0.1
@export var slab_recipe: Material
## 后面的板：局部矩形（左下角、尺寸）、z、反照率
@export var back_rect: Rect2 = Rect2(-5.6, -4.95, 12.1, 10.8)
@export var back_z: float = -2.6
@export var back_color: Color = Color(0.8, 0.8, 0.8)
@export var back_pixels_per_unit: float = 130.0
## 后面的板立在一块看不见的地面上（print_board）：世界高度、往前伸多远（0 没有地面）、地面亮度（场景值）
@export var floor_y: float = 0.0
@export var floor_reach: float = 0.0
@export var floor_radiance: Color = Color.BLACK
## 磨砂膜：局部矩形、z、配方
@export var film_rect: Rect2 = Rect2(-7.0, -4.9, 14.4, 9.9)
@export var film_z: float = 0.15
@export var film_recipe: Material
## 悬浮印刷：局部矩形、z
@export var front_rect: Rect2 = Rect2(-9.0, -7.0, 20.0, 14.0)
@export var front_z: float = 1.3
@export var front_pixels_per_unit: float = 130.0
## 全屏底板的视口，面纱取它的颜色
@export var plate_source: SubViewport
## 面纱的矩形（局部）、z
@export var veil_rect: Rect2 = Rect2(-8.6, -8.0, 22.0, 16.0)
@export var veil_z: float = 3.2
## 玻璃板、分子所在的渲染层（灯可以只打这一层）
@export_flags_3d_render var glass_layers: int = 3

## 面纱：1 全遮住，0 全露出
var veil: float = 1.0:
	set(value):
		veil = value
		if _veil_material != null:
			_veil_material.set_shader_parameter(&"veil", veil)
			_veil_mesh.visible = veil > 0.0

var slab: MeshInstance3D
var back: VtPrintSheet
var front: VtPrintSheet
var content: Node3D
var _veil_mesh: MeshInstance3D
var _veil_material: ShaderMaterial

const VEIL_SHADER := preload("res://addons/vitrine/shaders/backdrop_veil.gdshader")
## 透明通道的先后（数大的后画）：玻璃板 0、膜 1、玻璃片和物体 2、悬浮印刷 3、面纱 4
const PRIORITY_FRONT := 3
const PRIORITY_VEIL := 4


func _ready() -> void:
	back = VtPrintSheet.new()
	back.mode = VtPrintSheet.Mode.BOARD
	back.sheet_size = back_rect.size
	back.pixels_per_unit = back_pixels_per_unit
	back.base_color = back_color
	back.position = Vector3(back_rect.get_center().x, back_rect.get_center().y, back_z)
	add_child(back)
	back.set_board_floor(floor_y, floor_reach, floor_radiance)

	slab = MeshInstance3D.new()
	var box := VtRoundedBoxMesh.new()
	box.size = slab_size
	box.radius = slab_bevel
	slab.mesh = box
	slab.material_override = slab_recipe
	slab.layers = glass_layers
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(slab)

	var film := MeshInstance3D.new()
	var film_quad := QuadMesh.new()
	film_quad.size = film_rect.size
	film.mesh = film_quad
	film.material_override = film_recipe
	film.position = Vector3(film_rect.get_center().x, film_rect.get_center().y, film_z)
	film.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(film)

	content = Node3D.new()
	add_child(content)

	front = VtPrintSheet.new()
	front.mode = VtPrintSheet.Mode.FLOAT
	front.sheet_size = front_rect.size
	front.pixels_per_unit = front_pixels_per_unit
	front.priority = PRIORITY_FRONT
	front.position = Vector3(front_rect.get_center().x, front_rect.get_center().y, front_z)
	add_child(front)

	_veil_mesh = MeshInstance3D.new()
	var veil_quad := QuadMesh.new()
	veil_quad.size = veil_rect.size
	_veil_mesh.mesh = veil_quad
	_veil_mesh.position = Vector3(veil_rect.get_center().x, veil_rect.get_center().y, veil_z)
	_veil_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_veil_material = ShaderMaterial.new()
	_veil_material.shader = VEIL_SHADER
	_veil_material.render_priority = PRIORITY_VEIL
	if plate_source != null:
		_veil_material.set_shader_parameter(&"plate_texture", plate_source.get_texture())
	_veil_material.set_shader_parameter(&"veil", veil)
	_veil_mesh.material_override = _veil_material
	add_child(_veil_mesh)
