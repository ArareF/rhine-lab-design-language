class_name ArchiveArray
extends MultiMeshInstance3D
## 档案阵列：从档案盒模型里取外壳（Cover、Block、两颗螺丝，和 Blender 的 UNIT_PARTS 一样）合成一个多表面网格，用 MultiMesh 排开。
## 排布两种来源：layout_file 非空时读解算结果（tools/blender/shots/ 下的 0026.json、0024.json），位置相对抽出盒；
## 否则是网格 + 波浪：档案盒正面朝 +Z，同一通道沿 Z 排列，通道之间沿 X 排开，阵列中心在原点，盒底在 y = 0（未加波浪时）。
## 网格排布可以在两排档案盒之间加一条金色导光带（strip_slot）。
## 每块盒子的 INSTANCE_CUSTOM = (k, 排号, 发光条强度, tile 序号)，着色器用（frosted_resin_translucent、baked_light）。
## 网格排布里 k 是沿通道到中心的序号，排号是通道号。
## bake_file 非空时光是烘好的（docs/lab-notes/cassette-bake.md）：所有表面用 baked_light 的配方，不建点光。

## 外壳部件在模型里的物件名，每个部件的表面都进合成网格
const PART_COVER := "Cover"
const PART_BLOCK := "Block"
const PART_SCREWS: PackedStringArray = ["Screw_TR", "Screw_BL"]
const MATERIAL_SCREW_SLOT := "M_ScrewSlot"

const PC_PER_UNIT := 600.0
const BOX_WIDTH_PC := 3000.0
const BOX_HEIGHT_PC := 2000.0

## 烘好的图集没有或和排布对不上时，报错里写的生成办法
const BAKE_HELP := "在项目根目录运行 tools/blender/bake_shot.py（用法见文件头）烘 tile，再 --assemble 拼图集、--lines 乘刻线"
const BAKE_ATLAS_PARAMETER := &"light_atlas"
const BAKE_ATLAS_B_PARAMETER := &"light_atlas_b"
const ATLAS_MIX_PARAMETER := &"atlas_mix"
const PAPER_LIGHT_PARAMETER := &"paper_light"
const PAPER_AMOUNT_PARAMETER := &"paper_amount"
const PAPER_RENDER_PRIORITY := 3
const BAKE_GRID_PARAMETER := &"atlas_grid"
## 标签在模型里的物件名、标签配方的贴图参数
const PART_LABEL := "Label"
const LABEL_TEXTURE_PARAMETER := &"label_texture"
## 标签跟阵列一起淡出：这几个参数从 cover_material 抄过来，不另存（vt_screen_fade）
const FADE_PARAMETERS: Array[StringName] = [&"fade_strength", &"fade_center", &"fade_axes", &"fade_power", &"fade_range"]

@export_group("材质")
@export var cover_material: Material
@export var block_material: Material
@export var fastener_material: Material
@export var fastener_slot_material: Material

@export_group("排布文件")
## 解算出的摆放（JSON）。非空时下面的排布、波浪不起作用
@export_file("*.json") var layout_file: String = ""
## 排布文件里带发光条的盒子："排号,k" → 强度。不烘的镜头用，点光近似（数值是第六轮配方留下的：近处一块全亮，远处一块 0.231）；烘好的镜头光在图集里，不用它
@export var core_plates: Dictionary = {}
## 烘好的光照图集（PNG，只和排布文件一起用），旁边同名 JSON 记网格、盒子数和每块盒子的 tile 序号
@export_file("*.png") var bake_file: String = ""
## 第二张烘好的图集（运动镜头用）：和 bake_file 同样的网格、同样的 tile 序号，混合比例是配方的 atlas_mix。空的话不用
@export_file("*.png") var bake_file_b: String = ""
## 第三张（运动镜头用，同样的网格、tile 序号）：set_atlas_position 走到 1 以后往这张混。空的话不用
@export_file("*.png") var bake_file_c: String = ""
## 每块盒子面上的标签（第二个 MultiMesh，只和排布文件一起用，不进烘焙）。配方是 label_ink，淡出跟 cover_material。空的话不画
@export var label_material: Material

