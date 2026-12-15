extends VtFlatLayer
## 0–23.84s 的平面层（docs/lab-notes/R2-opening.md）：文案、位置、时间表都是这段原片量出来的，时间是原片的秒数。20.84 以前底色盖住 3D。

const BRAND_TITLE := "RHINE LAB"
const BRAND_LINE := "SYNTHESIZE INFORMATION"
const BRAND_SUB := "ANALYSIS"
const BRAND_SUB_MARK := "OS"
const FOOTER_PREFIX := "POWERED BY"
const FOOTER_MARK := "RHINE LAB"
const ACCESS_TEXT := "ACCESS PERMISSION REQUIRED"
const ID_TEXT := "ID CONFIRMED : JOYCE MOORE"
const REQUEST_TEXT := "REQUEST RECEIVED"
const PROCESS_TEXT := "START PROCESSING"
const AUTH_TEXT := "PERMISSION AUTHORIZED"
const WELCOME_TEXT := "WELCOME TO"
const COMPANY_TEXT := "RHINE LAB.LLC."
const DATABASE_TEXT := "INTERNAL DATABASE"
const SELECT_TEXT := "SELECTING FILES"

## 字幕：[文案, 切入, 切出]
const CAPTIONS := [
	["請求訪問", 1.16, 3.32],
	["身份資訊確認:JOYCE MOORE", 5.04, 7.88],
	["接收訪問需求", 8.48, 9.76],
	["開始讀取權限", 10.80, 12.08],
	["讀取完畢, 核驗通過", 13.40, 15.44],
	["歡迎訪問萊茵生命內部資料檔案", 16.72, 20.36],
	["選擇存檔文件", 21.20, 22.72],
]

# ---- 底色 ----
## 量自 0.8–19.5s（不变）：九宫格的颜色，四角略暗，正中略亮
const BACKDROP_GRID := [
	[Color8(230, 225, 222), Color8(232, 230, 226), Color8(232, 227, 224)],
	[Color8(229, 225, 222), Color8(232, 229, 226), Color8(232, 228, 224)],
	[Color8(226, 221, 216), Color8(228, 226, 222), Color8(231, 226, 223)],
]
const T_BACKDROP_OUT := 20.84
## 黑场淡入：黑幕不透明度的关键帧（0.2s 显示值约 80，0.4s 约 170）
const FADE_IN_KEYS := [[0.04, 1.0], [0.2, 0.65], [0.4, 0.26], [0.64, 0.0]]
## 过曝：相加上去的颜色，1 的时候底色正好到纯白。关键帧量自 20.2、20.4、20.56、20.88、21.0、21.2
const WHITE_ADD := Color8(26, 31, 34)
const WHITE_ADD_KEYS := [[19.96, 0.0], [20.2, 0.44], [20.4, 0.76], [20.56, 1.0], [20.84, 1.0], [20.88, 0.5], [21.0, 0.15], [21.2, 0.0]]

# ---- 水印 ----
const WATERMARK_COLOR := Color(1.0, 1.0, 1.0, 0.11)
const WATERMARK_DRIFT_PER_SEC := 0.05
const WATERMARK_T_END := 21.0
## 脊线、振幅、一圈长度、线宽
const WATERMARK_HELICES := [
	[[Vector2(1520, -60), Vector2(1520, 1140)], 88.0, 440.0, 14.0],
	[[Vector2(-40, 600), Vector2(200, 575), Vector2(370, 470), Vector2(520, 310), Vector2(650, 150), Vector2(790, -60)], 72.0, 420.0, 14.0],
	[[Vector2(-60, 760), Vector2(60, 890), Vector2(150, 1120)], 62.0, 320.0, 12.0],
	[[Vector2(1730, 120), Vector2(1760, 560), Vector2(1730, 1020)], 34.0, 360.0, 8.0],
]

# ---- 请求 ----
const ACCESS_POSITION := Vector2(960.0, 546.0)
const T_ACCESS_TYPE := 0.68
const T_ACCESS_FADE := 2.88
const ACCESS_FADE_SEC := 0.08

# ---- Logo ----
const LOGO_CENTER := Vector2(960.0, 531.0)
const LOGO_SHIFTED := Vector2(665.0, 531.0)
## 线头、线尾沿路径的进度
const LOGO_HEAD_KEYS := [[3.08, 0.0], [3.2, 0.045], [3.3, 0.21], [3.4, 0.53], [3.5, 0.715], [3.6, 0.76], [3.7, 0.86], [3.8, 0.91], [3.92, 0.96], [4.0, 0.975], [4.12, 0.99], [4.36, 1.0]]
const LOGO_TAIL_KEYS := [[3.2, 0.0], [3.3, 0.03], [3.4, 0.092], [3.5, 0.12], [3.7, 0.143], [3.88, 0.178]]
## 字母逐个出现：第几个字母的时刻
const LOGO_LETTER_TIMES: Array[float] = [3.20, 3.40, 3.50, 3.60, 3.76, 3.80, 3.84, 3.96, 4.08]
const T_MARK_GROW := 3.80
const MARK_GROW_SEC := 0.2
const T_PLUS_TURN := 4.16
const PLUS_TURN_SEC := 0.32
const PLUS_TURN_DEG := 90.0
const T_MINUS_GROW := 4.16
const MINUS_GROW_SEC := 0.1
## 减号长出来之前是个方点，半长等于线宽一半
const MINUS_DOT_HALF := 5.0
const MINUS_FULL_HALF := 17.0
## Logo 左移：前面缓起，后面快起慢收，两段接上（4.6s 走了 17%、4.8s 56%、5.0s 79%、5.4s 97%）
const T_LOGO_SHIFT := 4.40
const LOGO_SHIFT_MID := 4.72
const LOGO_SHIFT_MID_AMOUNT := 0.38
const T_LOGO_SHIFT_END := 5.75
const T_LOGO_OUT := 13.38
## 「START PROCESSING」期间笔画上的缺口沿路径往前走（像加载动画）：缺口中心沿路径的进度（F5 沿路径逐帧量的）。
## 起点就是笔画原来的开口（线尾那一截），缺口开始走的同一刻线尾回到 0，开口跟着缺口走掉；走到交叉处被另一股盖住，读成合上
const LOGO_GAP_KEYS := [[10.96, 0.1665], [11.08, 0.1805], [11.24, 0.1865], [11.4, 0.196], [11.84, 0.2535], [12.0, 0.2875], [12.24, 0.354], [12.48, 0.4365], [12.72, 0.5395], [12.88, 0.614], [13.04, 0.6865], [13.2, 0.754], [13.36, 0.8125], [13.38, 0.82]]
## 缺口长度的一半（沿路径的进度），走的时候不变
const LOGO_GAP_HALF := 0.012

