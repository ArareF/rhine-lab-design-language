class_name OpeningActTimeline
extends Node
## R2 开场 0–23.84s 的总时钟（docs/lab-notes/R2-opening.md）。20.84 以前只有平面层；20.84 起是阵列：相机读 tools/blender/shots/opening_array.json，盒子高度按时间现算，只看时间、不存中间状态。
## 23.84 这一刻要和 array_motion_flat 第一帧一样：阵列就是定稿那份排布（节点 Array），ArrayHold 是定格在 23.84 的 ArrayTimeline。外扩的盒子（节点 Extra）只在前面用，走到结尾前藏起来。
## 时间接口和 ArrayTimeline、ArchiveActTimeline 一样：freeze_time 定格，sequence_dir 逐帧截图，time_changed 带平面层。串全片时从外面调 seek。

## 相机和外扩的盒子（tools/blender/solve/write_opening_array.py 写）
@export_file("*.json") var act_file: String = "res://tools/blender/shots/opening_array.json"
## 定稿排布的动画文件：取 23.84 那一帧的盒子高度
@export_file("*.json") var motion_file: String = "res://tools/blender/shots/motion_24_27_quick2.json"
## 定格在这个时刻（秒），截图用。小于 0 时从头循环播放
@export var freeze_time: float = -1.0
## 非空时逐帧定格截图到这个目录：f001.png 是 sequence_from 那一帧，存完退出
@export var sequence_dir: String = ""
## 逐帧截图的范围（秒）。小于 0 表示整段
@export var sequence_from: float = -1.0
@export var sequence_to: float = -1.0
## 逐帧截图每隔几帧存一张（看幕结构时用）
@export var sequence_stride: int = 1
## 验证往回跳用：大于等于 0 时开始前先跳到这个时刻再跳回来，画面应该和直接定格一样
@export var seek_probe: float = -1.0
@export var camera: SolvedCamera
@export var array: ArchiveArray
@export var extra: ArchiveArray
@export var cassette: ArchiveCassette

## 每次按时间摆好以后发，平面层跟着它走（LabShot.flat_clock）
signal time_changed(seconds: float)

const SEQUENCE_SETTLE_FRAMES := 3
const FILM_NODE_PATH := ^"Stage/Film"
const FILM_BLUR_PARAMETER := &"directional_blur"
const FILM_BLUR_BAND_PARAMETER := &"directional_blur_band"
const FILM_BLUR_CENTER_PARAMETER := &"directional_blur_center_amount"
const ATLAS_POSITION_V := 1.0
const FADE_STRENGTH_PARAMETER := &"fade_strength"
const FADE_CENTER_PARAMETER := &"fade_center"
const FADE_AXES_PARAMETER := &"fade_axes"
const FADE_POWER_PARAMETER := &"fade_power"
const FADE_RANGE_PARAMETER := &"fade_range"
const HIGHLIGHT_K_PARAMETER := &"highlight_k"
const HIGHLIGHT_STRENGTH_PARAMETER := &"highlight_strength"
const HIGHLIGHT_COLOR_PARAMETER := &"highlight_color"

# ---- 时间：原片的秒数 ----
const T_START := 0.0
const T_END := 23.84
const T_ARRAY_IN := 20.84
## 外扩的盒子在这一刻以后藏起来（再往后相机已经到位，它们在画外）
const T_EXTRA_OUT := 23.7

## 铺开：每排从左往右（k 从小到大）一块块出现。这一排第一块的时刻 = T_REVEAL + 排号 × 下面的表，每多一个 k 晚 REVEAL_PER_K
const T_REVEAL := 20.74
const REVEAL_FIRST_K := -30.0
const REVEAL_PER_K := 0.0085
const REVEAL_ROW_LAG := {-4: 0.0, -3: 0.05, -2: 0.0, -1: 0.05, 0: 0.0, 1: 0.05, 2: 0.01, 3: 0.06, 4: 0.02, 5: 0.07, 6: 0.03}
## 没铺到的盒子放到这么远（dy，PC），在画外
const HIDDEN_DY := 200000.0

## 平的时候第 1 排的高度（抽出盒 23.84 那一刻的高度，相机的参考点就是它）和排号每多 1 差多少。[时刻, 差]：差是让相邻两条横带的间距和原片对上量的（21.4 差 +270，22.4 差 +100。排与排差开才看得到后一排盒子的端面）
const ROW_ANCHOR_DY := -188.8
const ROW_STEP_KEYS := [[21.6, 270.0], [22.2, 100.0]]
## 平的和 V 形之间的混合：k 越大越晚
const T_MORPH := 23.2
const MORPH_SEC := 0.5
const MORPH_PER_K := 0.0025
const MORPH_REF_K := -20.0