@export_group("导光带")
## 金色导光带夹在第 strip_slot 个和第 strip_slot + 1 个档案盒之间的缝里，沿盒宽方向（X）横穿所有通道，
## 高度随波浪起伏；< 0 不生成。缝里能直接看到一段，被前面档案盒挡住的部分靠盒体透光（抖动透明）
## 和沿线点光把树脂从内部照亮被看到。pv_0024 左侧那道光带和盒体同向斜上，所以沿盒宽而不是沿通道。
@export var strip_slot: int = -1
## 离盒底的高度
@export var strip_height: float = 3.0
## 截面边长
@export var strip_thickness: float = 0.05
@export var strip_material: Material
## 沿导光带每隔多远放一盏点光；<= 0 不放灯
@export var strip_light_spacing: float = 1.0
@export var strip_light_color: Color = Color(1.0, 0.9, 0.7)
@export var strip_light_energy: float = 0.4
@export var strip_light_range: float = 1.4

@export_group("排布")
@export var channel_count: int = 7
@export var cassettes_per_channel: int = 40
## 相邻通道中心距（档案盒宽 5）
@export var channel_pitch: float = 5.2
## 同一通道内相邻档案盒的间距
@export var cassette_pitch: float = 0.62

@export_group("波浪")
## 静态高度起伏 = 跨通道（沿 X）的余弦 + 沿通道（沿 Z）的正弦，两个分量独立。
## 幅度为世界单位；波长 <= 0 表示该分量不起伏。相位为弧度，跨通道分量相位 0 时波峰在 x = 0。
@export var wave_across_amplitude: float = 0.4
@export var wave_across_length: float = 40.0
@export var wave_across_phase: float = 0.0
@export var wave_along_amplitude: float = 0.4
@export var wave_along_length: float = 16.0
@export var wave_along_phase: float = 0.0


## 导光带沿 X 的采样间距（世界单位），足够让它平滑地随波浪起伏
const STRIP_SAMPLE_STEP := 0.5
## 导光带点光不产生高光：它表现的是透进树脂的光；有高光时一排点光会在每根圆顶上拉出一条细亮线
const STRIP_LIGHT_SPECULAR := 0.0

## 排布文件摆出来的盒子，set_plate_dy 用：世界原点的 dy，每个实例在 plates 里的序号、位置
var _origin_dy: float = 0.0
var _plate_of_instance: PackedInt32Array = []
var _instance_positions: PackedVector3Array = []
var _labels: MultiMeshInstance3D = null
## 烘好的配方（同一份配方的表面共用一个副本）和标签的配方，set_recipe_parameter 用
var _recipes: Array[ShaderMaterial] = []
var _label_recipe: ShaderMaterial = null
## 这个阵列的几张图集（bake_file、bake_file_b、bake_file_c）和现在着色器里的是哪一对
var _atlases: Array[ImageTexture] = []
var _atlas_pair: int = 0
## 槽里那块盒子标签上的纸：网格、配方、它是第几个实例
var _paper: MeshInstance3D = null
var _paper_recipe: ShaderMaterial = null
var _paper_instance: int = -1


func _ready() -> void:
	var shell := _build_shell_mesh()
	if shell == null:
		return
	if layout_file.is_empty():
		multimesh = _build_grid_multimesh(shell)
		if strip_slot >= 0 and strip_slot < cassettes_per_channel - 1:
			_build_light_strip()
	else:
		multimesh = _build_layout_multimesh(shell)


## 每个档案盒的底部高度
func wave_height(x: float, z: float) -> float:
	var height := 0.0
	if wave_across_length > 0.0:
		height += wave_across_amplitude * cos(TAU * x / wave_across_length + wave_across_phase)
	if wave_along_length > 0.0:
		height += wave_along_amplitude * sin(TAU * z / wave_along_length + wave_along_phase)
	return height


