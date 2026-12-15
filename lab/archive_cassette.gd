class_name ArchiveCassette
extends Node3D
## 完整档案盒（抽出的那一个）：读 Blender 重建的模型，按材质名换成 lab/materials 的配方（跟着这只模型走的；通用的墨在 addons/vitrine/materials），
## 再在盒面前画解密线。结构和实测见 docs/lab-notes/cassette-model.md，接入方案见 cassette-godot.md。
## 局部坐标：宽 5（x ±2.5）、高 10/3（y 0→3.333）、厚 0.25（z ±0.125），正面朝 +Z。
## PC 坐标（盒面左上为原点，h 是距盒背的高度，1 单位 = 600 PC）：x = PC_x/600 − 2.5，y = (2000 − PC_y)/600，z = (h − 75)/600。
## clarity 是揭示进度：0 磨砂（加密），1 清晰（已解密），自上而下羽化（见 glass_cover.gdshader）。

## 模型是原片衍生物，运行时才读，不能 preload。assets/local 带 .gdignore（里面有 .blend 和贴图，不让编辑器导入），
## 所以这里不走 load()，运行时用 GLTFDocument 直接读 GLB
const MODEL_PATH := "res://assets/local/cassette/cassette.glb"
const MODEL_HELP := "在项目根目录运行：blender -b assets/local/cassette/cassette.blend -P tools/blender/export_glb.py"

const FALLBACK_COVER: Material = preload("res://lab/materials/glass_cover.tres")
const FALLBACK_BLOCK: Material = preload("res://lab/materials/cassette_block.tres")
const LABEL_PAPER: ShaderMaterial = preload("res://lab/materials/label_paper.tres")
const INK: Material = preload("res://addons/vitrine/materials/ink.tres")

## 材质名 → 配方。盖板是 L2 玻璃；方块、螺丝、卷盘、薄膜是 L1；
## 标签和浮雕字在透明通道里排在盖板之后画，不进屏幕纹理，磨砂不会把它们抹进去。
const PART_MATERIALS: Dictionary[String, Material] = {
	"M_Screw": preload("res://lab/materials/fastener_metal.tres"),
	"M_ScrewSlot": preload("res://lab/materials/fastener_slot.tres"),
	"M_Film": preload("res://lab/materials/cassette_film.tres"),
	"M_ReelFilm": preload("res://lab/materials/cassette_reel.tres"),
	"M_ReelWhite": preload("res://lab/materials/cassette_reel_line.tres"),
	"M_Letter": preload("res://lab/materials/cassette_letter.tres"),
}
const MATERIAL_COVER := "M_Resin"
## 盒内的部件（盒壳溶解以后还留着）
const INNER_MATERIALS: PackedStringArray = ["M_Film", "M_ReelFilm", "M_ReelWhite"]
const MATERIAL_BLOCK := "M_Block"
const MATERIAL_LABEL := "M_Label"
const PART_COVER := "Cover"
## 烘好的盖板淡出时排在玻璃之后、标签之前（标签、墨迹是 2）
const COVER_OVERLAY_PRIORITY := 1
## 烘好光的镜头里盒身用同一份配方的部件（和 tools/blender/bake_layout.py 的 PARTS 一样）
const BAKED_PARTS: PackedStringArray = ["Cover", "Block", "Screw_TR", "Screw_BL"]
## 烘好光时不画的部件：卷盘、薄膜已经烘在盒身里；滑块嵌在盖板的槽里，槽底烘到了；
## 浮雕字磨砂态在离线渲染里也几乎看不到，透明通道里混出来却是一层麻点
const BAKED_HIDDEN_MATERIALS: PackedStringArray = ["M_Film", "M_ReelFilm", "M_ReelWhite", "M_Resin", "M_Letter"]
const BAKE_HELP := "在项目根目录运行 tools/blender/bake_shot.py --pulled（用法见文件头）烘 tile，再 --assemble --pulled 拼图、--lines --pulled 乘刻线"
const BAKE_ATLAS_PARAMETER := &"light_atlas"
const LABEL_TONE_BYPASS_PARAMETER := &"tone_bypass"
const CLARITY_PARAMETER := &"clarity"
const SHELL_DISSOLVE_PARAMETER := &"shell_dissolve"
const LABEL_TEXTURE_PARAMETER := &"label_texture"
const LABEL_GAIN_PARAMETER := &"paper_gain"