# ---- 字标、页脚 ----
## 三行错开：[第几行, 开始时刻]，从右边 WORDMARK_SLIDE 处滑到位
const WORDMARK_STARTS: Array[float] = [5.04, 5.12, 5.20]
const WORDMARK_SLIDE := 300.0
const WORDMARK_SLIDE_SEC := 1.15
const WORDMARK_FADE_SEC := 0.12
const T_FOOTER_TYPE := 5.08
const FOOTER_TYPE_SEC := 0.64

# ---- 控制台字 ----
const CONSOLE_DASH_RECT := Rect2(933.0, 538.0, 5.0, 3.0)
const CONSOLE_POSITION := Vector2(950.0, 546.0)
## ID 这行的进度：[时刻, 显示到第几个字] 换算的比例
const ID_REVEAL_KEYS := [[5.16, 0.0], [5.72, 0.462], [5.88, 0.462], [5.92, 0.538], [6.72, 0.577], [7.44, 1.0]]
const T_ID_DASH := 5.12
const T_REQUEST := 8.52
const REQUEST_CHARS_PER_SEC := 19.0
const T_PROCESS := 10.80
const PROCESS_CHARS_PER_SEC := 22.0
## 省略号：[时刻, 几个点]
const PROCESS_DOTS := [[11.72, 1], [11.92, 2], [12.12, 3], [12.68, 0], [13.28, 1]]
const DOT := "."

