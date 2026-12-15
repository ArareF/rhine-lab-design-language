class_name InfinityTimeline
extends Node
## R5 无限环、大 Logo 的总时钟（docs/lab-notes/R5-infinity.md）：只看时间、不存中间状态，定格、逐帧、往回跳都准。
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
@export var camera: Camera3D
@export var ribbon: VtCardRibbon
@export var back_light: DirectionalLight3D
@export var logo: InfinityLogo
## 底色从渐变变成平的那一层
@export var under_flat: CanvasItem
## 板的材质（时间表改雾和变白）
@export var plate_material: ShaderMaterial

## 每次按时间摆好以后发，平面层跟着它走（LabShot.flat_clock）
signal time_changed(seconds: float)

const SEQUENCE_SETTLE_FRAMES := 3
const FRAME_STEP := 0.04
const FILM_NODE_PATH := ^"Stage/Film"
const PRINT_PATH := "res://assets/local/infinity/plate_print.png"
const T_START := 202.84
const T_END := 239.52

# ---- 路径：两个圆加两条切线，一个世界单位约等于板宽（环阶段屏幕上约 118 px）----
const LOBE_X := 2.16
const LOBE_R := 1.446
const STRAND_LIFT := 0.42
const PATH_STEP_DEG := 2.0

## 背光行进的方向（相机坐标，+z 朝相机）：从被摄物正后方偏上打过来。灯跟着相机走，换机位还是逆光（影棚的做法，DESIGN「灯光是动画的」）
## 灯光是动画的：板竖着从镜头边过时（板面法线在画面里是横的），正后方的灯几乎贴着板面进来，板只剩环境光发灰，所以这段灯绕到侧后方，板转过去时换一边。原片 205–206.4 这段一直是暖的
const BACK_LIGHT_TRAVEL := Vector3(-0.15, -0.4, 0.9)
const BACK_LIGHT_LEFT := Vector3(-0.6, -0.35, 0.72)
const BACK_LIGHT_RIGHT := Vector3(0.45, -0.38, 0.8)
const BACK_LIGHT_KEYS := [[204.4, BACK_LIGHT_TRAVEL], [204.9, BACK_LIGHT_LEFT], [205.15, BACK_LIGHT_LEFT], [205.5, BACK_LIGHT_RIGHT], [206.8, BACK_LIGHT_RIGHT], [207.2, BACK_LIGHT_TRAVEL]]

