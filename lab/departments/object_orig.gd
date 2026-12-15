class_name DepartmentShard
extends Node3D
## ORIG 的 3D 物体：源石，一块不透明的黑色碎晶，带飞散的碎片。接口和 DepartmentSun 一样（configure、reveal、fade、spin、sync）。
## 网格是程序生成的（固定种子，每次一样）：一根内芯 + 外面插的尖片 + 小碎块 + 飞散的碎片，全是逐面法线。亮暗不画，靠环境和灯的反射（shard_crystal.gdshader）。
## 内部的光：内芯离光源近的地方发光，从碎片之间的缝隙漏出来。菱形框、泛光、切面亮线是往上加的光（shard_glint.gdshader）。

## 揭开的切面下得越来越快：reveal 是线性的时间，这个指数是量的（141.06 到 142.04）
const REVEAL_POWER := 1.9
const REVEAL_MARGIN := 0.15
## 菱形框跟着转多少（度 / 度）：原片 143.0 歪约 20°，144 正，145.8 反过来约 8°
const FRAME_SPIN_RATIO := -0.55
## 软影叠几份、错开多少（世界单位）
const SHADOW_COPIES := 5
const SHADOW_SPREAD := 0.09
const SEED := 20261107
## film_finish 曲线的 k（vt_display_decode：场景值 2.0 对应显示线性值 0.83）
const CURVE_K := 0.4096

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
		_push()

var _spin_rig := Node3D.new()
var _material: ShaderMaterial
var _shadow_materials: Array[ShaderMaterial] = []
var _shadow_rigs: Array[Node3D] = []
var _frame_mesh := MeshInstance3D.new()
var _bar_mesh := MeshInstance3D.new()
var _frame_material: ShaderMaterial
var _bar_material: ShaderMaterial
var _veil_add := MeshInstance3D.new()
var _veil_mul := MeshInstance3D.new()
var _veil_add_material: ShaderMaterial
var _veil_mul_material: ShaderMaterial
var _veil_alpha: float = 0.4
var _veil_from: float = 0.6
var _veil_span: float = 0.13
var _half_height: float = 3.77
var _half_width: float = 1.5
var _rng := RandomNumberGenerator.new()
# 正在攒的网格
var _verts := PackedVector3Array()
var _norms := PackedVector3Array()
var _uvs := PackedVector2Array()
var _colors := PackedColorArray()


func configure(config: Dictionary) -> void:
	_half_height = config["half_height"]
	_half_width = config["half_width"]
	_spin_rig.position = config["center"]
	_material = (load(config["material"]) as ShaderMaterial).duplicate() as ShaderMaterial
	_material.render_priority = config["priority"]
	var layer_mask: int = config["layers"]

	# 软影只用内芯和飞散的碎片：都是凸的，自己不重叠，不会叠黑
	_build_core()
	_build_fragments(config["fragments"])
	var shadow_mesh := _commit()
	_build_core()
	_build_fragments(config["fragments"])
	_build_blades(config["blades"])
	_build_chips(config["chips"])
	var body_mesh := _commit()

	var shadow_shader := load(config["shadow_shader"]) as Shader
	for i in SHADOW_COPIES:
		var material := ShaderMaterial.new()
		material.shader = shadow_shader
		material.render_priority = int(config["priority"]) - 1
		var angle := TAU * float(i) / SHADOW_COPIES
		material.set_shader_parameter(&"jitter", Vector2(cos(angle), sin(angle)) * SHADOW_SPREAD)
		_shadow_materials.append(material)
		var rig := Node3D.new()
		rig.position = config["center"]
		var shadow := _instance(shadow_mesh, material, layer_mask)
		shadow.sorting_offset = config["shadow_sort"]
		rig.add_child(shadow)
		_shadow_rigs.append(rig)

	_spin_rig.add_child(_instance(body_mesh, _material, layer_mask))

	var glint_shader := load(config["glint_shader"]) as Shader
	var frame_quad := QuadMesh.new()
	frame_quad.size = Vector2.ONE * float(config["frame_size"])
	_frame_material = _glint_material(glint_shader, 0, config["priority"])
	_setup_glint(_frame_mesh, frame_quad, _frame_material, config)
	_frame_mesh.position = config["frame"]
	var bar_quad := QuadMesh.new()
	bar_quad.size = Vector2(1.0, config["bar_height"])
	_bar_material = _glint_material(glint_shader, 1, config["priority"])
	_setup_glint(_bar_mesh, bar_quad, _bar_material, config)
	_setup_veil(config)