## 主波：沿阵列扫过去（21.4–22.2）
const WAVE_AMPLITUDE := 760.0
const WAVE_ENVELOPE_KEYS := [[20.84, 0.55], [21.3, 0.55], [21.6, 1.0], [21.95, 1.0], [22.25, 0.0]]
const WAVE_K_PER_CYCLE := 34.0
const WAVE_ROW_PHASE := 0.17
const WAVE_CYCLES_PER_SEC := 1.05
## 右边那几列被挤出来（22.0–22.9）：相邻盒子高度交替差开
const SLIT_CENTER_K := 11.0
const SLIT_WIDTH_K := 7.0
const SLIT_AMPLITUDE := 300.0
const SLIT_ENVELOPE_KEYS := [[21.9, 0.0], [22.05, 1.0], [22.6, 1.0], [22.95, 0.0]]
const SLIT_K_FREQUENCY := 2.1

## 第二次：排与排之间的锯齿沿排移动（23.1–23.7），排高交替
const SAW_AMPLITUDE := 200.0
const SAW_ENVELOPE_KEYS := [[23.0, 0.0], [23.3, 1.0], [23.55, 0.6], [23.8, 0.0]]
const SAW_K_PER_CYCLE := 40.0
const SAW_CYCLES_PER_SEC := 0.9

## 图集：干净的（盒子都亮着、没有深浅）→ 定稿的 V（有深浅、有导光）
const ATLAS_KEYS := [[23.4, 0.0], [23.8, 1.0]]
## 亮的一列：[时刻, k]，强度
const HIGHLIGHT_K_KEYS := [[22.66, -19.0], [23.0, -13.0], [23.4, -6.0], [23.84, -1.0]]
const HIGHLIGHT_STRENGTH_KEYS := [[22.64, 0.0], [22.84, 1.0], [23.56, 1.0], [23.76, 0.0]]
const HIGHLIGHT_COLOR := Vector3(0.33, 0.24, 0.12)

## 屏幕淡出（只变形状，不是光）：[时刻, 中心 x, 中心 y, 半轴右, 半轴左, 半轴上, 半轴下, 指数, 范围起, 范围止]。最后一帧等于定稿文件的第一帧
const FADE_KEYS := [
	[20.84, -0.2, 0.6, 0.1, 0.5, 0.45, 0.55, 4.0, 0.65, 1.15],
	[21.0, 0.0, 0.55, 0.45, 0.6, 0.42, 0.55, 4.0, 0.65, 1.15],
	[21.2, 0.2, 0.5, 0.42, 0.9, 0.42, 0.55, 4.0, 0.65, 1.15],
	[21.5, 0.3, 0.5, 0.58, 1.0, 0.42, 0.55, 4.0, 0.65, 1.15],
	[21.9, 0.45, 0.5, 0.52, 0.9, 0.42, 0.55, 4.0, 0.65, 1.15],
	[22.4, 0.5, 0.46, 0.45, 0.9, 0.42, 0.55, 4.0, 0.65, 1.15],
	[23.0, 0.5, 0.46, 0.47, 0.9, 0.42, 0.6, 4.0, 0.62, 1.12],
	[23.4, 0.56, 0.42, 0.42, 1.0, 0.55, 0.45, 3.5, 0.45, 1.05],
	[23.84, 0.8263, 0.2422, 0.2438, 1.2453, 0.8157, 0.245, 2.5155, 0.04, 0.9],
]

## 竖向运动模糊（UV 长度）：21.0 刚铺开最糊，21.6–21.9 波最快，22.2 收住。带子外面全量，带子里只有 BLUR_CENTER_AMOUNT
const BLUR_KEYS := [[20.84, 0.09], [21.12, 0.09], [21.3, 0.03], [21.5, 0.05], [21.8, 0.09], [22.05, 0.05], [22.3, 0.006], [22.8, 0.0]]
const BLUR_BAND := Vector2(0.5, 0.12)
const BLUR_CENTER_AMOUNT := 0.45

var _start_time: float = 0.0
var _frame_step: float = 0.04
var _rotations: Array[Quaternion] = []
var _origins: PackedVector3Array = []
var _fovs: PackedFloat32Array = []
## 定稿排布和外扩的：每块盒子的排号、k、V 形（23.84）高度、平的高度
var _plates: Dictionary = {}
var _dy: Dictionary = {}
var _film: ShaderMaterial = null
var _time: float = 0.0
var _cassette_rest: Transform3D = Transform3D.IDENTITY
var _pulled_rest_dy: float = 0.0


