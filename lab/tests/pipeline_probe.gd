extends Node
## 调色管线数值探针（P0-A2）：实测 4.7 里色调映射和 HDR 2D 的数值空间。
## 用不受光照的色块（ALBEDO 即线性输出值）渲染一排已知的线性值，读回视口图像逐块打印。
## 运行：godot --path <项目> res://lab/tests/pipeline_probe.tscn
## 输出每种配置下各色块的读回值；HDR 2D 视口读回的是浮点图像，不会被量化。

## 每个色块的边长（像素）和读取点（色块中心）
const PATCH_PX := 8
## 等待几帧再读，让渲染稳定
const SETTLE_FRAMES := 4
## 舞台着色器把 3D 画面乘以这个系数，用来判断 >1 的值有没有在采样前被截断
const STAGE_PROBE_SCALE := 0.25

## 线性输入值：灰阶 + 几个暖色（背景目标 #EBE6E3 的线性值约 (0.831, 0.791, 0.768)）
const PATCHES: Array[Color] = [
	Color(0.05, 0.05, 0.05), Color(0.18, 0.18, 0.18), Color(0.5, 0.5, 0.5), Color(1.0, 1.0, 1.0),
	Color(2.0, 2.0, 2.0), Color(4.0, 4.0, 4.0), Color(8.0, 8.0, 8.0),
	Color(0.831, 0.791, 0.768), Color(1.95, 1.86, 1.80), Color(0.45, 0.33, 0.24), Color(1.2, 0.9, 0.6),
]

const QUAD_SHADER := """
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
instance uniform vec3 value;
void fragment() { ALBEDO = value; }
"""

const STAGE_SHADER := """
shader_type canvas_item;
uniform float probe_scale = 0.25;
void fragment() { COLOR = vec4(texture(TEXTURE, UV).rgb * probe_scale, 1.0); }
"""

var _view: SubViewport
var _stage: SubViewport
var _environment: Environment
var _patches: Array[MeshInstance3D] = []


func _ready() -> void:
	_build()
	# 每项：名字、3D 视口 HDR 2D、舞台 HDR 2D、环境属性。以 "_" 开头的键是探针自己的参数：
	#   "_field"：隐藏色块，整屏只剩背景，背景的线性值等于它，用来看泛光混合对均匀亮场的影响
	# 结论记在 docs/lab-notes/P0-A2.md「4.7 实测」
	var configs: Array = [
		["linear sdr", false, false, {"tonemap_mode": Environment.TONE_MAPPER_LINEAR}],
		["linear hdr2d", true, false, {"tonemap_mode": Environment.TONE_MAPPER_LINEAR}],
		["linear hdr2d + stage hdr2d", true, true, {"tonemap_mode": Environment.TONE_MAPPER_LINEAR}],
		["field2 hdr2d glow add", true, false, {"tonemap_mode": Environment.TONE_MAPPER_LINEAR, "_field": 2.0,
			"glow_enabled": true, "glow_blend_mode": Environment.GLOW_BLEND_MODE_ADDITIVE, "glow_hdr_threshold": 0.0}],
		["field2 hdr2d glow screen", true, false, {"tonemap_mode": Environment.TONE_MAPPER_LINEAR, "_field": 2.0,
			"glow_enabled": true, "glow_blend_mode": Environment.GLOW_BLEND_MODE_SCREEN, "glow_hdr_threshold": 0.0}],
		["field2 hdr2d glow softlight", true, false, {"tonemap_mode": Environment.TONE_MAPPER_LINEAR, "_field": 2.0,
			"glow_enabled": true, "glow_blend_mode": Environment.GLOW_BLEND_MODE_SOFTLIGHT, "glow_hdr_threshold": 0.0}],
		["reinhard w2.85", false, false, {"tonemap_mode": Environment.TONE_MAPPER_REINHARDT, "tonemap_white": 2.85}],
		["filmic w6", false, false, {"tonemap_mode": Environment.TONE_MAPPER_FILMIC, "tonemap_white": 6.0}],
		["aces w6 exp0.6", false, false, {"tonemap_mode": Environment.TONE_MAPPER_ACES, "tonemap_white": 6.0, "tonemap_exposure": 0.6}],
		["agx default", false, false, {"tonemap_mode": Environment.TONE_MAPPER_AGX}],
		["agx w4", false, false, {"tonemap_mode": Environment.TONE_MAPPER_AGX, "tonemap_agx_white": 4.0}],
	]
	for config: Array in configs:
		await _run(config[0], config[1], config[2], config[3])
	get_tree().quit(0)