const PC_PER_UNIT := 600.0
const BOX_WIDTH_PC := 3000.0
const BOX_HEIGHT_PC := 2000.0
const BOX_THICKNESS_PC := 150.0

## 四个角标方块的中心（PC，盒面坐标），pv_0031 反投影到盒面量的
const MARK_LEFT_PC := 223.0
const MARK_RIGHT_PC := 2715.0
const MARK_TOP_PC := 220.0
const MARK_BOTTOM_PC := 1778.0
## 角标边长、解密线宽（PC）
const MARK_SIZE_PC := 46.0
const LINE_WIDTH_PC := 12.0
## 墨迹厚度和离盒面的距离（PC），避免共面闪烁
const INK_THICKNESS_PC := 1.0
const INK_LIFT_PC := 0.6

## 盒身的配方。空用 glass_cover.tres（28–35s 的单盒）；00:26 另有一份，灯光是动画的，那一刻颜色不同
@export var cover_material: Material
## 方块的配方，空用 cassette_block.tres
@export var block_material: Material

@export_group("烘焙光")
## 烘好的光照图（PNG，tools/blender/bake_shot.py --pulled 生成）。非空时盒身不是玻璃，用 baked_material 直接显示烘好的光
@export_file("*.png") var bake_file: String = ""
## 烘好光时盒身的配方（baked_light）
@export var baked_material: Material
@export_group("实时盖板")
## 烘好光的镜头里，盖板切成实时玻璃用的配方（揭示要透得过去，烘的光做不到）。方块、螺丝还是烘好的。空的话不能切
@export var live_cover_material: Material
## 切成实时玻璃时要多画的部件（模型里的材质名 → 配方）：卷盘、薄膜、浮雕字。这些配方要按 tone_bypass 配（anchor_in 0）
@export var live_part_materials: Dictionary[String, Material] = {}
@export_group("")

## 这一刻标签纸的亮度（显示线性值 / 贴图里纸的值）。原片的灯光是动画的，不同时刻标签亮度不同，默认是 28–31s
@export var label_gain: Vector3 = Vector3(0.97, 0.994, 1.05)

## 盖板揭示进度：0 磨砂（加密），1 清晰（已解密）
@export_range(0.0, 1.0) var clarity: float = 0.0:
	set(value):
		clarity = value
		_apply_clarity()

@export_group("解密线")
## 是否显示解密线和四个角标方块
@export var decrypt_marks_visible: bool = true:
	set(value):
		decrypt_marks_visible = value
		if _marks != null:
			_marks.visible = value
## 对角线沿「左下方块 → 右上方块」画到哪里：起点、终点占全长的比例（pv_0031 实测 0.045 → 0.957）
@export_range(0.0, 1.0) var decrypt_line_from: float = 0.045:
	set(value):
		decrypt_line_from = value
		_update_line()
@export_range(0.0, 1.0) var decrypt_line_to: float = 0.957:
	set(value):
		decrypt_line_to = value
		_update_line()
## 线中间没画的那一段（线从两端往中间长的时候）：起点、终点占全长的比例。起点不小于终点时没有缺口
@export_range(0.0, 1.0) var decrypt_gap_from: float = 0.5:
	set(value):
		decrypt_gap_from = value
		_update_line()
@export_range(0.0, 1.0) var decrypt_gap_to: float = 0.5:
	set(value):
		decrypt_gap_to = value
		_update_line()
## 四个角标方块各自的不透明度：左下、右下、右上、左上（编排里按 decrypt_mark_opacity:x 这样闪）
@export var decrypt_mark_opacity: Vector4 = Vector4.ONE:
	set(value):
		decrypt_mark_opacity = value
		_update_marks()

## GLB 只读一次，抽出盒和阵列共用
static var _model_meshes: Dictionary[String, Mesh] = {}

