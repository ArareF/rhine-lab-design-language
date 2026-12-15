class_name DepartmentTimeline
extends Node
## 科室档案（R4，docs/lab-notes/R4-departments.md）的总时钟：只看时间、不存中间状态，定格、逐帧、往回跳都准。五科共用一条时钟，内容都在 lab/departments/ 的数据里。
## 时间接口和 IndexFounderTimeline 一样：freeze_time 定格，sequence_dir 逐帧截图，time_changed 带平面层，串全片时从外面调 seek。
## 每科「点开主任卡」那一次触发是各科自己的一份时间表（DepartmentSection.director_motion），director_tempo 只切这几份的节奏；时钟发的一直是原片秒数。

## 定格在这个时刻（秒），截图用。小于 0 时从头循环播放
@export var freeze_time: float = -1.0
## 非空时逐帧定格截图到这个目录：f001.png 是 sequence_from 那一帧，存完退出
@export var sequence_dir: String = ""
## 逐帧截图的范围（秒）。小于 0 表示整段
@export var sequence_from: float = -1.0
@export var sequence_to: float = -1.0
## 逐帧截图每隔几帧存一张（看幕结构时用）
@export var sequence_stride: int = 1
## 逐帧截图每秒几帧。25 是原片的帧率；看交互节奏顺不顺用 60
@export var sequence_fps: float = 25.0
## 主任卡那一次触发用哪种节奏：0 原片节奏，1 交互节奏（从物体那一层让位的那一刻起压缩，别的东西照原片走）。
## 命令行：--node.Timeline:director_tempo=1
@export var director_tempo: VtChoreography.Tempo = VtChoreography.Tempo.ORIGINAL:
	set(value):
		director_tempo = value
		for section in _sections:
			section.director_motion.set_tempo(director_tempo)
		if is_node_ready():
			seek(_time)
## 验证往回跳用：大于等于 0 时开始前先跳到这个时刻再跳回来，画面应该和直接定格一样
@export var seek_probe: float = -1.0
## 卡片下面那层平面，跟这个时钟走
@export var under: VtFlatLayer
## 全屏底板的视口（面纱取色）
@export var plate_source: SubViewport
@export var chain: VtCardChain
## 面板放在这个节点下面
@export var stacks: Node3D

## 每次按时间摆好以后发，平面层跟着它走（LabShot.flat_clock）
signal time_changed(seconds: float)

const SEQUENCE_SETTLE_FRAMES := 3
const CARD_PRINT_PATH := "res://assets/local/index_founder/card_face.png"
## 88.4 是上一幕结束的空底（index_founder_act 的终点）
const T_ACT_START := 88.4
const FILM_NODE_PATH := ^"Stage/Film"
const FILM_BLUR_PARAMETER := &"directional_blur"
## 面板退场的模糊（UV）：飞得越快越糊。只糊面板那边（镜头的 film_overrides 里 directional_blur_x_start），左边的卡片、竖轨不动
const FILM_BLUR_MAX := 0.16

# ---- 卡片（屏幕上量的两套姿势，都是槽位：卡片沿着槽位从左上往右下走）----
## A 姿势（112.0s 量的）：[右上角 x, y, 宽]。头两个和后三个槽位在屏幕外
const SLOTS_A := [
	[-150.0, 512.0, 95.0], [-58.0, 524.0, 105.0], [38.0, 537.0, 112.0], [136.0, 562.0, 122.0], [230.0, 598.0, 135.0], [318.0, 640.0, 150.0], [402.0, 678.0, 160.0], [479.0, 718.0, 170.0],
	[550.0, 768.0, 182.0], [613.0, 822.0, 197.0], [665.0, 885.0, 201.0], [710.0, 950.0, 205.0], [742.0, 1025.0, 223.0], [770.0, 1105.0, 235.0], [790.0, 1190.0, 245.0], [805.0, 1280.0, 255.0],
]
## A 姿势上边往右微微往下，竖边往右倒，比标准比例略高
const SLOT_A_ROLL := -3.0
const SLOT_A_SHEAR := 9.6
const SLOT_A_SQUASH := 1.05
## B 姿势（98.0s 量的）：[右上角 x, y, 宽, 竖边的长]。沿弧线，整张卡转了约 57°，竖边朝右下
const SLOTS_B := [
	[-150.0, 510.0, 90.0, 110.0], [-60.0, 525.0, 95.0, 118.0], [37.0, 537.0, 100.0, 125.0], [134.0, 547.0, 112.0, 140.0], [203.0, 556.0, 120.0, 155.0], [269.0, 578.0, 130.0, 175.0], [345.0, 635.0, 145.0, 195.0], [430.0, 680.0, 160.0, 210.0],
	[509.0, 719.0, 168.0, 215.0], [553.0, 769.0, 172.0, 220.0], [590.0, 819.0, 172.0, 225.0], [616.0, 875.0, 172.0, 230.0], [632.0, 937.0, 172.0, 235.0], [634.0, 1016.0, 172.0, 240.0], [630.0, 1095.0, 172.0, 245.0], [620.0, 1175.0, 172.0, 250.0],
]
const SLOT_B_ROLL := 57.0
const SLOT_B_SHEAR := 12.0
## 虚焦：按槽位从上面一头（远、虚）到下面一头（近、实）
const SLOT_DEFOCUS: Array[float] = [0.1, 0.1, 0.1, 0.1, 0.09, 0.07, 0.05, 0.025, 0.008, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]

