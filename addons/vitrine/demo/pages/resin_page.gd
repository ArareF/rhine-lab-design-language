extends VtDemoMaterialPage
## 材质 · 磨砂树脂：成排竖立的薄板（frosted_resin）、板角的小方块（frosted_resin_corner）、缝里的暖光条（amber_light_strip）。
## 这一族靠三件事才对：光从板的背后来（逆光的面光加一盏开阴影的平行光）、板成排（暖色和暗部来自缝隙）、视口开 TAA（板是逐帧抖动的真透光）。
## 配方里的渐变和缝隙遮蔽是按"板的局部 y 从 0 到板高"写的；VtRoundedBoxMesh 的原点在中心，所以这里用副本把这三个高度挪半个板高。

# ---- 板和排法 ----
## 板的尺寸（宽、高、厚）和倒角
const PLATE_SIZE := Vector3(5.0, 3.333, 0.25)
const PLATE_BEVEL := 0.035
const CHANNELS := 8
const PLATES_PER_CHANNEL := 72
const CHANNEL_PITCH := 5.5
const PLATE_PITCH := 0.62
## 整个阵列绕竖轴转多少（度）：通道斜着穿过画面
const ARRAY_YAW_DEG := 51.0
## 高低起伏：跨通道、沿通道各一道波（幅度、波长，世界单位）
const WAVE_ACROSS := Vector2(0.5, 30.0)
const WAVE_ALONG := Vector2(0.7, 22.0)
const WAVE_ALONG_PHASE := 0.5
## 暖光条放在每个通道的第几条缝里
const STRIP_INDEX := 29
## 板角的小方块：尺寸、离板左端多远、冒出板顶多少
const CORNER_SIZE := Vector3(0.3, 0.36, 0.25)
const CORNER_INSET := 0.3
const CORNER_RISE := 0.12
## 暖光条：每个通道在同一个序号的缝里放一根，连成一条断开的线。尺寸、中心比板心低多少（负数是高：顶边刚好比板顶低一点，从缝里露出一线）
const STRIP_SIZE := Vector3(4.6, 2.4, 0.03)
const STRIP_DROP := -0.4

# ---- 相机和光 ----
const CAMERA_TARGET := Vector3(-11.0, 4.2, 0.0)
const CAMERA_AZIMUTH := 0.0
const CAMERA_ELEVATION := 26.0
const CAMERA_DISTANCE := 34.0
const CAMERA_FRAME_HEIGHT := 12.5
## 清晰带：对焦在阵列中段，前后都虚
const FOCUS_NEAR := Vector2(30.0, 6.0)
const FOCUS_FAR := Vector2(37.0, 10.0)
const FOCUS_AMOUNT := 0.12
const FOG_RANGE := Vector2(33.0, 46.0)
## 近处融进高调的雾（focus_haze）：焦点距离、清晰半宽、近侧多远升到多浓、清晰带往左倾多少
const HAZE_FOCUS := 34.0
const HAZE_CLEAR := 3.5
const HAZE_NEAR := Vector2(5.0, 0.92)
const HAZE_TILT := Vector2(-16.0, 0.0)
## 逆光：一块大的面光在阵列后上方，一盏开阴影的平行光从后面压得很低（视线迎着它看，板才透亮；板与板之间的半透明影子也靠它）
const BACK_LIGHT_ENERGY := 2.5
const BACK_LIGHT_SIZE := Vector2(40.0, 12.0)
const BACK_LIGHT_ORBIT := Vector3(180.0, 45.0, 25.0)
const SUN_ENERGY := 1.2
const SUN_ORBIT := Vector3(180.0, 20.0, 10.0)
const SUBSURFACE_SCALE := Vector2(0.35, 0.05)

const HAZE_SHADER := preload("res://addons/vitrine/post/focus_haze.gdshader")
const CULL_MARGIN := 16384.0

var _rig: Node3D


