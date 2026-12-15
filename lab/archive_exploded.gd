class_name ArchiveExploded
extends Node3D
## 网格爆炸图（38s 以后，docs/lab-notes/R1-archive.md）：盒内那对环的 3D 版。灰色半透明轮胎（xray_shell，乘法）、橙色内嵌（不透明）、白细线、三根尖针、胶带。
## 数据是看片量的（36.5s 正上方量半径和角度，39.5、45s 量高度和结构），粗版，结构和动势对就行。
## 坐标用盒面的 PC 坐标（x 向右、y 向下、h 距盒背，1 单位 = 600 PC），和 ArchiveCassette 同一个局部空间：挂在它下面。角度从 +x 转向 +y（画面下方）。

const PC_PER_UNIT := 600.0
const BOX_WIDTH_PC := 3000.0
const BOX_HEIGHT_PC := 2000.0
const BOX_MID_H := 75.0

@export var shell_material: ShaderMaterial
@export var orange_material: ShaderMaterial
@export var white_material: ShaderMaterial
## 平卷盘贴花的配方（film_xray）
@export var decal_material: ShaderMaterial

const BIG_CENTER := Vector2(1226.0, 1003.0)
const SMALL_CENTER := Vector2(2170.0, 667.0)
## 一整圈的分段
const SMOOTH_SEGMENTS := 128

## 灰壳：[圆心, 轮廓（半径, 高度, 权重）, 是否闭合, 从, 到, 分段, 竖条数]
const SHELLS := [
	# 大环：轮胎（顶面 + 外肩 + 底）
	[BIG_CENTER, [[345, 178, 0.8], [382, 196, 1.0], [470, 198, 1.0], [513, 190, 1.1], [540, 165, 1.4], [550, 125, 1.6], [545, 100, 1.4], [500, 88, 0.8], [360, 88, 0.6]], true, 0.0, 360.0, SMOOTH_SEGMENTS, 0.0],
	# 大环：内壁（往下收的漏斗）
	[BIG_CENTER, [[345, 178, 1.0], [320, 150, 1.4], [305, 105, 1.6], [300, 62, 1.6], [330, 44, 1.2], [380, 40, 0.7]], false, 0.0, 360.0, SMOOTH_SEGMENTS, 0.0],
	# 大环：下层法兰
	[BIG_CENTER, [[380, 34, 0.3], [548, 34, 0.4], [556, 44, 1.0], [552, 62, 1.0], [500, 72, 0.6]], false, 0.0, 360.0, SMOOTH_SEGMENTS, 0.0],
	# 大环：腰上的格栅
	[BIG_CENTER, [[544, 66, 0.9], [548, 104, 0.9]], false, 0.0, 360.0, SMOOTH_SEGMENTS, 260.0],
	# 小环：轮胎
	[SMALL_CENTER, [[218, 165, 0.8], [240, 186, 1.0], [300, 188, 1.0], [348, 180, 1.2], [362, 150, 1.5], [366, 118, 1.5], [350, 92, 1.0], [222, 92, 0.7]], true, 0.0, 360.0, SMOOTH_SEGMENTS, 0.0],
	# 小环：内壁，一圈一圈往下收
	[SMALL_CENTER, [[218, 165, 1.0], [190, 118, 1.6], [150, 84, 1.8], [122, 62, 1.8], [100, 38, 1.6]], false, 0.0, 360.0, SMOOTH_SEGMENTS, 0.0],
	[SMALL_CENTER, [[150, 84, 0.9], [235, 84, 0.7]], false, 0.0, 360.0, SMOOTH_SEGMENTS, 0.0],
	[SMALL_CENTER, [[122, 62, 0.9], [240, 58, 0.7]], false, 0.0, 360.0, SMOOTH_SEGMENTS, 0.0],
	# 小环：下层法兰
	[SMALL_CENTER, [[100, 34, 0.3], [352, 34, 0.4], [360, 46, 1.0], [356, 66, 1.0], [320, 76, 0.6]], false, 0.0, 360.0, SMOOTH_SEGMENTS, 0.0],
]