var _parts: Array[MeshInstance3D] = []
## 烘好光时盒身的配方，set_baked_parameter 用
var _baked: ShaderMaterial = null
var _marks: Node3D = null
var _line: MeshInstance3D = null
## 线有缺口时的另一段
var _line_far: MeshInstance3D = null
## 四个角标方块：左下、右下、右上、左上
var _mark_squares: Array[MeshInstance3D] = []
## 切成实时玻璃时换配方的盖板部件、多画的部件；烘好光的配方记在 _baked
var _cover_parts: Array[MeshInstance3D] = []
var _live_parts: Array[MeshInstance3D] = []
var _cover_live: bool = false
var _cover_overlays: Array[MeshInstance3D] = []
## 左下、右上两个角标方块的中心（档案盒局部 xy）
var _mark_low := Vector2.ZERO
var _mark_high := Vector2.ZERO
## 墨迹中心所在的局部 z
var _ink_z := 0.0


## 模型里的物件名 → 网格。文件不存在时报错，返回空表
static func model_meshes() -> Dictionary[String, Mesh]:
	if not _model_meshes.is_empty():
		return _model_meshes
	if not FileAccess.file_exists(MODEL_PATH):
		push_error("档案盒模型不存在：%s。%s" % [MODEL_PATH, MODEL_HELP])
		return _model_meshes
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(MODEL_PATH, state)
	if error != OK:
		push_error("档案盒模型读取失败（%s）：%s。%s" % [error_string(error), MODEL_PATH, MODEL_HELP])
		return _model_meshes
	var root := document.generate_scene(state)
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		_model_meshes[String(mesh_instance.name)] = mesh_instance.mesh
	root.free()
	if _model_meshes.is_empty():
		push_error("档案盒模型里没有网格：%s。%s" % [MODEL_PATH, MODEL_HELP])
	return _model_meshes


func _ready() -> void:
	var meshes := model_meshes()
	if meshes.is_empty():
		return
	var baked := _baked_recipe()
	if not bake_file.is_empty() and baked == null:
		return
	_baked = baked
	for part: String in meshes:
		if baked != null and _hidden_when_baked(part, meshes[part]):
			_add_live_part(part, meshes[part])
			continue
		_add_part(part, meshes[part], baked if part in BAKED_PARTS else null)
	_apply_clarity()
	_build_decrypt_marks()


## 读烘好的光照图，塞给配方的副本。assets/local 有 .gdignore，运行时直接读文件。文件没有就报错，不留回退路径
func _baked_recipe() -> ShaderMaterial:
	if bake_file.is_empty():
		return null
	var atlas := load_atlas(bake_file)
	if atlas == null:
		return null
	var recipe := baked_material.duplicate() as ShaderMaterial
	recipe.set_shader_parameter(BAKE_ATLAS_PARAMETER, atlas)
	return recipe


## 读一张烘好的光照图。文件没有就报错，返回 null
static func load_atlas(path: String) -> ImageTexture:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	if image == null:
		push_error("烘好的光照图读不了：%s。%s" % [path, BAKE_HELP])
		return null
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## 运行时改烘好的配方的参数（array_timeline.gd 每帧调：按高度换图集、抽出盒的淡出）
func set_baked_parameter(parameter: StringName, value: Variant) -> void:
	if _baked != null:
		_baked.set_shader_parameter(parameter, value)


## 运行时改标签纸的亮度（array_timeline.gd 每帧调）
func set_label_gain(gain: Vector3) -> void:
	label_gain = gain
	for part in _parts:
		part.set_instance_shader_parameter(LABEL_GAIN_PARAMETER, gain)


## 盖板在烘好的光和实时玻璃之间切换（只有配了 live_cover_material 才能切）。卷盘、薄膜、浮雕字跟着显示
func set_cover_live(live: bool) -> void:
	if live_cover_material == null or _baked == null:
		push_error("档案盒：没有配实时盖板，不能切")
		return
	for part in _cover_parts:
		for surface in part.mesh.get_surface_count():
			part.set_surface_override_material(surface, live_cover_material if live else _baked)
	_cover_live = live
	for part in _live_parts:
		part.visible = live