func _build_shell_mesh() -> ArrayMesh:
	var meshes := ArchiveCassette.model_meshes()
	if meshes.is_empty():
		return null
	var parts: PackedStringArray = [PART_COVER, PART_BLOCK]
	parts.append_array(PART_SCREWS)
	var shell := ArrayMesh.new()
	for part in parts:
		if not meshes.has(part):
			push_error("档案盒模型里找不到外壳部件：%s" % part)
			return null
		var mesh: Mesh = meshes[part]
		for surface in mesh.get_surface_count():
			shell.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(surface))
			shell.surface_set_material(shell.get_surface_count() - 1, _surface_material(part, mesh.surface_get_material(surface)))
	return shell


func _surface_material(part: String, source: Material) -> Material:
	if part == PART_COVER:
		return cover_material
	if part == PART_BLOCK:
		return block_material
	return fastener_slot_material if source != null and source.resource_name == MATERIAL_SCREW_SLOT else fastener_material


## 导光带：方截面细条，沿 X 从第一个通道的左缘到最后一个通道的右缘，高度跟着波浪走；
## 沿线按间距放点光。都作为子节点加在阵列下面，坐标是阵列的局部坐标。
func _build_light_strip() -> void:
	var z := (_slot_z(strip_slot) + _slot_z(strip_slot + 1)) * 0.5
	var x_start := _channel_x(0) - channel_pitch * 0.5
	var x_end := _channel_x(channel_count - 1) + channel_pitch * 0.5
	var samples := ceili((x_end - x_start) / STRIP_SAMPLE_STEP)
	var half := strip_thickness * 0.5
	# 截面四个角（y, z 偏移），相邻两角构成一个侧面
	var corners: Array[Vector2] = [Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in samples:
		var x0 := lerpf(x_start, x_end, float(i) / samples)
		var x1 := lerpf(x_start, x_end, float(i + 1) / samples)
		var y0 := wave_height(x0, z) + strip_height
		var y1 := wave_height(x1, z) + strip_height
		for side in corners.size():
			var a := corners[side]
			var b := corners[(side + 1) % corners.size()]
			var p00 := Vector3(x0, y0 + a.x, z + a.y)
			var p01 := Vector3(x0, y0 + b.x, z + b.y)
			var p10 := Vector3(x1, y1 + a.x, z + a.y)
			var p11 := Vector3(x1, y1 + b.x, z + b.y)
			for vertex: Vector3 in [p00, p10, p11, p00, p11, p01]:
				surface.add_vertex(vertex)
	surface.generate_normals()
	var strip := MeshInstance3D.new()
	strip.name = "LightStrip"
	strip.mesh = surface.commit()
	strip.material_override = strip_material
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strip)
	if strip_light_spacing <= 0.0:
		return
	var light_count := int((x_end - x_start) / strip_light_spacing) + 1
	for i in light_count:
		var x := x_start + i * strip_light_spacing
		var light := OmniLight3D.new()
		light.light_color = strip_light_color
		light.light_energy = strip_light_energy
		light.omni_range = strip_light_range
		light.light_specular = STRIP_LIGHT_SPECULAR
		light.position = Vector3(x, wave_height(x, z) + strip_height, z)
		add_child(light)


func _channel_x(channel: int) -> float:
	return (channel - (channel_count - 1) * 0.5) * channel_pitch


func _slot_z(slot: int) -> float:
	return (slot - (cassettes_per_channel - 1) * 0.5) * cassette_pitch


