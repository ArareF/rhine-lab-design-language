class_name IndexFounderTimeline
extends Node
## R3 科室索引和创始人 53.48–88.4s 的总时钟（docs/lab-notes/R3-index-founder.md）：只看时间、不存中间状态，定格、逐帧、往回跳都准。
## 平面都画在两层里：卡片下面的（under，经全屏底板铺到 3D 最后面）、卡片上面的（lab 的 Flat 层）。这里管底板的转场效果和卡片。
## 时间接口和 ArchiveActTimeline 一样：freeze_time 定格，sequence_dir 逐帧截图，time_changed 带平面层，串全片时从外面调 seek。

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
## 全屏底板（科室索引砸进来的畸变、径向模糊走它）
@export var plate: VtScreenPlate
## 卡片下面那层平面，跟这个时钟走
@export var under: VtFlatLayer
@export var chain: VtCardChain

## 每次按时间摆好以后发，平面层跟着它走（LabShot.flat_clock）
signal time_changed(seconds: float)

const SEQUENCE_SETTLE_FRAMES := 3
const FRAME_STEP := 0.04
const FACE_PRINT_PATH := "res://assets/local/index_founder/card_face.png"

const T_START := 53.48
const T_END := 88.4

# ---- 中心方块砸进来：整张版面一起畸变、径向模糊（量的，看图定的）----
const WARP_KEYS := [[53.48, 8.0], [53.56, 12.0], [53.64, 6.4], [53.72, 2.5], [53.8, 1.0], [53.88, 0.4], [53.96, 0.15], [54.04, 0.05], [54.2, 0.0]]
const ZOOM_BLUR_KEYS := [[53.48, 0.12], [53.56, 0.07], [53.64, 0.03], [53.72, 0.012], [53.8, 0.0]]

# ---- 卡片 ----
## 进场：一串从左上方沿着阶梯滑进来
const T_CHAIN_IN := 68.08
const CHAIN_SLIDE_SEC := 1.1
const CHAIN_SLIDE_FROM := Vector2(-90.0, -48.0)
## 87.44 硬切没了
const T_CHAIN_OUT := 87.44
## 退场：硬切之前整串顺着阶梯往左上滑走，匀加速（86.58 起，光流逐帧量的：0.46s 走了 (-82, -82)px，x、y 都约 385·t² px），最后一张大卡从右下滑过。时长到硬切为止
const T_CHAIN_EXIT := 86.58
const CHAIN_EXIT_TO := Vector2(-285.0, -285.0)
## 一波切换：从右下（序号大）往左上传。[开始, 到 B 姿势还是回 A 姿势]
const WAVES := [[71.3, 1.0], [73.36, 0.0], [76.3, 1.0], [78.36, 0.0], [81.3, 1.0], [83.36, 0.0]]
const WAVE_CARD_SEC := 0.55
const WAVE_STAGGER_SEC := 0.05
## A 姿势（70.8s 量的）：[右上角 x, y, 宽]。竖边往右倒约 7.5°，上边往右微微抬
const POSES_A := [
	[-60.0, 556.0, 142.0], [30.0, 600.0, 150.0], [140.0, 650.0, 166.0], [245.0, 700.0, 187.0], [345.0, 757.0, 210.0],
	[438.0, 820.0, 233.0], [518.0, 890.0, 253.0], [585.0, 970.0, 272.0], [645.0, 1050.0, 292.0], [700.0, 1130.0, 310.0],
]
const POSE_A_ROLL := 1.5
const POSE_A_SHEAR := 7.5
## B 姿势（73.0s 量的）：沿弧线，标的长轴逆时针转约 64°。[小件那个角的 x, y, 宽, 竖边的倾斜, 竖边的长]：竖边朝向下一张的小件，长度是到它的距离的 1.55 倍（压在下一张后面），所以外沿连成一条弧，弯的地方露出几层边
const POSES_B := [
	[-45.0, 512.0, 170.5, -9.0, 155.0],
	[41.0, 558.0, 179.3, -6.0, 170.5],
	[140.0, 604.0, 192.5, -1.0, 158.1],
	[230.0, 652.0, 204.6, 4.0, 150.3],
	[311.0, 705.0, 217.8, 12.0, 141.1],
	[382.0, 761.0, 233.2, 20.0, 141.1],
	[445.0, 826.0, 245.3, 26.0, 142.6],
	[499.0, 900.0, 258.5, 30.0, 151.9],
	[547.0, 985.0, 272.8, 32.0, 155.0],
	[590.0, 1075.0, 286.0, 32.0, 155.0],
]
const POSE_B_ROLL := 64.0