## 相机关键帧：[时刻, 相机位置, 看向的点（也是对焦点）, 相机朝上的方向, 垂直视角（度）, 景深模糊量]。202.4–210.4 是拿带子的轮廓逐帧对原片跟踪、再平滑出来的，205.5–206.95 另外按看图改过镜头和离带子的距离（docs/lab-notes/F3-infinity-motion.md）。200.96–202.24 是叠化段（SCIEN 盖着，跟踪不可靠）：从 202.4 的机位往回推，绕视线滚转、带一点偏转和前移，带子在画面里从竖着转到斜下，速度在 202.4 接上。朝上方向不用世界 y：这段相机有时几乎正对世界 y 轴看
const CAMERA_KEYS := [
	[200.96, Vector3(1.706, -0.904, 0.077), Vector3(2.522, -1.646, 0.334), Vector3(-0.531, -0.311, 0.789), 73.56, 0.050],
	[201.12, Vector3(1.673, -0.848, 0.077), Vector3(2.424, -1.647, 0.359), Vector3(-0.652, -0.380, 0.657), 73.12, 0.050],
	[201.28, Vector3(1.643, -0.795, 0.077), Vector3(2.330, -1.649, 0.362), Vector3(-0.748, -0.436, 0.501), 72.67, 0.050],
	[201.44, Vector3(1.614, -0.746, 0.077), Vector3(2.245, -1.648, 0.345), Vector3(-0.817, -0.475, 0.326), 72.23, 0.050],
	[201.60, Vector3(1.588, -0.701, 0.077), Vector3(2.173, -1.643, 0.311), Vector3(-0.857, -0.497, 0.140), 71.78, 0.050],
	[201.76, Vector3(1.564, -0.661, 0.078), Vector3(2.116, -1.632, 0.266), Vector3(-0.864, -0.501, -0.052), 71.34, 0.050],
	[201.92, Vector3(1.544, -0.625, 0.078), Vector3(2.077, -1.615, 0.214), Vector3(-0.840, -0.486, -0.241), 70.89, 0.050],
	[202.08, Vector3(1.526, -0.594, 0.078), Vector3(2.057, -1.591, 0.161), Vector3(-0.785, -0.453, -0.422), 70.45, 0.050],
	[202.24, Vector3(1.512, -0.571, 0.078), Vector3(2.055, -1.564, 0.113), Vector3(-0.702, -0.404, -0.587), 70.00, 0.050],
	[202.40, Vector3(1.505, -0.558, 0.078), Vector3(2.073, -1.538, 0.074), Vector3(-0.592, -0.340, -0.731), 69.56, 0.050],
	[202.56, Vector3(1.514, -0.595, 0.104), Vector3(2.104, -1.501, 0.066), Vector3(-0.563, -0.334, -0.756), 67.58, 0.050],
	[202.72, Vector3(1.640, -0.810, 0.132), Vector3(2.021, -1.466, 0.044), Vector3(-0.645, -0.280, -0.711), 64.64, 0.050],
	[202.88, Vector3(1.996, -0.992, 0.138), Vector3(2.223, -1.563, 0.014), Vector3(-0.912, -0.304, -0.274), 63.47, 0.050],
	[203.04, Vector3(2.636, -1.204, 0.116), Vector3(3.211, -3.343, -0.146), Vector3(-0.925, -0.280, 0.256), 70.39, 0.050],
	[203.20, Vector3(3.269, -1.223, 0.116), Vector3(3.813, -4.147, -0.174), Vector3(-0.902, -0.206, 0.380), 71.10, 0.050],
	[203.36, Vector3(3.456, -0.903, -0.021), Vector3(3.826, -3.827, -0.580), Vector3(-0.890, -0.192, 0.413), 71.10, 0.050],
	[203.52, Vector3(3.583, -0.627, -0.063), Vector3(3.835, -3.557, -0.656), Vector3(-0.881, -0.165, 0.443), 71.84, 0.050],
	[203.68, Vector3(3.780, -0.474, -0.009), Vector3(4.238, -3.395, -0.519), Vector3(-0.906, -0.207, 0.370), 71.75, 0.050],
	[203.84, Vector3(3.847, -0.407, -0.017), Vector3(4.511, -3.302, -0.437), Vector3(-0.908, -0.256, 0.331), 69.84, 0.050],
	[204.00, Vector3(3.710, -0.220, -0.174), Vector3(4.176, -3.063, -0.436), Vector3(-0.829, -0.184, 0.527), 74.45, 0.050],
	[204.16, Vector3(3.471, 0.169, -0.441), Vector3(3.538, -1.553, -0.580), Vector3(-0.550, -0.088, 0.831), 78.97, 0.050],
	[204.32, Vector3(3.439, 0.295, -0.418), Vector3(3.536, -1.008, -0.553), Vector3(-0.322, -0.121, 0.939), 79.59, 0.050],
	[204.48, Vector3(3.351, 0.422, -0.367), Vector3(3.486, -1.091, -0.491), Vector3(0.169, -0.066, 0.983), 79.13, 0.050],
	[204.64, Vector3(3.334, 0.487, -0.369), Vector3(3.371, -1.162, -0.507), Vector3(0.476, -0.062, 0.877), 74.01, 0.051],
	[204.80, Vector3(3.359, 0.380, -0.369), Vector3(3.264, -1.261, -0.517), Vector3(0.578, -0.106, 0.809), 65.78, 0.053],
	[204.96, Vector3(3.339, 0.097, -0.305), Vector3(3.241, -1.299, -0.443), Vector3(0.618, -0.120, 0.777), 62.76, 0.055],
	[205.12, Vector3(3.187, -0.239, -0.157), Vector3(3.149, -1.273, -0.300), Vector3(0.627, -0.129, 0.768), 64.24, 0.057],
	[205.28, Vector3(2.870, -0.525, 0.103), Vector3(2.901, -1.241, -0.121), Vector3(0.625, -0.208, 0.752), 72.86, 0.058],
	[205.44, Vector3(2.625, -0.733, 0.193), Vector3(2.630, -1.307, -0.026), Vector3(0.584, -0.285, 0.760), 71.99, 0.060],
	[205.60, Vector3(2.307, -0.714, 0.300), Vector3(2.211, -1.305, 0.017), Vector3(0.465, -0.443, 0.766), 56.68, 0.062],
	[205.76, Vector3(2.097, -0.549, 0.436), Vector3(1.854, -1.214, 0.064), Vector3(0.289, -0.545, 0.787), 42.14, 0.063],
	[205.92, Vector3(1.953, -0.433, 0.511), Vector3(1.601, -1.129, 0.110), Vector3(0.112, -0.538, 0.835), 35.81, 0.065],
	[206.08, Vector3(1.786, -0.316, 0.541), Vector3(1.399, -1.059, 0.165), Vector3(0.059, -0.474, 0.878), 34.02, 0.067],
	[206.24, Vector3(1.447, -0.039, 0.580), Vector3(1.133, -0.922, 0.233), Vector3(0.065, -0.385, 0.921), 32.08, 0.068],
	[206.40, Vector3(0.908, 0.182, 0.708), Vector3(0.760, -0.845, 0.378), Vector3(0.091, -0.317, 0.944), 30.37, 0.070],
	[206.56, Vector3(0.407, 0.504, 0.792), Vector3(0.498, -0.814, 0.479), Vector3(0.194, -0.214, 0.957), 30.02, 0.062],
	[206.72, Vector3(-0.160, 0.856, 0.801), Vector3(0.222, -0.872, 0.521), Vector3(0.230, -0.105, 0.967), 30.90, 0.054],
	[206.88, Vector3(-0.607, 1.097, 0.894), Vector3(0.172, -1.119, 0.524), Vector3(0.243, -0.077, 0.967), 33.95, 0.049],
	[207.04, Vector3(-1.077, 1.221, 0.972), Vector3(0.354, -1.151, 0.322), Vector3(0.307, -0.074, 0.949), 40.78, 0.046],
	[207.20, Vector3(-1.517, 1.323, 1.038), Vector3(0.332, -0.738, 0.080), Vector3(0.374, -0.094, 0.923), 49.38, 0.043],
	[207.36, Vector3(-1.951, 1.390, 1.184), Vector3(0.269, -0.387, -0.273), Vector3(0.449, -0.159, 0.879), 54.71, 0.041],
	[207.52, Vector3(-2.355, 1.331, 1.538), Vector3(0.135, 0.006, -0.599), Vector3(0.564, -0.223, 0.795), 53.73, 0.038],
	[207.76, Vector3(-2.633, 1.077, 2.113), Vector3(-0.288, 0.494, -0.510), Vector3(0.699, -0.232, 0.677), 47.54, 0.034],
	[207.92, Vector3(-2.728, 0.710, 2.751), Vector3(-0.725, 0.816, -0.233), Vector3(0.820, -0.180, 0.544), 38.41, 0.031],
	[208.08, Vector3(-2.663, 0.371, 3.266), Vector3(-1.178, 0.975, 0.118), Vector3(0.907, -0.067, 0.415), 29.12, 0.030],
	[208.24, Vector3(-2.505, 0.081, 3.648), Vector3(-1.473, 0.998, 0.295), Vector3(0.948, 0.071, 0.311), 23.80, 0.030],
	[208.40, Vector3(-2.361, -0.171, 4.001), Vector3(-1.636, 0.945, 0.286), Vector3(0.952, 0.186, 0.242), 22.61, 0.030],
	[208.56, Vector3(-2.384, -0.359, 4.406), Vector3(-1.774, 0.847, 0.246), Vector3(0.933, 0.286, 0.220), 22.59, 0.030],
	[208.72, Vector3(-2.599, -0.504, 4.880), Vector3(-1.888, 0.741, 0.201), Vector3(0.883, 0.402, 0.241), 22.36, 0.030],
	[208.88, Vector3(-2.861, -0.629, 5.479), Vector3(-1.938, 0.649, 0.153), Vector3(0.805, 0.530, 0.267), 22.06, 0.033],
	[209.04, Vector3(-2.989, -0.726, 6.398), Vector3(-1.865, 0.563, 0.125), Vector3(0.709, 0.655, 0.262), 21.79, 0.039],
	[209.20, Vector3(-2.793, -0.808, 7.966), Vector3(-1.618, 0.473, 0.127), Vector3(0.605, 0.766, 0.216), 21.22, 0.045],
	[209.36, Vector3(-2.225, -0.906, 10.577), Vector3(-1.252, 0.388, 0.121), Vector3(0.499, 0.853, 0.152), 20.20, 0.044],
	[209.52, Vector3(-1.449, -1.005, 14.393), Vector3(-0.867, 0.292, 0.010), Vector3(0.389, 0.916, 0.098), 19.06, 0.042],
	[209.68, Vector3(-0.663, -1.044, 19.079), Vector3(-0.513, 0.154, 0.049), Vector3(0.274, 0.960, 0.063), 18.31, 0.041],
	[209.84, Vector3(0.017, -0.926, 23.509), Vector3(-0.216, 0.038, 0.149), Vector3(0.167, 0.985, 0.039), 18.05, 0.039],
	[210.00, Vector3(0.376, -0.502, 26.661), Vector3(-0.045, 0.023, 0.166), Vector3(0.089, 0.996, 0.018), 18.00, 0.037],
	[210.16, Vector3(0.285, -0.121, 28.406), Vector3(-0.003, 0.053, 0.140), Vector3(0.032, 0.999, 0.006), 18.00, 0.034],
	[210.4, Vector3(0.0, 0.08, 29.0), Vector3(0.0, 0.08, 0.0), Vector3(0.0, 1.0, 0.0), 18.0, 0.03],
	[212.0, Vector3(0.0, 0.08, 29.0), Vector3(0.0, 0.08, 0.0), Vector3(0.0, 1.0, 0.0), 18.0, 0.03],
	[240.0, Vector3(0.0, 0.08, 29.0), Vector3(0.0, 0.08, 0.0), Vector3(0.0, 1.0, 0.0), 18.0, 0.03],
]
## 景深：对焦距离前后这么多（按距离的比例）开始虚，再过这么多全虚
const DOF_START := 0.12
const DOF_TRANSITION := 0.5
## 环阶段离得远，比例换算太松，封个顶（世界单位）
const DOF_START_MAX := 0.2
const DOF_TRANSITION_MAX := 1.2

