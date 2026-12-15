class_name DepartmentTerrain
extends Node3D
## SCIEN 的物体：地形图（docs/lab-notes/R4-scien.md）。一张贴在面板透视平面上的四边形（terrain_stain），片元里用单应矩阵换算到地面坐标；再加一根正对相机的定位针（map_pin）。接口和 DepartmentSun 一样（configure、reveal、fade、spin、sync），多的动画走数据里的 object_keys。

## 四边形要盖住的地面范围（±）：最外面的圈到 1.75
const GROUND_REACH := 1.8
const STAIN_SHADER := preload("res://lab/departments/terrain_stain.gdshader")
const PIN_SHADER := preload("res://lab/departments/map_pin.gdshader")

var reveal: float = 1.0:
	set(value):
		reveal = value
		_push()
var fade: float = 1.0:
	set(value):
		fade = value
		_push()
## 地面转角（度）。数据里的值就是从矫正后的画面量到的角
var spin: float = 0.0:
	set(value):
		spin = value
		_push()
## 走到图集第几格（小数在相邻两格之间混）
var key_pos: float = 0.0:
	set(value):
		key_pos = value
		_push()
## 圈从圆心长出来
var ring_main_open: float = 0.0:
	set(value):
		ring_main_open = value
		_push()
var ring_rest_open: float = 0.0:
	set(value):
		ring_rest_open = value
		_push()
## 定位针：不透明度、白斑展开
var pin_opacity: float = 0.0:
	set(value):
		pin_opacity = value
		_push()
var ripple_open: float = 0.0:
	set(value):
		ripple_open = value
		_push()
## 刚揭开时整块发亮
var flash: float = 0.0:
	set(value):
		flash = value
		_push()
## 颜色有多深
var tone: float = 1.0:
	set(value):
		tone = value
		_push()
## 针尖在地面上的位置（不转的坐标）：原片针尖相对地面还在慢慢滑
var pin_ground := Vector2.ZERO:
	set(value):
		pin_ground = value
		_push()

var _stain_material: ShaderMaterial
var _pin_material: ShaderMaterial
var _pin: MeshInstance3D
var _z: float = 0.75
var _clip_top: float = 0.0
var _clip_bottom: float = 0.0
## 面板局部 xy → 地面坐标、反过来
var _to_ground: Basis
var _from_ground: Basis
var _pin_size := Vector2.ONE


func configure(config: Dictionary) -> void:
	var corners: Array[Vector3] = [config["corner_tl"], config["corner_tr"], config["corner_br"], config["corner_bl"]]
	_z = corners[0].z
	_from_ground = _square_to_quad(corners)
	_to_ground = _from_ground.inverse()
	var top: Vector3 = config["reveal_top"]
	var bottom: Vector3 = config["reveal_bottom"]
	_clip_top = top.y
	_clip_bottom = bottom.y

	# 四边形：把要用的地面范围反算到面板上，取外接矩形
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for sign_x: float in [-1.0, 1.0]:
		for sign_y: float in [-1.0, 1.0]:
			var local := _ground_to_local(Vector2(sign_x, sign_y) * GROUND_REACH)
			low = low.min(local)
			high = high.max(local)
	var center := (low + high) * 0.5
	var quad := QuadMesh.new()
	quad.size = high - low
	_stain_material = ShaderMaterial.new()
	_stain_material.shader = STAIN_SHADER
	_stain_material.render_priority = config["priority"]
	_stain_material.set_shader_parameter(&"ground_row_0", _row(_to_ground, 0))
	_stain_material.set_shader_parameter(&"ground_row_1", _row(_to_ground, 1))
	_stain_material.set_shader_parameter(&"ground_row_2", _row(_to_ground, 2))
	_stain_material.set_shader_parameter(&"quad_center", center)
	_stain_material.set_shader_parameter(&"band_height", config["band_height"])
	var atlas_path: String = config.get("atlas", "")
	if not atlas_path.is_empty() and FileAccess.file_exists(atlas_path):
		_stain_material.set_shader_parameter(&"has_atlas", true)
		_stain_material.set_shader_parameter(&"stain_atlas", VtImageSlot.load_texture(atlas_path))
		_stain_material.set_shader_parameter(&"atlas_keys", float(config["atlas_keys"]))
		_stain_material.set_shader_parameter(&"atlas_reach", config["atlas_reach"])
	var plane := MeshInstance3D.new()
	plane.mesh = quad
	plane.material_override = _stain_material
	plane.position = Vector3(center.x, center.y, _z)
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plane)

	_pin_size = config["pin_size"]
	var pin_quad := QuadMesh.new()
	pin_quad.size = _pin_size
	pin_quad.center_offset = Vector3(0.0, _pin_size.y * 0.5, 0.0)
	_pin_material = ShaderMaterial.new()
	_pin_material.shader = PIN_SHADER
	_pin_material.render_priority = config["priority"] + 1
	_pin_material.set_shader_parameter(&"aspect", _pin_size.y / _pin_size.x)
	_pin = MeshInstance3D.new()
	_pin.mesh = pin_quad
	_pin.material_override = _pin_material
	_pin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pin.visible = false
	add_child(_pin)


