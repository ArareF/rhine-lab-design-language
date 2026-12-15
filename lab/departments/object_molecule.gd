class_name DepartmentMolecule
extends Node3D
## STRU 的 3D 物体：玻璃分子。科室物体的接口（后面四科照这个写一份，换物体）：
##   configure(配置字典)：在加入场景树之前调
##   reveal：0–1，自上而下揭开（屏幕上看）
##   fade：0–1，整体淡出
##   spin：绕转轴转了多少度（时钟按时间给）。转轴、转心默认是物体中心的竖轴，配置可以写 spin_axis、spin_pivot（面板局部）
##   sync()：面板挪动之后调，依赖世界坐标的东西（切面）在这里更新
## 原子坐标是 1:38 金帧上摆的（P0-C），局部坐标就是面板的局部坐标。
## 配置写了 backdrop_scale 时，玻璃珠改从一张背景图取身后（docs/lab-notes/F6-molecule-refraction.md）：
## 一台跟着主相机的相机，不拍分子所在的渲染层（分子要单独一层），画到离屏视口。屏幕纹理只含不透明物体，
## 这张图里有身后的玻璃板、磨砂膜、印刷，球里才折得进面板边和大字。只在分子看得见的时候画。
## 配方开了 studio_transmit 时（docs/lab-notes/F8-molecule-studio.md），透射改查影棚。影棚的数值默认用配方自己那一套
## （同一个 studio_env.gdshaderinc 的 uniform，写在配方里）；配置写 studio_from_sky = true 时改用场景天空的：
## 每次 _push 检查一次，天空材质换了就把它的 uniform 抄给分子的材质。
## 配置写了 shadow 时，分子在身后的面板上投软阴影（F8）：分子身后、面板前面一块接影面（shadow_catcher.gdshader），
## 一盏只照接影面、只拿分子的投影替身投影的平行光（GlassMolecule.shadow_layers）。面板别处的画面不变。

## 揭开时，切面从物体最高点上面走到最低点下面（世界单位）
const REVEAL_MARGIN := 0.8
## 物体中心（局部），绕它转
const PIVOT := Vector3(1.6, 0.0, 1.5)
## 默认转轴：面板局部的竖轴
const SPIN_AXIS := Vector3.UP
const CATCHER_SHADER := preload("res://addons/vitrine/shaders/shadow_catcher.gdshader")
const PROXY_SHADER := preload("res://addons/vitrine/shaders/shadow_proxy.gdshader")

var reveal: float = 1.0:
	set(value):
		reveal = value
		_push()
var fade: float = 1.0:
	set(value):
		fade = value
		_push()
var spin: float = 0.0:
	set(value):
		spin = value
		_molecule_rig.basis = Basis(_spin_axis, deg_to_rad(spin))

var _molecule_rig := Node3D.new()
## 转轴（单位向量）、转心（面板局部）
var _spin_axis: Vector3 = SPIN_AXIS
var _spin_pivot: Vector3 = PIVOT
var _molecule := GlassMolecule.new()
var _material: ShaderMaterial
var _top_y: float = 0.0
var _bottom_y: float = 0.0
## 背景图（配置没写 backdrop_scale 时是 null）
var _backdrop: SubViewport = null
var _backdrop_camera: Camera3D = null
var _backdrop_scale: float = 0.0
## 背景图另外不拍的渲染层（配置写 backdrop_skip_layers，比如分子前面的悬浮印刷）
var _backdrop_skip_layers: int = 0
## 上次同步影棚参数的天空材质（换了才重抄）
var _studio_source: ShaderMaterial = null
## 影棚数值是否从场景天空同步（配置 studio_from_sky，默认否：用配方里的那一套）
var _studio_from_sky: bool = false
## 投影的配置（没写 shadow 时为空）和那盏灯
var _shadow: Dictionary = {}
var _shadow_light: DirectionalLight3D = null
## 投影替身的材质（不透明，跟玻璃同一个 clip_below）
var _proxy_material: ShaderMaterial = null