# ---- 授权圆环 ----
const RING_CENTER := Vector2(960.0, 540.0)
const AUTH_BASELINE := Vector2(960.0, 548.0)
const T_RING_IN := 13.40
const AUTH_REVEAL_SPREAD := 0.6
const AUTH_REVEAL_SEC := 1.2
## 字距：量字的总宽换算的（13.76 宽 688、14.0 宽 574、14.2 宽 493、14.5 宽 420、14.8 宽 370、15.2 宽 333、15.5 宽 314、15.7 宽 310）
const AUTH_TRACKING_KEYS := [[13.40, 25.5], [13.76, 19.1], [14.0, 13.4], [14.2, 9.4], [14.5, 5.7], [14.8, 3.2], [15.2, 1.4], [15.5, 0.4], [15.7, 0.2]]
## 字退场：闪两下
const T_AUTH_OUT := 15.76
const AUTH_OUT_PATTERN: Array[float] = [0.45, 0.2, 0.3, 0.15, 0.12, 0.0]
## 黑圈：半径、线头方位、线尾方位、线宽、圆头半径
const BLACK_RADIUS_KEYS := [[13.76, 1250.0], [13.84, 1000.0], [14.0, 790.0], [14.2, 579.0], [14.3, 486.0], [14.4, 440.0], [14.5, 397.0], [14.8, 303.0], [15.2, 268.0], [15.5, 261.0], [16.64, 246.0]]
const BLACK_HEAD_KEYS := [[13.76, 110.0], [14.0, 65.0], [14.12, 40.0], [14.3, 10.0], [14.5, -15.0], [14.8, -43.0], [15.2, -75.0], [15.7, -88.0], [16.64, -90.0]]
const BLACK_TAIL_KEYS := [[13.76, -160.0], [14.12, -210.0], [14.3, -270.0], [14.5, -303.0], [14.8, -360.0], [15.2, -410.0], [15.7, -445.0], [16.64, -447.0]]
const BLACK_THICK_KEYS := [[13.76, 8.0], [14.2, 6.0], [14.8, 3.0], [15.2, 2.5], [16.64, 2.2]]
const BLACK_DOT_KEYS := [[13.76, 16.0], [14.12, 14.0], [14.3, 9.0], [14.5, 6.5], [14.8, 4.0], [15.2, 2.0], [15.4, 0.0]]
## 白圈：线头走得比线尾慢，线尾在前
const WHITE_RADIUS_KEYS := [[13.56, 900.0], [13.84, 704.0], [14.0, 546.0], [14.2, 428.0], [14.3, 368.0], [14.5, 317.0], [14.8, 261.0], [15.2, 243.0], [15.5, 239.0], [16.64, 224.0]]
const WHITE_HEAD_KEYS := [[13.56, 60.0], [14.04, 126.0], [14.2, 155.0], [14.3, 172.0], [14.5, 192.0], [14.8, 220.0], [15.2, 232.0], [15.7, 255.0], [16.64, 265.0]]
const WHITE_TAIL_KEYS := [[13.56, 150.0], [14.04, 346.0], [14.5, 484.0], [14.8, 540.0], [15.2, 575.0], [15.7, 605.0], [16.64, 620.0]]
const WHITE_THICK_KEYS := [[13.56, 9.0], [14.2, 7.0], [14.8, 4.5], [16.64, 4.0]]
const WHITE_DOT_KEYS := [[13.56, 16.0], [14.2, 11.0], [14.5, 6.0], [14.8, 2.0], [14.9, 0.0]]
## 两条内弧：中心方位、半长（度）、半径
const INNER_ANGLE_KEYS := [[13.44, 180.0], [13.76, 281.0], [14.2, 365.0], [14.5, 405.0], [14.8, 422.0], [15.2, 437.0], [15.7, 448.0], [16.2, 450.0]]
const INNER_SPAN_KEYS := [[13.44, 2.0], [13.6, 15.0], [13.76, 20.0], [14.2, 30.0], [14.5, 42.0], [14.8, 58.0], [15.2, 65.0], [16.64, 62.0]]
const INNER_RADIUS_KEYS := [[13.44, 125.0], [14.2, 108.0], [15.2, 95.0], [16.0, 90.0], [16.64, 88.0]]
const INNER_THICKNESS := 2.2
## 橙点：方位、圆心距、半径
const ORANGE_ANGLE_KEYS := [[13.5, 400.0], [13.76, 318.0], [14.0, 244.0], [14.2, 205.0], [14.5, 169.0], [14.8, 140.0], [15.2, 117.0], [15.5, 105.0], [15.7, 101.0], [16.0, 95.0], [16.64, 90.0]]
const ORANGE_ORBIT_KEYS := [[13.5, 236.0], [14.2, 212.0], [15.2, 184.0], [16.0, 174.0], [16.64, 172.0]]
const ORANGE_DOT_KEYS := [[13.5, 0.5], [13.76, 2.5], [14.0, 4.0], [14.2, 5.0], [15.2, 7.0], [16.0, 8.0]]
const T_RING_OUT := 16.68
## 圆环组（文字不算）闪成放大的虚影：14.92 起逐帧，两帧虚影、一帧正常、两帧虚影。原片量的：内弧半径 99→181 px，线只压暗约 29 级、半高宽约 10 px
const T_RING_GHOST := 14.92
const RING_GHOST_SCALE_PATTERN: Array[float] = [1.84, 1.84, 1.0, 1.84, 1.84, 1.0]
const RING_GHOST_BLUR_PATTERN: Array[float] = [3.0, 3.0, 0.0, 3.0, 3.0, 0.0]
const RING_GHOST_ALPHA_PATTERN: Array[float] = [0.56, 0.56, 1.0, 0.56, 0.56, 1.0]
## 自绘的弧 CanvasGroup 算不进范围，边距要盖住最大的环（黑环半径最大 1250）
const RING_GHOST_FIT_MARGIN := 1300.0
## 圆心黑盘：逐格的半径（15.76 起每格一帧）
const T_DISC := 15.76
const DISC_PATTERN: Array[float] = [20.0, 45.0, 5.0, 43.0, 43.0, 9.0, 8.0]
## 两侧小圆：圆心距、半径；弧从 15.84 长到 16.6
const SIDE_ORBIT_KEYS := [[15.84, 143.0], [16.64, 128.0]]
const SIDE_RADIUS := 36.0
const T_SIDE_IN := 15.84
const SIDE_HEAD_KEYS := [[15.84, 40.0], [16.0, 170.0], [16.4, 300.0], [16.64, 330.0]]
const SIDE_TAIL_KEYS := [[15.84, 0.0], [16.0, -20.0], [16.64, 0.0]]
const SIDE_THICKNESS := 2.0
## 圆心周围的小点：[方位, 距离, 半径, 出现时刻]
const SEED_DOTS := [[225.0, 40.0, 4.0, 16.0], [292.0, 44.0, 2.6, 16.2], [15.0, 40.0, 2.4, 16.36], [62.0, 34.0, 4.0, 16.04], [118.0, 44.0, 3.4, 16.12], [178.0, 46.0, 3.2, 16.2]]
const SEED_GROW_SEC := 0.2
const SEED_TURN_DEG_PER_SEC := 12.0