# ---- 环的动作 ----
## 板的基础姿态（F3 从原片量的）：法线大致沿切线，拧 38° 让板的对角线横跨带子（带子两边的齿就是板角）。靠这个，相机垂直于切线时板才是侧对、间隔很大的刀片，相机斜看时才合成密实的带子
const TWIST_BASE := 0.66
## 板面倒的角度：208.4–208.8 原片是几乎侧对的刀片，成环后是密实的带子。拿轮廓跟踪过，同一个角度下相机解释不了这两头（倒得小，成环时齿长、有缝；倒得大，208.6 读不成刀片），所以拉远时板自己合拢
const TILT_KEYS := [[208.7, 0.25], [209.5, 0.7]]
@export var yaw_base: float = 0.0
## 成环后拧的两道波（幅度，弧度）。飞行段幅度是 0：板的姿态靠视角开合，不靠动画；拉远时才淡入
const TWIST_WAVE := 0.5
const TILT_WAVE := 0.22
@export var yaw_wave: float = 0.15
const SECOND_WAVE_COUNT := 3.0
const SECOND_TWIST_WAVE := 0.3
const SECOND_TILT_WAVE := 0.12
const SECOND_YAW_WAVE := 0.1
## 两道波的强度（0–1）
const WAVE_AMOUNT_KEYS := [[209.4, 0.0], [210.4, 1.0]]
## 第二道波的相位，和第一道走得不一样快、方向相反，起伏才不规整
const SECOND_PHASE_KEYS := [[210.6, 0.0], [239.52, 17.0]]
## 拧的波沿路径走：[时刻, 相位]
const WAVE_PHASE_KEYS := [[210.6, 0.0], [239.52, -20.0]]
## 卡片沿路径滚动（卡片间距）
const FLOW_KEYS := [[210.6, 0.0], [239.52, 16.0]]
## 背光的亮度（灯光是动画的）：特写时亮，拉远成环时收一点。量的：环阶段环上的平均色 214,198,185，特写最深处 191,162,123
const BACK_ENERGY_KEYS := [[209.0, 0.28], [210.4, 0.2]]
## 贴脸时珠子不画（到相机的距离，开始虚、全没），镜头擦着板角过时它会撑满半个画面
const BEAD_NEAR_HIDE := Vector2(0.12, 0.3)
## 雾：特写阶段远处的板淡进底色、贴脸的板淡开。环阶段不要
const FAR_FADE_KEYS := [[202.84, Vector2(4.0, 14.0)], [209.0, Vector2(6.0, 18.0)], [210.2, Vector2(60.0, 80.0)]]
const NEAR_FADE_KEYS := [[202.84, Vector2(0.08, 0.45)], [209.0, Vector2(0.08, 0.45)], [209.6, Vector2(0.0, 0.0)]]

