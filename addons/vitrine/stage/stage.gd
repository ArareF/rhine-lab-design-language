class_name VtStage
extends Control
## 舞台：画面那套固定的叠法。用法是把 stage.tscn 放进自己的场景（或者继承它）。
## View3D：3D 视口，MSAA 4x，输出没截断的线性 HDR。3D 内容（自带相机和 WorldEnvironment）挂在这里。
## Stage：2D 合成视口，自下而上 Film（3D 画面 + film_finish 后期）→ Flat（平面层）→ 叠加层。平面层在后期之上，所以永远锐利。
## Display：在父节点里等比显示 Stage。成品图取 Stage 的图像（grab），一定是舞台尺寸而且带后期，和窗口多大无关。
## View3D 要排在 Stage 前面：同级的视口按进树先后画，反了 Film 读到的是上一帧的 3D。
##
## 放内容：view_3d.add_child(3D 场景)，flat.add_child(平面层)。叠加层（对照、调试用的）加在 Stage 里、Flat 后面。
## 舞台尺寸是 VtTokens.STAGE_SIZE，平面层的组件都按这个尺寸的像素写。
##
## 调色管线（graded，默认开）：环境用线性色调映射（studio_environment.tres 就是），View3D 开 use_hdr_2d，
## film_finish 开 hdr_grade，由它做保色相的色调映射。环境换成别的映射器时要关掉（graded = false），
## 改由 3D 视口自己做色调映射；可以写 stage.graded = VtStage.is_graded(环境)。舞台不自己去看环境。
##
## film_finish 的参数：film.set_shader_parameter(名字, 值)。reset_film() 让全部参数回到舞台 _ready 时的值。
##
## 全局渲染质量：_ready 里设一次下面五条。它们是整个程序共用的设置，没有按视口设的办法，库里材质的质感是按这个档位调的：
##   次表面散射质量 高；景深模糊质量 高、不抖动；景深光斑形状 圆；平行光软阴影 高；点光和聚光软阴影 高。
## 宿主想用别的档位：在舞台 _ready 之后（比如自己场景根节点的 _ready 里）再调一次对应的 RenderingServer 方法，后设的生效。
## 次表面散射的尺度（sub_surface_scattering_set_scale）跟内容的世界大小走，舞台不设。

@onready var view_3d: SubViewport = $View3D
## 2D 合成视口，成品图就是它
@onready var canvas: SubViewport = $Stage
## 显示 3D 画面、挂 film_finish 的那一层。换 3D 来源时换它的 texture
@onready var film_rect: TextureRect = $Stage/Film
@onready var flat: Control = $Stage/Flat
@onready var display: TextureRect = $Display

## film_finish 的材质
var film: ShaderMaterial:
	get:
		return film_rect.material as ShaderMaterial

## 调色管线开关：同时管 View3D 的 use_hdr_2d 和 film_finish 的 hdr_grade
var graded: bool = true:
	set(value):
		graded = value
		if is_node_ready():
			_apply_graded()

## film_finish 全部参数在 _ready 时的值
var _film_defaults: Dictionary = {}


func _ready() -> void:
	_apply_render_quality()
	var stage_size := VtTokens.STAGE_SIZE
	view_3d.size = Vector2i(stage_size)
	canvas.size = Vector2i(stage_size)
	film_rect.size = stage_size
	flat.size = stage_size
	film_rect.texture = view_3d.get_texture()
	display.texture = canvas.get_texture()
	_film_defaults = film_parameters(film)
	_apply_graded()


## film_finish 的全部参数回到 _ready 时的值（没设过的是 null，设回去就回到着色器默认值）。hdr_grade 归 graded 管，复位后按它写回
func reset_film() -> void:
	var material := film
	for parameter: StringName in _film_defaults:
		material.set_shader_parameter(parameter, _film_defaults[parameter])
	_apply_graded()


## 取一帧成品图。不等帧：要这一帧画完的图，先 await RenderingServer.frame_post_draw
func grab() -> Image:
	return canvas.get_texture().get_image()


## 这个环境走不走调色管线：有环境而且色调映射是线性才走
static func is_graded(environment: Environment) -> bool:
	return environment != null and environment.tonemap_mode == Environment.TONE_MAPPER_LINEAR


## 这份材质所有着色器参数现在的值（没设过的是 null）
static func film_parameters(material: ShaderMaterial) -> Dictionary:
	var values := {}
	for uniform: Dictionary in material.shader.get_shader_uniform_list(true):
		if uniform["usage"] & (PROPERTY_USAGE_GROUP | PROPERTY_USAGE_SUBGROUP | PROPERTY_USAGE_CATEGORY):
			continue
		var parameter := StringName(uniform["name"])
		values[parameter] = material.get_shader_parameter(parameter)
	return values


func _apply_graded() -> void:
	view_3d.use_hdr_2d = graded
	film.set_shader_parameter(&"hdr_grade", graded)


## 全局渲染质量：次表面、景深、软阴影都开到高（文件头列了这五条）
func _apply_render_quality() -> void:
	RenderingServer.sub_surface_scattering_set_quality(RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_HIGH)
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_HIGH, false)
	RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_CIRCLE)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