func _new_multimesh(mesh: Mesh, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	return mm


func _build_grid_multimesh(mesh: Mesh) -> MultiMesh:
	var mm := _new_multimesh(mesh, channel_count * cassettes_per_channel)
	var index := 0
	for channel in channel_count:
		var x := _channel_x(channel)
		for slot in cassettes_per_channel:
			var z := _slot_z(slot)
			mm.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3(x, wave_height(x, z), z)))
			mm.set_instance_custom_data(index, Color(slot - (cassettes_per_channel - 1) * 0.5, channel, 0.0, 0.0))
			index += 1
	return mm


## 解算的摆放：世界偏移（PC）相对抽出盒 pulled，Godot (x, y, z) = (dx, −dy, −dz) / 600。
## 文件是唯一来源，不抄进场景
func _build_layout_multimesh(mesh: Mesh) -> MultiMesh:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(layout_file))
	if not parsed is Dictionary or not parsed.has("plates") or not parsed.has("pulled"):
		push_error("排布文件读不了：%s（%s）" % [layout_file, error_string(FileAccess.get_open_error())])
		return _new_multimesh(mesh, 0)
	var plates: Array = parsed["plates"]
	var pulled: Dictionary = parsed["pulled"]
	var tile_of_plate: Array = []
	if not bake_file.is_empty():
		tile_of_plate = _apply_bake(mesh, plates.size())
		if tile_of_plate.is_empty():
			return _new_multimesh(mesh, 0)
	var positions: Array[Vector3] = []
	var customs: Array[Color] = []
	for i in plates.size():
		var plate: Dictionary = plates[i]
		var offset := Vector3(
			float(plate["dx"]) - float(pulled["dx"]),
			-(float(plate["dy"]) - float(pulled["dy"])),
			-(float(plate["dz"]) - float(pulled["dz"]))) / PC_PER_UNIT
		var row := int(plate["r"])
		var k := int(plate["k"])
		var core: float = core_plates.get("%d,%d" % [row, k], 0.0)
		# 烘的时候完全在画外的盒子没有 tile，不画
		var tile := int(tile_of_plate[i]) if not tile_of_plate.is_empty() else 0
		if tile < 0:
			continue
		positions.append(offset)
		customs.append(Color(k, row, core, tile))
		_plate_of_instance.append(i)
		if core > 0.0 and tile_of_plate.is_empty():
			_build_core_lights(offset, core)
	var mm := _new_multimesh(mesh, positions.size())
	for i in positions.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, positions[i]))
		mm.set_instance_custom_data(i, customs[i])
	if label_material != null:
		_build_labels(positions)
	_origin_dy = float(pulled["dy"])
	_instance_positions = PackedVector3Array(positions)
	return mm


## 运行时改盒子的高度（array_timeline.gd 每帧调）：from、to 是按排布文件 plates 顺序的 dy（PC），按 weight 线性插值。
## 只动高度，x、z 不变；标签的 MultiMesh 一起动，都不重建
func set_plate_dy(from: PackedFloat32Array, to: PackedFloat32Array, weight: float) -> void:
	for i in _plate_of_instance.size():
		var plate := _plate_of_instance[i]
		var placed := _instance_positions[i]
		placed.y = -(lerpf(from[plate], to[plate], weight) - _origin_dy) / PC_PER_UNIT
		var transform_now := Transform3D(Basis.IDENTITY, placed)
		multimesh.set_instance_transform(i, transform_now)
		if _labels != null:
			_labels.multimesh.set_instance_transform(i, transform_now)


## 标签：第二个 MultiMesh，和盒子一样的摆放。贴图从模型里取（元件库不放原片衍生贴图）
func _build_labels(positions: Array[Vector3]) -> void:
	var meshes := ArchiveCassette.model_meshes()
	if not meshes.has(PART_LABEL):
		push_error("档案盒模型里找不到标签：%s" % PART_LABEL)
		return
	var mesh: Mesh = meshes[PART_LABEL]
	var recipe := label_material.duplicate() as ShaderMaterial
	recipe.set_shader_parameter(LABEL_TEXTURE_PARAMETER, ArchiveCassette.label_texture(mesh.surface_get_material(0)))
	for parameter in FADE_PARAMETERS:
		recipe.set_shader_parameter(parameter, (cover_material as ShaderMaterial).get_shader_parameter(parameter))
	var labels := MultiMeshInstance3D.new()
	labels.name = "Labels"
	labels.material_override = recipe
	labels.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	labels.multimesh = _new_multimesh(mesh, positions.size())
	for i in positions.size():
		labels.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, positions[i]))
	add_child(labels)
	_labels = labels
	_label_recipe = recipe