# ---- WELCOME ----
const CENTER_PIVOT := Vector2(960.0, 555.0)
## 文字的范围 CanvasGroup 算不进去，边距给大一点，免得字被裁掉
const CENTER_FIT_MARGIN := 700.0
const WELCOME_BASELINE := Vector2(960.0, 456.0)
const WELCOME_BLOCK := Rect2(725.0, 343.0, 470.0, 393.0)
## 16.68 起每帧一格：[黑块不透明度, 字不透明度]，字在有黑块时反白
const T_WELCOME := 16.68
const WELCOME_BLOCK_PATTERN: Array[float] = [1.0, 0.0, 0.8, 0.0, 1.0, 0.0, 0.0, 0.0]
const WELCOME_TEXT_PATTERN: Array[float] = [0.0, 0.0, 0.0, 0.8, 0.0, 0.0, 0.3, 1.0]
const COMPANY_POSITION := Vector2(0.0, 0.0)
const COMPANY_BAR := Rect2(756.0, 470.0, 407.0, 58.0)
const COMPANY_TEXT_POSITION := Vector2(768.0, 517.0)
const SMALL_LOGO_CENTER := Vector2(960.0, 636.0)
const SMALL_LOGO_SCALE := 0.7
const T_COMPANY := 17.44
## 第二行逐格：出现一下，空两格，再回来
const COMPANY_PATTERN: Array[float] = [1.0, 1.0, 0.0, 0.0, 1.0, 1.0, 0.55, 0.55, 1.0]
const COMPANY_HEAD_KEYS := [[17.44, 0.0], [17.48, 0.04], [17.6, 0.53], [17.64, 0.6], [17.72, 0.76], [17.8, 0.86], [17.88, 0.95], [18.0, 0.99], [18.24, 1.0]]
const DATABASE_BASELINE := Vector2(960.0, 569.0)
const T_DATABASE := 18.96
const DATABASE_PATTERN: Array[float] = [1.0, 1.0, 0.0, 0.0, 1.0, 1.0, 0.55, 0.55, 1.0]
## 这一块往里缩、虚焦、偏青：[时刻, 比例]，20.2 差 2%、20.4 差 7%、20.56 差 16%、20.64 差 24%
const SHRINK_KEYS := [[20.0, 1.0], [20.2, 0.98], [20.4, 0.926], [20.48, 0.89], [20.56, 0.84], [20.64, 0.764], [20.72, 0.68], [20.84, 0.6]]
const BLUR_KEYS := [[20.4, 0.0], [20.56, 0.8], [20.64, 1.4], [20.72, 2.6], [20.84, 7.0]]
const TINT_KEYS := [[20.44, 0.0], [20.56, 0.3], [20.64, 0.55], [20.72, 0.75], [20.84, 0.92]]
const DEFOCUS_TINT := Color8(90, 175, 200)
const T_CENTER_OUT := 20.84

# ---- 阵列段的控制台 ----
const SELECT_POSITION := Vector2(1008.0, 536.0)
const T_SELECT := 20.88
const SELECT_TYPE_SEC := 0.96
## 省略号（R0 笔记：22.96–23.56 空，一个点到 23.76，两个点到 23.96）
const SELECT_DOTS := [[22.04, 1], [22.36, 2], [22.56, 3], [22.96, 0], [23.56, 1], [23.76, 2]]
const FILE_FRAME := Rect2(942.0, 472.0, 370.0, 104.0)
const SIDE_FRAME := Rect2(80.0, 472.0, 370.0, 104.0)
const LEAD_POSITION := Vector2(942.0, 599.0)
const T_LEAD_GROW := 21.0
const LEAD_GROW_SEC := 1.5
## 角标错开闪进来：[哪组, 哪个角, 开始时刻]
const CORNER_FLICKERS := [
	[&"side", ^"opacity_bottom_left", 20.86],
	[&"side", ^"opacity_top_left", 20.92],
	[&"side", ^"opacity_bottom_right", 20.96],
	[&"file", ^"opacity_top_left", 21.0],
	[&"file", ^"opacity_top_right", 21.0],
	[&"file", ^"opacity_bottom_left", 21.04],
	[&"file", ^"opacity_bottom_right", 21.12],
	[&"side", ^"opacity_top_left", 21.92],
	[&"side", ^"opacity_bottom_left", 22.2],
	[&"file", ^"opacity_top_right", 22.64],
	[&"side", ^"opacity_bottom_right", 23.2],
	[&"file", ^"opacity_top_right", 23.72],
]

var _black: ColorRect
var _white_add: ColorRect
var _backdrop: VtGradientBackdrop
var _watermark: VtHelixWatermark
var _access: VtFlatText
var _logo: OpeningLogo
var _word_lines: Array[VtWordmark] = []
var _footer: VtFooterMark
var _console_dash: ColorRect
var _console: VtFlatText
var _captions: Array[VtFlatText] = []
var _ring_root: Control
var _auth: VtTrackedText
## 圆环组（文字之外的弧、点），虚影时整组放大、虚焦
var _ring_ghost: VtDefocusGroup
var _black_ring: VtRingArc
var _white_ring: VtRingArc
var _inner_a: VtRingArc
var _inner_b: VtRingArc
var _orange_a: VtRingArc
var _orange_b: VtRingArc
var _disc: VtRingArc
var _side_a: VtRingArc
var _side_b: VtRingArc
var _seeds: Array[VtRingArc] = []
var _block: ColorRect
var _block_text: VtFlatText
var _center: VtDefocusGroup
var _welcome: VtFlatText
var _company: VtSweepLabel
var _database: VtFlatText
var _small_logo: OpeningLogo
var _select: VtFlatText
var _side_frame: VtCornerMarks
var _file_frame: VtCornerMarks
var _lead: VtLeadLine