func _build() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(PATCH_PX * PATCHES.size(), PATCH_PX)
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)

	_environment = Environment.new()
	_environment.background_mode = Environment.BG_COLOR
	_environment.background_color = Color.BLACK
	var world_environment := WorldEnvironment.new()
	world_environment.environment = _environment
	_view.add_child(world_environment)

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.0
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.position = Vector3(PATCHES.size() * 0.5, 0.5, 5.0)
	_view.add_child(camera)

	var shader := Shader.new()
	shader.code = QUAD_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	for i in PATCHES.size():
		var patch := MeshInstance3D.new()
		patch.mesh = quad
		patch.material_override = material
		patch.position = Vector3(i + 0.5, 0.5, 0.0)
		var c := PATCHES[i]
		patch.set_instance_shader_parameter("value", Vector3(c.r, c.g, c.b))
		_view.add_child(patch)
		_patches.append(patch)

	_stage = SubViewport.new()
	_stage.size = _view.size
	_stage.disable_3d = true
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_stage)
	var film := TextureRect.new()
	film.size = Vector2(_view.size)
	film.texture = _view.get_texture()
	var stage_shader := Shader.new()
	stage_shader.code = STAGE_SHADER
	var stage_material := ShaderMaterial.new()
	stage_material.shader = stage_shader
	stage_material.set_shader_parameter("probe_scale", STAGE_PROBE_SCALE)
	film.material = stage_material
	_stage.add_child(film)


func _run(label: String, view_hdr: bool, stage_hdr: bool, overrides: Dictionary) -> void:
	_environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_environment.tonemap_exposure = 1.0
	_environment.tonemap_white = 1.0
	_environment.tonemap_agx_white = 16.29
	_environment.glow_enabled = false
	_environment.adjustment_enabled = false
	# BG_COLOR 背景的线性值是 srgb_to_linear(颜色 × 能量)（4.7 实测：白色 × 2 得到 4.95），
	# 所以要得到线性值 field，能量取 field 的 sRGB 编码值
	var field: float = overrides.get("_field", 0.0)
	_environment.background_color = Color.WHITE if field > 0.0 else Color.BLACK
	_environment.background_energy_multiplier = Color(field, field, field).linear_to_srgb().r if field > 0.0 else 1.0
	for patch in _patches:
		patch.visible = field <= 0.0
	for property: String in overrides:
		if not property.begins_with("_"):
			_environment.set(property, overrides[property])
	_view.use_hdr_2d = view_hdr
	_stage.use_hdr_2d = stage_hdr
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var view_image := _view.get_texture().get_image()
	var stage_image := _stage.get_texture().get_image()
	print("== %s ｜ 3D 格式 %s ｜ 舞台格式 %s" % [label, view_image.get_format(), stage_image.get_format()])
	var line_view := "  3D   "
	var line_stage := "  舞台x4"
	for i in PATCHES.size():
		var at := Vector2i(i * PATCH_PX + PATCH_PX / 2, PATCH_PX / 2)
		var v := view_image.get_pixelv(at)
		var s := stage_image.get_pixelv(at)
		line_view += " %s" % _fmt(v)
		line_stage += " %s" % _fmt(Color(s.r / STAGE_PROBE_SCALE, s.g / STAGE_PROBE_SCALE, s.b / STAGE_PROBE_SCALE))
	print(line_view)
	print(line_stage)


func _fmt(c: Color) -> String:
	return "(%.3f,%.3f,%.3f)" % [c.r, c.g, c.b]