## 烘好的盖板淡到实时玻璃：0 只有烘好的，1 只有实时的，中间在实时玻璃上面盖一层烘好的，透明度慢慢走。切的那一下才不跳
func set_cover_mix(mix: float) -> void:
	var live := mix > 0.0
	if live != _cover_live:
		set_cover_live(live)
	if not live:
		return
	if _cover_overlays.is_empty() and mix < 1.0:
		_build_cover_overlays()
	for overlay in _cover_overlays:
		overlay.visible = mix < 1.0
		overlay.transparency = mix


## 盖在实时玻璃上面的那层：同样的网格、烘好的配方，排在玻璃之后画
func _build_cover_overlays() -> void:
	var recipe := _baked.duplicate() as ShaderMaterial
	recipe.render_priority = COVER_OVERLAY_PRIORITY
	for part in _cover_parts:
		var overlay := MeshInstance3D.new()
		overlay.mesh = part.mesh
		overlay.material_override = recipe
		overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(overlay)
		_cover_overlays.append(overlay)


## 盒壳（盖板、方块、螺丝、标签、浮雕字）溶解掉，只留盒内的卷盘、薄膜。0 不溶解，1 全没了
func set_shell_dissolve(amount: float) -> void:
	for part in _parts:
		var source := part.mesh.surface_get_material(0)
		if source != null and source.resource_name in INNER_MATERIALS:
			continue
		part.visible = (_cover_live or part not in _live_parts) and amount < 1.0
		part.transparency = amount
		# 标签、浮雕字的着色器自己写 ALPHA，transparency 对它们不起作用
		part.set_instance_shader_parameter(SHELL_DISSOLVE_PARAMETER, amount)


## 盒内的卷盘、薄膜显示不显示（换成 3D 版以后藏掉）
func set_inner_visible(shown: bool) -> void:
	for part in _live_parts:
		var source := part.mesh.surface_get_material(0)
		if source != null and source.resource_name in INNER_MATERIALS:
			part.visible = _cover_live and shown


## 切成实时玻璃时才画的部件，开始是藏着的。没配 live_part_materials 时什么都不加，行为不变
func _add_live_part(part: String, mesh: Mesh) -> void:
	var source := mesh.surface_get_material(0)
	var recipe: Material = live_part_materials.get(source.resource_name if source != null else "")
	if recipe == null:
		return
	_add_part(part, mesh, recipe)
	var added := _parts[_parts.size() - 1]
	added.visible = false
	_live_parts.append(added)


func _hidden_when_baked(part: String, mesh: Mesh) -> bool:
	if part in BAKED_PARTS:
		return false
	var source := mesh.surface_get_material(0)
	return source != null and source.resource_name in BAKED_HIDDEN_MATERIALS