func _compose() -> void:
	_backdrop = VtGradientBackdrop.new()
	_backdrop.size = VtTokens.STAGE_SIZE
	var grid: Array[PackedColorArray] = []
	for row: Array in BACKDROP_GRID:
		grid.append(PackedColorArray(row))
	_backdrop.grid = grid
	add_child(_backdrop)

	_watermark = VtHelixWatermark.new()
	_watermark.color = WATERMARK_COLOR
	var helices: Array[Dictionary] = []
	for entry: Array in WATERMARK_HELICES:
		var spine := PackedVector2Array()
		for point: Vector2 in entry[0]:
			spine.append(point)
		helices.append(VtHelixWatermark.helix(spine, entry[1], entry[2], entry[3]))
	_watermark.helices = helices
	add_child(_watermark)

	_white_add = ColorRect.new()
	_white_add.size = VtTokens.STAGE_SIZE
	_white_add.color = WHITE_ADD
	var add_material := CanvasItemMaterial.new()
	add_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_white_add.material = add_material
	_white_add.modulate.a = 0.0
	add_child(_white_add)

	_compose_brand()

	_access = _text(ACCESS_TEXT, VtTokens.STYLE_CONSOLE_LIGHT, ACCESS_POSITION, HORIZONTAL_ALIGNMENT_CENTER)
	_access.reveal = 0.0

	_logo = OpeningLogo.new()
	_logo.position = LOGO_CENTER
	add_child(_logo)
	_logo.modulate.a = 0.0

	_console_dash = ColorRect.new()
	_console_dash.position = CONSOLE_DASH_RECT.position
	_console_dash.size = CONSOLE_DASH_RECT.size
	_console_dash.color = VtTokens.COLOR_INK_DEEP
	_console_dash.modulate.a = 0.0
	add_child(_console_dash)
	_console = _text(ID_TEXT, VtTokens.STYLE_CONSOLE_LIGHT, CONSOLE_POSITION)
	_console.reveal = 0.0

	_compose_rings()
	_compose_welcome()
	_compose_array_flat()

	for entry: Array in CAPTIONS:
		var caption := _text(entry[0], VtTokens.STYLE_CAPTION, PvLayout.CAPTION_ANCHOR, HORIZONTAL_ALIGNMENT_CENTER)
		caption.modulate.a = 0.0
		_captions.append(caption)

	_black = ColorRect.new()
	_black.size = VtTokens.STAGE_SIZE
	_black.color = Color.BLACK
	add_child(_black)


func _compose_brand() -> void:
	var lines: Array[Dictionary] = [
		VtWordmark.line(PvLayout.WORDMARK_BASELINES[0], BRAND_TITLE, VtTokens.STYLE_WORDMARK_TITLE, "", &"", PvLayout.WORDMARK_TITLE_NUDGE),
		VtWordmark.line(PvLayout.WORDMARK_BASELINES[1], BRAND_LINE, VtTokens.STYLE_WORDMARK_LINE),
		VtWordmark.line(PvLayout.WORDMARK_BASELINES[2], BRAND_SUB, VtTokens.STYLE_WORDMARK_SUB, BRAND_SUB_MARK, VtTokens.STYLE_WORDMARK_SUB_BOLD),
	]
	for line_data: Dictionary in lines:
		var line := VtWordmark.new()
		line.position = PvLayout.WORDMARK_ORIGIN
		line.lines = [line_data]
		line.modulate.a = 0.0
		add_child(line)
		_word_lines.append(line)
	_footer = VtFooterMark.new()
	_footer.position = PvLayout.FOOTER_ANCHOR
	_footer.prefix = FOOTER_PREFIX
	_footer.mark = FOOTER_MARK
	_footer.reveal = 0.0
	_footer.modulate.a = 0.0
	add_child(_footer)


func _compose_rings() -> void:
	_ring_root = Control.new()
	_ring_root.position = RING_CENTER
	_ring_root.modulate.a = 0.0
	add_child(_ring_root)
	_auth = VtTrackedText.new()
	_auth.text = AUTH_TEXT
	_auth.style = VtTokens.STYLE_CONSOLE_LIGHT_LARGE
	_auth.position = AUTH_BASELINE - RING_CENTER
	_auth.reveal_spread = AUTH_REVEAL_SPREAD
	_auth.reveal_time = -1.0
	_ring_root.add_child(_auth)
	_ring_ghost = VtDefocusGroup.new()
	_ring_ghost.fit_margin = RING_GHOST_FIT_MARGIN
	_ring_ghost.clear_margin = RING_GHOST_FIT_MARGIN
	_ring_root.add_child(_ring_ghost)
	_white_ring = _arc(VtTokens.COLOR_RING_WHITE)
	_black_ring = _arc(VtTokens.COLOR_INK_DEEP)
	_inner_a = _arc(VtTokens.COLOR_INK_DEEP, INNER_THICKNESS)
	_inner_b = _arc(VtTokens.COLOR_INK_DEEP, INNER_THICKNESS)
	_orange_a = _arc(VtTokens.COLOR_ORBIT_ORANGE)
	_orange_b = _arc(VtTokens.COLOR_ORBIT_ORANGE)
	_disc = _arc(VtTokens.COLOR_INK_DEEP)
	_disc.radius = 0.0
	_side_a = _arc(VtTokens.COLOR_INK_DEEP, SIDE_THICKNESS)
	_side_b = _arc(VtTokens.COLOR_INK_DEEP, SIDE_THICKNESS)
	for entry: Array in SEED_DOTS:
		var seed_dot := _arc(VtTokens.COLOR_INK_DEEP)
		seed_dot.radius = entry[1]
		seed_dot.head_angle = entry[0]
		seed_dot.tail_angle = entry[0]
		_seeds.append(seed_dot)