func _ready() -> void:
	if not _load_act():
		set_process(false)
		return
	var film_node := get_tree().current_scene.get_node_or_null(FILM_NODE_PATH) as CanvasItem
	if film_node != null:
		_film = film_node.material as ShaderMaterial
	_cassette_rest = cassette.transform
	array.set_recipe_parameter(HIGHLIGHT_COLOR_PARAMETER, HIGHLIGHT_COLOR)
	_time = freeze_time if freeze_time >= 0.0 else T_START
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
	var active := time >= T_ARRAY_IN
	array.visible = active
	extra.visible = active and time < T_EXTRA_OUT
	cassette.visible = time >= T_EXTRA_OUT
	if active:
		_apply_camera(time)
		_apply_plates(time)
		_apply_fade(time)
		array.set_atlas_position(_key_value(ATLAS_KEYS, time) * ATLAS_POSITION_V)
		array.set_recipe_parameter(HIGHLIGHT_K_PARAMETER, _key_value(HIGHLIGHT_K_KEYS, time))
		array.set_recipe_parameter(HIGHLIGHT_STRENGTH_PARAMETER, _key_value(HIGHLIGHT_STRENGTH_KEYS, time))
		if _film != null:
			_film.set_shader_parameter(FILM_BLUR_PARAMETER, Vector2(0.0, _key_value(BLUR_KEYS, time)))
			_film.set_shader_parameter(FILM_BLUR_BAND_PARAMETER, BLUR_BAND)
			_film.set_shader_parameter(FILM_BLUR_CENTER_PARAMETER, BLUR_CENTER_AMOUNT)
	elif _film != null:
		_film.set_shader_parameter(FILM_BLUR_PARAMETER, Vector2.ZERO)
	time_changed.emit(time)


func _load_act() -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(act_file))
	var parsed_motion: Variant = JSON.parse_string(FileAccess.get_file_as_string(motion_file))
	if not parsed is Dictionary or not parsed_motion is Dictionary:
		push_error("相机文件读不了：%s、%s（%s）" % [act_file, motion_file, error_string(FileAccess.get_open_error())])
		return false
	var act: Dictionary = parsed
	var motion: Dictionary = parsed_motion
	_start_time = float(act["t0"])
	_frame_step = float(act["dt"])
	var origin: Dictionary = motion["pulled"]
	for frame: Dictionary in act["frames"]:
		var pose := camera.pose_transform({"rvec": frame["rvec"], "tvec": frame["tvec"], "pulled": origin})
		_rotations.append(pose.basis.get_rotation_quaternion())
		_origins.append(pose.origin)
		_fovs.append(camera.fov_of(float(frame["f_px"])))
	var first: Dictionary = motion["frames"][0]
	_pulled_rest_dy = float(first["pulled_dy"])
	_register(array, motion["plates"], first["dy"])
	var extra_plates: Array = act["plates"]
	var extra_dy: Array = []
	for plate: Dictionary in extra_plates:
		extra_dy.append(ROW_ANCHOR_DY + (int(plate["r"]) - 1) * float(ROW_STEP_KEYS[-1][1]))
	_register(extra, extra_plates, extra_dy)
	return true


func _register(target: ArchiveArray, plates: Array, v_dy: Array) -> void:
	var rows := PackedInt32Array()
	var ks := PackedInt32Array()
	var rest := PackedFloat32Array()
	for i in plates.size():
		rows.append(int(plates[i]["r"]))
		ks.append(int(plates[i]["k"]))
		rest.append(float(v_dy[i]))
	_plates[target] = [rows, ks, rest]
	var dy_now := PackedFloat32Array()
	dy_now.resize(plates.size())
	_dy[target] = dy_now


func _apply_camera(time: float) -> void:
	var frame_position := clampf((time - _start_time) / _frame_step, 0.0, _rotations.size() - 1.0)
	var a := mini(int(frame_position), _rotations.size() - 2)
	var b := a + 1
	var weight := frame_position - a
	camera.global_transform = Transform3D(Basis(_rotations[a].slerp(_rotations[b], weight)), _origins[a].lerp(_origins[b], weight))
	camera.fov = lerpf(_fovs[a], _fovs[b], weight)


