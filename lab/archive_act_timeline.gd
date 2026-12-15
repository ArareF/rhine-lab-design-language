class_name ArchiveActTimeline
extends Node
## R1 档案幕 28.2–46.36s 的总时钟（docs/lab-notes/R1-archive.md）：相机读 tools/blender/shots/archive_act.json，其余都写成一份 VtChoreography 时间表，只看时间、不存中间状态，所以定格、逐帧、往回跳都准。
## 阵列和抽出盒停在 array_motion_quick2 最后一帧的样子（节点 ArrayHold，就是 ArrayTimeline 定格在 28.2），这里只接着改相机、淡出和后面的东西。
## 时间接口和 ArrayTimeline 一样：freeze_time 定格，sequence_dir 逐帧截图，time_changed 带平面层。串全片时从外面调 seek。

## 相机文件（tools/blender/solve/write_archive_act.py 写）
@export_file("*.json") var act_file: String = "res://tools/blender/shots/archive_act.json"
## 定格在这个时刻（秒），截图用。小于 0 时从头循环播放
@export var freeze_time: float = -1.0
## 非空时逐帧定格截图到这个目录：f001.png 是 sequence_from 那一帧，存完退出
@export var sequence_dir: String = ""
## 逐帧截图的范围（秒）。小于 0 表示整段
@export var sequence_from: float = -1.0
@export var sequence_to: float = -1.0
## 逐帧截图每隔几帧存一张（看幕结构时用）
@export var sequence_stride: int = 1
@export var camera: SolvedCamera
@export var array: ArchiveArray
@export var cassette: ArchiveCassette
## 验证往回跳用：大于等于 0 时开始前先跳到这个时刻再跳回来，画面应该和直接定格一样
@export var seek_probe: float = -1.0
## 爆炸图（没有就不画，只跑前面几段）
@export var exploded: ArchiveExploded
## 网格地面
@export var floor_mesh: MeshInstance3D
## 下面这些配方只有这个镜头用，时间表改它们的参数
## 盖板
@export var cover_material: ShaderMaterial
## 浮雕字
@export var letter_material: ShaderMaterial
## 盒内的卷盘（不透明）、薄膜（乘法）：换成 3D 版时淡掉
@export var reel_material: ShaderMaterial
@export var film_material: ShaderMaterial
## 网格地面
@export var floor_material: ShaderMaterial
## 网格地面在这一幕怎么摆（地面的局部 xy，世界单位）：格子原点、铺开的中心。配方里不存这两个数；命令行用 --node.Timeline:floor_grid_origin=… 覆盖
@export var floor_grid_origin: Vector2 = Vector2(-2.48333, 3.26667)
@export var floor_reveal_center: Vector2 = Vector2(-0.3, 1.6)

## 每次按时间摆好以后发，平面层跟着它走（LabShot.flat_clock）
signal time_changed(seconds: float)

const SEQUENCE_SETTLE_FRAMES := 3
const FILM_NODE_PATH := ^"Stage/Film"
const FILM_ZOOM_BLUR_PARAMETER := &"zoom_blur"