func _compose_welcome() -> void:
	_block = ColorRect.new()
	_block.position = WELCOME_BLOCK.position
	_block.size = WELCOME_BLOCK.size
	_block.color = VtTokens.COLOR_INK_DEEP
	_block.modulate.a = 0.0
	add_child(_block)
	_block_text = _text(WELCOME_TEXT, VtTokens.STYLE_HEADLINE, WELCOME_BASELINE, HORIZONTAL_ALIGNMENT_CENTER)
	_block_text.modulate = Color(VtTokens.COLOR_CAPTION / VtTokens.COLOR_INK_DEEP, 0.0)

	_center = VtDefocusGroup.new()
	_center.tint = DEFOCUS_TINT
	_center.position = CENTER_PIVOT
	_center.fit_margin = CENTER_FIT_MARGIN
	_center.clear_margin = CENTER_FIT_MARGIN
	add_child(_center)
	_welcome = _text(WELCOME_TEXT, VtTokens.STYLE_HEADLINE, WELCOME_BASELINE - CENTER_PIVOT, HORIZONTAL_ALIGNMENT_CENTER, _center)
	_welcome.modulate.a = 0.0
	_company = VtSweepLabel.new()
	_company.text = COMPANY_TEXT
	_company.style = VtTokens.STYLE_HEADLINE_LIGHT
	_company.position = COMPANY_POSITION - CENTER_PIVOT
	_company.text_position = COMPANY_TEXT_POSITION
	_company.bar_rect = COMPANY_BAR
	_company.modulate.a = 0.0
	_center.add_child(_company)
	_database = _text(DATABASE_TEXT, VtTokens.STYLE_HEADLINE_SUB, DATABASE_BASELINE - CENTER_PIVOT, HORIZONTAL_ALIGNMENT_CENTER, _center)
	_database.modulate.a = 0.0
	_small_logo = OpeningLogo.new()
	_small_logo.position = SMALL_LOGO_CENTER - CENTER_PIVOT
	_small_logo.scale = Vector2(SMALL_LOGO_SCALE, SMALL_LOGO_SCALE)
	_small_logo.modulate.a = 0.0
	_center.add_child(_small_logo)


func _compose_array_flat() -> void:
	_side_frame = _frame(SIDE_FRAME)
	_side_frame.opacity_top_right = 0.0
	_side_frame.opacity_top_left = 0.0
	_side_frame.opacity_bottom_left = 0.0
	_side_frame.opacity_bottom_right = 0.0
	_file_frame = _frame(FILE_FRAME)
	_file_frame.opacity_top_left = 0.0
	_file_frame.opacity_top_right = 0.0
	_file_frame.opacity_bottom_left = 0.0
	_file_frame.opacity_bottom_right = 0.0
	_lead = VtLeadLine.new()
	_lead.position = LEAD_POSITION
	_lead.length = VtTokens.STAGE_SIZE.x - LEAD_POSITION.x
	_lead.tail = 1.0
	add_child(_lead)
	_select = _text(SELECT_TEXT, VtTokens.STYLE_CONSOLE, SELECT_POSITION)
	_select.reveal = 0.0


func _choreograph(motion: VtChoreography) -> void:
	motion.keys(_black, ^"modulate:a", FADE_IN_KEYS)
	motion.keys(_white_add, ^"modulate:a", WHITE_ADD_KEYS)
	motion.ramp(_watermark, ^"phase", 0.0, WATERMARK_T_END, 0.0, WATERMARK_T_END * WATERMARK_DRIFT_PER_SEC)
	motion.set_at(_backdrop, T_BACKDROP_OUT, {"visible": false})
	motion.set_at(_watermark, T_BACKDROP_OUT, {"visible": false})

	motion.type_on(_access, T_ACCESS_TYPE)
	motion.fade(_access, T_ACCESS_FADE, ACCESS_FADE_SEC, 1.0, 0.0)

	_choreograph_logo(motion)
	_choreograph_brand(motion)
	_choreograph_console(motion)
	_choreograph_rings(motion)
	_choreograph_welcome(motion)
	_choreograph_array_flat(motion)

	for i in CAPTIONS.size():
		var entry: Array = CAPTIONS[i]
		motion.set_at(_captions[i], entry[1], {"modulate:a": 1.0})
		motion.set_at(_captions[i], entry[2], {"modulate:a": 0.0})


func _choreograph_logo(motion: VtChoreography) -> void:
	motion.set_at(_logo, LOGO_HEAD_KEYS[0][0], {"modulate:a": 1.0})
	motion.keys(_logo, ^"head", LOGO_HEAD_KEYS)
	motion.keys(_logo, ^"tail", LOGO_TAIL_KEYS)
	_logo.plus_scale = 0.0
	_logo.minus_scale = 0.0
	_logo.minus_half = MINUS_DOT_HALF
	_logo.letters_reveal = 0.0
	motion.ramp(_logo, ^"plus_scale", T_MARK_GROW, MARK_GROW_SEC, 0.0, 1.0, VtChoreography.Ease.OUT_CUBIC)
	motion.ramp(_logo, ^"minus_scale", T_MARK_GROW, MARK_GROW_SEC, 0.0, 1.0, VtChoreography.Ease.OUT_CUBIC)
	motion.ramp(_logo, ^"minus_half", T_MINUS_GROW, MINUS_GROW_SEC, MINUS_DOT_HALF, MINUS_FULL_HALF, VtChoreography.Ease.OUT_CUBIC)
	motion.ramp(_logo, ^"plus_turn", T_PLUS_TURN, PLUS_TURN_SEC, 0.0, PLUS_TURN_DEG, VtChoreography.Ease.OUT_CUBIC)
	for i in LOGO_LETTER_TIMES.size():
		motion.set_at(_logo, LOGO_LETTER_TIMES[i], {"letters_reveal": (i + 1.0) / LOGO_LETTER_TIMES.size()})
	var mid := LOGO_CENTER.lerp(LOGO_SHIFTED, LOGO_SHIFT_MID_AMOUNT)
	motion.ramp(_logo, ^"position", T_LOGO_SHIFT, LOGO_SHIFT_MID - T_LOGO_SHIFT, LOGO_CENTER, mid, VtChoreography.Ease.IN_QUAD)
	motion.ramp(_logo, ^"position", LOGO_SHIFT_MID, T_LOGO_SHIFT_END - LOGO_SHIFT_MID, mid, LOGO_SHIFTED, VtChoreography.Ease.OUT_CUBIC)
	motion.set_at(_logo, T_LOGO_OUT, {"modulate:a": 0.0})
	var gap_from_keys: Array = []
	var gap_to_keys: Array = []
	for key: Array in LOGO_GAP_KEYS:
		gap_from_keys.append([key[0], float(key[1]) - LOGO_GAP_HALF])
		gap_to_keys.append([key[0], float(key[1]) + LOGO_GAP_HALF])
	var t_gap: float = LOGO_GAP_KEYS[0][0]
	motion.set_at(_logo, t_gap, {"tail": 0.0})
	_logo.gap_from = 0.0
	_logo.gap_to = 0.0
	motion.set_at(_logo, t_gap, {"gap_from": gap_from_keys[0][1], "gap_to": gap_to_keys[0][1]})
	motion.keys(_logo, ^"gap_from", gap_from_keys)
	motion.keys(_logo, ^"gap_to", gap_to_keys)