## 橙色：[圆心, 内半径, 外半径, 下, 上, 从, 到, 分段, 亮度]。大环外面那条是折线（分段少），一层一层错开
const ORANGES := [
	[BIG_CENTER, 345.0, 378.0, 118.0, 168.0, 136.0, 251.0, 48, 1.0],
	[BIG_CENTER, 538.0, 562.0, 38.0, 46.0, 0.0, 128.0, 12, 0.95],
	[BIG_CENTER, 536.0, 560.0, 52.0, 60.0, 2.0, 126.0, 12, 0.95],
	[BIG_CENTER, 534.0, 558.0, 66.0, 74.0, 4.0, 124.0, 12, 0.95],
	[SMALL_CENTER, 180.0, 235.0, 112.0, 140.0, 0.0, 360.0, SMOOTH_SEGMENTS, 0.82],
	[SMALL_CENTER, 336.0, 354.0, 42.0, 49.0, 10.0, 205.0, 48, 0.72],
	[SMALL_CENTER, 334.0, 352.0, 55.0, 62.0, 12.0, 203.0, 48, 0.72],
	[SMALL_CENTER, 332.0, 350.0, 68.0, 75.0, 14.0, 201.0, 48, 0.72],
]

## 白细线：[圆心, 半径, 高度]
const WHITE_RINGS := [
	[Vector2(1239.0, 1003.0), 513.0, 192.0],
	[Vector2(1226.0, 1003.0), 382.0, 198.0],
	[Vector2(2171.0, 662.0), 348.0, 182.0],
	[Vector2(2170.0, 672.0), 220.0, 188.0],
]
## 贴着地面的一圈细线，比顶面的细
const FLOOR_RINGS := [
	[BIG_CENTER, 576.0, 33.0],
	[SMALL_CENTER, 382.0, 33.0],
]
const FLOOR_RING_WIDTH := 1.4
const WHITE_LINE_WIDTH := 3.2
const WHITE_LINE_THICKNESS := 1.6

## 胶带：从大环前面绕到小环左边的一条宽带，白边。路径（PC x, y, 高度）是 36.5s 正上方量位置、39.5s 量高度的
const RIBBON_PATH := [
	[1090.0, 1540.0, 150.0], [1320.0, 1540.0, 158.0], [1544.0, 1490.0, 168.0], [1700.0, 1385.0, 176.0], [1830.0, 1235.0, 182.0],
	[1905.0, 1060.0, 186.0], [1930.0, 880.0, 186.0], [1880.0, 700.0, 184.0],
]
const RIBBON_HALF_WIDTH := 58.0
const RIBBON_DENSITY := 2.2
## 上面那条切线（两环顶上连着的细线，模型里的物件）
const TAPE_LINE_PARTS: PackedStringArray = ["Tape_TopTangent"]
const TAPE_LINE_LIFT_PC := 138.0
## 平的卷盘贴在顶面上（盒内卷盘的透射比，量自 35s），细节全靠它。淡入时从卷盘的高度抬到这里
const DECAL_PARTS: PackedStringArray = ["Reel_Big", "Reel_Small"]
## 胶带、折纸小件也有平的版本，换到 3D 的过程中接着显示。不抬高
const DECAL_FLAT_PARTS: PackedStringArray = ["Tape_Band", "Tape_Band2", "Tape_BotTangent", "Fin0_Wing", "Fin0_Plate", "Fin1_Wing", "Fin1_Plate", "Fin2_Wing", "Fin2_Plate"]
## 贴着地面的细矩形线，一直在
const FLOOR_LINE_PARTS: PackedStringArray = ["ThinLine"]
const THIN_LINE_GAIN := 0.5
const FLAT_DECAL_GAMMA := 0.45
const DECAL_LIFT_PC := 145.0
## strength 过了这个比例才开始抬
const DECAL_LIFT_FROM := 0.0
const CLARITY_PARAMETER := &"clarity"

## 尖针：盘面位置（PC，折纸小件的位置）和高度的比例
const SPIRES := [
	[Vector2(559.0, 774.0), 0.75],
	[Vector2(520.0, 1190.0), 0.75],
	[Vector2(706.0, 1247.0), 1.0],
]
## 尖针的轮廓（半径, 高度）：下半一根针，中间一个节，上半一根更细的针
const SPIRE_PROFILE := [[2.0, 34.0], [5.0, 110.0], [7.0, 370.0], [10.0, 400.0], [20.0, 412.0], [24.0, 440.0], [15.0, 472.0], [7.0, 495.0], [5.0, 610.0], [1.0, 770.0]]
const SPIRE_SEGMENTS := 6
const SPIRE_FLATTEN := 1.6
const SPIRE_DENSITY := 0.9
## 尖针和环之间的横杆：高度、粗细
const SPIRE_BAR_HEIGHT := 150.0
const SPIRE_BAR_WIDTH := 7.0

var strength: float = 1.0:
	set(value):
		strength = value
		_apply_strength()
## 平卷盘贴花：0 看不见（高度在卷盘原来的位置），1 正常
var decal_strength: float = 1.0:
	set(value):
		decal_strength = value
		_apply_decal()