func _apply_plates(time: float) -> void:
	var row_step := _key_value(ROW_STEP_KEYS, time)
	var wave_envelope := _key_value(WAVE_ENVELOPE_KEYS, time)
	var slit_envelope := _key_value(SLIT_ENVELOPE_KEYS, time)
	var saw_envelope := _key_value(SAW_ENVELOPE_KEYS, time)
	for target: ArchiveArray in [array, extra]:
		if not target.visible:
			continue
		var data: Array = _plates[target]
		var rows: PackedInt32Array = data[0]
		var ks: PackedInt32Array = data[1]
		var rest: PackedFloat32Array = data[2]
		var dy_now: PackedFloat32Array = _dy[target]
		for i in rows.size():
			dy_now[i] = _plate_dy(rows[i], float(ks[i]), rest[i], time, row_step, wave_envelope, slit_envelope, saw_envelope)
		target.set_plate_dy(dy_now, dy_now, 0.0)
	# 抽出盒是第 1 排 k=0 那块
	var pulled_dy := _plate_dy(1, 0.0, _pulled_rest_dy, time, row_step, wave_envelope, slit_envelope, saw_envelope)
	cassette.transform = _cassette_rest.translated(Vector3.DOWN * (pulled_dy - _pulled_rest_dy) / ArchiveArray.PC_PER_UNIT)


func _plate_dy(row: int, k: float, v_dy: float, time: float, step: float, wave: float, slit: float, saw: float) -> float:
	var reveal_at: float = T_REVEAL + float(REVEAL_ROW_LAG.get(row, 0.0)) + (k - REVEAL_FIRST_K) * REVEAL_PER_K
	if time < reveal_at:
		return HIDDEN_DY
	var morph := VtChoreography.ease_value(VtChoreography.Ease.IN_OUT_CUBIC, clampf((time - T_MORPH - (k - MORPH_REF_K) * MORPH_PER_K) / MORPH_SEC, 0.0, 1.0))
	if time >= T_END:
		morph = 1.0
	var value := lerpf(ROW_ANCHOR_DY + (row - 1) * step, v_dy, morph)
	if wave > 0.0:
		value += WAVE_AMPLITUDE * wave * sin(TAU * (k / WAVE_K_PER_CYCLE + row * WAVE_ROW_PHASE - WAVE_CYCLES_PER_SEC * (time - T_ARRAY_IN)))
	if slit > 0.0:
		var distance := (k - SLIT_CENTER_K) / SLIT_WIDTH_K
		value += SLIT_AMPLITUDE * slit * exp(-distance * distance) * sin(k * SLIT_K_FREQUENCY)
	if saw > 0.0:
		var row_sign := 1.0 if posmod(row, 2) == 0 else -1.0
		value += SAW_AMPLITUDE * saw * row_sign * sin(TAU * (k / SAW_K_PER_CYCLE - SAW_CYCLES_PER_SEC * (time - T_MORPH)))
	return value


func _apply_fade(time: float) -> void:
	var values := _fade_values(time)
	var center := Vector2(values[0], values[1])
	var axes := Vector4(values[2], values[3], values[4], values[5])
	var fade_range := Vector2(values[7], values[8])
	for target: ArchiveArray in [array, extra]:
		target.set_recipe_parameter(FADE_STRENGTH_PARAMETER, 1.0)
		target.set_recipe_parameter(FADE_CENTER_PARAMETER, center)
		target.set_recipe_parameter(FADE_AXES_PARAMETER, axes)
		target.set_recipe_parameter(FADE_POWER_PARAMETER, values[6])
		target.set_recipe_parameter(FADE_RANGE_PARAMETER, fade_range)
	cassette.set_baked_parameter(FADE_CENTER_PARAMETER, center)
	cassette.set_baked_parameter(FADE_AXES_PARAMETER, axes)
	cassette.set_baked_parameter(FADE_POWER_PARAMETER, values[6])
	cassette.set_baked_parameter(FADE_RANGE_PARAMETER, fade_range)


func _fade_values(time: float) -> Array[float]:
	var values: Array[float] = []
	var at := 0
	while at < FADE_KEYS.size() - 2 and time > FADE_KEYS[at + 1][0]:
		at += 1
	var from: Array = FADE_KEYS[at]
	var to: Array = FADE_KEYS[at + 1]
	var weight := clampf(inverse_lerp(from[0], to[0], time), 0.0, 1.0)
	for i in range(1, from.size()):
		values.append(lerpf(from[i], to[i], weight))
	return values


func _key_value(source: Array, time: float) -> float:
	if time <= source[0][0]:
		return source[0][1]
	for i in range(1, source.size()):
		if time <= source[i][0]:
			return lerpf(source[i - 1][1], source[i][1], inverse_lerp(source[i - 1][0], source[i][0], time))
	return source[source.size() - 1][1]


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