var _sections: Array[DepartmentSection] = []
var _motion := VtChoreography.new()
var _time: float = T_ACT_START
var _t_end: float = T_ACT_START
var _film: ShaderMaterial = null


func _ready() -> void:
	var film_node := get_tree().current_scene.get_node_or_null(FILM_NODE_PATH) as CanvasItem
	if film_node != null:
		_film = film_node.material as ShaderMaterial
	if under != null:
		under.follow(self)
	_build_chain()
	for spec: Dictionary in DepartmentAct.load_all():
		var section := DepartmentSection.new(spec)
		section.build(stacks, plate_source)
		_sections.append(section)
		_t_end = maxf(_t_end, spec["t_end"])
	_choreograph(_motion)
	_motion.set_tempo(VtChoreography.Tempo.ORIGINAL)
	for section in _sections:
		section.director_motion.set_tempo(director_tempo)
	_time = freeze_time if freeze_time >= 0.0 else T_ACT_START
	if seek_probe >= 0.0:
		seek(seek_probe)
	seek(_time)
	if not sequence_dir.is_empty():
		set_process(false)
		_capture_sequence()


func _exit_tree() -> void:
	if _film != null:
		_film.set_shader_parameter(FILM_BLUR_PARAMETER, Vector2.ZERO)


func _process(delta: float) -> void:
	if freeze_time >= 0.0:
		return
	_time += delta
	if _time > _t_end:
		_time = T_ACT_START + fmod(_time - T_ACT_START, _t_end - T_ACT_START)
	seek(_time)


## 跳到这个时刻
func seek(time: float) -> void:
	_motion.apply(time)
	var exit := 0.0
	var pane_blur := 0.0
	for section in _sections:
		section.director_motion.apply(time)
		section.push(time)
		exit = maxf(exit, section.exit_progress_value())
		pane_blur = maxf(pane_blur, section.pane_blur_value())
	if _film != null:
		var blur := exit * FILM_BLUR_MAX
		_film.set_shader_parameter(FILM_BLUR_PARAMETER, Vector2(maxf(blur, pane_blur), 0.0))
	time_changed.emit(time)


func _build_chain() -> void:
	chain.face_print = VtImageSlot.load_texture(CARD_PRINT_PATH)
	var poses_a: Array[VtCardChain.Pose] = []
	var poses_b: Array[VtCardChain.Pose] = []
	for i in SLOTS_A.size():
		var a: Array = SLOTS_A[i]
		var b: Array = SLOTS_B[i]
		poses_a.append(VtCardChain.Pose.make(Vector2(a[0], a[1]), a[2], SLOT_A_ROLL, SLOT_A_SHEAR, SLOT_A_SQUASH))
		poses_b.append(VtCardChain.Pose.make(Vector2(b[0], b[1]), b[2], SLOT_B_ROLL, SLOT_B_SHEAR, b[3] / (b[2] * VtCardChain.CARD_HEIGHT_RATIO)))
	chain.slot_defocus = PackedFloat32Array(SLOT_DEFOCUS)
	chain.build_conveyor(poses_a, poses_b)
	chain.visible = false


func _choreograph(motion: VtChoreography) -> void:
	for section in _sections:
		section.choreograph(motion)
		var spec := section.data
		motion.set_at(chain, spec["t_start"], {"visible": true})
		motion.keys(chain, ^"scroll", spec["chain_scroll"])
		for wave: Array in spec["chain_waves"]:
			motion.set_at(chain, wave[0], {"wave_to": wave[2]})
			motion.ramp(chain, ^"wave_progress", wave[0], wave[1], 0.0, 1.0)


func _capture_sequence() -> void:
	var stage := get_tree().current_scene.get_node("Stage") as SubViewport
	var from_time := sequence_from if sequence_from >= 0.0 else T_ACT_START
	var to_time := sequence_to if sequence_to >= 0.0 else _t_end
	var frame_step := 1.0 / sequence_fps
	var count := int(round((to_time - from_time) / frame_step)) + 1
	var saved := 0
	for i in range(0, count, sequence_stride):
		seek(from_time + i * frame_step)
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
