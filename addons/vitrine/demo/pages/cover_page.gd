extends VtDemoMaterialPage
## 材质 · 磨砂↔清晰盖板：这套语言的招牌，磨砂表示加密，清晰表示已解密（VtRevealCover + reveal_cover）。
## 盖板自己不受灯：它读身后的画面，磨砂时糊开、提亮，清晰时原样透过去，自上而下羽化揭开。所以要点在"后面有什么"：
## 盒子里的东西必须是不透明材质（屏幕纹理里才有），离盖板正面越远糊得越开；贴在盖板前面的标签、墨迹不会被糊。
## 灯只管倒角上的高光和底座。视口开 TAA（磨砂的抽样噪声逐帧换）。

# ---- 相机和光 ----
const CAMERA_TARGET := Vector3(-2.4, 0.45, 0.0)
const CAMERA_ELEVATION := 9.0
const CAMERA_DISTANCE := 24.0
const CAMERA_FRAME_HEIGHT := 7.4
const GRAIN := 0.008
## 磨砂的盖板比背景亮得多（场景值 4 上下）：泛光的阈值要提到它之上，不然整块盖板泛光，贴在前面的标签都被洗白
const GLOW_THRESHOLD := 12.0
## 主光：从盖板背后、接近水平打来的平行光，比环境冷一点
const SUN_ENERGY := 1.2
const SUN_COLOR := Color(0.96, 0.97, 1.0)
const SUN_ORBIT := Vector3(180.0, 8.0, 10.0)
## 一块前上方的长条面光：底座的明暗、盖板倒角上的高光
const TOP_ENERGY := 6.0
const TOP_SIZE := Vector2(14.0, 3.0)
const TOP_ORBIT := Vector3(20.0, 62.0, 9.0)

# ---- 盖板和里面的东西（盖板局部坐标，正面在 z = +厚度的一半）----
const COVER_SIZE := Vector3(5.0, 3.333, 0.4)
const COVER_BEVEL := 0.05
const COVER_YAW_DEG := -24.0
const SEGMENTS := 96
## 环：[圆心 x, y, 内半径, 外半径, 后, 前]。灰的两个，橙的一个
const RINGS_GREY := [[-0.85, -0.2, 0.62, 1.0, -0.16, -0.06], [1.25, -0.05, 0.36, 0.56, -0.16, -0.06]]
const RING_ORANGE := [1.25, -0.05, 0.24, 0.33, -0.16, -0.03]
const GREY := Color(0.56, 0.55, 0.53)
const ORANGE := Color(0.86, 0.4, 0.1)
## 紧贴着正面里侧的一排短条：离盖板近，磨砂时也几乎不糊
const TICKS := 9
const TICK_SIZE := Vector3(0.05, 0.22, 0.02)
const TICK_AT := Vector3(1.05, -1.2, 0.17)
const TICK_STEP := 0.1
## 贴在盖板前面的：受光的标签条、一道墨线（ink：透明通道，排在盖板后面画，不进屏幕纹理）
const LABEL_AT := Vector3(-1.55, 1.18, 0.0)
const LABEL_SIZE := Vector2(1.3, 0.3)
const INK_SIZE := Vector3(0.9, 0.035, 0.004)
const INK_AT := Vector3(-1.75, 0.9, 0.0)
const FRONT_LIFT := 0.004
## 底座
const PLINTH_SIZE := Vector3(6.6, 0.3, 2.4)
const PLINTH_BEVEL := 0.04

# ---- 一轮：磨砂停一会儿，揭开，清晰停一会儿，盖回去 ----
const T_REVEAL := 1.2
const REVEAL_SEC := 1.3
const T_COVER := 4.6
const COVER_SEC := 0.6
const LOOP_SEC := 5.8

const STRIP_SCENE := "res://addons/vitrine/components/label_strip.tscn"

## 揭开的进度，时间表走它
var clarity: float = 0.0:
	set(value):
		clarity = value
		if _cover != null:
			_cover.clarity = clarity

var _cover: VtRevealCover


func _choreograph(motion: VtChoreography) -> void:
	if dark:
		return
	motion.ramp(self, ^"clarity", T_REVEAL, REVEAL_SEC, 0.0, 1.0, VtChoreography.Ease.IN_OUT_SINE)
	motion.ramp(self, ^"clarity", T_COVER, COVER_SEC, 1.0, 0.0, VtChoreography.Ease.IN_OUT_SINE)
	mark_loop(motion, LOOP_SEC)


