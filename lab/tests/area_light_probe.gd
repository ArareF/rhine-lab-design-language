extends Node
## AreaLight3D 在自定义 light() 里的表现（P0-A2）：同一块地面，左半用内置 Lambert，右半用自定义 light()
## 写同样的 Lambert（DIFFUSE_LIGHT += max(N·L, 0) · ATTENUATION · LIGHT_COLOR / PI），
## 一盏 AreaLight3D 从上方照下来，逐点读回两边的线性值并打印比值。
## 运行：godot --path <项目> res://lab/tests/area_light_probe.tscn

const VIEW_SIZE := Vector2i(256, 128)
const SETTLE_FRAMES := 6
## 采样点：沿 x 方向离灯中心不同距离（世界单位），两边各取对称位置
const SAMPLE_OFFSETS: Array[float] = [0.0, 1.0, 2.0, 3.0, 4.0]
const HALF_WIDTH := 6.0

const BUILTIN_SHADER := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, ambient_light_disabled, fog_disabled;
void fragment() { ALBEDO = vec3(1.0); }
"""

const CUSTOM_SHADER := """
shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, fog_disabled;
void fragment() { ALBEDO = vec3(1.0); }
void light() {
	DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR / PI;
}
"""

var _view: SubViewport


func _ready() -> void:
	_view = SubViewport.new()
	_view.size = VIEW_SIZE
	_view.own_world_3d = true
	_view.use_hdr_2d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)

	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color.BLACK
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	_view.add_child(world_environment)

	# 正交相机从正上方往下看，画面横向 2·HALF_WIDTH 个单位
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = HALF_WIDTH * 2.0
	_view.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 10.0, 0.0), Vector3.ZERO, Vector3.FORWARD)

	# 地面分上下两半：z < 0 内置，z > 0 自定义（相机上方朝 -Z，画面上半是内置）
	for half in 2:
		var plane := MeshInstance3D.new()
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(HALF_WIDTH * 2.0, HALF_WIDTH)
		plane.mesh = mesh
		var shader := Shader.new()
		shader.code = BUILTIN_SHADER if half == 0 else CUSTOM_SHADER
		var material := ShaderMaterial.new()
		material.shader = shader
		plane.material_override = material
		plane.position = Vector3(0.0, 0.0, -HALF_WIDTH * 0.5 if half == 0 else HALF_WIDTH * 0.5)
		_view.add_child(plane)

	var light := AreaLight3D.new()
	light.area_size = Vector2(2.0, 2.0)
	light.area_range = 20.0
	light.light_energy = 1.0
	_view.add_child(light)
	light.look_at_from_position(Vector3(0.0, 2.0, 0.0), Vector3(0.0, 0.0, 0.0), Vector3.FORWARD)

	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := _view.get_texture().get_image()
	print("x 偏移 | 内置 | 自定义 | 比值")
	for offset in SAMPLE_OFFSETS:
		var px := int((offset / (HALF_WIDTH * 2.0) + 0.5) * VIEW_SIZE.x)
		var builtin := image.get_pixel(px, VIEW_SIZE.y / 4).r
		var custom := image.get_pixel(px, VIEW_SIZE.y * 3 / 4).r
		print("%.1f | %.4f | %.4f | %.3f" % [offset, builtin, custom, custom / maxf(builtin, 1e-6)])
	get_tree().quit(0)
