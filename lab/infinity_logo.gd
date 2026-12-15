class_name InfinityLogo
extends Node3D
## 大 Logo：不受光的纯白平面（docs/lab-notes/R5-infinity.md：原片 255 对 239，两个像素内切换，没有暗边和影子）。放在 3D 里是为了进 film_finish 的故障、盖在环上。
## 图形数据只在本地（assets/local/opening/logo.json、assets/local/infinity/logo_big.json），文件没有时做一个占位圆环。
## 挂在相机下面，节点原点在视线上，屏幕 px 按 world_per_px 换算成世界单位。时间表写 opacity、gap_center、gap_half、plus_scale、minus_scale、letter_opacity，再调 push。

const LOGO_FILE := "res://assets/local/opening/logo.json"
const LAYOUT_FILE := "res://assets/local/infinity/logo_big.json"
const STAGE_CENTER := Vector2(960.0, 540.0)
## 路径末尾和开头是同一段弧，闭合时从这里接上（到末点的距离小于它）
const CLOSE_DISTANCE := 3.0
## 字母：字号，字高是字号的这个比例（Arial 粗体）
const LETTER_FONT_SIZE := 54
const LETTER_CAP_RATIO := 0.716
## 占位圆环
const PLACEHOLDER_RADIUS := 180.0
const PLACEHOLDER_WIDTH := 70.0
const PLACEHOLDER_POINTS := 96

## 纯色材质（flat_gap），这里按部件复制
@export var flat_material: ShaderMaterial
## 屏幕 1 px 等于多少世界单位（相机距离、视角定的）
@export var world_per_px: float = 0.0085

var opacity: float = 1.0
var gap_center: float = 0.0
var gap_half: float = 0.0
## 加号的大小（0–1）、减号横着长开的比例（0–1）
var plus_scale: float = 1.0
var minus_scale: float = 1.0
## 每个字母的不透明度
var letter_opacity: PackedFloat32Array = PackedFloat32Array()

var _stroke_material: ShaderMaterial = null
var _mark_material: ShaderMaterial = null
var _letter_materials: Array[ShaderMaterial] = []
var _plus_nodes: Array[MeshInstance3D] = []
var _minus: MeshInstance3D = null


func _ready() -> void:
	_stroke_material = flat_material.duplicate() as ShaderMaterial
	_mark_material = flat_material.duplicate() as ShaderMaterial
	if FileAccess.file_exists(LOGO_FILE) and FileAccess.file_exists(LAYOUT_FILE):
		_build_full(JSON.parse_string(FileAccess.get_file_as_string(LOGO_FILE)), JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_FILE)))
	else:
		push_warning("没有本地 Logo（%s、%s），用占位圆环" % [LOGO_FILE, LAYOUT_FILE])
		_build_placeholder()
	push()


## 把时间表写好的量送进材质、节点
func push() -> void:
	_stroke_material.set_shader_parameter(&"opacity", opacity)
	_stroke_material.set_shader_parameter(&"gap_center", gap_center)
	_stroke_material.set_shader_parameter(&"gap_half", gap_half)
	_mark_material.set_shader_parameter(&"opacity", opacity)
	for part in _plus_nodes:
		part.visible = plus_scale > 0.0
		part.scale = Vector3(maxf(plus_scale, 0.001), maxf(plus_scale, 0.001), 1.0)
	if _minus != null:
		_minus.visible = minus_scale > 0.0
		_minus.scale = Vector3(maxf(minus_scale, 0.001), 1.0, 1.0)
	for i in _letter_materials.size():
		var value: float = letter_opacity[i] if i < letter_opacity.size() else 1.0
		_letter_materials[i].set_shader_parameter(&"opacity", value)


func letter_count() -> int:
	return _letter_materials.size()


func _build_full(logo: Dictionary, layout: Dictionary) -> void:
	var scale_px: float = layout["scale"]
	var center := Vector2(layout["center"][0], layout["center"][1])
	var raw: Array = logo["path"]
	# 路径末尾和开头重合了一段弧（开场的笔画是这样画的）：从重合的地方接成闭环
	var last := Vector2(raw[raw.size() - 1][0], raw[raw.size() - 1][1])
	var start := 0
	for i in raw.size() / 2:
		if Vector2(raw[i][0], raw[i][1]).distance_to(last) < CLOSE_DISTANCE:
			start = i
			break
	var points := PackedVector2Array()
	for i in range(start, raw.size() - 1):
		points.append(_stage_to_local(Vector2(raw[i][0], raw[i][1]) * scale_px + center))
	_add_part(VtStrokeBandMesh.build(points, float(logo["width"]) * scale_px * world_per_px), _stroke_material, Vector3.ZERO)
	var plus: Dictionary = layout["plus"]
	var plus_at := _stage_to_3d(Vector2(plus["center"][0], plus["center"][1]))
	var plus_arm := float(plus["arm"]) * world_per_px
	var plus_thick := float(plus["thick"]) * world_per_px
	_plus_nodes.append(_add_part(_rect(Vector2(plus_arm * 2.0, plus_thick)), _mark_material, plus_at))
	_plus_nodes.append(_add_part(_rect(Vector2(plus_thick, plus_arm * 2.0)), _mark_material, plus_at))
	var minus: Dictionary = layout["minus"]
	var minus_size := Vector2(float(minus["half"]) * 2.0, float(minus["thick"])) * world_per_px
	_minus = _add_part(_rect(minus_size), _mark_material, _stage_to_3d(Vector2(minus["center"][0], minus["center"][1])))
	_build_letters(layout["letters"])


func _build_letters(letters: Dictionary) -> void:
	var text: String = letters["text"]
	var xs: Array = letters["x"]
	var baseline: float = letters["baseline"]
	var cap_height: float = letters["cap_height"]
	for i in text.length():
		var glyph := TextMesh.new()
		glyph.text = text[i]
		glyph.font = VtTokens.text_font(VtTokens.STYLE_MARK_CAPTION)
		glyph.font_size = LETTER_FONT_SIZE
		glyph.pixel_size = cap_height / (LETTER_CAP_RATIO * LETTER_FONT_SIZE) * world_per_px
		glyph.depth = 0.0
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		var recipe := flat_material.duplicate() as ShaderMaterial
		_letter_materials.append(recipe)
		_add_part(glyph, recipe, _stage_to_3d(Vector2(xs[i], baseline)))


func _build_placeholder() -> void:
	var circle := PackedVector2Array()
	for i in PLACEHOLDER_POINTS:
		circle.append(_stage_to_local(STAGE_CENTER + Vector2.from_angle(TAU * i / PLACEHOLDER_POINTS) * PLACEHOLDER_RADIUS))
	_add_part(VtStrokeBandMesh.build(circle, PLACEHOLDER_WIDTH * world_per_px), _stroke_material, Vector3.ZERO)


func _rect(size_world: Vector2) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = size_world
	return quad


func _add_part(mesh: Mesh, recipe: Material, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = recipe
	part.position = at
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part


func _stage_to_local(point: Vector2) -> Vector2:
	var offset := (point - STAGE_CENTER) * world_per_px
	return Vector2(offset.x, -offset.y)


func _stage_to_3d(point: Vector2) -> Vector3:
	var local := _stage_to_local(point)
	return Vector3(local.x, local.y, 0.0)