## 标题后面的半透明白板：压在物体上还看得见物体。显示值里按 a 混白，经曲线 s/(s+k) 换回场景值正好是线性的：s 变成 s/(1-a) + k·a/(1-a)。所以画两遍：一遍乘、一遍加
func _setup_veil(config: Dictionary) -> void:
	var corner_a: Vector3 = config["veil_a"]
	var corner_b: Vector3 = config["veil_b"]
	var quad := QuadMesh.new()
	quad.size = Vector2(absf(corner_b.x - corner_a.x), absf(corner_b.y - corner_a.y))
	_veil_add_material = _glint_material(load(config["glint_shader"]) as Shader, 2, config["priority"])
	_setup_glint(_veil_add, quad, _veil_add_material, config)
	_veil_mul_material = ShaderMaterial.new()
	_veil_mul_material.shader = load(config["veil_shader"]) as Shader
	_veil_mul_material.render_priority = config["priority"]
	_setup_glint(_veil_mul, quad, _veil_mul_material, config)
	_veil_add.sorting_offset = float(config["glint_sort"]) + 2.0
	_veil_mul.sorting_offset = float(config["glint_sort"]) + 1.0
	for veil: MeshInstance3D in [_veil_add, _veil_mul]:
		veil.position = (corner_a + corner_b) * 0.5
	_veil_alpha = config["veil_alpha"]
	_veil_from = config["veil_from"]
	_veil_span = config["veil_span"]


func _glint_material(shader: Shader, kind: int, priority: int) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.render_priority = priority
	material.set_shader_parameter(&"kind", kind)
	return material


func _setup_glint(mesh_instance: MeshInstance3D, mesh: Mesh, material: Material, config: Dictionary) -> void:
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.layers = config["layers"]
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_instance.sorting_offset = config["glint_sort"]


func _instance(mesh: Mesh, material: Material, layer_mask: int) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.layers = layer_mask
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


func _ready() -> void:
	for rig in _shadow_rigs:
		add_child(rig)
	add_child(_spin_rig)
	add_child(_frame_mesh)
	add_child(_bar_mesh)
	add_child(_veil_mul)
	add_child(_veil_add)
	_push()


func sync() -> void:
	_push()


func _push() -> void:
	if _material == null or not is_inside_tree():
		return
	var center := _spin_rig.global_position
	var reach := _half_height + REVEAL_MARGIN
	var progress := pow(clampf(reveal, 0.0, 1.0), REVEAL_POWER)
	var clip := lerpf(center.y + reach, center.y - reach, progress)
	var plate := get_parent_node_3d().global_transform
	var normal := plate.basis.z.normalized()
	_material.set_shader_parameter(&"clip_below", clip)
	_material.set_shader_parameter(&"fade", fade)
	_material.set_shader_parameter(&"plate_origin", plate.origin)
	_material.set_shader_parameter(&"plate_normal", normal)
	for i in _shadow_materials.size():
		var material := _shadow_materials[i]
		material.set_shader_parameter(&"clip_below", clip)
		material.set_shader_parameter(&"fade", fade)
		material.set_shader_parameter(&"center_world", center)
		material.set_shader_parameter(&"plate_normal", normal)
		(_shadow_rigs[i].get_child(0) as Node3D).rotation_degrees.y = spin
	# 菱形框：切面走过它才出现，正对相机，只在画面内转
	_frame_mesh.visible = clip <= _frame_mesh.global_position.y
	_frame_material.set_shader_parameter(&"fade", fade)
	_frame_mesh.global_basis = Basis(Vector3.BACK, deg_to_rad(spin * FRAME_SPIN_RATIO))
	# 白板
	var veil_alpha := _veil_alpha * fade * clampf((reveal - _veil_from) / _veil_span, 0.0, 1.0)
	_veil_add.visible = veil_alpha > 0.0
	_veil_mul.visible = veil_alpha > 0.0
	_veil_mul_material.set_shader_parameter(&"gain", 1.0 / (1.0 - veil_alpha))
	_veil_add_material.set_shader_parameter(&"veil_add", CURVE_K * veil_alpha / (1.0 - veil_alpha))
	# 切面亮线：宽度跟着当前这个高度的截面
	var cutting := reveal > 0.0 and reveal < 1.0
	_bar_mesh.visible = cutting
	_bar_material.set_shader_parameter(&"fade", 1.0)
	if cutting:
		var width := maxf(_envelope((clip - center.y) / _half_height) * 2.4, 0.2)
		_bar_mesh.global_transform = Transform3D(Basis().scaled(Vector3(width, 1.0, 1.0)), Vector3(center.x, clip, center.z))