func _add_part(part: String, mesh: Mesh, recipe_override: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = part
	mesh_instance.mesh = mesh
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for surface in mesh.get_surface_count():
		var source := mesh.surface_get_material(surface)
		var material_name := source.resource_name if source != null else ""
		var recipe := recipe_override if recipe_override != null else _recipe(material_name, source)
		if recipe == null:
			push_error("档案盒：物件 %s 的材质 %s 没有对应的配方" % [part, material_name])
			continue
		mesh_instance.set_surface_override_material(surface, recipe)
	add_child(mesh_instance)
	mesh_instance.set_instance_shader_parameter(LABEL_GAIN_PARAMETER, label_gain)
	_parts.append(mesh_instance)
	if part == PART_COVER:
		_cover_parts.append(mesh_instance)


func _recipe(material_name: String, source: Material) -> Material:
	match material_name:
		MATERIAL_COVER:
			return cover_material if cover_material != null else FALLBACK_COVER
		MATERIAL_BLOCK:
			return block_material if block_material != null else FALLBACK_BLOCK
		MATERIAL_LABEL:
			return _label_material(source)
	return PART_MATERIALS.get(material_name)


## 标签：配方在 label_paper.tres，贴图从 GLB 里取（元件库不放原片衍生贴图）
func _label_material(source: Material) -> Material:
	var material := LABEL_PAPER.duplicate() as ShaderMaterial
	# 烘好光的镜头整个在显示线性空间（baked_light、film_finish 的 tone_bypass）
	material.set_shader_parameter(LABEL_TONE_BYPASS_PARAMETER, not bake_file.is_empty())
	var texture := label_texture(source)
	if texture != null:
		material.set_shader_parameter(LABEL_TEXTURE_PARAMETER, texture)
	return material


## 标签贴图：模型里标签材质的贴图，加上 mipmap（GLB 里的贴图没有，标签的小字会锯齿）。没有贴图时报错，返回 null
static func label_texture(source: Material) -> Texture2D:
	var texture := (source as BaseMaterial3D).albedo_texture if source is BaseMaterial3D else null
	if texture == null:
		push_error("档案盒模型里的标签没有贴图：%s。%s" % [MODEL_PATH, MODEL_HELP])
		return null
	var image := texture.get_image()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _apply_clarity() -> void:
	for part in _parts:
		part.set_instance_shader_parameter(CLARITY_PARAMETER, clarity)


## 解密线：盖板前表面上四个角标方块，加一条从左下方块指向右上方块的细对角线（pv_0031）
func _build_decrypt_marks() -> void:
	_marks = Node3D.new()
	_marks.name = "DecryptMarks"
	_marks.visible = decrypt_marks_visible
	add_child(_marks)
	_ink_z = (BOX_THICKNESS_PC * 0.5 + INK_LIFT_PC + INK_THICKNESS_PC * 0.5) / PC_PER_UNIT
	_mark_low = _pc_to_local(MARK_LEFT_PC, MARK_BOTTOM_PC)
	_mark_high = _pc_to_local(MARK_RIGHT_PC, MARK_TOP_PC)
	var size := Vector3(MARK_SIZE_PC, MARK_SIZE_PC, INK_THICKNESS_PC) / PC_PER_UNIT
	for corner: Vector2 in [_mark_low, Vector2(_mark_high.x, _mark_low.y), _mark_high, Vector2(_mark_low.x, _mark_high.y)]:
		var square := _ink_box()
		(square.mesh as BoxMesh).size = size
		square.position = Vector3(corner.x, corner.y, _ink_z)
		_marks.add_child(square)
		_mark_squares.append(square)
	_line = _ink_box()
	_marks.add_child(_line)
	_line_far = _ink_box()
	_marks.add_child(_line_far)
	_update_line()
	_update_marks()


func _update_line() -> void:
	if _line == null:
		return
	if decrypt_gap_from < decrypt_gap_to:
		_place_line(_line, decrypt_line_from, minf(decrypt_gap_from, decrypt_line_to))
		_place_line(_line_far, maxf(decrypt_gap_to, decrypt_line_from), decrypt_line_to)
	else:
		_place_line(_line, decrypt_line_from, decrypt_line_to)
		_line_far.visible = false


## 把一段线摆到对角线上占全长 from 到 to 的位置
func _place_line(line: MeshInstance3D, from: float, to: float) -> void:
	var start := _mark_low.lerp(_mark_high, from)
	var end := _mark_low.lerp(_mark_high, to)
	var span := end - start
	var middle := (start + end) * 0.5
	(line.mesh as BoxMesh).size = Vector3(span.length(), LINE_WIDTH_PC / PC_PER_UNIT, INK_THICKNESS_PC / PC_PER_UNIT)
	line.transform = Transform3D(Basis(Vector3.BACK, span.angle()), Vector3(middle.x, middle.y, _ink_z))
	line.visible = span.length() > 0.0


func _update_marks() -> void:
	for i in _mark_squares.size():
		_mark_squares[i].transparency = 1.0 - decrypt_mark_opacity[i]
		_mark_squares[i].visible = decrypt_mark_opacity[i] > 0.0


func _ink_box() -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = BoxMesh.new()
	mesh_instance.material_override = INK
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh_instance


func _pc_to_local(x: float, y: float) -> Vector2:
	return Vector2(x - BOX_WIDTH_PC * 0.5, BOX_HEIGHT_PC - y) / PC_PER_UNIT