func _build_3d(root: Node3D) -> void:
	set_view(&"use_taa", true)
	stage.film.set_shader_parameter(&"grain_strength", GRAIN)
	add_environment(root, {"glow_hdr_threshold": GLOW_THRESHOLD})
	add_camera(root, CAMERA_TARGET, 0.0, CAMERA_ELEVATION, CAMERA_DISTANCE, CAMERA_FRAME_HEIGHT)
	var sun := DirectionalLight3D.new()
	sun.light_color = SUN_COLOR
	sun.light_energy = SUN_ENERGY
	root.add_child(sun)
	orbit(sun, Vector3.ZERO, SUN_ORBIT.x, SUN_ORBIT.y, SUN_ORBIT.z)
	var top := AreaLight3D.new()
	top.light_energy = TOP_ENERGY
	top.area_size = TOP_SIZE
	top.area_range = 40.0
	root.add_child(top)
	orbit(top, Vector3.ZERO, TOP_ORBIT.x, TOP_ORBIT.y, TOP_ORBIT.z)

	var rig := Node3D.new()
	rig.rotation_degrees.y = COVER_YAW_DEG
	root.add_child(rig)
	_cover = VtRevealCover.new()
	_cover.recipe = recipe("reveal_cover") as ShaderMaterial
	_cover.cover_size = COVER_SIZE
	_cover.bevel = COVER_BEVEL
	_cover.clarity = clarity
	rig.add_child(_cover)

	# 盒子里的东西：都是不透明、受灯的普通材质
	var grey := StandardMaterial3D.new()
	grey.albedo_color = GREY
	grey.roughness = 0.5
	var orange := StandardMaterial3D.new()
	orange.albedo_color = ORANGE
	orange.roughness = 0.6
	for ring: Array in RINGS_GREY:
		_add_ring(rig, ring, grey)
	_add_ring(rig, RING_ORANGE, orange)
	var tick := BoxMesh.new()
	tick.size = TICK_SIZE
	for i in TICKS:
		add_mesh(rig, tick, grey, Transform3D(Basis(Vector3.BACK, deg_to_rad(-30.0)), TICK_AT + Vector3(TICK_STEP * i, 0.0, 0.0)))

	# 贴在盖板前面的
	var front := COVER_SIZE.z * 0.5 + FRONT_LIFT
	var strip := (load(STRIP_SCENE) as PackedScene).instantiate() as VtLabelStrip
	strip.text = "FILE 01"
	strip.size = LABEL_SIZE
	strip.text_size = 0.17
	strip.thickness = 0.02
	strip.position = LABEL_AT + Vector3(0.0, 0.0, front + 0.01)
	rig.add_child(strip)
	var ink_bar := BoxMesh.new()
	ink_bar.size = INK_SIZE
	add_mesh(rig, ink_bar, recipe("ink"), Transform3D(Basis.IDENTITY, INK_AT + Vector3(0.0, 0.0, front))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 底座：受光的白板（panel_board）
	var plinth_at := Vector3(0.0, -COVER_SIZE.y * 0.5 - PLINTH_SIZE.y * 0.5, 0.0)
	add_mesh(rig, rounded_box(PLINTH_SIZE, PLINTH_BEVEL), recipe("panel_board"), Transform3D(Basis.IDENTITY, plinth_at))


func _stage_3d() -> void:
	tag_at(Vector2(520.0, 250.0), "reveal_cover  ·  VtRevealCover", "OPAQUE CONTENT BEHIND IT · VIEWPORT TAA\nGLOW THRESHOLD ABOVE THE COVER\nclarity WIPES IT CLEAR FROM THE TOP")
	tag_at(Vector2(520.0, 360.0), "ink", "A MARK ON THE FRONT: DRAWN AFTER\nTHE GLASS, SO THE FROST NEVER BLURS IT")
	tag_at(Vector2(520.0, 440.0), "panel_board", "THE LIT WHITE PLINTH")


func _add_ring(parent: Node3D, ring: Array, material: Material) -> void:
	var mesh := VtRevolveMesh.build(VtRevolveMesh.rectangle_profile(ring[2], ring[3], ring[4], ring[5]), 0.0, 360.0, SEGMENTS, true)
	add_mesh(parent, mesh, material, Transform3D(Basis.IDENTITY, Vector3(ring[0], ring[1], 0.0)))
