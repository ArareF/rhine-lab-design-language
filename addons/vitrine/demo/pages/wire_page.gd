extends VtDemoMaterialPage
## 材质 · X 光壳和线框：半透明的壳（xray_shell）、实心的橙色内嵌（solid_orange）、白细线（solid_white）、网格地面（grid_floor），
## 用库里的三个程序化网格搭：VtRevolveMesh（环、弧、低分段的尖针）、VtRibbonMesh（带子和它的白边）、VtStrokeBandMesh（地面上的外框线）。
## 这一组全是直接给显示值、不受灯的：film_finish 开 tone_bypass，环境不要雾、不要泛光。场景里一盏灯都没有。
## 配方里"假定的光"是按 Z 朝上的世界写的（xray_shell_dark、solid_* 的 light_direction），所以这一页的世界也是 Z 朝上，相机从 -Y 一侧看过来。
## 暗色：同一套几何换成 xray_shell_dark、solid_orange_dark、grid_floor_dark，底是黑的。亮底上壳是挡光（乘），黑底上壳是散射光（加）。

const BACKGROUND_LIGHT := Color(0.9216, 0.902, 0.8863)
const BACKGROUND_DARK := Color(0.0, 0.0, 0.0)
const GRAIN := 0.004

# ---- 相机：绕竖轴（Z）慢慢转 ----
const CAMERA_TARGET := Vector3(0.2, 0.2, 1.5)
const CAMERA_DISTANCE := 14.0
const CAMERA_ELEVATION := 36.0
const CAMERA_FOV := 37.0
const CAMERA_AZIMUTH_START := -14.0
const CAMERA_AZIMUTH_PER_SEC := 4.0
## 相机往左挪一点（世界单位）：东西在画面里靠右，左边留给标注
const CAMERA_SHIFT := 3.1

# ---- 两个环（世界单位，Z 朝上）----
const BIG_AT := Vector2(-1.5, 0.0)
const SMALL_AT := Vector2(2.7, 0.5)
const SEGMENTS := 96
## 壳的轮廓：[半径, 高度, 权重]，闭合。同一个点写两遍是硬棱
const BIG_SHELL := [[2.4, 0.04, 1.0], [2.4, 0.5, 1.0], [2.26, 0.62, 1.0], [1.72, 0.62, 1.0], [1.72, 0.62, 1.0], [1.58, 0.5, 1.0], [1.58, 0.04, 1.0], [1.58, 0.04, 1.0]]
const BIG_HUB := [[1.18, 0.04, 0.8], [1.18, 0.3, 0.8], [1.18, 0.3, 0.8], [0.86, 0.3, 0.8], [0.86, 0.3, 0.8], [0.86, 0.04, 0.8], [0.86, 0.04, 0.8]]
const SMALL_SHELL := [[1.36, 0.04, 1.0], [1.36, 0.66, 1.0], [1.26, 0.76, 1.0], [0.78, 0.76, 1.0], [0.78, 0.76, 1.0], [0.68, 0.66, 1.0], [0.68, 0.04, 1.0], [0.68, 0.04, 1.0]]
## 橙色内嵌：[圆心, 内半径, 外半径, 下, 上, 起角, 止角]
const INLAYS := [
	[BIG_AT, 1.9, 2.12, 0.16, 0.44, 196.0, 318.0],
	[BIG_AT, 1.74, 1.86, 0.5, 0.66, 30.0, 150.0],
	[SMALL_AT, 0.86, 1.04, 0.28, 0.72, 0.0, 360.0],
	[SMALL_AT, 1.2, 1.32, 0.1, 0.3, 215.0, 340.0],
]
## 顶面和地面上的白细线：[圆心, 半径, 高度, 线宽]
const WHITE_RINGS := [
	[BIG_AT, 2.3, 0.63, 0.022], [BIG_AT, 1.66, 0.63, 0.022], [SMALL_AT, 1.3, 0.77, 0.022], [SMALL_AT, 0.74, 0.77, 0.022],
	[BIG_AT, 2.62, 0.012, 0.012], [SMALL_AT, 1.56, 0.012, 0.012],
]
const WHITE_THICKNESS := 0.01
## 带子：从大环前面绕到小环（x, y, 高度）
const BAND_PATH: Array[Vector3] = [Vector3(-1.9, -2.55, 0.3), Vector3(-0.4, -2.6, 0.32), Vector3(1.0, -2.3, 0.35), Vector3(2.2, -1.7, 0.38), Vector3(3.3, -0.95, 0.4)]
const BAND_HALF_WIDTH := 0.3
const BAND_EDGE_HALF_WIDTH := 0.011
## 尖针：六边的回转体。位置、轮廓 [半径, 高度]
const SPIRES: Array[Vector2] = [Vector2(-3.6, -2.2), Vector2(-2.9, -2.75)]
const SPIRE_PROFILE := [[0.012, 0.04], [0.03, 0.3], [0.045, 0.8], [0.06, 0.88], [0.12, 0.92], [0.14, 1.0], [0.09, 1.1], [0.045, 1.16], [0.03, 1.45], [0.008, 1.9]]
const SPIRE_SEGMENTS := 6
const SPIRE_DENSITY := 0.9
## 地面上的外框线（闭合折线）和线宽
const OUTLINE: Array[Vector2] = [Vector2(-5.2, -3.2), Vector2(1.0, -3.2), Vector2(1.5, -2.6), Vector2(4.7, -2.6), Vector2(4.7, 2.5), Vector2(1.4, 2.5), Vector2(0.9, 3.1), Vector2(-5.2, 3.1)]
const OUTLINE_WIDTH := 0.026
const OUTLINE_HEIGHT := 0.012
const FLOOR_SIZE := 80.0
## 亮色的地面只铺环脚下那一片（配方的 reveal_*），标注那边留白；暗色整张铺开，远处自己融进黑里
const FLOOR_REVEAL_LIGHT := Vector2(5.4, 3.2)