# ---- 环变成 Logo ----
const WHITEN_KEYS := [[230.7, 0.0], [231.0, 0.15], [231.28, 0.45], [231.5, 0.75], [231.76, 1.0]]
const RING_OUT_KEYS := [[230.7, 1.0], [231.2, 0.85], [231.5, 0.45], [231.68, 0.3], [232.0, 0.12], [232.2, 0.03], [232.4, 0.0]]
const T_RING_GONE := 232.44
const T_LOGO_IN := 231.56
const LOGO_IN_SEC := 0.3
## 缺口沿路径走：[时刻, 缺口中心（沿路径的比例，闭环从右环左上角起，0.085、0.585 是交叉处）]。沿路径逐帧量的（232–238.4），周期正好 4s：233.0 和 237.0 在同一个地方。走到交叉处被另一股盖住，235.2 读成闭合
const GAP_KEYS := [[231.56, 0.15], [231.8, 0.25], [232.0, 0.3394], [232.2, 0.4404], [232.4, 0.5493], [232.6, 0.6568], [232.8, 0.7527], [233.0, 0.8318], [233.2, 0.8949], [233.4, 0.9428], [233.6, 0.9777], [233.8, 1.0031], [234.0, 1.0188], [234.2, 1.0274], [234.4, 1.0298], [234.6, 1.0322], [234.8, 1.0418], [235.0, 1.064], [235.2, 1.095], [235.4, 1.1281], [235.6, 1.1825], [235.8, 1.2545], [236.0, 1.3449], [236.2, 1.45], [236.4, 1.554], [236.6, 1.6702], [236.8, 1.764], [237.0, 1.8411], [237.2, 1.9007], [237.4, 1.9462], [237.6, 1.9795], [237.8, 2.0031], [238.0, 2.0182], [238.2, 2.0274], [238.4, 2.0298]]
## 缺口的半长（沿路径的比例）
const GAP_HALF := 0.0143
const T_PLUS := 231.68
const PLUS_SEC := 0.24
const T_MINUS := 232.04
const MINUS_SEC := 0.2
## 字母逐个出现
const LETTER_TIMES: Array[float] = [231.12, 231.2, 231.32, 231.44, 231.52, 231.56, 231.64, 231.76, 231.88]
const LETTER_FADE_SEC := 0.08
## 故障时 3D 画面至少糊这么多（Logo 比字标糊，原片这样）
const GLITCH_FILM_SOFT_PX := 22.0
## 底色从环阶段的渐变变成平的
const T_FLAT_IN := 231.4
const FLAT_IN_SEC := 1.4


