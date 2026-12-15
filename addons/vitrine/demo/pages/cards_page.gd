extends VtDemoMaterialPage
## 材质 · 透光树脂卡片：一串卡片（VtCardChain + card_resin）、一圈薄板排成的带子（VtCardRibbon + resin_plate，板角的小珠是 resin_bead 着色器）、
## 垫在最后面的平面层（VtScreenPlate，卡片挡得住它、也透得出它）。
## 这一族算出来的是显示值：film_finish 开 tone_bypass，环境不要雾、不要泛光。光只有一盏从被摄物背后来的平行光，
## 板边白、堆的深处暖都是它穿过几层板算出来的，所以灯的方向要跟着相机定，不能从正面打。

# ---- 环境和相机 ----
const BACKGROUND := Color(0.937, 0.929, 0.914)
const AMBIENT_COLOR := Color(1.0, 0.965, 0.93)
const AMBIENT_ENERGY := 0.33
const GRAIN := 0.005
const CAMERA_FOV := 18.0
const CAMERA_DISTANCE := 29.0
## 环在画面里的位置（舞台像素）：相机正对原点，整个环挪到这
const RING_AT := Vector2(1400.0, 420.0)
## 环离相机多远：比相机到原点远一点，环在画面里小一圈
const RING_DISTANCE := 35.0

# ---- 带子 ----
const RING_LOBE_X := 2.16
const RING_LOBE_R := 1.446
const RING_STRAND_LIFT := 0.42
const RING_STEP_DEG := 2.0
const RING_CARDS := 147
const RING_CARD_SIZE := Vector3(0.76, 0.585, 0.05)
const RING_TWIST := 0.66
const RING_TILT := 0.7
const RING_TWIST_WAVE := 0.5
const RING_TILT_WAVE := 0.22
const RING_YAW_WAVE := 0.15
const RING_SECOND := Vector3(0.3, 0.12, 0.1)
## 带子每秒滚多少格、拧的波每秒走多少弧度
const RING_FLOW_PER_SEC := 0.55
const RING_WAVE_PER_SEC := -0.7
const RING_SECOND_PER_SEC := 0.6
## 带子的主光：能量，在相机坐标里光往哪走（从被摄物背后偏上，朝着镜头来）
const RING_LIGHT_ENERGY := 0.2
const RING_LIGHT_TRAVEL := Vector3(-0.15, -0.4, 0.9)
const BEAD_SHADER := preload("res://addons/vitrine/shaders/resin_bead.gdshader")

# ---- 卡片链 ----
const CHAIN_CARDS := 9
## 第一张的右上角（舞台像素）、宽；每张往右下走多少、宽多少
const CHAIN_FIRST := Vector3(720.0, 590.0, 150.0)
const CHAIN_STEP := Vector3(92.0, 56.0, 15.0)
const CHAIN_ROLL_A := 1.5
const CHAIN_SHEAR_A := 7.5
## B 姿势：往回收一点、转过去、压扁
const CHAIN_SHIFT_B := Vector2(-36.0, 18.0)
const CHAIN_ROLL_B := -9.0
const CHAIN_SHEAR_B := 22.0
const CHAIN_SQUASH_B := 0.72
## 换姿势：一波多久走完、每张卡自己翻多久、几秒换一次
const CHAIN_WAVE_SEC := 1.0
const CHAIN_CARD_SEC := 0.55
const CHAIN_PERIOD_SEC := 3.0
const CHAIN_DEPTH_SLANT := Vector2(-0.85, -0.25)
## 卡片链离相机多远（世界单位）、深度压到多扁（相对横向）
const CHAIN_DISTANCE := 12.0
const CHAIN_DEPTH_RATIO := 0.01
const CHAIN_LAYER := 1024
const CHAIN_LIGHT_ENERGY := 0.8
## 卡片的主光在相机坐标里往哪走：从背后偏右偏上来
const CHAIN_LIGHT_TRAVEL := Vector3(-0.746, -0.170, 0.644)

# ---- 垫在后面的平面层 ----
const UNDER_TILE := Rect2(900.0, 700.0, 250.0, 250.0)
const UNDER_LINES: Array[String] = ["SECTION 04 / ARCHIVE", "TRANSFER LOG 0001–0147", "STATUS: STANDBY"]
const UNDER_TEXT_AT := Vector2(520.0, 800.0)
const UNDER_LINE_STEP := 26.0

var _ribbon: VtCardRibbon
var _chain: VtCardChain
var _chain_rig: Node3D
var _under: SubViewport


