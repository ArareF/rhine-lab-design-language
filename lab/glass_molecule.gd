@tool
class_name GlassMolecule
extends Node3D
## 玻璃分子（金帧 pv_0138）：原子是实心玻璃球，键是细玻璃管，管在接球处渐粗成颈，像液体拉出来的。
## 球、管、颈都在运行时生成，不存进场景。材质用 glass_bead，透镜半径按实例设置。
## 材质开液体模式时（docs/lab-notes/F7-molecule-liquid.md）要的逐部件参数也在这里按实例设置：
## 形状（球 / 回转体）、噪声种子、每个球的气泡。颈上的环纹是几何（neck_rings > 0 才做，默认不做；ringed_necks 可以只点名几根颈，其余只留领子）。

## 球的经纬分段
const SPHERE_RADIAL_SEGMENTS: int = 48
const SPHERE_RINGS: int = 24
## 管和颈的圆周分段
const TUBE_RADIAL_SEGMENTS: int = 24
## 颈的宽端埋进球面的深度（占颈半径的比例），让接缝藏在球里
const NECK_EMBED: float = 0.5
## 两向量接近反向时，最短弧旋转没有定义，改用这根轴转 180°
const FLIP_AXIS := Vector3.RIGHT
const PARALLEL_EPS: float = 1.0e-4
## 液体模式的部件形状（对应着色器的 liquid_kind）
const LIQUID_KIND_SPHERE: float = 0.0
const LIQUID_KIND_LATHE: float = 1.0
## 每个部件的噪声种子间隔（无理数，避免重样）
const LIQUID_SEED_STEP: float = 3.7183
## 一个球最多几个气泡（对应着色器的 bubble_a、bubble_b）
const MAX_BUBBLES_PER_ATOM: int = 2
const BUBBLE_PARAMS: Array[StringName] = [&"bubble_a", &"bubble_b"]
## 带环纹的颈沿轴的分段
const NECK_RING_AXIAL_SEGMENTS: int = 96

## 原子中心（本节点的局部坐标）
@export var atoms: PackedVector3Array = PackedVector3Array():
	set(value):
		atoms = value
		_rebuild_if_ready()
## 键：每两个数是一对原子下标
@export var bonds: PackedInt32Array = PackedInt32Array():
	set(value):
		bonds = value
		_rebuild_if_ready()
## 逐根键的管半径；缺省的用 bond_radius
@export var bond_radii: PackedFloat32Array = PackedFloat32Array():
	set(value):
		bond_radii = value
		_rebuild_if_ready()
@export var atom_radius: float = 0.45:
	set(value):
		atom_radius = maxf(value, 0.001)
		_rebuild_if_ready()
## 逐个原子的球半径；缺省的用 atom_radius
@export var atom_radii: PackedFloat32Array = PackedFloat32Array():
	set(value):
		atom_radii = value
		_rebuild_if_ready()
@export var bond_radius: float = 0.065:
	set(value):
		bond_radius = maxf(value, 0.001)
		_rebuild_if_ready()
## 颈在接球处的半径和长度
@export var neck_radius: float = 0.16:
	set(value):
		neck_radius = maxf(value, 0.001)
		_rebuild_if_ready()
@export var neck_length: float = 0.3:
	set(value):
		neck_length = maxf(value, 0.001)
		_rebuild_if_ready()
## 颈上的环纹（靠球的那段）：几道、占颈长的多少、每道凹进去多少（占当地半径）。0 道就是原来的光滑圆台
@export var neck_rings: int = 0:
	set(value):
		neck_rings = maxi(value, 0)
		_rebuild_if_ready()
@export var neck_ring_span: float = 0.35:
	set(value):
		neck_ring_span = clampf(value, 0.0, 1.0)
		_rebuild_if_ready()
@export var neck_ring_depth: float = 0.12:
	set(value):
		neck_ring_depth = clampf(value, 0.0, 0.9)
		_rebuild_if_ready()
## 只给哪些颈做完整环纹：每两个数是（颈所在的原子, 键另一头的原子）。留空就是每根颈都做 neck_rings 道；
## 不空时，没列出的颈只做 collar_rings 道（领子），每道的宽度、深度和环纹一样
@export var ringed_necks: PackedInt32Array = PackedInt32Array():
	set(value):
		ringed_necks = value
		_rebuild_if_ready()
@export var collar_rings: int = 1:
	set(value):
		collar_rings = maxi(value, 0)
		_rebuild_if_ready()
## 气泡：bubble_atoms[i] 号原子里的一个气泡，bubbles[i] 的 xyz 是相对球心的位置、w 是半径，都以球半径为单位。
## 一个球最多 MAX_BUBBLES_PER_ATOM 个；只在材质开液体模式时画
@export var bubble_atoms: PackedInt32Array = PackedInt32Array():
	set(value):
		bubble_atoms = value
		_rebuild_if_ready()
@export var bubbles: PackedVector4Array = PackedVector4Array():
	set(value):
		bubbles = value
		_rebuild_if_ready()