func _build_3d(root: Node3D) -> void:
	set_view(&"use_taa", true)
	set_subsurface_scale(SUBSURFACE_SCALE.x, SUBSURFACE_SCALE.y)
	var environment := add_environment(root, {"fog_depth_begin": FOG_RANGE.x, "fog_depth_end": FOG_RANGE.y})
	add_camera(root, CAMERA_TARGET, CAMERA_AZIMUTH, CAMERA_ELEVATION, CAMERA_DISTANCE, CAMERA_FRAME_HEIGHT)
	var focus := CameraAttributesPractical.new()
	focus.dof_blur_near_enabled = true
	focus.dof_blur_near_distance = FOCUS_NEAR.x
	focus.dof_blur_near_transition = FOCUS_NEAR.y
	focus.dof_blur_far_enabled = true
	focus.dof_blur_far_distance = FOCUS_FAR.x
	focus.dof_blur_far_transition = FOCUS_FAR.y
	focus.dof_blur_amount = FOCUS_AMOUNT
	camera.attributes = focus
	# 焦外雾化：相机下面一张铺满屏幕的片，雾色和环境雾一致
	var haze := ShaderMaterial.new()
	haze.shader = HAZE_SHADER
	haze.render_priority = 1
	haze.set_shader_parameter(&"haze_color", environment.fog_light_color)
	haze.set_shader_parameter(&"haze_energy", environment.fog_light_energy)
	haze.set_shader_parameter(&"focus_distance", HAZE_FOCUS)
	haze.set_shader_parameter(&"clear_range", HAZE_CLEAR)
	haze.set_shader_parameter(&"near_ramp", HAZE_NEAR.x)
	haze.set_shader_parameter(&"near_max", HAZE_NEAR.y)
	haze.set_shader_parameter(&"focus_tilt", HAZE_TILT)
	var haze_quad := add_mesh(camera, QuadMesh.new(), haze)
	haze_quad.extra_cull_margin = CULL_MARGIN
	haze_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var back_light := AreaLight3D.new()
	back_light.light_color = Color(1.0, 0.97, 0.93)
	back_light.light_energy = BACK_LIGHT_ENERGY
	back_light.area_size = BACK_LIGHT_SIZE
	back_light.area_range = 60.0
	root.add_child(back_light)
	orbit(back_light, Vector3(0.0, 2.0, 0.0), BACK_LIGHT_ORBIT.x, BACK_LIGHT_ORBIT.y, BACK_LIGHT_ORBIT.z)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.96, 0.9)
	sun.light_energy = SUN_ENERGY
	sun.light_angular_distance = 2.0
	sun.shadow_enabled = true
	root.add_child(sun)
	orbit(sun, Vector3.ZERO, SUN_ORBIT.x, SUN_ORBIT.y, SUN_ORBIT.z)

	_rig = Node3D.new()
	_rig.rotation_degrees.y = ARRAY_YAW_DEG
	root.add_child(_rig)
	# 配方的三个高度是"板底在 0"的局部 y，圆角盒的原点在中心：各减半个板高
	var half_height := PLATE_SIZE.y * 0.5
	var shifted := {
		&"gradient_bottom": 2.533 - half_height,
		&"gradient_top": 3.333 - half_height,
		&"gap_top": 3.333 - half_height,
	}
	var resin := recipe("frosted_resin", shifted)
	var corner := recipe("frosted_resin_corner")
	var plate_mesh := rounded_box(PLATE_SIZE, PLATE_BEVEL, 4)
	var plates: Array[Transform3D] = []
	var corners: Array[Transform3D] = []
	for channel in CHANNELS:
		var x := (channel - (CHANNELS - 1) * 0.5) * CHANNEL_PITCH
		for index in PLATES_PER_CHANNEL:
			var z := (index - (PLATES_PER_CHANNEL - 1) * 0.5) * PLATE_PITCH
			var lift := WAVE_ACROSS.x * cos(TAU * x / WAVE_ACROSS.y) + WAVE_ALONG.x * sin(TAU * z / WAVE_ALONG.y + WAVE_ALONG_PHASE)
			var center := Vector3(x, half_height + lift, z)
			var corner_at := Vector3(-PLATE_SIZE.x * 0.5 + CORNER_INSET + CORNER_SIZE.x * 0.5, half_height - CORNER_SIZE.y * 0.5 + CORNER_RISE, 0.0)
			plates.append(Transform3D(Basis.IDENTITY, center))
			corners.append(Transform3D(Basis.IDENTITY, center + corner_at))
			if index == STRIP_INDEX:
				var strip := BoxMesh.new()
				strip.size = STRIP_SIZE
				var strip_at := center + Vector3(0.0, -STRIP_DROP, -PLATE_PITCH * 0.5)
				var glow := add_mesh(_rig, strip, recipe("amber_light_strip"), Transform3D(Basis.IDENTITY, strip_at))
				glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rig.add_child(_batch(plate_mesh, resin, plates))
	_rig.add_child(_batch(rounded_box(CORNER_SIZE, 0.02, 2), corner, corners))


func _stage_3d() -> void:
	tag_at(Vector2(520.0, 250.0), "frosted_resin", "THIN PLATES IN ROWS · LOW SUN FROM BEHIND, SHADOWS ON · VIEWPORT TAA")
	tag_at(Vector2(520.0, 310.0), "frosted_resin_corner", "SMALL BLOCKS ON THE PLATE CORNERS · SAME LIGHT")
	tag_at(Vector2(520.0, 370.0), "amber_light_strip", "EMISSIVE STRIP HIDDEN IN A GAP · READS THROUGH THE RESIN")


func _batch(mesh: Mesh, material: Material, placed: Array[Transform3D]) -> MultiMeshInstance3D:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = mesh
	batch.instance_count = placed.size()
	for i in placed.size():
		batch.set_instance_transform(i, placed[i])
		batch.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = material
	return node