# ---- 时间表：原片的秒数（量法见 R1-archive.md）----
const T_START := 28.2
const T_END := 46.36
## 解密线：线从两个对角往中间长，到这一刻接上
const T_LINE_GROW := 28.2
const LINE_GROW_SEC := 1.4
## 线往中点收。前 0.5s 收掉大半，后面慢慢收完
const T_LINE_COLLAPSE := 31.64
const LINE_COLLAPSE_SEC := 1.26
## 角标进场、退场：[第几个角（左下 0、右下 1、右上 2、左上 3）, 开始时刻]
const MARK_FLICKERS_IN := [[2, 28.20], [3, 28.24], [0, 28.28], [1, 28.32]]
const MARK_FLICKERS_OUT := [[1, 31.84], [2, 31.88], [3, 31.96], [0, 32.04]]
const MARK_AXES: Array[NodePath] = [^"decrypt_mark_opacity:x", ^"decrypt_mark_opacity:y", ^"decrypt_mark_opacity:z", ^"decrypt_mark_opacity:w"]
## 解密线两端占对角线的比例（和 ArchiveCassette 的默认值一样），线从这里长到中点
const LINE_FROM := 0.045
const LINE_TO := 0.957
const LINE_MIDDLE := 0.501
## 盖板从烘好的光淡到实时玻璃。这时相机刚开始转
const T_COVER_LIVE := 31.4
const COVER_LIVE_SEC := 0.6
## 盖板自上而下变清晰
const T_REVEAL := 32.62
const REVEAL_SEC := 0.85
## 盖板内区：[时刻, 透射（显示线性值 ÷ 背景）, 散射, 刻线的深度, 浮雕字的不透明度]。33.4 变成浅的清晰态，34.6 起变米黄，刻线、浮雕字越来越深
const CLEAR_KEYS := [
	[32.6, Vector3(0.74, 0.74, 0.74), Vector3(0.264, 0.253, 0.246), 0.2, 0.1],
	[33.8, Vector3(0.942, 0.923, 0.904), Vector3(0.0, 0.0, 0.0), 0.45, 0.45],
	[34.6, Vector3(0.942, 0.923, 0.904), Vector3(0.0, 0.0, 0.0), 0.55, 0.7],
	[35.4, Vector3(0.933, 0.886, 0.831), Vector3(0.0, 0.0, 0.0), 0.9, 1.0],
]
## 盖板溶解（原片 35.88 起变淡，36.24 标签最后一点没了）
const T_COVER_DISSOLVE := 35.88
const COVER_DISSOLVE_SEC := 0.36
## 阵列退出画面以后不画了（省性能）
const T_ARRAY_GONE := 35.6
## 平的卷盘换成 3D 的爆炸图：相机刚开始倒下来的时候交叉淡
## 卷盘配方的透射比指数（不透明的卷盘只画前面一层，顶点色开过方，要补回来），淡的时候按比例走到 0
const REEL_CLEAR_GAMMA := 1.2
const T_DECAL_IN := 37.56
const DECAL_IN_SEC := 0.12
const T_EXPLODED_IN := 38.0
const EXPLODED_IN_SEC := 1.0
const T_INNER_GONE := 37.72
## 贴花后面变淡一点，壳的灰是实的
const T_DECAL_SOFTEN := 38.1
const DECAL_SOFTEN_SEC := 1.0
const DECAL_SOFT := 0.15
## 网格地面从中心铺开、淡入
const T_FLOOR_IN := 38.04
const FLOOR_IN_SEC := 1.0
const FLOOR_RADIUS_FROM := 0.0
const FLOOR_RADIUS_TO := 14.0
## 转场：径向模糊一路加到结尾
const T_BLUR_IN := 45.98
const BLUR_MAX := 0.32

# 阵列的屏幕淡出：[时刻, 中心 x, 中心 y, 半轴右, 半轴左, 半轴上, 半轴下, 指数, 范围起, 范围止]（中心 y 向上，文件里 fade 的顺序）
const ARRAY_FADE_KEYS := [
	[31.4, 0.6964, -0.4675, 0.4159, 1.1375, 1.4038, 0.2508, 3.992, 0.04, 0.9],
	[33.0, 0.56, -0.40, 0.42, 0.42, 0.70, 0.30, 4.0, 0.2, 1.4],
	[34.2, 0.5, -0.35, 0.235, 0.235, 0.50, 0.34, 8.0, 0.0, 1.35],
]

## 下面这些变量是时间表写的，_push 再送进材质
var array_fade_position: float = 0.0
var clear_position: float = 0.0
var cover_opacity: float = 1.0
var cover_live: float = 0.0
var array_visible: float = 1.0
var zoom_blur: float = 0.0
var floor_opacity: float = 0.0
var floor_radius: float = FLOOR_RADIUS_FROM
var exploded_strength: float = 0.0
var decal_strength: float = 0.0
var inner_visible: float = 1.0

var _motion := VtChoreography.new()
var _start_time: float = T_START
var _frame_step: float = 0.04
var _rotations: Array[Quaternion] = []
var _origins: PackedVector3Array = []
var _fovs: PackedFloat32Array = []
var _time: float = T_START
var _film: ShaderMaterial = null


func _ready() -> void:
	if not _load_act():
		set_process(false)
		return
	var film_node := get_tree().current_scene.get_node_or_null(FILM_NODE_PATH) as CanvasItem
	if film_node != null:
		_film = film_node.material as ShaderMaterial
	if floor_material != null:
		floor_material.set_shader_parameter(&"grid_origin", floor_grid_origin)
		floor_material.set_shader_parameter(&"reveal_center", floor_reveal_center)
	_choreograph(_motion)
	_motion.set_tempo(VtChoreography.Tempo.ORIGINAL)
	_time = freeze_time if freeze_time >= 0.0 else _start_time
	if seek_probe >= 0.0:
		seek(seek_probe)
	seek(_time)
	if not sequence_dir.is_empty():
		set_process(false)
		_capture_sequence()