## 时间表写一个字母的不透明度（编排的轨道落在节点属性上）
class LetterSlot:
	extends Node
	var value: float = 0.0


## 下面这些变量是时间表写的，_push 再送进去
var wave_phase: float = 0.0
var flow: float = 0.0
var far_fade: Vector2 = Vector2.ZERO
var near_fade: Vector2 = Vector2.ZERO
var whiten: float = 0.0
var ring_opacity: float = 1.0
var ring_visible: float = 1.0
var logo_opacity: float = 0.0
var gap_center: float = 0.0
var plus_scale: float = 0.0
var minus_scale: float = 0.0
var logo_visible: float = 0.0
var back_energy: float = 0.0
var back_travel: Vector3 = BACK_LIGHT_TRAVEL
var wave_amount: float = 0.0
var tilt_now: float = 0.0
var second_phase: float = 0.0

var _motion := VtChoreography.new()
var _time: float = T_START
var _time_now: float = T_START
var _letter_slots: Array[LetterSlot] = []
var _film: ShaderMaterial = null
var _dof: CameraAttributesPractical = null


func _ready() -> void:
	var film_node := get_tree().current_scene.get_node_or_null(FILM_NODE_PATH) as CanvasItem
	if film_node != null:
		_film = film_node.material as ShaderMaterial
	_dof = CameraAttributesPractical.new()
	_dof.dof_blur_far_enabled = true
	_dof.dof_blur_near_enabled = true
	camera.attributes = _dof
	ribbon.path = _infinity_path()
	ribbon.twist = TWIST_BASE
	ribbon.yaw = yaw_base
	ribbon.second_wave_count = SECOND_WAVE_COUNT
	ribbon.build()
	(ribbon.bead_material as ShaderMaterial).set_shader_parameter(&"near_hide", BEAD_NEAR_HIDE)
	if FileAccess.file_exists(PRINT_PATH):
		plate_material.set_shader_parameter(&"face_print", VtImageSlot.load_texture(PRINT_PATH))
		plate_material.set_shader_parameter(&"has_print", true)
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
		# lab 在镜头进场景树之后才应用 film_overrides，会把第一次写的故障参数清掉，定格时每帧补写
		_push_glitch()
		return
	_time += delta
	if _time > T_END:
		_time = T_START + fmod(_time - T_START, T_END - T_START)
	seek(_time)