var _shells: Array[ShaderMaterial] = []
var _solids: Array[MeshInstance3D] = []
var _decals: Array[MeshInstance3D] = []
var _flat_decals: Array[MeshInstance3D] = []
var _floor_lines: Array[MeshInstance3D] = []
var _floor_line_recipe: ShaderMaterial = null
var _flat_decal_recipe: ShaderMaterial = null


func _ready() -> void:
	for entry: Array in SHELLS:
		_add_shell(entry)
	for entry: Array in ORANGES:
		_add_orange(entry)
	for entry: Array in WHITE_RINGS:
		_add_white_ring(entry[0], entry[1], entry[2], WHITE_LINE_WIDTH)
	for entry: Array in FLOOR_RINGS:
		_add_white_ring(entry[0], entry[1], entry[2], FLOOR_RING_WIDTH)
	_add_tape()
	_add_spires()
	_add_decals()
	_apply_strength()
	_apply_decal()


func _apply_strength() -> void:
	for recipe in _shells:
		recipe.set_shader_parameter(&"strength", strength)
	for solid in _solids:
		solid.transparency = 1.0 - strength
		solid.visible = strength > 0.0


func _apply_decal() -> void:
	if decal_material != null:
		decal_material.set_shader_parameter(&"strength", decal_strength)
	if _flat_decal_recipe != null:
		_flat_decal_recipe.set_shader_parameter(&"strength", decal_strength)
	for decal in _decals:
		decal.visible = decal_strength > 0.0
		decal.position.z = DECAL_LIFT_PC / PC_PER_UNIT * smoothstep(DECAL_LIFT_FROM, 1.0, strength)
	# 平的胶带、折纸小件在 3D 版淡入的时候走掉
	for flat in _flat_decals:
		flat.visible = decal_strength > 0.0 and strength < 1.0
	for line in _floor_lines:
		line.visible = decal_strength > 0.0


## PC 圆心 → 局部坐标（网格本身在 PC 里算好，整个节点按 1/600 缩放，y 翻过来）
func _center_transform(center: Vector2) -> Transform3D:
	var basis_pc := Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, -1.0, 0.0), Vector3(0.0, 0.0, 1.0)).scaled(Vector3.ONE / PC_PER_UNIT)
	var origin := Vector3((center.x - BOX_WIDTH_PC * 0.5) / PC_PER_UNIT, (BOX_HEIGHT_PC - center.y) / PC_PER_UNIT, -BOX_MID_H / PC_PER_UNIT)
	return Transform3D(basis_pc, origin)


func _add_shell(entry: Array) -> void:
	var points: Array = entry[1]
	var profile := PackedVector2Array()
	var weights := PackedFloat32Array()
	for point: Array in points:
		profile.append(Vector2(point[0], point[1]))
		weights.append(point[2])
	var recipe := shell_material.duplicate() as ShaderMaterial
	recipe.set_shader_parameter(&"stripe_count", entry[6])
	_shells.append(recipe)
	_add_mesh(VtRevolveMesh.build(profile, entry[3], entry[4], entry[5], entry[2], weights), _center_transform(entry[0]), recipe)


func _add_orange(entry: Array) -> void:
	var mesh := VtRevolveMesh.build(VtRevolveMesh.rectangle_profile(entry[1], entry[2], entry[3], entry[4]), entry[5], entry[6], entry[7], true, PackedFloat32Array(), true)
	var recipe := orange_material
	if entry[8] != 1.0:
		recipe = orange_material.duplicate() as ShaderMaterial
		var color: Color = orange_material.get_shader_parameter(&"base_color")
		recipe.set_shader_parameter(&"base_color", Color(color.r * entry[8], color.g * entry[8], color.b * entry[8]))
	_solids.append(_add_mesh(mesh, _center_transform(entry[0]), recipe))


func _add_white_ring(center: Vector2, radius: float, height: float, width: float) -> void:
	var half_width := width * 0.5
	var mesh := VtRevolveMesh.build(VtRevolveMesh.rectangle_profile(radius - half_width, radius + half_width, height, height + WHITE_LINE_THICKNESS), 0.0, 360.0, SMOOTH_SEGMENTS, true)
	_solids.append(_add_mesh(mesh, _center_transform(center), white_material))