func _process(delta: float) -> void:
	if freeze_time >= 0.0:
		return
	_time += delta
	if _time > T_END:
		_time = T_START + fmod(_time - T_START, T_END - T_START)
	seek(_time)


## 跳到这个时刻
func seek(time: float) -> void:
	_motion.apply(time)
	_apply_camera(time)
	_push()
	time_changed.emit(time)


func _load_act() -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(act_file))
	if not parsed is Dictionary or not parsed.has("frames"):
		push_error("相机文件读不了：%s（%s）" % [act_file, error_string(FileAccess.get_open_error())])
		return false
	var act: Dictionary = parsed
	_start_time = float(act["t0"])
	_frame_step = float(act["dt"])
	var origin: Dictionary = act["pulled"]
	for frame: Dictionary in act["frames"]:
		var pose := camera.pose_transform({"rvec": frame["rvec"], "tvec": frame["tvec"], "pulled": origin})
		_rotations.append(pose.basis.get_rotation_quaternion())
		_origins.append(pose.origin)
		_fovs.append(camera.fov_of(float(frame["f_px"])))
	return true


func _apply_camera(time: float) -> void:
	var frame_position := clampf((time - _start_time) / _frame_step, 0.0, _rotations.size() - 1.0)
	var a := mini(int(frame_position), _rotations.size() - 2)
	var b := a + 1
	var weight := frame_position - a
	camera.global_transform = Transform3D(Basis(_rotations[a].slerp(_rotations[b], weight)), _origins[a].lerp(_origins[b], weight))
	camera.fov = lerpf(_fovs[a], _fovs[b], weight)


func _choreograph(motion: VtChoreography) -> void:
	motion.set_at(cassette, T_START, {"decrypt_marks_visible": true})
	# 角标先都藏着，再一个一个闪进来
	cassette.decrypt_mark_opacity = Vector4.ZERO
	for entry: Array in MARK_FLICKERS_IN:
		motion.flicker(cassette, entry[1], VtTokens.FLICKER_IN, MARK_AXES[entry[0]])
	for entry: Array in MARK_FLICKERS_OUT:
		motion.flicker(cassette, entry[1], VtTokens.FLICKER_OUT, MARK_AXES[entry[0]])
	motion.converge_line(cassette, T_LINE_GROW, LINE_GROW_SEC, ^"decrypt_gap_from", ^"decrypt_gap_to", LINE_FROM, LINE_TO, LINE_MIDDLE)
	motion.collapse_line(cassette, T_LINE_COLLAPSE, LINE_COLLAPSE_SEC, ^"decrypt_line_from", ^"decrypt_line_to", LINE_FROM, LINE_TO, LINE_MIDDLE)
	motion.set_at(cassette, T_LINE_COLLAPSE + LINE_COLLAPSE_SEC, {"decrypt_marks_visible": false})

	motion.ramp(self, ^"cover_live", T_COVER_LIVE, COVER_LIVE_SEC, 0.0, 1.0)
	motion.ramp(cassette, ^"clarity", T_REVEAL, REVEAL_SEC, 0.0, 1.0)
	for i in range(1, CLEAR_KEYS.size()):
		var key_from: Array = CLEAR_KEYS[i - 1]
		var key_to: Array = CLEAR_KEYS[i]
		motion.ramp(self, ^"clear_position", key_from[0], key_to[0] - key_from[0], i - 1.0, float(i), VtChoreography.Ease.IN_OUT_CUBIC)
	motion.ramp(self, ^"cover_opacity", T_COVER_DISSOLVE, COVER_DISSOLVE_SEC, 1.0, 0.0, VtChoreography.Ease.LINEAR)
	for i in range(1, ARRAY_FADE_KEYS.size()):
		var fade_from: Array = ARRAY_FADE_KEYS[i - 1]
		var fade_to: Array = ARRAY_FADE_KEYS[i]
		motion.ramp(self, ^"array_fade_position", fade_from[0], fade_to[0] - fade_from[0], i - 1.0, float(i), VtChoreography.Ease.IN_OUT_CUBIC)
	motion.set_at(self, T_ARRAY_GONE, {"array_visible": 0.0})
	motion.ramp(self, ^"decal_strength", T_DECAL_IN, DECAL_IN_SEC, 0.0, 1.0)
	motion.ramp(self, ^"decal_strength", T_DECAL_SOFTEN, DECAL_SOFTEN_SEC, 1.0, DECAL_SOFT, VtChoreography.Ease.IN_OUT_CUBIC)
	motion.ramp(self, ^"exploded_strength", T_EXPLODED_IN, EXPLODED_IN_SEC, 0.0, 1.0, VtChoreography.Ease.IN_OUT_CUBIC)
	motion.set_at(self, T_INNER_GONE, {"inner_visible": 0.0})
	motion.ramp(self, ^"floor_opacity", T_FLOOR_IN, FLOOR_IN_SEC, 0.0, 1.0, VtChoreography.Ease.IN_OUT_CUBIC)
	motion.ramp(self, ^"floor_radius", T_FLOOR_IN, FLOOR_IN_SEC, FLOOR_RADIUS_FROM, FLOOR_RADIUS_TO)
	motion.ramp(self, ^"zoom_blur", T_BLUR_IN, T_END - T_BLUR_IN, 0.0, BLUR_MAX, VtChoreography.Ease.IN_QUART)