## 跳到这个时刻
func seek(time: float) -> void:
	_time_now = time
	_motion.apply(time)
	_apply_camera(time)
	_push()
	time_changed.emit(time)


## 无限形：两个圆，两条过中心的切线。屏幕 y 向下写，世界 y 向上
func _infinity_path() -> PackedVector3Array:
	var points := PackedVector3Array()
	var sin_a := LOBE_R / LOBE_X
	var tangent_deg := rad_to_deg(atan2(LOBE_R * sqrt(1.0 - sin_a * sin_a), LOBE_R * sin_a))
	_append_arc(points, LOBE_X, 180.0 - tangent_deg, -180.0 + tangent_deg)
	_append_arc(points, -LOBE_X, tangent_deg, 360.0 - tangent_deg)
	# 两股在中心错开：一股在前，一股在后
	for i in points.size():
		var along := float(i) / points.size()
		points[i].z = STRAND_LIFT * cos(TAU * along)
	return points


func _append_arc(points: PackedVector3Array, center_x: float, from_deg: float, to_deg: float) -> void:
	var steps := int(absf(to_deg - from_deg) / PATH_STEP_DEG)
	for i in steps:
		var angle := deg_to_rad(lerpf(from_deg, to_deg, float(i) / steps))
		points.append(Vector3(center_x + LOBE_R * cos(angle), -LOBE_R * sin(angle), 0.0))