@export var material: Material:
	set(value):
		material = value
		_rebuild_if_ready()
## 生成的球、管、颈所在的渲染层：镜头可以用灯的 light_cull_mask 只给玻璃打高光
@export_flags_3d_render var layers: int = 1:
	set(value):
		layers = value
		_rebuild_if_ready()
## 投影用的渲染层：不为 0 时每个部件多一个只投影、不显示的替身放在这一层（部件本身不投影）。
## 灯用 shadow_caster_mask 选这一层，就只有这盏灯拿分子投影（docs/lab-notes/F8-molecule-studio.md）
@export_flags_3d_render var shadow_layers: int = 0:
	set(value):
		shadow_layers = value
		_rebuild_if_ready()
## 替身的材质：要不透明（透明材质不进阴影图），比如 addons/vitrine/shaders/shadow_proxy.gdshader
@export var shadow_material: Material:
	set(value):
		shadow_material = value
		_rebuild_if_ready()

var _parts: Array[MeshInstance3D] = []
var _shadow_parts: Array[MeshInstance3D] = []


func _ready() -> void:
	_rebuild()


func _rebuild_if_ready() -> void:
	if is_node_ready():
		_rebuild()


func _rebuild() -> void:
	for part in _parts + _shadow_parts:
		part.queue_free()
	_parts.clear()
	_shadow_parts.clear()
	for index in atoms.size():
		var sphere := SphereMesh.new()
		var radius := _atom_radius_of(index)
		sphere.radius = radius
		sphere.height = radius * 2.0
		sphere.radial_segments = SPHERE_RADIAL_SEGMENTS
		sphere.rings = SPHERE_RINGS
		var part := _add_part(sphere, Transform3D(Basis.IDENTITY, atoms[index]), radius, LIQUID_KIND_SPHERE)
		_set_bubbles(part, index)
	var pair := 0
	for start in range(0, bonds.size() - 1, 2):
		var from_index := bonds[start]
		var to_index := bonds[start + 1]
		if from_index < 0 or to_index < 0 or from_index >= atoms.size() or to_index >= atoms.size():
			push_error("玻璃分子：第 %d 根键的原子下标越界" % pair)
		else:
			var radius := bond_radii[pair] if pair < bond_radii.size() else bond_radius
			_add_bond(from_index, to_index, radius)
		pair += 1


func _atom_radius_of(index: int) -> float:
	return atom_radii[index] if index < atom_radii.size() else atom_radius


## 一根键：球心到球心的管（两端藏在球里），加两端的颈
func _add_bond(from_index: int, to_index: int, radius: float) -> void:
	var from := atoms[from_index]
	var to := atoms[to_index]
	var direction := (to - from).normalized()
	var tube := CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = from.distance_to(to)
	tube.radial_segments = TUBE_RADIAL_SEGMENTS
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	var length := from.distance_to(to)
	var tube_part := _add_part(tube, Transform3D(_basis_along(direction), (from + to) * 0.5), radius, LIQUID_KIND_LATHE)
	# 两端的球（本地 Y 轴上的球心和半径），着色器的厚壁圆柱求交要知道管子在哪儿走到头
	tube_part.set_instance_shader_parameter("tube_ends", Vector4(-length * 0.5, _atom_radius_of(from_index), length * 0.5, _atom_radius_of(to_index)))
	var neck_wide := maxf(neck_radius, radius)
	for end: Array in [[from_index, to_index, direction], [to_index, from_index, -direction]]:
		var atom_index: int = end[0]
		var outward: Vector3 = end[2]
		var atom_radius_here := _atom_radius_of(atom_index)
		var start := atoms[atom_index] + outward * (atom_radius_here - neck_wide * NECK_EMBED)
		var rings := _rings_of_neck(atom_index, end[1])
		var neck: Mesh
		if rings > 0:
			# 每道槽占的颈长不变，道数少就只占靠球的那一小段
			var span := neck_ring_span * float(rings) / float(neck_rings)
			neck = _ringed_neck(neck_wide, radius, atom_radius_here, rings, span)
		else:
			var cone := CylinderMesh.new()
			cone.bottom_radius = neck_wide
			cone.top_radius = radius
			cone.height = neck_length
			cone.radial_segments = TUBE_RADIAL_SEGMENTS
			cone.rings = 1
			cone.cap_top = false
			cone.cap_bottom = false
			neck = cone
		var neck_part := _add_part(neck, Transform3D(_basis_along(outward), start + outward * neck_length * 0.5),
				(neck_wide + radius) * 0.5, LIQUID_KIND_LATHE)
		# 颈的本地原点在颈长的正中：自己那个球心在 −(颈长/2 + 球心到颈起点)，另一头的球心再往前一根键长
		var own_y := -(neck_length * 0.5 + atom_radius_here - neck_wide * NECK_EMBED)
		neck_part.set_instance_shader_parameter("tube_ends", Vector4(own_y, atom_radius_here, own_y + length, _atom_radius_of(end[1])))