func _add_tape() -> void:
	var control := PackedVector3Array()
	for point: Array in RIBBON_PATH:
		control.append(Vector3(point[0], point[1], point[2]))
	var path := VtRibbonMesh.smooth_path(control)
	# 路径在 PC 里（y 向下），和卷盘一样整体翻过来
	var whole := _center_transform(Vector2.ZERO)
	var recipe := shell_material.duplicate() as ShaderMaterial
	recipe.set_shader_parameter(&"density", (shell_material.get_shader_parameter(&"density") as float) * RIBBON_DENSITY)
	_shells.append(recipe)
	_add_mesh(VtRibbonMesh.build(path, RIBBON_HALF_WIDTH), whole, recipe)
	for sign_value: float in [-1.0, 1.0]:
		var edge := VtRibbonMesh.offset_path(path, RIBBON_HALF_WIDTH * sign_value)
		_solids.append(_add_mesh(VtRibbonMesh.build(edge, WHITE_LINE_WIDTH * 0.5), whole, white_material))
	var meshes := ArchiveCassette.model_meshes()
	var line_lifted := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, TAPE_LINE_LIFT_PC / PC_PER_UNIT))
	for part in TAPE_LINE_PARTS:
		if meshes.has(part):
			_solids.append(_add_mesh(meshes[part], line_lifted, white_material))


## 平的胶带、折纸小件比卷盘淡（闭合薄片叠了好几层）
func _flat_recipe() -> ShaderMaterial:
	if _flat_decal_recipe == null:
		_flat_decal_recipe = decal_material.duplicate() as ShaderMaterial
		_flat_decal_recipe.set_shader_parameter(&"clear_gamma", FLAT_DECAL_GAMMA)
	return _flat_decal_recipe


func _add_decals() -> void:
	if decal_material == null:
		return
	var meshes := ArchiveCassette.model_meshes()
	for part in DECAL_PARTS:
		if meshes.has(part):
			var decal := _add_mesh(meshes[part], Transform3D.IDENTITY, decal_material)
			decal.set_instance_shader_parameter(CLARITY_PARAMETER, 1.0)
			_decals.append(decal)
	for part in DECAL_FLAT_PARTS:
		if meshes.has(part):
			var flat := _add_mesh(meshes[part], Transform3D.IDENTITY, _flat_recipe())
			flat.set_instance_shader_parameter(CLARITY_PARAMETER, 1.0)
			_flat_decals.append(flat)
	_floor_line_recipe = decal_material.duplicate() as ShaderMaterial
	_floor_line_recipe.set_shader_parameter(&"clear_gamma", THIN_LINE_GAIN)
	for part in FLOOR_LINE_PARTS:
		if meshes.has(part):
			var line := _add_mesh(meshes[part], Transform3D.IDENTITY, _floor_line_recipe)
			line.set_instance_shader_parameter(CLARITY_PARAMETER, 1.0)
			_floor_lines.append(line)


func _add_spires() -> void:
	var profile := PackedVector2Array()
	var weights := PackedFloat32Array()
	for point: Array in SPIRE_PROFILE:
		profile.append(Vector2(point[0], point[1]))
		weights.append(1.0)
	var mesh := VtRevolveMesh.build(profile, 0.0, 360.0, SPIRE_SEGMENTS, false, weights)
	for entry: Array in SPIRES:
		var recipe := shell_material.duplicate() as ShaderMaterial
		recipe.set_shader_parameter(&"density", (shell_material.get_shader_parameter(&"density") as float) * SPIRE_DENSITY)
		_shells.append(recipe)
		var placed := _center_transform(entry[0])
		placed.basis = placed.basis * Basis.from_scale(Vector3(SPIRE_FLATTEN, 1.0, entry[1]))
		_add_mesh(mesh, placed, recipe)
		_add_spire_bar(entry[0])


## 横杆：从尖针到大环外缘的一根细条
func _add_spire_bar(spire: Vector2) -> void:
	var to_ring := (BIG_CENTER - spire)
	var length := to_ring.length() - 500.0
	var box := BoxMesh.new()
	box.size = Vector3(length, SPIRE_BAR_WIDTH, SPIRE_BAR_WIDTH)
	var recipe := shell_material.duplicate() as ShaderMaterial
	recipe.set_shader_parameter(&"density", (shell_material.get_shader_parameter(&"density") as float) * SPIRE_DENSITY)
	_shells.append(recipe)
	var middle := spire + to_ring.normalized() * length * 0.5
	var placed := _center_transform(middle)
	placed.basis = placed.basis * Basis(Vector3.BACK, to_ring.angle())
	placed.origin.z += SPIRE_BAR_HEIGHT / PC_PER_UNIT
	_add_mesh(box, placed, recipe)


func _add_mesh(mesh: Mesh, placed: Transform3D, recipe: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.transform = placed
	instance.material_override = recipe
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return instance