func _apply_camera(time: float) -> void:
	var last := CAMERA_KEYS.size() - 1
	var at := 0
	while at < last - 1 and CAMERA_KEYS[at + 1][0] <= time:
		at += 1
	var k1: Array = CAMERA_KEYS[at]
	var k2: Array = CAMERA_KEYS[at + 1]
	var k0: Array = CAMERA_KEYS[maxi(at - 1, 0)]
	var k3: Array = CAMERA_KEYS[mini(at + 2, last)]
	# 关键帧间隔不等：按时间算切线，不会因为间隔突变而过冲
	var span: float = k2[0] - k1[0]
	var u := clampf((time - k1[0]) / span, 0.0, 1.0)
	var pre_t: float = k0[0] - k1[0]
	var post_t: float = k3[0] - k1[0]
	var eye: Vector3 = (k1[1] as Vector3).cubic_interpolate_in_time(k2[1], k0[1], k3[1], u, span, pre_t, post_t)
	var look: Vector3 = (k1[2] as Vector3).cubic_interpolate_in_time(k2[2], k0[2], k3[2], u, span, pre_t, post_t)
	var up: Vector3 = (k1[3] as Vector3).cubic_interpolate_in_time(k2[3], k0[3], k3[3], u, span, pre_t, post_t)
	camera.fov = cubic_interpolate_in_time(k1[4], k2[4], k0[4], k3[4], u, span, pre_t, post_t)
	camera.look_at_from_position(eye, look, up)
	var travel: Vector3 = camera.global_basis * back_travel
	back_light.look_at_from_position(Vector3.ZERO, travel, camera.global_basis.y)
	_dof.dof_blur_amount = maxf(lerpf(k1[5], k2[5], u), 0.0)
	var distance := eye.distance_to(look)
	var start := minf(distance * DOF_START, DOF_START_MAX)
	var transition := minf(distance * DOF_TRANSITION, DOF_TRANSITION_MAX)
	_dof.dof_blur_far_distance = distance + start
	_dof.dof_blur_far_transition = transition
	_dof.dof_blur_near_distance = distance - start
	_dof.dof_blur_near_transition = transition


func _choreograph(motion: VtChoreography) -> void:
	motion.keys(self, ^"wave_phase", WAVE_PHASE_KEYS)
	motion.keys(self, ^"flow", FLOW_KEYS)
	motion.keys(self, ^"wave_amount", WAVE_AMOUNT_KEYS)
	motion.keys(self, ^"tilt_now", TILT_KEYS)
	motion.keys(self, ^"second_phase", SECOND_PHASE_KEYS)
	motion.keys(self, ^"back_energy", BACK_ENERGY_KEYS)
	motion.keys(self, ^"back_travel", BACK_LIGHT_KEYS)
	motion.keys(self, ^"far_fade", FAR_FADE_KEYS)
	motion.keys(self, ^"near_fade", NEAR_FADE_KEYS)
	motion.keys(self, ^"whiten", WHITEN_KEYS)
	motion.keys(self, ^"ring_opacity", RING_OUT_KEYS)
	motion.set_at(self, T_RING_GONE, {"ring_visible": 0.0})
	motion.ramp(self, ^"logo_opacity", T_LOGO_IN, LOGO_IN_SEC, 0.0, 1.0)
	motion.keys(self, ^"gap_center", GAP_KEYS)
	motion.ramp(self, ^"plus_scale", T_PLUS, PLUS_SEC, 0.0, 1.0, VtChoreography.Ease.OUT_CUBIC)
	motion.ramp(self, ^"minus_scale", T_MINUS, MINUS_SEC, 0.0, 1.0, VtChoreography.Ease.OUT_CUBIC)
	motion.set_at(self, LETTER_TIMES[0], {"logo_visible": 1.0})
	motion.ramp(under_flat, ^"modulate:a", T_FLAT_IN, FLAT_IN_SEC, 0.0, 1.0)
	for i in logo.letter_count():
		var slot := LetterSlot.new()
		add_child(slot)
		_letter_slots.append(slot)
		motion.ramp(slot, ^"value", LETTER_TIMES[mini(i, LETTER_TIMES.size() - 1)], LETTER_FADE_SEC, 0.0, 1.0)


