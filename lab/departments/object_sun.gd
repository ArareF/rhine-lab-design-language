class_name DepartmentSun
extends Node3D
## NRG 的 3D 物体：太阳球。三份同一个着色器（vein_shell）：后半壳、前半壳、下面的倒影。接口和 DepartmentMolecule 一样。
## 倒影是原片看到的样子：球的上半部分压扁、往下淡出，贴在板子下半部。不是真平面反射（真反射不会压扁，原片应该是合成做的），所以就直接摆一份。

## 揭开时，切面从最高点上面走到最低点下面（世界单位）
const REVEAL_MARGIN := 0.15
const SEGMENTS := 96
const RINGS := 48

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
		_spin_rig.rotation_degrees.y = spin
		_echo_rig.rotation_degrees.y = spin
		_push()

var _spin_rig := Node3D.new()
var _echo_rig := Node3D.new()
var _materials: Array[ShaderMaterial] = []
var _echo_material: ShaderMaterial
var _radius: float = 2.5


func configure(config: Dictionary) -> void:
	var recipe := load(config["material"]) as ShaderMaterial
	_radius = config["radius"]
	var center: Vector3 = config["center"]
	var mesh := SphereMesh.new()
	mesh.radius = _radius
	mesh.height = _radius * 2.0
	mesh.radial_segments = SEGMENTS
	mesh.rings = RINGS
	_spin_rig.position = center
	# 后半壳先画，前半壳盖上去
	for back_side: bool in [true, false]:
		var material := recipe.duplicate() as ShaderMaterial
		material.render_priority = config["priority"] + (0 if back_side else 1) - 1
		material.set_shader_parameter(&"back_side", back_side)
		_spin_rig.add_child(_shell(mesh, material, config["layers"]))
		_materials.append(material)
	# 倒影
	var echo_scale: Vector3 = config["echo_scale"]
	_echo_rig.position = config["echo"]
	_echo_rig.scale = echo_scale
	_echo_material = recipe.duplicate() as ShaderMaterial
	_echo_material.render_priority = config["priority"] - 1
	_echo_material.set_shader_parameter(&"echo", true)
	_echo_rig.add_child(_shell(mesh, _echo_material, config["layers"]))


func _shell(mesh: Mesh, material: Material, layer_mask: int) -> MeshInstance3D:
	var shell := MeshInstance3D.new()
	shell.mesh = mesh
	shell.material_override = material
	shell.layers = layer_mask
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shell


func _ready() -> void:
	add_child(_echo_rig)
	add_child(_spin_rig)
	_push()


func sync() -> void:
	_push()


func _push() -> void:
	if _materials.is_empty() or not is_inside_tree():
		return
	var center_y := _spin_rig.global_position.y
	var scale_y := _spin_rig.global_transform.basis.get_scale().y
	var reach := (_radius + REVEAL_MARGIN) * scale_y
	var clip := lerpf(center_y + reach, center_y - reach, reveal)
	for material in _materials:
		material.set_shader_parameter(&"clip_below", clip)
		material.set_shader_parameter(&"fade", fade)
		material.set_shader_parameter(&"spin_deg", spin)
	# 倒影跟着揭开的后半段出来
	_echo_material.set_shader_parameter(&"fade", fade * clampf(reveal * 2.0 - 1.0, 0.0, 1.0))
	_echo_material.set_shader_parameter(&"spin_deg", spin)