# ---- 网格 ----


## 这个高度（-1 底尖，1 顶尖）的半径。原片量的：最宽在 v=0.1，上半截几乎是直线，下半截鼓一点
func _envelope(v: float) -> float:
	var top := clampf((1.0 - v) / 0.9, 0.0, 1.0)
	var bottom := pow(clampf((1.0 + v) / 1.1, 0.0, 1.0), 0.9)
	return _half_width * minf(top, bottom)


## 沿外形往上的切线
func _meridian(v: float, radial: Vector3) -> Vector3:
	var step := 0.04
	var slope := (_envelope(minf(v + step, 1.0)) - _envelope(maxf(v - step, -1.0))) / (2.0 * step * _half_height)
	return (Vector3.UP + radial * slope).normalized()


func _surface(v: float, radial: Vector3, depth: float) -> Vector3:
	return radial * _envelope(v) * depth + Vector3.UP * v * _half_height


func _radial(angle: float) -> Vector3:
	return Vector3(cos(angle), 0.0, sin(angle))


func _core_section(v: float, sides: int) -> Array[Vector3]:
	var ring: Array[Vector3] = []
	var radius := _envelope(v) * 0.62
	for i in sides:
		var angle := TAU * (float(i) + _rng.randf_range(-0.25, 0.25)) / sides
		var r := radius * _rng.randf_range(0.85, 1.08)
		ring.append(Vector3(cos(angle) * r, v * _half_height, sin(angle) * r))
	return ring


func _build_core() -> void:
	# 每一部分用固定的子种子：影子和本体各调一次，要长得一样
	_rng.seed = SEED + 1
	var sides := 9
	var stops: Array[float] = [0.86, 0.6, 0.36, 0.1, -0.15, -0.45, -0.7, -0.88]
	var previous := _core_section(stops[0], sides)
	var tip := Vector3(0.0, _half_height * 0.98, 0.0)
	for i in sides:
		_tri(tip, previous[i], previous[(i + 1) % sides], Vector3(0.0, stops[0] * _half_height, 0.0), 1.3, 1.0)
	for k in range(1, stops.size()):
		var ring := _core_section(stops[k], sides)
		var inside := Vector3(0.0, (stops[k - 1] + stops[k]) * 0.5 * _half_height, 0.0)
		for i in sides:
			var j := (i + 1) % sides
			_tri(previous[i], ring[i], previous[j], inside, 1.3, 1.0)
			_tri(previous[j], ring[i], ring[j], inside, 1.3, 1.0)
		previous = ring
	var bottom := Vector3(0.0, -_half_height * 0.98, 0.0)
	for i in sides:
		_tri(bottom, previous[i], previous[(i + 1) % sides], Vector3(0.0, stops[stops.size() - 1] * _half_height, 0.0), 1.3, 1.0)