func _build_3d(root: Node3D) -> void:
	stage.film.set_shader_parameter(&"tone_bypass", true)
	stage.film.set_shader_parameter(&"aberration_px", 0.0)
	stage.film.set_shader_parameter(&"vignette_strength", 0.0)
	stage.film.set_shader_parameter(&"grain_strength", GRAIN)
	add_environment(root, {
		"background_color": BACKGROUND,
		"ambient_light_source": Environment.AMBIENT_SOURCE_COLOR,
		"ambient_light_color": AMBIENT_COLOR,
		"ambient_light_energy": AMBIENT_ENERGY,
		"reflected_light_source": Environment.REFLECTION_SOURCE_BG,
		"fog_enabled": false,
		"glow_enabled": false,
	})
	camera = Camera3D.new()
	camera.current = true
	camera.fov = CAMERA_FOV
	camera.near = 0.05
	camera.far = 200.0
	camera.position = Vector3(0.0, 0.0, CAMERA_DISTANCE)
	root.add_child(camera)

	# 最后面：一张 2D 视口铺满屏幕，卡片压在它上面
	_under = SubViewport.new()
	_under.disable_3d = true
	_under.size = Vector2i(VtTokens.STAGE_SIZE)
	_under.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_under)
	_compose_under()
	var plate := VtScreenPlate.new()
	plate.source = _under
	camera.add_child(plate)

	# 带子：只有一盏背后的平行光，照默认那一层
	var ring_light := DirectionalLight3D.new()
	ring_light.light_energy = RING_LIGHT_ENERGY
	ring_light.light_cull_mask = 1
	camera.add_child(ring_light)
	ring_light.basis = Basis.looking_at(RING_LIGHT_TRAVEL, Vector3.UP)
	_ribbon = VtCardRibbon.new()
	_ribbon.path = _infinity_path()
	_ribbon.card_material = recipe("resin_plate").duplicate()
	var bead := ShaderMaterial.new()
	bead.shader = BEAD_SHADER
	_ribbon.bead_material = bead
	_ribbon.card_count = RING_CARDS
	_ribbon.card_size = RING_CARD_SIZE
	_ribbon.twist = RING_TWIST
	_ribbon.tilt = RING_TILT
	_ribbon.twist_wave = RING_TWIST_WAVE
	_ribbon.tilt_wave = RING_TILT_WAVE
	_ribbon.yaw_wave = RING_YAW_WAVE
	_ribbon.second_twist_wave = RING_SECOND.x
	_ribbon.second_tilt_wave = RING_SECOND.y
	_ribbon.second_yaw_wave = RING_SECOND.z
	_ribbon.position = _world_at(RING_AT, RING_DISTANCE)
	root.add_child(_ribbon)
	_ribbon.build()

	# 卡片链：坐标是舞台像素，挂在相机下面缩成世界单位，深度压扁。单独一层，只让它自己的灯照
	var chain_light := DirectionalLight3D.new()
	chain_light.light_energy = CHAIN_LIGHT_ENERGY
	chain_light.light_cull_mask = CHAIN_LAYER
	chain_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	camera.add_child(chain_light)
	chain_light.basis = Basis.looking_at(CHAIN_LIGHT_TRAVEL, Vector3.UP)
	var world_per_pixel := 2.0 * CHAIN_DISTANCE * tan(deg_to_rad(CAMERA_FOV) * 0.5) / VtTokens.STAGE_SIZE.y
	_chain_rig = Node3D.new()
	_chain_rig.transform = Transform3D(
			Basis.from_scale(Vector3(world_per_pixel, world_per_pixel, world_per_pixel * CHAIN_DEPTH_RATIO)),
			Vector3(-VtTokens.STAGE_SIZE.x * 0.5 * world_per_pixel, VtTokens.STAGE_SIZE.y * 0.5 * world_per_pixel, -CHAIN_DISTANCE))
	camera.add_child(_chain_rig)
	_chain = VtCardChain.new()
	_chain.card_material = recipe("card_resin")
	_chain.depth_slant = CHAIN_DEPTH_SLANT
	_chain.stack_first_a = 2.0
	_chain.stack_first_b = 2.0
	_chain.card_layers = CHAIN_LAYER
	_chain.material_priority = 5
	_chain_rig.add_child(_chain)