## 下面这些变量是时间表写的，_push 再送进去
var warp: float = 0.0
var zoom_blur: float = 0.0
var chain_slide: Vector2 = Vector2.ZERO

var _motion := VtChoreography.new()
var _time: float = T_START


func _ready() -> void:
	if under != null:
		under.follow(self)
	_build_chain()
	_choreograph(_motion)
	_motion.set_tempo(VtChoreography.Tempo.ORIGINAL)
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
	_motion.apply(time)
	_push()
	time_changed.emit(time)


func _build_chain() -> void:
	chain.face_print = VtImageSlot.load_texture(FACE_PRINT_PATH)
	var poses_a: Array[VtCardChain.Pose] = []
	var poses_b: Array[VtCardChain.Pose] = []
	for i in POSES_A.size():
		var a: Array = POSES_A[i]
		var b: Array = POSES_B[i]
		poses_a.append(VtCardChain.Pose.make(Vector2(a[0], a[1]), a[2], POSE_A_ROLL, POSE_A_SHEAR))
		poses_b.append(VtCardChain.Pose.make(Vector2(b[0], b[1]), b[2], POSE_B_ROLL, b[3], b[4] / (b[2] * VtCardChain.CARD_HEIGHT_RATIO)))
	chain.build(poses_a, poses_b)
	chain.visible = false


func _choreograph(motion: VtChoreography) -> void:
	motion.keys(self, ^"warp", WARP_KEYS)
	motion.keys(self, ^"zoom_blur", ZOOM_BLUR_KEYS)
	motion.set_at(chain, T_CHAIN_IN, {"visible": true})
	motion.set_at(chain, T_CHAIN_OUT, {"visible": false})
	motion.ramp(self, ^"chain_slide", T_CHAIN_IN, CHAIN_SLIDE_SEC, CHAIN_SLIDE_FROM, Vector2.ZERO, VtChoreography.Ease.OUT_EXPO)
	motion.ramp(self, ^"chain_slide", T_CHAIN_EXIT, T_CHAIN_OUT - T_CHAIN_EXIT, Vector2.ZERO, CHAIN_EXIT_TO, VtChoreography.Ease.IN_QUAD)
	var last := chain.card_count() - 1
	for wave: Array in WAVES:
		for i in chain.card_count():
			var start: float = wave[0] + (last - i) * WAVE_STAGGER_SEC
			var to: float = wave[1]
			motion.ramp(chain.card_at(i), ^"blend", start, WAVE_CARD_SEC, 1.0 - to, to, VtChoreography.Ease.IN_OUT_CUBIC)


func _push() -> void:
	plate.warp = warp
	plate.zoom_blur = zoom_blur
	chain.position = Vector3(chain_slide.x, -chain_slide.y, 0.0)


func _capture_sequence() -> void:
	var stage := get_tree().current_scene.get_node("Stage") as SubViewport
	var from_time := sequence_from if sequence_from >= 0.0 else T_START
	var to_time := sequence_to if sequence_to >= 0.0 else T_END
	var count := int(round((to_time - from_time) / FRAME_STEP)) + 1
	var saved := 0
	for i in range(0, count, sequence_stride):
		seek(from_time + i * FRAME_STEP)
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