var _content: Node3D


func _has_dark() -> bool:
	return true


func _build_3d(root: Node3D) -> void:
	stage.film.set_shader_parameter(&"tone_bypass", true)
	stage.film.set_shader_parameter(&"aberration_px", 0.0)
	stage.film.set_shader_parameter(&"vignette_strength", 0.0)
	stage.film.set_shader_parameter(&"grain_strength", GRAIN)
	add_environment(root, {
		"background_color": BACKGROUND_DARK if dark else BACKGROUND_LIGHT,
		"fog_enabled": false,
		"glow_enabled": false,
	})
	camera = Camera3D.new()
	camera.current = true
	camera.fov = CAMERA_FOV
	camera.far = 200.0
	root.add_child(camera)
	_content = Node3D.new()
	root.add_child(_content)

	var shell := recipe("xray_shell_dark" if dark else "xray_shell")
	var orange := recipe("solid_orange_dark" if dark else "solid_orange")
	var white := recipe("solid_white")
	var ground := recipe("grid_floor_dark") if dark else recipe("grid_floor", {&"reveal_radius": FLOOR_REVEAL_LIGHT.x, &"reveal_soft": FLOOR_REVEAL_LIGHT.y})

	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * FLOOR_SIZE
	plane.orientation = PlaneMesh.FACE_Z
	add_mesh(_content, plane, ground)

	_add_shell(BIG_AT, BIG_SHELL, SEGMENTS, shell)
	_add_shell(BIG_AT, BIG_HUB, SEGMENTS, shell)
	_add_shell(SMALL_AT, SMALL_SHELL, SEGMENTS, shell)
	for entry: Array in INLAYS:
		var whole: bool = entry[6] - entry[5] >= 360.0
		var inlay := VtRevolveMesh.build(VtRevolveMesh.rectangle_profile(entry[1], entry[2], entry[3], entry[4]), entry[5], entry[6], SEGMENTS, true, PackedFloat32Array(), not whole)
		add_mesh(_content, inlay, orange, _at(entry[0]))
	for entry: Array in WHITE_RINGS:
		var half: float = entry[3] * 0.5
		var line := VtRevolveMesh.build(VtRevolveMesh.rectangle_profile(entry[1] - half, entry[1] + half, entry[2], entry[2] + WHITE_THICKNESS), 0.0, 360.0, SEGMENTS, true)
		add_mesh(_content, line, white, _at(entry[0]))

	# 带子：壳的材质，两条边各描一条白线
	var path := VtRibbonMesh.smooth_path(PackedVector3Array(BAND_PATH))
	add_mesh(_content, VtRibbonMesh.build(path, BAND_HALF_WIDTH), shell)
	for side: float in [-1.0, 1.0]:
		add_mesh(_content, VtRibbonMesh.build(VtRibbonMesh.offset_path(path, BAND_HALF_WIDTH * side), BAND_EDGE_HALF_WIDTH), white)

	# 尖针：分段少，就是六棱的。壳的副本，密度高一些（细的东西光程短）
	var spire_recipe := recipe("xray_shell_dark" if dark else "xray_shell", {&"density": SPIRE_DENSITY})
	var spire_profile := PackedVector2Array()
	for point: Array in SPIRE_PROFILE:
		spire_profile.append(Vector2(point[0], point[1]))
	var spire := VtRevolveMesh.build(spire_profile, 0.0, 360.0, SPIRE_SEGMENTS)
	for at in SPIRES:
		add_mesh(_content, spire, spire_recipe, _at(at))

	var outline := add_mesh(_content, VtStrokeBandMesh.build(PackedVector2Array(OUTLINE), OUTLINE_WIDTH), white)
	outline.position.z = OUTLINE_HEIGHT