## 贴面的大片：顺着外形盖一层，像鳞片。下半部分大而整（大块光面），上半部分小而密，再加几根顶到尖头的长片
func _build_blades(count: int) -> void:
	_rng.seed = SEED + 2
	for i in count:
		var v := _rng.randf_range(-0.82, 0.86)
		var radial := _radial(_rng.randf() * TAU)
		var lower := v < -0.1
		var along := _meridian(v, radial)
		var side := along.cross(radial).normalized()
		# 下半部分的尖朝下，上半部分朝上，都略微翘出去
		var axis := (along * (-1.0 if lower else 1.0) + radial * _rng.randf_range(0.04, 0.28) + side * _rng.randf_range(-0.28, 0.28)).normalized()
		var length := _rng.randf_range(1.3, 2.5) if lower else _rng.randf_range(0.8, 1.7)
		var width := _rng.randf_range(0.8, 1.4) if lower else _rng.randf_range(0.5, 0.95)
		var center := _surface(v, radial, 0.8)
		# 越靠近尖头片越小，外形才收得住
		var taper := clampf(_envelope(v) / _half_width * 1.5, 0.3, 1.0)
		length *= taper
		width *= taper
		_shard(center - axis * length * 0.5, axis, length, width, width * _rng.randf_range(0.28, 0.5), radial, 5, _rng.randf_range(0.7, 1.4))
	# 顶到尖头的长片
	for tip_sign: float in [1.0, -1.0]:
		for k in 4:
			var radial := _radial(TAU * (float(k) + _rng.randf_range(-0.2, 0.2)) / 4.0)
			var v := tip_sign * _rng.randf_range(0.34, 0.5)
			var root := _surface(v, radial, 0.45)
			var tip := Vector3.UP * tip_sign * _half_height * _rng.randf_range(0.86, 1.0) + radial * _rng.randf_range(0.0, 0.12)
			var axis := (tip - root).normalized()
			_shard(root, axis, (tip - root).length(), _rng.randf_range(0.7, 1.0), _rng.randf_range(0.3, 0.5), radial, 5, _rng.randf_range(0.8, 1.5), 0.3)
	# 边上翘出去的短刺：轮廓是碎的
	for i in 26:
		var v := _rng.randf_range(-0.72, 0.8)
		var radial := _radial(_rng.randf() * TAU)
		var along := _meridian(v, radial) * (-1.0 if v < -0.1 else 1.0)
		var axis := (radial * _rng.randf_range(0.5, 1.0) + along * _rng.randf_range(0.5, 1.0)).normalized()
		var length := _rng.randf_range(0.5, 1.1)
		var width := length * _rng.randf_range(0.28, 0.45)
		_shard(_surface(v, radial, 0.72), axis, length, width, width * 0.5, radial, 4, _rng.randf_range(0.8, 1.5))


## 小碎块：中上部表面的碎片，方向乱
func _build_chips(count: int) -> void:
	_rng.seed = SEED + 3
	for i in count:
		var v := _rng.randf_range(-0.3, 0.68)
		var radial := _radial(_rng.randf() * TAU)
		var root := _surface(v, radial, _rng.randf_range(0.9, 1.06))
		var axis := (radial * _rng.randf_range(-0.3, 0.6) + Vector3(_rng.randf_range(-0.8, 0.8), _rng.randf_range(-0.9, 0.9), _rng.randf_range(-0.8, 0.8))).normalized()
		var length := _rng.randf_range(0.3, 0.7)
		var width := length * _rng.randf_range(0.55, 0.95)
		_shard(root - axis * length * 0.5, axis, length, width, width * _rng.randf_range(0.35, 0.7), radial, 4, _rng.randf_range(0.6, 1.2))