func configure(config: Dictionary) -> void:
	_material = (load(config["material"]) as ShaderMaterial).duplicate() as ShaderMaterial
	_material.render_priority = config["priority"]
	_molecule.atoms = PackedVector3Array(config["atoms"])
	_molecule.bonds = PackedInt32Array(config["bonds"])
	_molecule.bond_radii = PackedFloat32Array(config["bond_radii"])
	_molecule.atom_radii = PackedFloat32Array(config["atom_radii"])
	_molecule.neck_radius = config["neck_radius"]
	_molecule.neck_length = config["neck_length"]
	# 液体模式（docs/lab-notes/F7-molecule-liquid.md）要的几何和气泡，可选
	_molecule.neck_rings = config.get("neck_rings", 0)
	_molecule.neck_ring_span = config.get("neck_ring_span", _molecule.neck_ring_span)
	_molecule.neck_ring_depth = config.get("neck_ring_depth", _molecule.neck_ring_depth)
	_molecule.ringed_necks = PackedInt32Array(config.get("ringed_necks", []))
	_molecule.collar_rings = config.get("collar_rings", _molecule.collar_rings)
	_molecule.bubble_atoms = PackedInt32Array(config.get("bubble_atoms", []))
	_molecule.bubbles = PackedVector4Array(config.get("bubbles", []))
	_molecule.material = _material
	_molecule.layers = config["layers"]
	_spin_axis = (config.get("spin_axis", SPIN_AXIS) as Vector3).normalized()
	_spin_pivot = config.get("spin_pivot", PIVOT)
	_molecule.position = -_spin_pivot
	_molecule_rig.position = _spin_pivot
	_backdrop_scale = config.get("backdrop_scale", 0.0)
	_backdrop_skip_layers = config.get("backdrop_skip_layers", 0)
	_studio_from_sky = config.get("studio_from_sky", false)
	_shadow = config.get("shadow", {})
	if not _shadow.is_empty():
		_proxy_material = ShaderMaterial.new()
		_proxy_material.shader = PROXY_SHADER
		_molecule.shadow_material = _proxy_material
		_molecule.shadow_layers = _shadow["caster_layers"]


func _ready() -> void:
	_molecule_rig.add_child(_molecule)
	add_child(_molecule_rig)
	var atom_top := -INF
	var atom_bottom := INF
	for atom in _molecule.atoms:
		atom_top = maxf(atom_top, atom.y)
		atom_bottom = minf(atom_bottom, atom.y)
	_top_y = atom_top + REVEAL_MARGIN
	_bottom_y = atom_bottom - REVEAL_MARGIN
	if _backdrop_scale > 0.0:
		_build_backdrop()
	if not _shadow.is_empty():
		_build_shadow()
	_push()


## 接影面：盖住原子的范围（面板局部的 xy，往外放 margin，转动、影子的偏移都在里面），放在面板局部的 z。
## 灯：沿 direction（面板局部，光走的方向）照，只照接影面，只拿替身投影；正交阴影图，软阴影靠 angular_distance（越远越软）加 blur
func _build_shadow() -> void:
	var first := _molecule.atoms[0]
	var bounds := Rect2(Vector2(first.x, first.y), Vector2.ZERO)
	for atom in _molecule.atoms:
		bounds = bounds.expand(Vector2(atom.x, atom.y))
	bounds = bounds.grow(_shadow["margin"])
	var catcher := MeshInstance3D.new()
	catcher.name = "ShadowCatcher"
	var quad := QuadMesh.new()
	quad.size = bounds.size
	catcher.mesh = quad
	var center := bounds.get_center()
	catcher.position = Vector3(center.x, center.y, _shadow["z"])
	catcher.layers = _shadow["catcher_layers"]
	catcher.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	catcher.sorting_offset = _shadow["catcher_sort"]
	var catcher_material := ShaderMaterial.new()
	catcher_material.shader = CATCHER_SHADER
	catcher_material.render_priority = _shadow["catcher_priority"]
	catcher.material_override = catcher_material
	add_child(catcher)
	_shadow_light = DirectionalLight3D.new()
	_shadow_light.name = "ShadowLight"
	var direction: Vector3 = (_shadow["direction"] as Vector3).normalized()
	_shadow_light.basis = Basis.looking_at(direction, Vector3.UP)
	_shadow_light.light_cull_mask = _shadow["catcher_layers"]
	_shadow_light.shadow_caster_mask = _shadow["caster_layers"]
	_shadow_light.shadow_enabled = true
	_shadow_light.shadow_blur = _shadow["blur"]
	_shadow_light.light_angular_distance = _shadow["angular_distance"]
	_shadow_light.light_specular = 0.0
	_shadow_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_shadow_light.directional_shadow_max_distance = _shadow["max_distance"]
	_shadow_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(_shadow_light)