func _stage_3d() -> void:
	# 卡片链要进了树才知道深度压扁了多少
	var poses_a: Array[VtCardChain.Pose] = []
	var poses_b: Array[VtCardChain.Pose] = []
	for i in CHAIN_CARDS:
		var corner := Vector2(CHAIN_FIRST.x + CHAIN_STEP.x * i, CHAIN_FIRST.y + CHAIN_STEP.y * i)
		var width := CHAIN_FIRST.z + CHAIN_STEP.z * i
		poses_a.append(VtCardChain.Pose.make(corner, width, CHAIN_ROLL_A, CHAIN_SHEAR_A))
		poses_b.append(VtCardChain.Pose.make(corner + CHAIN_SHIFT_B, width * 1.06, CHAIN_ROLL_B, CHAIN_SHEAR_B, CHAIN_SQUASH_B))
	_chain.build(poses_a, poses_b)
	seek(0.0)
	tag_at(Vector2(520.0, 250.0), "resin_plate  ·  VtCardRibbon", "THIN PLATES ALONG A LOOP, DRAWN BACK TO FRONT\nONE SUN FROM BEHIND · FILM tone_bypass\nNO FOG, NO GLOW, FLAT AMBIENT COLOR")
	tag_at(Vector2(520.0, 360.0), "resin_bead.gdshader", "THE BEAD ON EACH PLATE · NO RECIPE FILE")
	tag_at(Vector2(520.0, 430.0), "card_resin  ·  VtCardChain", "HOLLOW CARDS ON THEIR OWN RENDER LAYER\nOWN SUN FROM BEHIND, UPPER RIGHT")
	tag_at(Vector2(1240.0, 800.0), "VtScreenPlate", "A FLAT LAYER DRAWN BEHIND ALL 3D,\nSO 3D OBJECTS CAN COVER IT")


func seek(time: float) -> void:
	super(time)
	if _ribbon == null or _chain == null or _chain.card_count() == 0:
		return
	_ribbon.flow = RING_FLOW_PER_SEC * time
	_ribbon.twist_wave_phase = RING_WAVE_PER_SEC * time
	_ribbon.second_wave_phase = RING_SECOND_PER_SEC * time
	_ribbon.arrange(camera.global_position)
	# 一波换姿势：从序号大的一头传过来，每 CHAIN_PERIOD_SEC 换一次方向
	var period := floori(time / CHAIN_PERIOD_SEC)
	var within := time - period * CHAIN_PERIOD_SEC
	var to_b := period % 2 == 0
	var last := CHAIN_CARDS - 1
	for i in CHAIN_CARDS:
		var delay := (CHAIN_WAVE_SEC - CHAIN_CARD_SEC) * float(last - i) / last
		var u := clampf((within - (CHAIN_PERIOD_SEC - CHAIN_WAVE_SEC) - delay) / CHAIN_CARD_SEC, 0.0, 1.0)
		var eased := VtChoreography.ease_value(VtChoreography.Ease.IN_OUT_CUBIC, u)
		_chain.card_at(i).blend = eased if to_b else 1.0 - eased


## 舞台像素上的一点，在离相机 distance 远的平面上对应的世界位置（相机在 z 轴上、正对原点）
func _world_at(pixel: Vector2, distance: float) -> Vector3:
	var world_per_pixel := 2.0 * distance * tan(deg_to_rad(CAMERA_FOV) * 0.5) / VtTokens.STAGE_SIZE.y
	return Vector3((pixel.x - VtTokens.STAGE_SIZE.x * 0.5) * world_per_pixel, (VtTokens.STAGE_SIZE.y * 0.5 - pixel.y) * world_per_pixel, CAMERA_DISTANCE - distance)


func _compose_under() -> void:
	var base := ColorRect.new()
	base.color = BACKGROUND
	base.size = VtTokens.STAGE_SIZE
	_under.add_child(base)
	var tile := ColorRect.new()
	tile.color = VtTokens.COLOR_TILE_INK
	tile.position = UNDER_TILE.position
	tile.size = UNDER_TILE.size
	_under.add_child(tile)
	for i in UNDER_LINES.size():
		var line := VtFlatText.new()
		line.text = UNDER_LINES[i]
		line.style = VtTokens.STYLE_FOOTER
		line.position = UNDER_TEXT_AT + Vector2(0.0, UNDER_LINE_STEP * i)
		_under.add_child(line)


## 横 8 字的闭合路径：两段圆弧在中间交叉，两股一前一后错开
func _infinity_path() -> PackedVector3Array:
	var points := PackedVector3Array()
	var sin_a := RING_LOBE_R / RING_LOBE_X
	var tangent_deg := rad_to_deg(atan2(RING_LOBE_R * sqrt(1.0 - sin_a * sin_a), RING_LOBE_R * sin_a))
	_append_arc(points, RING_LOBE_X, 180.0 - tangent_deg, -180.0 + tangent_deg)
	_append_arc(points, -RING_LOBE_X, tangent_deg, 360.0 - tangent_deg)
	for i in points.size():
		points[i].z = RING_STRAND_LIFT * cos(TAU * float(i) / points.size())
	return points


func _append_arc(points: PackedVector3Array, center_x: float, from_deg: float, to_deg: float) -> void:
	var steps := int(absf(to_deg - from_deg) / RING_STEP_DEG)
	for i in steps:
		var angle := deg_to_rad(lerpf(from_deg, to_deg, float(i) / steps))
		points.append(Vector3(center_x + RING_LOBE_R * cos(angle), -RING_LOBE_R * sin(angle), 0.0))