## 把时间表写好的变量送进材质、节点
func _push() -> void:
	cassette.set_cover_mix(cover_live)
	if array != null:
		array.visible = array_visible > 0.5
		if array.visible:
			_push_array_fade()
	if cover_material != null:
		var key := clampf(clear_position, 0.0, CLEAR_KEYS.size() - 1.001)
		var at := int(key)
		var from: Array = CLEAR_KEYS[at]
		var to: Array = CLEAR_KEYS[at + 1]
		cover_material.set_shader_parameter(&"clear_transmit", (from[1] as Vector3).lerp(to[1], key - at))
		cover_material.set_shader_parameter(&"clear_scatter", (from[2] as Vector3).lerp(to[2], key - at))
		cover_material.set_shader_parameter(&"line_strength", lerpf(from[3], to[3], key - at))
		if letter_material != null:
			letter_material.set_shader_parameter(&"clear_alpha", lerpf(from[4], to[4], key - at))
	cassette.set_shell_dissolve(1.0 - cover_opacity)
	cassette.set_inner_visible(inner_visible > 0.5)
	if exploded != null:
		exploded.strength = exploded_strength
		exploded.decal_strength = decal_strength
	var inner_fade := clampf(1.0 - decal_strength, 0.0, 1.0) if inner_visible > 0.5 else 0.0
	if reel_material != null:
		reel_material.set_shader_parameter(&"clear_gamma", REEL_CLEAR_GAMMA * inner_fade)
	if film_material != null:
		film_material.set_shader_parameter(&"strength", inner_fade)
	if floor_material != null:
		floor_material.set_shader_parameter(&"opacity", floor_opacity)
		floor_material.set_shader_parameter(&"reveal_radius", floor_radius)
	# 地面是不透明的，没淡入的时候挡住身后的阵列，要藏起来
	if floor_mesh != null:
		floor_mesh.visible = floor_opacity > 0.0
	if _film != null:
		_film.set_shader_parameter(FILM_ZOOM_BLUR_PARAMETER, zoom_blur)


func _push_array_fade() -> void:
	var key := clampf(array_fade_position, 0.0, ARRAY_FADE_KEYS.size() - 1.001)
	var at := int(key)
	var from: Array = ARRAY_FADE_KEYS[at]
	var to: Array = ARRAY_FADE_KEYS[at + 1]
	var weight := key - at
	var values: Array[float] = []
	for i in range(1, from.size()):
		values.append(lerpf(from[i], to[i], weight))
	array.set_recipe_parameter(&"fade_center", Vector2(values[0], values[1]))
	array.set_recipe_parameter(&"fade_axes", Vector4(values[2], values[3], values[4], values[5]))
	array.set_recipe_parameter(&"fade_power", values[6])
	array.set_recipe_parameter(&"fade_range", Vector2(values[7], values[8]))


func _capture_sequence() -> void:
	var stage := get_tree().current_scene.get_node("Stage") as SubViewport
	var from_time := sequence_from if sequence_from >= 0.0 else T_START
	var to_time := sequence_to if sequence_to >= 0.0 else T_END
	var count := int(round((to_time - from_time) / _frame_step)) + 1
	var saved := 0
	for i in range(0, count, sequence_stride):
		seek(from_time + i * _frame_step)
		for wait in SEQUENCE_SETTLE_FRAMES:
			await RenderingServer.frame_post_draw
		saved += 1
		var error := stage.get_texture().get_image().save_png("%s/f%03d.png" % [sequence_dir, saved])
		if error != OK:
			push_error("截图保存失败（%s）：%s" % [error_string(error), sequence_dir])
			get_tree().quit(1)
			return
	print("逐帧截图已保存：", sequence_dir, " 共 ", saved, " 张")
	get_tree().quit(0)