## 离屏视口和世界共用（不开 own_world_3d），所以拍到的就是主画面里的东西；色彩空间跟主视口（调色管线下是线性 HDR，和屏幕纹理一致）
func _build_backdrop() -> void:
	_backdrop = SubViewport.new()
	_backdrop.name = "Backdrop"
	_backdrop.use_hdr_2d = get_viewport().use_hdr_2d
	_backdrop.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_backdrop)
	_backdrop_camera = Camera3D.new()
	_backdrop.add_child(_backdrop_camera)
	_backdrop_camera.current = true
	_material.set_shader_parameter(&"backdrop_tex", _backdrop.get_texture())
	_material.set_shader_parameter(&"use_backdrop", true)


func sync() -> void:
	_push()


func _push() -> void:
	if _material == null or not is_inside_tree():
		return
	var origin_y := global_position.y
	var clip_below := origin_y + lerpf(_top_y, _bottom_y, reveal)
	_material.set_shader_parameter(&"clip_below", clip_below)
	if _proxy_material != null:
		_proxy_material.set_shader_parameter(&"clip_below", clip_below)
	_material.set_shader_parameter(&"fade", fade)
	if _shadow_light != null:
		_shadow_light.shadow_opacity = _shadow["opacity"] * fade
	if _backdrop != null:
		_sync_backdrop()
	_sync_studio()


## 透射看影棚：把场景天空材质（相机的环境优先，其次世界的环境）的参数抄给分子的材质，同名的 uniform 一一对应（studio_env.gdshaderinc）
func _sync_studio() -> void:
	if not _studio_from_sky or not _material.get_shader_parameter(&"studio_transmit"):
		return
	var camera := get_viewport().get_camera_3d()
	var environment: Environment = camera.environment if camera != null and camera.environment != null else get_world_3d().environment
	if environment == null or environment.sky == null:
		return
	var sky_material := environment.sky.sky_material as ShaderMaterial
	if sky_material == null or sky_material == _studio_source:
		return
	_studio_source = sky_material
	for uniform: Dictionary in sky_material.shader.get_shader_uniform_list():
		var value: Variant = sky_material.get_shader_parameter(uniform["name"])
		if value != null:
			_material.set_shader_parameter(uniform["name"], value)


## 跟主相机对齐（位置、朝向、投影、视口比例）；分子看不见的时候不画
func _sync_backdrop() -> void:
	var shown := is_visible_in_tree() and reveal > 0.0 and fade > 0.0
	_backdrop.render_target_update_mode = SubViewport.UPDATE_ALWAYS if shown else SubViewport.UPDATE_DISABLED
	var main := get_viewport().get_camera_3d()
	if not shown or main == null:
		return
	var size := Vector2i((Vector2(get_viewport().size) * _backdrop_scale).round())
	if _backdrop.size != size:
		_backdrop.size = size
	_backdrop_camera.global_transform = main.global_transform
	_backdrop_camera.projection = main.projection
	_backdrop_camera.keep_aspect = main.keep_aspect
	_backdrop_camera.fov = main.fov
	_backdrop_camera.size = main.size
	_backdrop_camera.frustum_offset = main.frustum_offset
	_backdrop_camera.h_offset = main.h_offset
	_backdrop_camera.v_offset = main.v_offset
	_backdrop_camera.near = main.near
	_backdrop_camera.far = main.far
	_backdrop_camera.cull_mask = main.cull_mask & ~(_molecule.layers | _backdrop_skip_layers)