func _ready() -> void:
	_push()


func sync() -> void:
	_push()


func _push() -> void:
	if _stain_material == null or not is_inside_tree():
		return
	# 还没开始揭开时切面在最上面；揭完了就关掉切面（包括亮线、碎屑）
	var clip := -1000.0 if reveal >= 1.0 else lerpf(_clip_top, _clip_bottom, reveal)
	_stain_material.set_shader_parameter(&"clip_y", clip)
	_stain_material.set_shader_parameter(&"fade", fade if reveal > 0.0 else 0.0)
	_stain_material.set_shader_parameter(&"spin_deg", spin)
	_stain_material.set_shader_parameter(&"key_pos", key_pos)
	_stain_material.set_shader_parameter(&"flash", flash)
	_stain_material.set_shader_parameter(&"tone", tone)
	_stain_material.set_shader_parameter(&"ring_main_open", ring_main_open)
	_stain_material.set_shader_parameter(&"ring_rest_open", ring_rest_open)
	_stain_material.set_shader_parameter(&"ring_dot_turn", spin / 360.0 * 0.25)
	_stain_material.set_shader_parameter(&"ripple_open", ripple_open)
	_stain_material.set_shader_parameter(&"ripple_at", pin_ground)
	_pin.visible = pin_opacity > 0.0
	if _pin.visible:
		_pin_material.set_shader_parameter(&"fade", pin_opacity * fade)
		var angle := deg_to_rad(spin)
		var uv := Vector2(cos(angle) * pin_ground.x - sin(angle) * pin_ground.y, sin(angle) * pin_ground.x + cos(angle) * pin_ground.y)
		var local := _ground_to_local(uv)
		_pin.position = Vector3(local.x, local.y, _z)
		# 正对相机：面板转了多少，针反着转回来
		_pin.global_transform.basis = Basis.IDENTITY


func _ground_to_local(ground: Vector2) -> Vector2:
	var h := _from_ground * Vector3(ground.x, ground.y, 1.0)
	return Vector2(h.x, h.y) / h.z


func _row(matrix: Basis, row: int) -> Vector3:
	return Vector3(matrix[0][row], matrix[1][row], matrix[2][row])


## 方块 (±1, ±1) → 四边形的单应矩阵（Heckbert 的闭式解）。四个角按左上、右上、右下、左下
func _square_to_quad(corners: Array[Vector3]) -> Basis:
	# 先解单位方块 (0,0)(1,0)(1,1)(0,1) → 四边形
	var p0 := Vector2(corners[0].x, corners[0].y)
	var p1 := Vector2(corners[1].x, corners[1].y)
	var p2 := Vector2(corners[2].x, corners[2].y)
	var p3 := Vector2(corners[3].x, corners[3].y)
	var d1 := p1 - p2
	var d2 := p3 - p2
	var s := p0 - p1 + p2 - p3
	var den := d1.x * d2.y - d2.x * d1.y
	var g := (s.x * d2.y - d2.x * s.y) / den
	var h := (d1.x * s.y - s.x * d1.y) / den
	var unit := Basis(
		Vector3(p1.x - p0.x + g * p1.x, p1.y - p0.y + g * p1.y, g),
		Vector3(p3.x - p0.x + h * p3.x, p3.y - p0.y + h * p3.y, h),
		Vector3(p0.x, p0.y, 1.0))
	# 再接上 (±1, ±1) → 单位方块
	var square_to_unit := Basis(Vector3(0.5, 0.0, 0.0), Vector3(0.0, 0.5, 0.0), Vector3(0.5, 0.5, 1.0))
	return unit * square_to_unit