## 飞散的碎片：梭形，散在外形外面
func _build_fragments(count: int) -> void:
	_rng.seed = SEED + 4
	for i in count:
		var v := _rng.randf_range(-0.85, 0.9)
		var radial := _radial(_rng.randf() * TAU)
		var center := radial * (_envelope(v) + _rng.randf_range(0.25, 1.35)) + Vector3.UP * v * _half_height
		var axis := (Vector3.UP * _rng.randf_range(-1.0, 1.0) + radial * _rng.randf_range(-0.5, 0.5) + radial.cross(Vector3.UP) * _rng.randf_range(-0.5, 0.5)).normalized()
		var length := _rng.randf_range(0.34, 1.05)
		var width := length * _rng.randf_range(0.3, 0.46)
		_shard(center - axis * length * 0.5, axis, length, width, width * _rng.randf_range(0.5, 0.75), radial, 5, _rng.randf_range(0.6, 1.2))


## 一块凸的碎片：root 是下端，axis 是朝向。两圈腰（不是一圈）所以是块状的，不是针。横截面是扁的（width 沿切向、thick 沿 facing）
func _shard(root: Vector3, axis: Vector3, length: float, width: float, thick: float, facing: Vector3, sides: int, tint: float, waist_at: float = -1.0) -> void:
	var side_a := axis.cross(facing)
	if side_a.length_squared() < 0.001:
		side_a = axis.cross(Vector3.RIGHT)
	side_a = side_a.normalized()
	var side_b := side_a.cross(axis).normalized()
	var tip := root + axis * length
	var inside := root + axis * length * 0.5
	var roughness := _rng.randf_range(-0.12, 0.12)
	var low := _shard_ring(root + axis * length * _rng.randf_range(0.12, 0.25), axis, side_a, side_b, width * 0.5 * _rng.randf_range(0.6, 0.85), thick * 0.5, sides)
	var high := _shard_ring(root + axis * length * (waist_at if waist_at > 0.0 else _rng.randf_range(0.5, 0.68)), axis, side_a, side_b, width * 0.5, thick * 0.5, sides)
	for i in sides:
		var j := (i + 1) % sides
		_tri(root, low[i], low[j], inside, _face_tint(tint), 0.0, roughness)
		var side_tint := _face_tint(tint)
		_tri(low[i], high[i], low[j], inside, side_tint, 0.0, roughness)
		_tri(low[j], high[i], high[j], inside, side_tint, 0.0, roughness)
		_tri(tip, high[i], high[j], inside, _face_tint(tint), 0.0, roughness)


func _shard_ring(center: Vector3, axis: Vector3, side_a: Vector3, side_b: Vector3, half_a: float, half_b: float, sides: int) -> Array[Vector3]:
	var ring: Array[Vector3] = []
	for i in sides:
		var a := TAU * (float(i) + _rng.randf_range(-0.22, 0.22)) / sides
		ring.append(center + side_a * cos(a) * half_a * _rng.randf_range(0.8, 1.15) + side_b * sin(a) * half_b * _rng.randf_range(0.8, 1.15) + axis * _rng.randf_range(-0.04, 0.04))
	return ring


## 每个面的反照率倍数：对数均匀，少数面亮很多
func _face_tint(base: float) -> float:
	return base * exp(_rng.randf_range(-1.0, 1.1))


## 加一个三角形：inside 是形体内部的一点，法线朝外（Godot 的正面是顺时针）
func _tri(a: Vector3, b: Vector3, c: Vector3, inside: Vector3, tint: float, inner: float, roughness: float = 0.0) -> void:
	var normal := (b - a).cross(c - a)
	if normal.length_squared() < 0.0000001:
		return
	normal = normal.normalized()
	var p1 := b
	var p2 := c
	if normal.dot((a + b + c) / 3.0 - inside) < 0.0:
		normal = -normal
		p1 = c
		p2 = b
	var color := Color(tint, roughness, inner, _rng.randf())
	for entry: Array in [[a, Vector2(1.0, 0.0)], [p2, Vector2(0.0, 1.0)], [p1, Vector2(0.0, 0.0)]]:
		_verts.append(entry[0])
		_norms.append(normal)
		_uvs.append(entry[1])
		_colors.append(color)


func _commit() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _norms
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_COLOR] = _colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_verts = PackedVector3Array()
	_norms = PackedVector3Array()
	_uvs = PackedVector2Array()
	_colors = PackedColorArray()
	return mesh