## 读烘好的图集，塞给网格每个表面的配方（复制一份，不改共用资源）。
## assets/local 有 .gdignore，load() 读不到，运行时直接读文件。文件没有或盒子数对不上就报错，不留回退路径。
## 返回每块盒子的 tile 序号（按 plates 的顺序，−1 表示没烘），出错返回空
func _apply_bake(mesh: ArrayMesh, plate_count: int) -> Array:
	var meta_path := bake_file.get_basename() + ".json"
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(meta_path))
	if not meta is Dictionary:
		push_error("烘好的图集读不了：%s。%s" % [meta_path, BAKE_HELP])
		return []
	if int(meta["plates"]) != plate_count:
		push_error("图集 %s 是 %d 块盒子，排布是 %d 块。%s" % [bake_file, int(meta["plates"]), plate_count, BAKE_HELP])
		return []
	var image := Image.load_from_file(ProjectSettings.globalize_path(bake_file))
	if image == null:
		push_error("烘好的图集读不了：%s。%s" % [bake_file, BAKE_HELP])
		return []
	image.generate_mipmaps()
	var atlas := ImageTexture.create_from_image(image)
	var grid := Vector2(meta["grid"][0], meta["grid"][1])
	var atlas_b: ImageTexture = null
	_atlases = [atlas]
	for extra_file: String in [bake_file_b, bake_file_c]:
		if extra_file.is_empty():
			continue
		var extra := _load_extra_atlas(extra_file, meta)
		if extra == null:
			return []
		_atlases.append(extra)
	if _atlases.size() > 1:
		atlas_b = _atlases[1]
	var copies: Dictionary[Material, ShaderMaterial] = {}
	for surface in mesh.get_surface_count():
		var source := mesh.surface_get_material(surface)
		if not copies.has(source):
			var recipe := source.duplicate() as ShaderMaterial
			recipe.set_shader_parameter(BAKE_ATLAS_PARAMETER, atlas)
			recipe.set_shader_parameter(BAKE_GRID_PARAMETER, grid)
			if atlas_b != null:
				recipe.set_shader_parameter(BAKE_ATLAS_B_PARAMETER, atlas_b)
			copies[source] = recipe
			_recipes.append(recipe)
		mesh.surface_set_material(surface, copies[source])
	return meta["tile_of_plate"]


## 后面几张图集：网格、tile 序号都要和第一张一样，对不上就报错
func _load_extra_atlas(path: String, meta: Dictionary) -> ImageTexture:
	var meta_extra: Variant = JSON.parse_string(FileAccess.get_file_as_string(path.get_basename() + ".json"))
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	if not meta_extra is Dictionary or image == null:
		push_error("图集读不了：%s。%s" % [path, BAKE_HELP])
		return null
	if meta_extra["grid"] != meta["grid"] or meta_extra["tile_of_plate"] != meta["tile_of_plate"]:
		push_error("图集 %s 和 %s 的网格、tile 序号不一样。%s" % [path, bake_file, BAKE_HELP])
		return null
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## 运行时在几张图集之间走（array_timeline.gd 每帧调）：position 0 是第一张，1 是第二张，2 是第三张，中间线性混。
## 着色器只有两个采样器，只在走到下一对的时候换贴图
func set_atlas_position(atlas_position: float) -> void:
	var last_pair := maxi(_atlases.size() - 2, 0)
	var pair := mini(int(atlas_position), last_pair)
	if pair != _atlas_pair and _atlases.size() > 1:
		_atlas_pair = pair
		set_recipe_parameter(BAKE_ATLAS_PARAMETER, _atlases[pair])
		set_recipe_parameter(BAKE_ATLAS_B_PARAMETER, _atlases[pair + 1])
	set_recipe_parameter(ATLAS_MIX_PARAMETER, clampf(atlas_position - pair, 0.0, 1.0))