## atom_index 号原子上、朝 other_index 那根颈的环纹道数
func _rings_of_neck(atom_index: int, other_index: int) -> int:
	if neck_rings == 0 or ringed_necks.is_empty():
		return neck_rings
	for i in range(0, ringed_necks.size() - 1, 2):
		if ringed_necks[i] == atom_index and ringed_necks[i + 1] == other_index:
			return neck_rings
	return mini(collar_rings, neck_rings)


## 带环纹的颈：和光滑的圆台同样的尺寸、同样沿本地 Y 居中（宽端在 −Y）。
## 环纹从颈露出球面的地方开始，占 span 的颈长，rings 道，每道是半径往里凹 neck_ring_depth 的余弦槽
func _ringed_neck(wide: float, narrow: float, atom_radius_here: float, rings: int, span: float) -> ArrayMesh:
	# 颈的宽端埋在球里 wide·NECK_EMBED；在半径 wide 处，球面比球的最高点低 R − √(R² − wide²)
	var sag := atom_radius_here - sqrt(maxf(atom_radius_here * atom_radius_here - wide * wide, 0.0))
	var ring_from := maxf(wide * NECK_EMBED - sag, 0.0) / neck_length
	var ring_to := minf(ring_from + span, 1.0)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var columns := TUBE_RADIAL_SEGMENTS + 1
	var ds := 1.0 / NECK_RING_AXIAL_SEGMENTS
	for row in NECK_RING_AXIAL_SEGMENTS + 1:
		var s := float(row) * ds
		var rho := _neck_profile(s, wide, narrow, ring_from, ring_to, rings)
		# 母线斜率 dρ/dy（数值差分），法线 ∝ (cos, −dρ/dy, sin)
		var slope := (_neck_profile(minf(s + ds * 0.5, 1.0), wide, narrow, ring_from, ring_to, rings)
				- _neck_profile(maxf(s - ds * 0.5, 0.0), wide, narrow, ring_from, ring_to, rings)) / (neck_length * ds)
		var y := (s - 0.5) * neck_length
		for column in columns:
			var angle := TAU * float(column) / TUBE_RADIAL_SEGMENTS
			var around := Vector3(cos(angle), 0.0, sin(angle))
			vertices.append(around * rho + Vector3(0.0, y, 0.0))
			normals.append((around - Vector3(0.0, slope, 0.0)).normalized())
	for row in NECK_RING_AXIAL_SEGMENTS:
		for column in TUBE_RADIAL_SEGMENTS:
			var a := row * columns + column
			var b := a + columns
			indices.append_array([a, a + 1, b, b, a + 1, b + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## 颈在 s（0 宽端、1 窄端）处的半径：圆台的线性收窄，环纹段乘上余弦槽
func _neck_profile(s: float, wide: float, narrow: float, ring_from: float, ring_to: float, rings: int) -> float:
	var rho := lerpf(wide, narrow, s)
	if rings > 0 and s > ring_from and s < ring_to:
		var phase := (s - ring_from) / (ring_to - ring_from) * float(rings)
		rho *= 1.0 - neck_ring_depth * (0.5 - 0.5 * cos(TAU * phase))
	return rho


## CylinderMesh 沿本地 Y 轴；返回把 Y 轴转到 direction 的基
func _basis_along(direction: Vector3) -> Basis:
	if direction.dot(Vector3.UP) < -1.0 + PARALLEL_EPS:
		return Basis(FLIP_AXIS, PI)
	return Basis(Quaternion(Vector3.UP, direction))


func _add_part(mesh: Mesh, part_transform: Transform3D, lens_radius: float, liquid_kind: float) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.transform = part_transform
	part.material_override = material
	part.layers = layers
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	part.set_instance_shader_parameter("lens_radius", lens_radius)
	part.set_instance_shader_parameter("liquid_kind", liquid_kind)
	part.set_instance_shader_parameter("liquid_seed", float(_parts.size()) * LIQUID_SEED_STEP)
	_parts.append(part)
	if shadow_layers != 0:
		# 替身用不透明的投影材质（透明材质不进阴影图）
		var caster := MeshInstance3D.new()
		caster.mesh = mesh
		caster.transform = part_transform
		caster.material_override = shadow_material
		caster.layers = shadow_layers
		caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		add_child(caster)
		_shadow_parts.append(caster)
	return part


## 把 atom_index 号原子的气泡（最多 MAX_BUBBLES_PER_ATOM 个）设给它的球
func _set_bubbles(part: MeshInstance3D, atom_index: int) -> void:
	var slot := 0
	for i in mini(bubble_atoms.size(), bubbles.size()):
		if bubble_atoms[i] != atom_index:
			continue
		if slot >= MAX_BUBBLES_PER_ATOM:
			push_error("玻璃分子：%d 号原子的气泡超过 %d 个，多的不画" % [atom_index, MAX_BUBBLES_PER_ATOM])
			return
		part.set_instance_shader_parameter(BUBBLE_PARAMS[slot], bubbles[i])
		slot += 1