func _stage_3d() -> void:
	seek(0.0)
	if dark:
		tag_at(Vector2(520.0, 250.0), "xray_shell_dark", "THE SHELL SCATTERS LIGHT: ADDITIVE ON BLACK\nGRAZING EDGES GLOW, READS AS WIREFRAME")
		tag_at(Vector2(520.0, 330.0), "solid_orange_dark  ·  solid_white", "UNLIT SOLIDS AND THIN LINES, DISPLAY VALUES")
		tag_at(Vector2(520.0, 390.0), "grid_floor_dark", "DIM GREY LINES THAT MELT INTO BLACK")
	else:
		tag_at(Vector2(520.0, 250.0), "xray_shell", "THE SHELL ONLY DIMS WHAT IS BEHIND: MULTIPLY\nNO LIGHTS IN THE SCENE · FILM tone_bypass")
		tag_at(Vector2(520.0, 330.0), "solid_orange  ·  solid_white", "UNLIT SOLIDS AND THIN LINES, DISPLAY VALUES")
		tag_at(Vector2(520.0, 390.0), "grid_floor", "A PLANE; reveal_radius KEEPS IT UNDER THE SUBJECT")
	tag_at(Vector2(520.0, 450.0), "VtRevolveMesh  ·  VtRibbonMesh  ·  VtStrokeBandMesh", "RINGS, ARCS AND SPIRES · THE BAND · THE FLOOR OUTLINE")


func seek(time: float) -> void:
	super(time)
	if camera == null:
		return
	var azimuth := deg_to_rad(CAMERA_AZIMUTH_START + CAMERA_AZIMUTH_PER_SEC * time)
	var elevation := deg_to_rad(CAMERA_ELEVATION)
	var offset := Vector3(sin(azimuth) * cos(elevation), -cos(azimuth) * cos(elevation), sin(elevation)) * CAMERA_DISTANCE
	camera.look_at_from_position(CAMERA_TARGET + offset, CAMERA_TARGET, Vector3(0.0, 0.0, 1.0))
	camera.translate_object_local(Vector3(-CAMERA_SHIFT, 0.0, 0.0))


func _at(center: Vector2) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(center.x, center.y, 0.0))


func _add_shell(center: Vector2, outline: Array, segments: int, material: Material) -> void:
	var profile := PackedVector2Array()
	var weights := PackedFloat32Array()
	for point: Array in outline:
		profile.append(Vector2(point[0], point[1]))
		weights.append(point[2])
	add_mesh(_content, VtRevolveMesh.build(profile, 0.0, 360.0, segments, true, weights), material, _at(center))