## 给一块盒子的标签加一层纸（运动镜头，array_timeline.gd 调）：阵列标签平时只有墨，槽里那块被直接照亮时纸读得出来。颜色是烘出来的
func add_label_paper(row: int, k: int, color: Vector3, recipe: ShaderMaterial) -> void:
	var meshes := ArchiveCassette.model_meshes()
	if not meshes.has(PART_LABEL) or _labels == null:
		push_error("加标签纸要有标签：%s" % PART_LABEL)
		return
	var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(layout_file))
	var plates: Array = parsed["plates"]
	for i in _plate_of_instance.size():
		var plate: Dictionary = plates[_plate_of_instance[i]]
		if int(plate["r"]) == row and int(plate["k"]) == k:
			_paper_instance = i
	if _paper_instance < 0:
		push_error("排布里没有这块盒子：r=%d k=%d" % [row, k])
		return
	var mesh: Mesh = meshes[PART_LABEL]
	_paper_recipe = recipe.duplicate() as ShaderMaterial
	_paper_recipe.set_shader_parameter(LABEL_TEXTURE_PARAMETER, ArchiveCassette.label_texture(mesh.surface_get_material(0)))
	_paper_recipe.set_shader_parameter(PAPER_LIGHT_PARAMETER, color)
	# 画在墨那一层后面：纸自己带墨，盖上去正好是 mix(墨乘盒面, 纸乘墨, 比例)
	_paper_recipe.render_priority = PAPER_RENDER_PRIORITY
	_paper = MeshInstance3D.new()
	_paper.name = "LabelPaper"
	_paper.mesh = mesh
	_paper.material_override = _paper_recipe
	_paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_paper)


## 纸的比例（array_timeline.gd 每帧调，跟着第三张图集）
func set_label_paper_amount(amount: float) -> void:
	if _paper == null:
		return
	_paper.visible = amount > 0.0
	_paper.transform = _labels.multimesh.get_instance_transform(_paper_instance)
	_paper_recipe.set_shader_parameter(PAPER_AMOUNT_PARAMETER, amount)


## 运行时改烘好的配方的参数（array_timeline.gd 每帧调）。淡出的参数标签也一起改
func set_recipe_parameter(parameter: StringName, value: Variant) -> void:
	for recipe in _recipes:
		recipe.set_shader_parameter(parameter, value)
	if _label_recipe != null and parameter in FADE_PARAMETERS:
		_label_recipe.set_shader_parameter(parameter, value)
	if _paper_recipe != null and parameter in FADE_PARAMETERS:
		_paper_recipe.set_shader_parameter(parameter, value)


## 导光盒的光经盒体散开，也照亮相邻的盒子：沿盒宽放一排点光，高度在顶面（用导光带那组灯的参数）
func _build_core_lights(plate_origin: Vector3, strength: float) -> void:
	if strip_light_spacing <= 0.0:
		return
	var half_width := BOX_WIDTH_PC * 0.5 / PC_PER_UNIT
	var light_count := int(2.0 * half_width / strip_light_spacing) + 1
	for i in light_count:
		var light := OmniLight3D.new()
		light.light_color = strip_light_color
		light.light_energy = strip_light_energy * strength
		light.omni_range = strip_light_range
		light.light_specular = STRIP_LIGHT_SPECULAR
		light.position = plate_origin + Vector3(-half_width + i * strip_light_spacing, BOX_HEIGHT_PC / PC_PER_UNIT, 0.0)
		add_child(light)