func _choreograph_brand(motion: VtChoreography) -> void:
	for i in _word_lines.size():
		var line := _word_lines[i]
		motion.fade(line, WORDMARK_STARTS[i], WORDMARK_FADE_SEC, 0.0, 1.0)
		motion.ramp(line, ^"position", WORDMARK_STARTS[i], WORDMARK_SLIDE_SEC, PvLayout.WORDMARK_ORIGIN + Vector2(WORDMARK_SLIDE, 0.0), PvLayout.WORDMARK_ORIGIN, VtChoreography.Ease.OUT_QUART)
	motion.set_at(_footer, T_FOOTER_TYPE, {"modulate:a": 1.0})
	motion.ramp(_footer, ^"reveal", T_FOOTER_TYPE, FOOTER_TYPE_SEC, 0.0, 1.0)


func _choreograph_console(motion: VtChoreography) -> void:
	motion.set_at(_console_dash, T_ID_DASH, {"modulate:a": 1.0})
	motion.keys(_console, ^"reveal", ID_REVEAL_KEYS)
	motion.switch_text(_console, T_REQUEST, REQUEST_TEXT, {}, REQUEST_CHARS_PER_SEC)
	motion.switch_text(_console, T_PROCESS, PROCESS_TEXT, {}, PROCESS_CHARS_PER_SEC)
	for entry: Array in PROCESS_DOTS:
		motion.set_at(_console, entry[0], {"text": PROCESS_TEXT + DOT.repeat(entry[1])})
	motion.set_at(_console, T_LOGO_OUT, {"modulate:a": 0.0})
	motion.set_at(_console_dash, T_LOGO_OUT, {"modulate:a": 0.0})


func _choreograph_rings(motion: VtChoreography) -> void:
	motion.set_at(_ring_root, T_RING_IN, {"modulate:a": 1.0})
	motion.set_at(_ring_root, T_RING_OUT, {"modulate:a": 0.0})
	motion.ramp(_auth, ^"reveal_time", T_RING_IN, AUTH_REVEAL_SEC, 0.0, AUTH_REVEAL_SEC)
	motion.keys(_auth, ^"tracking", AUTH_TRACKING_KEYS)
	motion.flicker(_auth, T_AUTH_OUT, AUTH_OUT_PATTERN)
	motion.flicker(_ring_ghost, T_RING_GHOST, RING_GHOST_SCALE_PATTERN, ^"scale:x")
	motion.flicker(_ring_ghost, T_RING_GHOST, RING_GHOST_SCALE_PATTERN, ^"scale:y")
	motion.flicker(_ring_ghost, T_RING_GHOST, RING_GHOST_BLUR_PATTERN, ^"blur")
	motion.flicker(_ring_ghost, T_RING_GHOST, RING_GHOST_ALPHA_PATTERN)

	motion.keys(_black_ring, ^"radius", BLACK_RADIUS_KEYS)
	motion.keys(_black_ring, ^"head_angle", BLACK_HEAD_KEYS)
	motion.keys(_black_ring, ^"tail_angle", BLACK_TAIL_KEYS)
	motion.keys(_black_ring, ^"thickness", BLACK_THICK_KEYS)
	motion.keys(_black_ring, ^"head_radius", BLACK_DOT_KEYS)
	motion.keys(_white_ring, ^"radius", WHITE_RADIUS_KEYS)
	motion.keys(_white_ring, ^"head_angle", WHITE_HEAD_KEYS)
	motion.keys(_white_ring, ^"tail_angle", WHITE_TAIL_KEYS)
	motion.keys(_white_ring, ^"thickness", WHITE_THICK_KEYS)
	motion.keys(_white_ring, ^"head_radius", WHITE_DOT_KEYS)

	for pair: Array in [[_inner_a, 0.0], [_inner_b, 180.0]]:
		var arc: VtRingArc = pair[0]
		motion.keys(arc, ^"radius", INNER_RADIUS_KEYS)
		motion.keys(arc, ^"head_angle", _span_keys(pair[1], 1.0))
		motion.keys(arc, ^"tail_angle", _span_keys(pair[1], -1.0))
	for pair: Array in [[_orange_a, 0.0], [_orange_b, 180.0]]:
		var dot: VtRingArc = pair[0]
		motion.keys(dot, ^"radius", ORANGE_ORBIT_KEYS)
		motion.keys(dot, ^"head_radius", ORANGE_DOT_KEYS)
		var angles := _offset_keys(ORANGE_ANGLE_KEYS, pair[1])
		motion.keys(dot, ^"head_angle", angles)
		motion.keys(dot, ^"tail_angle", angles)
		dot.visible = false
		motion.set_at(dot, ORANGE_ANGLE_KEYS[0][0], {"visible": true})

	_disc.visible = false
	motion.set_at(_disc, T_DISC, {"visible": true})
	motion.flicker(_disc, T_DISC, DISC_PATTERN, ^"head_radius")

	for pair: Array in [[_side_a, 180.0, -1.0], [_side_b, 0.0, 1.0]]:
		var side: VtRingArc = pair[0]
		side.visible = false
		motion.set_at(side, T_SIDE_IN, {"visible": true})
		side.radius = SIDE_RADIUS
		motion.keys(side, ^"head_angle", _offset_keys(SIDE_HEAD_KEYS, pair[1]))
		motion.keys(side, ^"tail_angle", _offset_keys(SIDE_TAIL_KEYS, pair[1]))
		var orbit: Array = []
		for key: Array in SIDE_ORBIT_KEYS:
			orbit.append([key[0], Vector2(key[1] * pair[2], 0.0)])
		motion.keys(side, ^"position", orbit)

	for i in SEED_DOTS.size():
		var entry: Array = SEED_DOTS[i]
		_seeds[i].head_radius = 0.0
		motion.ramp(_seeds[i], ^"head_radius", entry[3], SEED_GROW_SEC, 0.0, entry[2], VtChoreography.Ease.OUT_CUBIC)
		var turned: float = entry[0] + SEED_TURN_DEG_PER_SEC * (T_RING_OUT - float(entry[3]))
		motion.ramp(_seeds[i], ^"head_angle", entry[3], T_RING_OUT - float(entry[3]), entry[0], turned)
		motion.ramp(_seeds[i], ^"tail_angle", entry[3], T_RING_OUT - float(entry[3]), entry[0], turned)


