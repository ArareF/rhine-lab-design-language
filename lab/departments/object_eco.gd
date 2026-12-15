class_name DepartmentWater
extends Node3D
## ECO 的 3D 物体：水花。两张正对相机的贴片（liquid_matte）：水花本身、下面的倒影。接口和 DepartmentMolecule 一样。
## 水花的形状、透过率、高光是从原片抠的几张（tools/r4_eco_water.py，只在本地），过渡着放，折射和吸收是实时算的。贴片正对相机，所以屏幕上的位置和抠图时一一对应。
## spin 是「水花的时钟」：时间表里写成和原片同样的秒数，就按抠图的时刻放。

const WORLD_PER_PIXEL := DepartmentSection.FRAME_HEIGHT / 1080.0
const CLIP_MARGIN := 0.02
## 揭开走到这里以后，前沿的白开始退，倒影开始出来
const SETTLE_FROM := 0.7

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
		_push_keys()

var _water: MeshInstance3D
var _echo: MeshInstance3D
var _water_material: ShaderMaterial
var _echo_material: ShaderMaterial
var _times: PackedFloat32Array = PackedFloat32Array()
var _textures: Array[ImageTexture] = []
var _heat_amount: float = 0.0
var _shown_a: int = -1
var _shown_b: int = -1


func configure(config: Dictionary) -> void:
	var recipe := load(config["material"]) as ShaderMaterial
	_heat_amount = config["heat"]
	for key: Array in config["keys"]:
		_times.append(key[0])
		_textures.append(_load_key(DepartmentAct.ASSETS + str(key[1])))
	var turn := -deg_to_rad(DepartmentSection.STACK_YAW_DEG)
	# 贴片平行于画面：1 屏幕像素的世界尺寸只看到相机的距离。面板在 ref 那一刻的位置算
	var rig := _rig_at_ref(config["ref_zoom"])
	var size_px: Vector2 = config["size_px"]
	var center: Vector3 = config["center"]
	_water_material = recipe.duplicate() as ShaderMaterial
	_water_material.render_priority = config["priority"]
	_water = _quad(size_px * _scale_at(rig, center), center, turn, _water_material, config["layers"])
	var echo_center: Vector3 = config["echo"]
	var echo_scale: Vector2 = config["echo_scale"]
	_echo_material = recipe.duplicate() as ShaderMaterial
	_echo_material.render_priority = config["priority"] - 1
	_echo_material.set_shader_parameter(&"echo", true)
	_echo = _quad(size_px * echo_scale * _scale_at(rig, echo_center), echo_center, turn, _echo_material, config["layers"])


func _load_key(path: String) -> ImageTexture:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	if image == null:
		push_error("读不到水花贴图：%s" % path)
		return null
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _rig_at_ref(zoom: float) -> Transform3D:
	var origin := DepartmentSection.STACK_ORIGIN
	origin.z += DepartmentSection.CAMERA_DISTANCE * (1.0 - 1.0 / zoom)
	return Transform3D(Basis(Vector3.UP, deg_to_rad(DepartmentSection.STACK_YAW_DEG)), origin)


func _scale_at(rig: Transform3D, local: Vector3) -> float:
	var distance := DepartmentSection.CAMERA_POSITION.z - (rig * local).z
	return WORLD_PER_PIXEL * distance / DepartmentSection.CAMERA_DISTANCE


func _quad(size: Vector2, center: Vector3, turn: float, material: Material, layer_mask: int) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = material
	node.layers = layer_mask
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = center
	node.rotation.y = turn
	return node


func _ready() -> void:
	add_child(_echo)
	add_child(_water)
	_push()
	_push_keys()


func sync() -> void:
	_push()


func _push() -> void:
	if _water_material == null or not is_inside_tree():
		return
	# reveal 0 → 1：切面从贴片上沿走到下沿
	_water_material.set_shader_parameter(&"clip_v", lerpf(-CLIP_MARGIN, 1.0 + CLIP_MARGIN, reveal))
	var settle := clampf((reveal - SETTLE_FROM) / (1.0 - SETTLE_FROM), 0.0, 1.0)
	_water_material.set_shader_parameter(&"heat_amount", _heat_amount * (1.0 - settle))
	_water_material.set_shader_parameter(&"fade", fade)
	_echo_material.set_shader_parameter(&"fade", fade * settle)


func _push_keys() -> void:
	if _water_material == null or _times.is_empty():
		return
	var last := _times.size() - 1
	var a := last
	var b := last
	var mix_value := 0.0
	if spin <= _times[0]:
		a = 0
		b = 0
	else:
		for i in last:
			if spin < _times[i + 1]:
				a = i
				b = i + 1
				mix_value = inverse_lerp(_times[i], _times[i + 1], spin)
				break
	if a != _shown_a or b != _shown_b:
		_shown_a = a
		_shown_b = b
		for material: ShaderMaterial in [_water_material, _echo_material]:
			material.set_shader_parameter(&"key_a", _textures[a])
			material.set_shader_parameter(&"key_b", _textures[b])
	for material: ShaderMaterial in [_water_material, _echo_material]:
		material.set_shader_parameter(&"key_mix", mix_value)