func _push() -> void:
	ribbon.visible = ring_visible > 0.5
	if ribbon.visible:
		ribbon.tilt = tilt_now
		ribbon.twist_wave = TWIST_WAVE * wave_amount
		ribbon.tilt_wave = TILT_WAVE * wave_amount
		ribbon.yaw_wave = yaw_wave * wave_amount
		ribbon.twist_wave_phase = wave_phase
		ribbon.second_twist_wave = SECOND_TWIST_WAVE * wave_amount
		ribbon.second_tilt_wave = SECOND_TILT_WAVE * wave_amount
		ribbon.second_yaw_wave = SECOND_YAW_WAVE * wave_amount
		ribbon.second_wave_phase = second_phase
		ribbon.flow = flow
		ribbon.arrange(camera.global_position)
	plate_material.set_shader_parameter(&"far_fade", far_fade)
	plate_material.set_shader_parameter(&"near_fade", near_fade)
	plate_material.set_shader_parameter(&"whiten", whiten)
	plate_material.set_shader_parameter(&"opacity", ring_opacity)
	logo.visible = logo_visible > 0.5
	logo.opacity = logo_opacity
	logo.gap_center = gap_center
	logo.gap_half = GAP_HALF
	logo.plus_scale = plus_scale
	logo.minus_scale = minus_scale
	var opacities := PackedFloat32Array()
	opacities.resize(_letter_slots.size())
	for i in _letter_slots.size():
		opacities[i] = _letter_slots[i].value
	logo.letter_opacity = opacities
	logo.push()
	back_light.light_energy = back_energy
	_push_glitch()


## 故障表（平面层那份）的这一格写给 film_finish
func _push_glitch() -> void:
	if _film == null:
		return
	var row := InfinityLayer.glitch_row(_time_now)
	if row.is_empty():
		_film.set_shader_parameter(&"glitch_slice_px", 0.0)
		_film.set_shader_parameter(&"glitch_split_px", 0.0)
		_film.set_shader_parameter(&"glitch_smear_px", 0.0)
		_film.set_shader_parameter(&"glitch_wash", Vector4.ZERO)
		_film.set_shader_parameter(&"glitch_scanline", 0.0)
		_film.set_shader_parameter(&"glitch_noise", 0.0)
	else:
		_film.set_shader_parameter(&"glitch_seed", InfinityLayer.glitch_seed(_time_now))
		_film.set_shader_parameter(&"glitch_wash", Vector4(row[0], row[1], row[2], row[3]))
		_film.set_shader_parameter(&"glitch_smear_px", maxf(row[4], GLITCH_FILM_SOFT_PX))
		_film.set_shader_parameter(&"glitch_split_px", row[5])
		_film.set_shader_parameter(&"glitch_slice_px", row[6])
		_film.set_shader_parameter(&"glitch_scanline", row[7])
		_film.set_shader_parameter(&"glitch_noise", row[8])
	var side := clampf((_time_now - InfinityLayer.T_SIDE_IN) / InfinityLayer.SIDE_IN_SEC, 0.0, 1.0) * InfinityLayer.SIDE_MAX
	_film.set_shader_parameter(&"glitch_side", side if _time_now < InfinityLayer.T_BLACK else 0.0)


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