func _choreograph_welcome(motion: VtChoreography) -> void:
	motion.flicker(_block, T_WELCOME, WELCOME_BLOCK_PATTERN)
	motion.flicker(_block_text, T_WELCOME, WELCOME_BLOCK_PATTERN)
	motion.flicker(_welcome, T_WELCOME, WELCOME_TEXT_PATTERN)
	motion.flicker(_company, T_COMPANY, COMPANY_PATTERN)
	motion.keys(_company, ^"head", COMPANY_HEAD_KEYS)
	motion.set_at(_small_logo, T_COMPANY, {"modulate:a": 1.0})
	motion.flicker(_database, T_DATABASE, DATABASE_PATTERN)
	motion.keys(_center, ^"scale:x", SHRINK_KEYS)
	motion.keys(_center, ^"scale:y", SHRINK_KEYS)
	motion.keys(_center, ^"blur", BLUR_KEYS)
	motion.keys(_center, ^"tint_amount", TINT_KEYS)
	motion.set_at(_center, T_CENTER_OUT, {"visible": false})


func _choreograph_array_flat(motion: VtChoreography) -> void:
	motion.ramp(_select, VtChoreography.TEXT_REVEAL, T_SELECT, SELECT_TYPE_SEC, 0.0, 1.0)
	for entry: Array in SELECT_DOTS:
		motion.set_at(_select, entry[0], {"text": SELECT_TEXT + DOT.repeat(entry[1])})
	var frames := {&"file": _file_frame, &"side": _side_frame}
	for entry: Array in CORNER_FLICKERS:
		motion.flicker(frames[entry[0]], entry[2], VtTokens.FLICKER_IN, entry[1], true)
	motion.ramp(_lead, VtChoreography.LINE_TAIL, T_LEAD_GROW, LEAD_GROW_SEC, 1.0, 0.0, VtChoreography.Ease.OUT_CUBIC)


func _text(content: String, text_style: StringName, at: Vector2, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, parent: Node = self) -> VtFlatText:
	var text_node := VtFlatText.new()
	text_node.text = content
	text_node.style = text_style
	text_node.position = at
	text_node.align = alignment
	parent.add_child(text_node)
	return text_node


func _arc(ink: Color, line_width: float = 0.0) -> VtRingArc:
	var arc := VtRingArc.new()
	arc.color = ink
	arc.thickness = line_width
	_ring_ghost.add_child(arc)
	return arc


func _frame(rect: Rect2) -> VtCornerMarks:
	var frame := VtCornerMarks.new()
	frame.position = rect.position
	frame.size = rect.size
	add_child(frame)
	return frame


## 内弧的线头或线尾：中心方位 ± 半长，方位表和半长表时刻不同，这里都按方位表的时刻取
func _span_keys(offset: float, side: float) -> Array:
	var result: Array = []
	for key: Array in INNER_ANGLE_KEYS:
		var half := _key_value(INNER_SPAN_KEYS, key[0])
		result.append([key[0], key[1] + offset + side * half])
	return result


func _offset_keys(source: Array, offset: float) -> Array:
	var result: Array = []
	for key: Array in source:
		result.append([key[0], key[1] + offset])
	return result


func _key_value(source: Array, time: float) -> float:
	if time <= source[0][0]:
		return source[0][1]
	for i in range(1, source.size()):
		if time <= source[i][0]:
			return lerpf(source[i - 1][1], source[i][1], inverse_lerp(source[i - 1][0], source[i][0], time))
	return source[source.size() - 1][1]
