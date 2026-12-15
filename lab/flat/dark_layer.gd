extends VtFlatLayer
## 239.52–308.6s 的平面层（docs/lab-notes/R6-dark.md）：文案、位置、时间表都是这段原片量出来的，时间是原片的秒数。素材在 assets/local/dark/（原片抠的，不进仓库），缺了画占位框。

## 素材目录。验证缺文件时可以用 --flat.asset_root=... 指到不存在的地方
@export var asset_root: String = "res://assets/local/dark/"

const BRAND_TITLE := "RHINE LAB"
const BRAND_LINE := "SYNTHESIZE INFORMATION"
const BRAND_SUB := "ANALYSIS"
const BRAND_SUB_MARK := "OS"
const FOOTER_PREFIX := "POWERED BY"
const FOOTER_MARK := "RHINE LAB"
const FRAME := VtTokens.FRAME_SEC

# ---- 字幕：[文案, 切入, 切出, 字样] ----
const CAPTIONS := [
	["因此機構中開展的各類項目數不勝數", 239.52, 239.68, VtTokens.STYLE_CAPTION],
	["讀取", 239.72, 241.20, VtTokens.STYLE_CAPTION_ITALIC],
	["海頓製藥一號實驗室", 241.20, 243.72, VtTokens.STYLE_CAPTION_ITALIC],
	["處理中", 244.00, 244.96, VtTokens.STYLE_CAPTION_ITALIC],
	["載入成功:秘密項目存檔資料", 245.80, 249.16, VtTokens.STYLE_CAPTION],
	["編號:C-023", 249.28, 252.16, VtTokens.STYLE_CAPTION],
	["保密性:機密", 252.64, 255.60, VtTokens.STYLE_CAPTION],
	["關聯事件:炎魔實驗", 256.00, 259.04, VtTokens.STYLE_CAPTION],
	["項目記錄", 259.36, 260.36, VtTokens.STYLE_CAPTION],
	["海頓製藥", 261.20, 262.52, VtTokens.STYLE_CAPTION],
	["哥倫比亞製藥公司", 262.52, 265.28, VtTokens.STYLE_CAPTION],
	["接受萊茵生命投資", 265.28, 268.28, VtTokens.STYLE_CAPTION],
	["一號實驗室, 主要實施生命體嵌合實驗", 269.20, 274.60, VtTokens.STYLE_CAPTION],
	["該實驗室在受試者伊芙利特暴走期間被徹底焚毀", 274.60, 282.00, VtTokens.STYLE_CAPTION],
	["實驗室所有者海頓·拉姆特死於本次事件", 282.00, 284.64, VtTokens.STYLE_CAPTION],
	["已被定性為意外事故, 對外實施封鎖消息", 285.12, 291.24, VtTokens.STYLE_CAPTION],
	["萊茵生命對受試者進行轉移", 291.92, 294.32, VtTokens.STYLE_CAPTION],
	["實驗重新啟動", 294.32, 296.88, VtTokens.STYLE_CAPTION],
	["防衛科主任塞雷婭", 297.12, 300.12, VtTokens.STYLE_CAPTION],
	["警告", 300.52, 301.20, VtTokens.STYLE_CAPTION_ITALIC],
	["讀取失敗", 301.28, 303.24, VtTokens.STYLE_CAPTION_ITALIC],
	["權限不足", 303.32, 304.76, VtTokens.STYLE_CAPTION_ITALIC],
	["已退出系統", 304.80, 306.88, VtTokens.STYLE_CAPTION_ITALIC],
]

# ---- 字标、页脚：出現的三段 ----
const BRAND_SPANS := [[239.96, 249.36], [249.52, 259.36], [300.44, 306.96]]
## 字标滑入：[开始, 滑动 px, 时长, 三行错开]
const BRAND_SLIDES := [[239.92, 130.0, 0.72, 0.02], [300.44, 300.0, 0.6, 0.04]]
const FOOTER_TYPES := [[239.96, 0.7], [300.5, 1.1]]

# ---- 圆环（239.92–244.72），都量自 g1 拼图，相对圆心 ----
const RING_CENTER := Vector2(960.0, 540.0)
const T_RING_ON := 239.92
const T_RING_OFF := 244.72
const OUTER_RADIUS_KEYS := [[240.0, 870.0], [240.08, 760.0], [240.16, 672.0], [240.24, 596.0], [240.32, 532.0], [240.40, 480.0], [240.52, 412.0], [240.68, 340.0], [240.84, 290.0], [241.0, 264.0], [241.24, 240.0], [241.4, 235.0], [242.0, 234.0]]
## 线头（带球）、线尾都是逆时针走；线尾快，追上线头合上，缺口停在正上方
const OUTER_HEAD_KEYS := [[240.0, 152.0], [240.24, 69.0], [240.32, 52.0], [240.40, 36.0], [240.52, 16.0], [240.68, -6.0], [240.84, -23.0], [241.0, -37.0], [241.24, -53.0], [241.4, -62.0], [242.0, -88.0], [242.2, -90.0]]
const OUTER_TAIL_KEYS := [[240.0, 29.0], [240.04, -19.0], [240.08, -37.0], [240.16, -90.0], [240.24, -136.0], [240.32, -173.0], [240.40, -204.0], [240.52, -245.0], [240.68, -287.0], [240.84, -321.0], [241.0, -348.0], [241.24, -381.0], [241.4, -399.0], [241.8, -436.0], [242.2, -450.0]]
const OUTER_THICK_KEYS := [[240.0, 8.0], [240.4, 5.0], [240.84, 3.0], [241.2, 2.4], [241.6, 2.0]]
const OUTER_BALL_KEYS := [[240.0, 48.0], [240.24, 28.0], [240.4, 24.0], [240.52, 20.0], [240.68, 16.0], [240.84, 12.0], [241.0, 8.0], [241.16, 0.0]]
const TOP_DOT := Vector2(212.0, 5.5)
const TOP_DOT_KEYS := [[240.84, 5.5], [241.32, 0.0]]
const ORANGE_RADIUS := 160.0
const ORANGE_DOT := 5.5
## 橙点匀速转：241.0s 在 -57°，每秒 -107°
const ORANGE_ANGLE_AT := Vector2(241.0, -57.0)
const ORANGE_DEG_PER_SEC := -107.0
const INNER_RADIUS := 82.0
const INNER_HALF_SPAN_KEYS := [[240.0, 50.0], [240.6, 58.0], [241.2, 60.0]]
const INNER_CENTER_KEYS := [[240.0, 190.0], [240.4, 245.0], [241.0, 268.0], [241.4, 270.0]]
const SELECT_TEXT := "YOU'VE SELECTED..."
const SELECT_POSITION := Vector2(848.0, 548.0)
const SELECT_SPAN := Vector2(240.2, 241.2)
const SELECT_CHARS_PER_SEC := 19.0
const LAB_TEXT := "LAB–1 OF HAYDN PHARMACEUTICALS"
const LAB_POSITION := Vector2(756.0, 548.0)
const LAB_START := 241.36
const LAB_CHARS_PER_SEC := 46.0
## 244s 起圆环缩小、虚掉，和进度条叠化
const RING_OUT_SCALE_KEYS := [[244.0, Vector2.ONE], [244.2, Vector2(0.93, 0.93)], [244.4, Vector2(0.76, 0.76)], [244.56, Vector2(0.5, 0.5)], [244.72, Vector2(0.3, 0.3)]]
const RING_OUT_BLUR_KEYS := [[244.16, 0.0], [244.4, 3.0], [244.72, 8.0]]
const RING_FIT_MARGIN := 1200.0

# ---- 进度条（244.52–249.36）----
const T_PROCESS_ON := 244.52
const T_PROCESS_OFF := 249.36
const PROCESS_TEXT := "PROCESSING"
const PROCESS_TEXT_POSITION := Vector2(957.0, 547.0)
const PROCESS_BAR_POSITION := Vector2(800.0, 565.0)
const PROCESS_KEYS := [[244.72, 0.13], [244.96, 0.2], [245.5, 0.28], [246.0, 0.37], [247.0, 0.53], [247.4, 0.58], [247.8, 0.66], [248.2, 0.75], [248.6, 0.83], [248.8, 0.9], [249.2, 1.0]]
const PROCESS_BLUR_KEYS := [[244.52, 9.0], [244.8, 5.0], [245.04, 0.0]]
const PROCESS_FIT_MARGIN := 300.0
const OUT_FLICKER: Array[float] = [0.2, 0.2, 0.6, 1.0, 1.0, 1.0]
const T_OUT_FLICKER := 248.96

# ---- 文件框（249.52–259.36）----
const T_FILE_ON := 249.52
const T_FILE_OFF := 259.36
const GRID_PITCH := 68.0
const GRID_WIDTH := 4.0
const GRID_ORIGIN := Vector2(36.0, 16.0)
const LEAD_Y := 534.0
const LEAD_LENGTH := 716.0
const LEAD_KEYS := [[249.52, 0.0], [249.6, 0.42], [250.0, 0.75], [250.2, 0.82], [250.4, 0.89], [250.6, 0.92], [251.0, 0.98], [251.2, 1.0]]
const LEAD_DOT_RECT := Rect2(718.0, 529.0, 12.0, 12.0)
const T_LEAD_DOT := 251.0
const BOX_POSITION := Vector2(752.0, 476.0)
const T_BOX_ON := 251.12
const BOX_BAR_KEYS := [[251.12, 0.0], [251.24, 1.0]]
const BOX_OPEN_KEYS := [[251.24, 0.05], [251.4, 0.12], [251.6, 0.3], [252.0, 0.72], [252.4, 1.04], [252.8, 1.0]]
const FILE_LINES := [
	["FILE NUMBER: C-023", Vector2(802.0, 516.0), 251.5, 20.0],
	["CONFIDENTIALITY: HIGHLY CONFIDENTIAL", Vector2(802.0, 537.0), 252.7, 12.0],
	["RELATED ARCHIVE: DIαBOLIC CRISIS", Vector2(802.0, 558.0), 256.0, 10.6],
]
const OUT_FLICKER_FILE: Array[float] = [0.6, 0.3, 0.3, 0.2, 0.0]
const T_FILE_FLICKER := 259.16
## 背后虚化的方块、字标。方块是一摞带切角的片，往右上和左下两组
const TILE_SIZE := Vector2(104.0, 50.0)
const TILE_CUT := 18.0
const TILE_COLUMNS_RIGHT: Array[float] = [1300.0, 1540.0, 1786.0]
const TILE_ROWS_RIGHT: Array[float] = [200.0, 320.0]
const TILE_COLUMNS_LEFT: Array[float] = [0.0, 242.0, 486.0]
const TILE_ROWS_LEFT: Array[float] = [755.0, 875.0]
const PIN_CENTER := Vector2(1566.0, 60.0)
const PIN_RADIUS := 28.0
const PIN_POINTS := 24
const GHOST_TEXT := "RHINE LAB"
const GHOST_POSITION := Vector2(1400.0, 882.0)
const GHOST_OPACITY := 0.09
const BACK_BLUR := 4.0
const BACK_FIT_MARGIN := 700.0
const GHOST_OFFSET_KEYS := [[249.52, 500.0], [249.6, 400.0], [250.0, 280.0], [250.4, 160.0], [250.8, 70.0], [252.0, 40.0], [257.5, 10.0], [259.36, 0.0]]
const TILE_OFFSET_KEYS := [[249.52, 150.0], [250.0, 80.0], [250.6, 30.0], [252.0, 8.0], [259.36, -6.0]]
const BACK_FADE := Vector2(249.52, 0.28)

# ---- 实拍（259.36–269.36），图都从 y=140 开始铺 ----
const BAND_POSITION := Vector2(0.0, 140.0)
const BAND_SIZE := Vector2(1920.0, 800.0)
const T_TUBES := 259.36
const T_BOTTLES := 265.44
## 药瓶序列到这里，后面定格加故障
const T_BOTTLES_END := 269.04
const T_MICRO := 269.36
const TUBE_TEXT := "HAYDN PHARMACEUTICALS"
const TUBE_TEXT_POSITION := Vector2(158.0, 572.0)
const TUBE_TEXT_FADE := Vector2(259.92, 0.44)
const NOTE_TEXT := "INVESTED BY RHINE LAB, LLC."
const NOTE_POSITION := Vector2(114.0, 521.0)
const NOTE_DASH := Rect2(114.0, 478.0, 40.0, 9.0)
const NOTE_START := 265.5
const NOTE_CHARS_PER_SEC := 30.0

# ---- 显微镜（269.36–274.60）----
const MICRO_LEAD_PATH: Array[Vector2] = [Vector2(0.0, 371.0), Vector2(572.0, 702.0)]
const MICRO_LEAD_WIDTH := 2.4
const MICRO_LEAD_KEYS := [[270.28, 0.0], [270.4, 0.46], [270.52, 0.66], [270.8, 0.93], [271.12, 1.0]]
const MICRO_TIP := Rect2(567.0, 698.0, 7.0, 7.0)
const MICRO_DOT := Rect2(230.0, 557.0, 6.0, 6.0)
const T_MICRO_DOT := 270.2
const MICRO_LAB := "LAB–1"
const MICRO_LAB_POSITION := Vector2(394.0, 578.0)
const T_MICRO_LAB := 271.8
const MICRO_NOTE := "ORIGINIUM IMPLEMENTATION INTO LIVING CREATURES"
const MICRO_NOTE_POSITION := Vector2(1022.0, 572.0)
const T_MICRO_NOTE := 269.8
const MICRO_NOTE_CPS := 60.0
const MICRO_RULE_POSITION := Vector2(1020.0, 564.0)
const MICRO_RULE_LENGTH := 360.0
const MICRO_RULE_SPAN := Vector2(272.0, 1.4)
const SCALE_BOX := Rect2(618.0, 818.0, 642.0, 38.0)
const T_SCALE_BOX := 269.56
const SCALE_TEXTS := [
	["LAB_01", Vector2(646.0, 831.0)], ["Mag=     400X", Vector2(646.0, 848.0)],
	["EHT=  1.00kV", Vector2(794.0, 831.0)], ["WD=  5.00mm", Vector2(794.0, 848.0)],
	["Signal A=  SE2", Vector2(948.0, 831.0)], ["FIB Imaging=  SEM", Vector2(948.0, 848.0)],
	["40 μm", Vector2(1148.0, 831.0)],
]
const SCALE_RULE := Rect2(1112.0, 840.0, 112.0, 1.5)

# ---- 拼贴（274.60–291.48）：三张板，各自一段平移；板从 y=162 开始 ----
const BOARD_Y := 162.0
const BOARD_SIZES := {&"a": Vector2(2084.0, 770.0), &"b": Vector2(2035.0, 770.0), &"c": Vector2(2030.0, 770.0)}
const SPAN_A := Vector2(274.60, 278.72)
const SPAN_B := Vector2(281.92, 285.12)
const SPAN_C := Vector2(288.88, 291.48)
const PAN_A := [[274.6, 2.0], [274.64, 0.0], [274.72, -6.0], [275.0, -14.0], [275.4, -30.0], [275.8, -44.0], [276.0, -52.0], [276.8, -80.0], [277.6, -110.0], [278.4, -138.0], [278.72, -148.0]]
const PAN_B := [[281.92, 18.0], [282.04, 13.0], [282.24, 0.0], [282.4, -9.0], [282.8, -25.0], [283.2, -41.0], [284.0, -77.0], [284.8, -111.0], [285.12, -115.0]]
const PAN_C := [[288.88, 2.0], [288.92, 0.0], [289.2, -12.0], [289.6, -32.0], [290.0, -52.0], [290.4, -72.0], [290.8, -92.0], [291.2, -110.0], [291.48, -124.0]]
## 海报在 C 段闪着换图：[时刻, 是否换成多边形那张]
const POSTER_FLIPS := [[289.24, true], [289.28, false], [289.36, true], [289.52, false], [289.68, true], [289.76, false], [289.84, true]]
## A 段的字（276.0s 的屏幕位置，跟着板一起走，所以写成相对板的坐标：板在 276.0s 是 -52）
const A_ANCHOR := Vector2(52.0, 0.0)
const DIABOLIC := "DIαBOLIC"
const CRISIS := "CRISIS"
const DIABOLIC_POSITION := Vector2(174.0, 750.0)
const CRISIS_POSITION := Vector2(174.0, 870.0)
const A_TEXT_FLICKER: Array[float] = [0.15, 0.15, 0.5, 0.5, 0.8, 0.8, 1.0]
const T_A_TEXT := 274.76
const T_A_NOISE := 275.4
const NOISE_A := [Rect2(180.0, 715.0, 1100.0, 45.0), Rect2(180.0, 830.0, 1100.0, 45.0)]
const NO_TEXT := "NO."
const NUMBER_TEXT := "C–023"
const NO_POSITION_A := Vector2(920.0, 335.0)
const NUMBER_POSITION_A := Vector2(918.0, 387.0)
const NO_FLICKER: Array[float] = [0.3, 0.3, 0.3, 0.4, 0.4, 0.4, 0.4, 0.6, 0.6, 1.0]
const T_NO_A := 274.92
const TAG_RECT_A := Rect2(916.0, 483.0, 279.0, 64.0)
const TAG_BAR_WIDTH := 15.0
const TAG_LINE := "CONFIDENTIAL"
const TAG_SUB := "INTERNAL ARCHIVE"
const TAG_LINE_OFFSET := Vector2(28.0, 31.0)
const TAG_SUB_OFFSET := Vector2(29.0, 56.0)
const T_TAG_A := 276.44
## A 段穿过字的那根灰斜线（276.0s 的屏幕位置）
const A_DIAGONAL: Array[Vector2] = [Vector2(148.0, 932.0), Vector2(883.0, 518.0)]
const A_DIAGONAL_WIDTH := 3.0
const T_A_DIAGONAL := 275.2
## C 段的字
const NO_POSITION_C := Vector2(1257.0, 368.0)
const NUMBER_POSITION_C := Vector2(1255.0, 420.0)
const C_TEXT_REST_TIME := 290.5
const C_TEXT_SPEED := -58.0
const T_NO_C := 289.2
const HIGHLY := "HIGHLY"
const CONFIDENTIAL := "CONFIDENTIAL"
const CONFIDENTIAL_POSITION := Vector2(910.0, 632.0)
const HIGHLY_POSITION := Vector2(910.0, 570.0)
const NOISE_C := Rect2(908.0, 552.0, 610.0, 93.0)
const NOISE_C_INK := Color(0.1, 0.1, 0.1, 0.7)
const T_HEAD_C := 289.52
const HEAD_C_FLICKER: Array[float] = [0.2, 0.4, 0.4, 0.7, 0.4, 0.8, 0.8, 0.5, 1.0, 1.0]
## 墨水
const SPAN_INK_A := Vector2(278.72, 281.92)
const SPAN_INK_B := Vector2(285.12, 288.88)
## 噪点隔几格换一次
const NOISE_EVERY_FRAMES := 2

# ---- 双环段的平面元件（293.6–300.2）----
const LETTERBOX_TOP := 145.0
const LETTERBOX_BOTTOM := 933.0
const SPAN_LETTERBOX := Vector2(291.48, 300.44)
const T_OVERLAY_OFF := 300.18
const CHIP_RECT := Rect2(1483.0, 292.0, 322.0, 38.0)
const CHIP_OUTLINE := 3.0
const T_CHIP := 293.56
const CHIP_TEXT := "RHINE LAB.LLC."
const CHIP_TEXT_POSITION := Vector2(1493.0, 323.0)
const CHIP_TYPE := Vector2(293.72, 2.1)
const BAR_RECT := Rect2(1112.0, 385.0, 703.0, 64.0)
const BAR_TEXT := "TRANSFERRED THE SUBJECT"
const BAR_TEXT_POSITION := Vector2(1336.0, 430.0)
## 黑条从右往左长，长到哪字露到哪：左边缘的 x
const BAR_LEFT_KEYS := [[293.56, 1815.0], [293.6, 1728.0], [294.0, 1332.0], [294.2, 1242.0], [294.4, 1218.0], [294.96, 1110.0]]
const SUBJECT_CIRCLE_CENTER := Vector2(1707.0, 416.0)
const SUBJECT_CIRCLE_RADII := Vector2(92.0, 42.0)
const SUBJECT_CIRCLE_TILT := -0.08
const SUBJECT_CIRCLE_TURNS := 1.15
const SUBJECT_CIRCLE_POINTS := 64
const SUBJECT_CIRCLE_WIDTH := 4.2
const SUBJECT_CIRCLE_SPAN := Vector2(294.2, 0.3)
const STRIPES: Array[float] = [478.0, 502.0, 524.0, 545.0]
const STRIPE_X := 1481.0
const STRIPE_LENGTH := 334.0
const STRIPE_THICKNESS := 9.0
const STRIPE_SPAN := Vector2(294.52, 0.4)

# ---- 警告（300.44–307.0）----
const T_WARN_ON := 300.72
const T_WARN_OFF := 307.04
const WARN_Y := 464.0
const WARN_TEXT := "WARNING"
const WARN_WIDTH_KEYS := [[300.76, 870.0], [300.84, 600.0], [300.92, 516.0], [301.0, 470.0], [301.2, 449.0]]
const WARN_X_KEYS := [[300.76, 435.0], [300.84, 750.0], [300.92, 858.0], [301.0, 920.0], [301.2, 959.5]]
const WARN_REVEAL_KEYS := [[300.72, 2.0 / 7.0], [300.84, 3.0 / 7.0], [301.0, 4.0 / 7.0], [301.2, 5.0 / 7.0], [301.4, 6.0 / 7.0], [301.6, 1.0]]
## 三角慢慢闪：[时刻, 不透明度]（硬切）
const WARN_ICON_TABLE := [[301.4, 0.5], [301.6, 0.12], [301.8, 1.0], [302.7, 0.5], [302.9, 0.2], [303.1, 1.0], [303.5, 0.3], [304.0, 0.12], [304.3, 1.0], [305.1, 0.3], [305.5, 1.0], [306.0, 0.3], [306.3, 1.0]]
const LOG_X := 736.0
const LOG_LINES := [
	["ILLICIT ACCESS DETECTED", 523.0, 301.5, 14.0, 303.2],
	["PERMISSION DENIED", 547.0, 303.4, 14.0, 304.4],
	["EXITING THE DATABASE PORTAL", 599.0, 304.85, 16.0, 306.4],
]
const LOG_BOX_X := 1173.0
const LOG_BOX_SIZE := 10.0
const LOG_BOX_OUTLINE := 1.5
const LOG_LAST_BOX_FILL := Color(0.75, 0.75, 0.75, 1.0)
const LOG_LAST_BLINKS: Array[float] = [306.4, 306.6, 306.8]
## 屏幕收成一条线（306.96–307.24）：[时刻, 横带比例]、[时刻, x, y, 宽, 高, 不透明度]
const BAND_KEYS := [[306.96, 0.6], [307.0, 0.22], [307.04, 0.0]]
const BAR_FRAMES := [
	[307.04, 0.0, 492.0, 1920.0, 96.0, 1.0],
	[307.08, 90.0, 532.0, 1770.0, 16.0, 1.0],
	[307.12, 360.0, 537.0, 1230.0, 6.0, 1.0],
	[307.16, 500.0, 538.0, 920.0, 4.0, 0.7],
	[307.2, 660.0, 539.0, 600.0, 2.0, 0.4],
	[307.24, 660.0, 539.0, 0.0, 2.0, 0.0],
]

# ---- 故障：[时刻, 属性]，一格。_fx 盖全屏，_rings_fx 只盖 3D（字不受影响）----
const FX_FRAMES := [
	[239.64, {"blocks": 0.34, "lift": 0.06, "slice_seed": 1.0}],
	[239.68, {"blocks": 0.28, "lift": 0.04, "slice_seed": 2.0}],
	[239.72, {"blocks": 0.2, "lift": 0.02, "slice_seed": 3.0}],
	[239.76, {"blocks": 0.12, "slice_seed": 4.0}],
	[239.8, {"blocks": 0.08, "slice_seed": 5.0}],
	[239.84, {"blocks": 0.05, "slice_seed": 6.0}],
	[269.04, {"smear": Vector2(60.0, 0.0), "slice_px": 10.0, "gain": 0.97, "slice_seed": 7.0}],
	[269.08, {"gain": 0.93, "smear": Vector2(200.0, 0.0), "slice_px": 16.0, "slice_seed": 8.0}],
	[269.12, {"gain": 0.93, "smear": Vector2(260.0, 0.0), "slice_px": 14.0, "slice_seed": 9.0}],
	[269.16, {"gain": 0.93, "smear": Vector2(300.0, 0.0), "slice_px": 60.0, "slice_seed": 10.0}],
	[269.2, {"gain": 0.93, "smear": Vector2(240.0, 0.0), "slice_px": 30.0, "slice_seed": 11.0}],
	[269.24, {"gain": 0.93, "smear": Vector2(220.0, 20.0), "slice_px": 30.0, "slice_seed": 12.0}],
	[269.28, {"smear": Vector2(60.0, 0.0), "slice_px": 16.0, "slice_seed": 13.0}],
	[269.32, {"smear": Vector2(40.0, 0.0), "slice_px": 8.0, "slice_seed": 14.0}],
	[274.6, {"slice_px": 40.0, "rgb_px": 4.0, "slice_seed": 15.0}],
	[274.64, {"slice_px": 30.0, "slice_seed": 16.0}],
	[274.68, {"slice_px": 16.0, "slice_seed": 17.0}],
	[275.4, {"slice_px": 20.0, "slice_seed": 18.0}],
	[275.44, {"slice_px": 12.0, "slice_seed": 19.0}],
	[281.84, {"slice_px": 80.0, "smear": Vector2(80.0, 0.0), "slice_seed": 20.0}],
	[281.88, {"slice_px": 120.0, "smear": Vector2(200.0, 0.0), "slice_seed": 21.0}],
	[281.92, {"slice_px": 30.0, "gain": 0.75, "rgb_px": 3.0, "slice_seed": 22.0}],
	[281.96, {"slice_px": 14.0, "rgb_px": 3.0, "slice_seed": 23.0}],
	[282.0, {"rgb_px": 2.0}],
	[289.32, {"slice_px": 8.0, "slice_seed": 25.0}],
	[289.52, {"slice_px": 14.0, "slice_seed": 26.0}],
	[289.76, {"slice_px": 14.0, "rgb_px": 3.0, "slice_seed": 27.0}],
	[291.24, {"slice_px": 40.0, "slice_seed": 28.0}],
	[291.28, {"slice_px": 60.0, "gain": 1.1, "slice_seed": 29.0}],
	[291.32, {"slice_px": 80.0, "smear": Vector2(0.0, 80.0), "slice_seed": 30.0}],
	[291.36, {"smear": Vector2(0.0, 300.0), "gain": 1.4, "slice_seed": 31.0}],
	[291.4, {"smear": Vector2(40.0, 260.0), "gain": 1.6, "slice_px": 40.0, "slice_seed": 32.0}],
	[291.44, {"smear": Vector2(200.0, 160.0), "gain": 1.5, "slice_px": 40.0, "slice_seed": 33.0}],
	[291.48, {"warp": 20.0, "gain": 2.2, "slice_seed": 1.0}],
	[291.52, {"smear": Vector2(0.0, 120.0), "warp": 80.0, "slice_seed": 2.0}],
	[291.56, {"smear": Vector2(0.0, 160.0), "warp": 200.0, "gain": 2.0, "slice_seed": 2.2}],
	[291.6, {"warp": 220.0, "gain": 2.0, "slice_seed": 2.4}],
	[291.64, {"smear": Vector2(40.0, 80.0), "warp": 240.0, "gain": 2.0, "slice_seed": 2.6}],
	[291.68, {"warp": 160.0, "gain": 2.0, "slice_seed": 2.8}],
	[291.72, {"warp": 80.0, "gain": 1.8, "slice_seed": 3.0}],
	[291.76, {"warp": 30.0, "gain": 1.5, "slice_seed": 3.2}],
	[291.8, {"smear": Vector2(0.0, 60.0), "warp": 20.0, "slice_seed": 3.4}],
	[291.84, {"warp": 5.0, "slice_seed": 3.6}],
	[291.88, {"smear": Vector2(0.0, 60.0), "slice_seed": 3.8}],
]
const RINGS_FX_FRAMES := [
	[294.6, {"slice_px": 300.0, "smear": Vector2(60.0, 0.0), "slice_seed": 40.0}],
	[294.64, {"slice_px": 30.0, "slice_seed": 41.0}],
	[294.96, {"rgb_px": 16.0, "smear": Vector2(30.0, 0.0)}],
	[295.08, {"rgb_px": 16.0, "smear": Vector2(30.0, 0.0)}],
	[296.44, {"rgb_px": 16.0, "smear": Vector2(30.0, 0.0)}],
	[297.28, {"slice_px": 200.0, "blocks": 0.18, "slice_seed": 42.0}],
	[300.16, {"smear": Vector2(30.0, 0.0)}],
	[300.2, {"smear": Vector2(500.0, 0.0)}],
	[300.24, {"smear": Vector2(800.0, 0.0), "gain": 0.6}],
	[300.28, {"smear": Vector2(900.0, 0.0), "gain": 0.3}],
	[300.32, {"smear": Vector2(900.0, 0.0), "gain": 0.2}],
	[300.36, {"smear": Vector2(900.0, 0.0), "gain": 0.3}],
	[300.4, {"smear": Vector2(900.0, 0.0), "gain": 0.5}],
]
## 反相闪：[时刻, 是否长的（8 格，否则 3 格）]
const FLASHES := [[240.4, true], [242.2, false], [244.4, true], [247.04, false]]
const FLASH_LONG := [
	{"invert": 1.0},
	{"lift": 0.2},
	{"invert": 1.0, "gain": 0.7},
	{"lift": 0.12},
	{"invert": 1.0},
	{"flatten": 1.0, "lift": 0.5},
	{"invert": 1.0},
]
const FLASH_SHORT := [
	{"invert": 1.0},
	{"lift": 0.2},
	{"invert": 1.0, "gain": 0.7},
]
const FX_REST := {"invert": 0.0, "gain": 1.0, "lift": 0.0, "flatten": 0.0, "slice_px": 0.0, "slice_seed": 0.0, "rgb_px": 0.0, "smear": Vector2.ZERO, "warp": 0.0, "blocks": 0.0}

var _backdrop: VtGradientBackdrop
var _brand_lines: Array[VtWordmark] = []
var _footer: VtFooterMark
var _ring_group: VtDefocusGroup
var _ring_root: Node2D
var _outer: VtRingArc
var _top_dot: VtRingArc
var _inner: Array[VtRingArc] = []
var _orange: Array[VtRingArc] = []
var _inner_center: float = 190.0
var _inner_half: float = 50.0
var _select: VtFlatText
var _lab: VtFlatText
var _process_group: VtDefocusGroup
var _process_text: VtFlatText
var _process_bar_fill: VtPrintBox
var _file_root: Control
var _back_group: VtDefocusGroup
var _tiles_right: Node2D
var _ghost: VtFlatText
var _lead: VtLeadLine
var _lead_dot: ColorRect
var _box: VtFileBox
var _file_texts: Array[VtFlatText] = []
var _tubes: VtImageSequence
var _tube_text: VtFlatText
var _bottles: VtImageSequence
var _note_root: Control
var _note_text: VtFlatText
var _micro: VtImageSequence
var _micro_root: Control
var _micro_lead: VtStrokeMark
var _board_a: VtImageSlot
var _board_b: VtImageSlot
var _board_c: VtImageSlot
var _board_c_poly: VtImageSlot
var _a_root: Control
var _c_root: Control
var _noise: Array[VtNoiseBar] = []
var _ink_a: VtImageSequence
var _ink_b: VtImageSequence
var _letterbox: Control
var _rings_fx: VtScreenGlitch
var _overlay_root: Control
var _bar_clip: Control
var _warn_root: Control
var _warn: VtWarningBox
var _log_texts: Array[VtFlatText] = []
var _captions: Control
var _fx: VtScreenGlitch
var _crt: ColorRect
var _board_a_x: float = 0.0
var _board_b_x: float = 0.0
var _board_c_x: float = 0.0
var _bar_left: float = 1815.0


func seek(time: float) -> void:
	super(time)
	var frame := int((time + VtChoreography.TIME_EPSILON) / FRAME)
	_tubes.frame = _sequence_frame(time, T_TUBES, T_BOTTLES)
	_bottles.frame = _sequence_frame(time, T_BOTTLES, T_BOTTLES_END)
	_micro.frame = _sequence_frame(time, T_MICRO, SPAN_A.x)
	_ink_a.frame = _sequence_frame(time, SPAN_INK_A.x, SPAN_INK_A.y)
	_ink_b.frame = _sequence_frame(time, SPAN_INK_B.x, SPAN_INK_B.y)
	for i in _noise.size():
		_noise[i].seed_value = float(frame / NOISE_EVERY_FRAMES) + i * 0.37
	_board_a.position.x = _board_a_x
	_board_b.position.x = _board_b_x
	_board_c.position.x = _board_c_x
	_board_c_poly.position.x = _board_c_x
	_a_root.position.x = _board_a_x + A_ANCHOR.x
	_c_root.position.x = (time - C_TEXT_REST_TIME) * C_TEXT_SPEED
	_inner[0].head_angle = _inner_center + _inner_half
	_inner[0].tail_angle = _inner_center - _inner_half
	_inner[1].head_angle = _inner_center + 180.0 + _inner_half
	_inner[1].tail_angle = _inner_center + 180.0 - _inner_half
	var angle := ORANGE_ANGLE_AT.y + (time - ORANGE_ANGLE_AT.x) * ORANGE_DEG_PER_SEC
	for i in _orange.size():
		_orange[i].head_angle = angle + i * 180.0
		_orange[i].tail_angle = _orange[i].head_angle
	_bar_clip.position.x = _bar_left
	_bar_clip.size.x = BAR_RECT.end.x - _bar_left
	for child in _bar_clip.get_children():
		(child as Control).position.x = -_bar_left + (BAR_RECT.position.x if child is ColorRect else BAR_TEXT_POSITION.x)


## 这段序列的第几帧。段外停在两头，槽本身也藏着
func _sequence_frame(time: float, from_time: float, to_time: float) -> int:
	var last := int(round((to_time - from_time) / FRAME)) - 1
	return clampi(int((time - from_time + VtChoreography.TIME_EPSILON) / FRAME), 0, last)


# ---- 摆元件 ----


func _compose() -> void:
	_compose_backdrop()
	_compose_ring()
	_compose_process()
	_compose_file()
	_compose_photos()
	_compose_micro()
	_compose_collage()
	_compose_ink()
	_compose_rings_overlay()
	_compose_warning()
	_compose_brand()
	_compose_captions()
	_fx = VtScreenGlitch.add_to(self)
	_crt = _rect(self, Rect2(0.0, 0.0, 0.0, 0.0), VtTokens.COLOR_DARK_INK)
	_crt.visible = false


func _compose_backdrop() -> void:
	_backdrop = VtGradientBackdrop.new()
	_backdrop.size = VtTokens.STAGE_SIZE
	var edge := VtTokens.COLOR_DARK_BG_EDGE
	var mid := VtTokens.COLOR_DARK_BG_CENTER
	var rows: Array[PackedColorArray] = []
	rows.append(PackedColorArray([edge, edge, edge]))
	rows.append(PackedColorArray([edge, mid, edge]))
	rows.append(PackedColorArray([edge, edge, edge]))
	_backdrop.grid = rows
	add_child(_backdrop)


func _compose_ring() -> void:
	_ring_group = VtDefocusGroup.new()
	_ring_group.fit_margin = RING_FIT_MARGIN
	_ring_group.clear_margin = RING_FIT_MARGIN
	add_child(_ring_group)
	_ring_root = Node2D.new()
	_ring_root.position = RING_CENTER
	_ring_group.add_child(_ring_root)
	_outer = _arc(VtTokens.COLOR_DARK_INK)
	_top_dot = _arc(VtTokens.COLOR_DARK_INK)
	_top_dot.radius = TOP_DOT.x
	_top_dot.head_angle = -90.0
	_top_dot.tail_angle = -90.0
	_top_dot.head_radius = TOP_DOT.y
	for i in 2:
		var arc := _arc(VtTokens.COLOR_DARK_INK)
		arc.radius = INNER_RADIUS
		arc.thickness = VtTokens.LINE_WIDTH_LEAD
		_inner.append(arc)
		var dot := _arc(VtTokens.COLOR_DARK_ORANGE)
		dot.radius = ORANGE_RADIUS
		dot.head_radius = ORANGE_DOT
		_orange.append(dot)
	_select = _text(_ring_group, SELECT_TEXT, VtTokens.STYLE_DARK_LABEL, SELECT_POSITION)
	_lab = _text(_ring_group, LAB_TEXT, VtTokens.STYLE_DARK_LABEL, LAB_POSITION)


func _arc(ink: Color) -> VtRingArc:
	var arc := VtRingArc.new()
	arc.color = ink
	_ring_root.add_child(arc)
	return arc


func _compose_process() -> void:
	_process_group = VtDefocusGroup.new()
	_process_group.fit_margin = PROCESS_FIT_MARGIN
	_process_group.clear_margin = PROCESS_FIT_MARGIN
	add_child(_process_group)
	_process_text = _text(_process_group, PROCESS_TEXT, VtTokens.STYLE_DARK_STATUS, PROCESS_TEXT_POSITION, HORIZONTAL_ALIGNMENT_CENTER)
	# 进度条：一个描边框 + 一个按 open_x 展开的实心框。描边是从框往里画的，框外扩半个线宽，线才压在条的边上（Control 的位置会取整，线宽要是偶数）
	var half_line := Vector2.ONE * PvLayout.PROGRESS_BAR_OUTLINE * 0.5
	var bar_frame := VtPrintBox.new()
	bar_frame.position = PROCESS_BAR_POSITION - half_line
	bar_frame.box_size = PvLayout.PROGRESS_BAR_SIZE + half_line * 2.0
	bar_frame.fill = VtTokens.COLOR_DARK_INK
	bar_frame.outline_width = PvLayout.PROGRESS_BAR_OUTLINE
	_process_group.add_child(bar_frame)
	_process_bar_fill = VtPrintBox.new()
	_process_bar_fill.position = PROCESS_BAR_POSITION
	_process_bar_fill.box_size = PvLayout.PROGRESS_BAR_SIZE
	_process_bar_fill.fill = VtTokens.COLOR_DARK_INK
	_process_bar_fill.open_x = 0.0
	_process_group.add_child(_process_bar_fill)


func _compose_file() -> void:
	_file_root = Control.new()
	add_child(_file_root)
	var grid := VtGridField.new()
	grid.pitch = GRID_PITCH
	grid.line_width = GRID_WIDTH
	grid.line_color = VtTokens.COLOR_DARK_GRID_LINE
	grid.position = GRID_ORIGIN
	_file_root.add_child(grid)
	_back_group = VtDefocusGroup.new()
	_back_group.fit_margin = BACK_FIT_MARGIN
	_back_group.clear_margin = BACK_FIT_MARGIN
	_back_group.blur = BACK_BLUR
	_file_root.add_child(_back_group)
	_tiles_right = Node2D.new()
	_back_group.add_child(_tiles_right)
	_add_tiles(_tiles_right, TILE_COLUMNS_RIGHT, TILE_ROWS_RIGHT)
	_add_pin(_tiles_right)
	_add_tiles(_back_group, TILE_COLUMNS_LEFT, TILE_ROWS_LEFT)
	_ghost = _text(_back_group, GHOST_TEXT, VtTokens.STYLE_DARK_HEADLINE, GHOST_POSITION)
	_ghost.modulate.a = GHOST_OPACITY
	_lead = VtLeadLine.new()
	_lead.position = Vector2(0.0, LEAD_Y)
	_lead.length = LEAD_LENGTH
	_lead.color = VtTokens.COLOR_DARK_DIM
	_file_root.add_child(_lead)
	_lead_dot = _rect(_file_root, LEAD_DOT_RECT, VtTokens.COLOR_DARK_INK)
	_box = VtFileBox.new()
	_box.position = BOX_POSITION
	_file_root.add_child(_box)
	for line: Array in FILE_LINES:
		_file_texts.append(_text(_file_root, line[0], VtTokens.STYLE_DARK_FILE, line[1]))


func _add_tiles(parent: Node, columns: Array[float], rows: Array[float]) -> void:
	for x in columns:
		for y in rows:
			var tile := Polygon2D.new()
			var far := TILE_SIZE
			tile.polygon = PackedVector2Array([Vector2.ZERO, Vector2(far.x, 0.0), Vector2(far.x, far.y - TILE_CUT), Vector2(far.x - TILE_CUT, far.y), Vector2(0.0, far.y)])
			tile.position = Vector2(x, y)
			tile.color = VtTokens.COLOR_DARK_TILE
			parent.add_child(tile)


## 背后那枚定位标：一个圆，下面一个小尖
func _add_pin(parent: Node) -> void:
	var points := PackedVector2Array()
	for i in PIN_POINTS:
		points.append(Vector2.from_angle(TAU * i / PIN_POINTS) * PIN_RADIUS)
	var pin := Polygon2D.new()
	pin.polygon = points
	pin.position = PIN_CENTER
	pin.color = VtTokens.COLOR_DARK_TILE
	parent.add_child(pin)
	var tip := Polygon2D.new()
	tip.polygon = PackedVector2Array([Vector2(-10.0, PIN_RADIUS + 4.0), Vector2(10.0, PIN_RADIUS + 4.0), Vector2(0.0, PIN_RADIUS + 16.0)])
	tip.position = PIN_CENTER
	tip.color = VtTokens.COLOR_DARK_TILE
	parent.add_child(tip)


func _compose_photos() -> void:
	_tubes = _sequence("tubes")
	_tube_text = _text(self, TUBE_TEXT, VtTokens.STYLE_PHOTO_TITLE, TUBE_TEXT_POSITION)
	_bottles = _sequence("bottles")
	_note_root = Control.new()
	add_child(_note_root)
	_rect(_note_root, NOTE_DASH, VtTokens.COLOR_PHOTO_INK)
	_note_text = _text(_note_root, NOTE_TEXT, VtTokens.STYLE_PHOTO_NOTE, NOTE_POSITION)


func _compose_micro() -> void:
	_micro = _sequence("micro")
	_micro_root = Control.new()
	add_child(_micro_root)
	_micro_lead = VtStrokeMark.new()
	_micro_lead.path = PackedVector2Array(MICRO_LEAD_PATH)
	_micro_lead.width = MICRO_LEAD_WIDTH
	_micro_lead.color = VtTokens.COLOR_DARK_INK
	_micro_root.add_child(_micro_lead)
	_rect(_micro_root, MICRO_TIP, VtTokens.COLOR_DARK_INK).name = "Tip"
	_rect(_micro_root, MICRO_DOT, VtTokens.COLOR_DARK_INK).name = "Dot"
	_text(_micro_root, MICRO_LAB, VtTokens.STYLE_DARK_NO, MICRO_LAB_POSITION).name = "Lab"
	_text(_micro_root, MICRO_NOTE, VtTokens.STYLE_DARK_SERIF_NOTE, MICRO_NOTE_POSITION).name = "Note"
	var rule := VtLeadLine.new()
	rule.position = MICRO_RULE_POSITION
	rule.length = MICRO_RULE_LENGTH
	rule.color = VtTokens.COLOR_PHOTO_INK
	rule.name = "Rule"
	_micro_root.add_child(rule)
	var scale_root := Control.new()
	scale_root.name = "Scale"
	_micro_root.add_child(scale_root)
	_rect(scale_root, SCALE_BOX, Color.BLACK)
	for entry: Array in SCALE_TEXTS:
		_text(scale_root, entry[0], VtTokens.STYLE_DARK_SCALE, entry[1])
	_rect(scale_root, SCALE_RULE, VtTokens.COLOR_DARK_INK)


func _compose_collage() -> void:
	_board_a = _slot("board_a.jpg", Vector2(0.0, BOARD_Y), BOARD_SIZES[&"a"])
	_board_b = _slot("board_b.jpg", Vector2(0.0, BOARD_Y), BOARD_SIZES[&"b"])
	_board_c = _slot("board_c.jpg", Vector2(0.0, BOARD_Y), BOARD_SIZES[&"c"])
	_board_c_poly = _slot("board_c_poly.jpg", Vector2(0.0, BOARD_Y), BOARD_SIZES[&"c"])
	_a_root = Control.new()
	add_child(_a_root)
	_text(_a_root, NO_TEXT, VtTokens.STYLE_DARK_NO, NO_POSITION_A).name = "No"
	_text(_a_root, NUMBER_TEXT, VtTokens.STYLE_DARK_NUMBER, NUMBER_POSITION_A).name = "Number"
	var tag := Control.new()
	tag.name = "Tag"
	tag.position = TAG_RECT_A.position
	_a_root.add_child(tag)
	_rect(tag, Rect2(0.0, 0.0, TAG_BAR_WIDTH, TAG_RECT_A.size.y), VtTokens.COLOR_DARK_DIM)
	_outline(tag, Rect2(TAG_BAR_WIDTH, 0.0, TAG_RECT_A.size.x - TAG_BAR_WIDTH, TAG_RECT_A.size.y), VtTokens.COLOR_DARK_DIM, 1.0)
	_text(tag, TAG_LINE, VtTokens.STYLE_DARK_TAG, TAG_LINE_OFFSET)
	_text(tag, TAG_SUB, VtTokens.STYLE_DARK_TAG_SUB, TAG_SUB_OFFSET)
	# 噪点条盖住字的下半截，条是半透明的，底下隐约还看得到字
	_a_root.add_child(_named_text(DIABOLIC, VtTokens.STYLE_DARK_HEADLINE, DIABOLIC_POSITION, "WholeDiabolic"))
	_a_root.add_child(_named_text(CRISIS, VtTokens.STYLE_DARK_HEADLINE, CRISIS_POSITION, "WholeCrisis"))
	var diagonal := VtStrokeMark.new()
	diagonal.path = PackedVector2Array(A_DIAGONAL)
	diagonal.width = A_DIAGONAL_WIDTH
	diagonal.color = VtTokens.COLOR_DARK_DIM
	diagonal.name = "Diagonal"
	_a_root.add_child(diagonal)
	for rect: Rect2 in NOISE_A:
		var bar := _noise_bar(_a_root, rect, VtTokens.COLOR_NOISE_BAR)
		bar.name = "NoiseA%d" % _noise.size()

	_c_root = Control.new()
	add_child(_c_root)
	_text(_c_root, NO_TEXT, VtTokens.STYLE_DARK_NO, NO_POSITION_C).name = "No"
	_text(_c_root, NUMBER_TEXT, VtTokens.STYLE_DARK_NUMBER, NUMBER_POSITION_C).name = "Number"
	var head := Control.new()
	head.name = "Head"
	_c_root.add_child(head)
	head.add_child(_named_text(HIGHLY, VtTokens.STYLE_DARK_HEADLINE_MID, HIGHLY_POSITION, "Highly"))
	_noise_bar(head, NOISE_C, NOISE_C_INK)
	head.add_child(_named_text(CONFIDENTIAL, VtTokens.STYLE_DARK_HEADLINE_MID, CONFIDENTIAL_POSITION, "Confidential"))


func _named_text(words: String, style: StringName, at: Vector2, node_name: String) -> VtFlatText:
	var label := VtFlatText.new()
	label.text = words
	label.style = style
	label.position = at
	label.name = node_name
	return label


func _noise_bar(parent: Node, rect: Rect2, ink: Color) -> VtNoiseBar:
	var bar := VtNoiseBar.new()
	bar.position = rect.position
	bar.size = rect.size
	bar.ink = ink
	parent.add_child(bar)
	_noise.append(bar)
	return bar


func _compose_ink() -> void:
	_ink_a = _sequence("ink_a")
	_ink_b = _sequence("ink_b")


func _compose_rings_overlay() -> void:
	_rings_fx = VtScreenGlitch.add_to(self)
	_letterbox = Control.new()
	add_child(_letterbox)
	_rect(_letterbox, Rect2(0.0, 0.0, VtTokens.STAGE_SIZE.x, LETTERBOX_TOP), Color.BLACK)
	_rect(_letterbox, Rect2(0.0, LETTERBOX_BOTTOM, VtTokens.STAGE_SIZE.x, VtTokens.STAGE_SIZE.y - LETTERBOX_BOTTOM), Color.BLACK)
	_overlay_root = Control.new()
	add_child(_overlay_root)
	_bar_clip = Control.new()
	_bar_clip.clip_contents = true
	_bar_clip.position = BAR_RECT.position
	_bar_clip.size = BAR_RECT.size
	_overlay_root.add_child(_bar_clip)
	var bar_fill := ColorRect.new()
	bar_fill.color = Color.BLACK
	bar_fill.size = BAR_RECT.size
	_bar_clip.add_child(bar_fill)
	var bar_text := VtFlatText.new()
	bar_text.text = BAR_TEXT
	bar_text.style = VtTokens.STYLE_DARK_THIN_BAR
	bar_text.position = Vector2(BAR_TEXT_POSITION.x, BAR_TEXT_POSITION.y - BAR_RECT.position.y)
	# 裁剪框按控件的范围剔除：字的起点常在框外，给够宽才不会被整个剔掉
	bar_text.size = Vector2(BAR_RECT.size.x, 1.0)
	_bar_clip.add_child(bar_text)
	_outline(_overlay_root, CHIP_RECT, VtTokens.COLOR_DARK_INK, CHIP_OUTLINE).name = "Chip"
	_text(_overlay_root, CHIP_TEXT, VtTokens.STYLE_DARK_CHIP, CHIP_TEXT_POSITION).name = "ChipText"
	var circle := VtStrokeMark.new()
	var points := PackedVector2Array()
	for i in SUBJECT_CIRCLE_POINTS:
		var turn := TAU * SUBJECT_CIRCLE_TURNS * i / (SUBJECT_CIRCLE_POINTS - 1.0) - PI * 0.4
		var wobble := 1.0 + 0.04 * sin(turn * 2.3)
		var along := Vector2(cos(turn) * SUBJECT_CIRCLE_RADII.x, sin(turn) * SUBJECT_CIRCLE_RADII.y) * wobble
		points.append(along.rotated(SUBJECT_CIRCLE_TILT))
	circle.path = points
	circle.position = SUBJECT_CIRCLE_CENTER
	circle.width = SUBJECT_CIRCLE_WIDTH
	circle.color = VtTokens.COLOR_DARK_RED
	circle.name = "Circle"
	_overlay_root.add_child(circle)
	for y in STRIPES:
		var stripe := VtLeadLine.new()
		stripe.position = Vector2(STRIPE_X, y)
		stripe.length = STRIPE_LENGTH
		stripe.thickness = STRIPE_THICKNESS
		stripe.color = VtTokens.COLOR_DARK_INK
		stripe.name = "Stripe%d" % int(y)
		_overlay_root.add_child(stripe)


func _compose_warning() -> void:
	_warn_root = Control.new()
	add_child(_warn_root)
	_warn = VtWarningBox.new()
	_warn.text = WARN_TEXT
	_warn.position = Vector2(960.0, WARN_Y)
	_warn_root.add_child(_warn)
	for line: Array in LOG_LINES:
		var log_text := _text(_warn_root, line[0], VtTokens.STYLE_DARK_LOG, Vector2(LOG_X, line[1]))
		_log_texts.append(log_text)
		var box := _outline(_warn_root, Rect2(LOG_BOX_X, line[1] - LOG_BOX_SIZE, LOG_BOX_SIZE, LOG_BOX_SIZE), VtTokens.COLOR_DARK_INK, LOG_BOX_OUTLINE)
		box.name = "Box%d" % _log_texts.size()


func _compose_brand() -> void:
	var rows: Array[Dictionary] = [
		VtWordmark.line(PvLayout.WORDMARK_BASELINES[0], BRAND_TITLE, VtTokens.STYLE_DARK_WORDMARK_TITLE, "", &"", PvLayout.WORDMARK_TITLE_NUDGE),
		VtWordmark.line(PvLayout.WORDMARK_BASELINES[1], BRAND_LINE, VtTokens.STYLE_DARK_WORDMARK_LINE),
		VtWordmark.line(PvLayout.WORDMARK_BASELINES[2], BRAND_SUB, VtTokens.STYLE_DARK_WORDMARK_SUB, BRAND_SUB_MARK, VtTokens.STYLE_DARK_WORDMARK_SUB_BOLD),
	]
	for row in rows:
		var line := VtWordmark.new()
		var one: Array[Dictionary] = [row]
		line.lines = one
		line.position = PvLayout.WORDMARK_ORIGIN
		add_child(line)
		_brand_lines.append(line)
	_footer = VtFooterMark.new()
	_footer.prefix = FOOTER_PREFIX
	_footer.mark = FOOTER_MARK
	_footer.prefix_style = VtTokens.STYLE_DARK_FOOTER
	_footer.mark_style = VtTokens.STYLE_DARK_FOOTER_BOLD
	_footer.dash_color = VtTokens.COLOR_DARK_INK
	_footer.position = PvLayout.FOOTER_ANCHOR
	add_child(_footer)


func _compose_captions() -> void:
	_captions = Control.new()
	add_child(_captions)
	for entry: Array in CAPTIONS:
		var caption := VtFlatText.new()
		caption.text = entry[0]
		caption.style = entry[3]
		caption.align = HORIZONTAL_ALIGNMENT_CENTER
		caption.position = PvLayout.CAPTION_ANCHOR
		caption.visible = false
		_captions.add_child(caption)


func _text(parent: Node, words: String, style: StringName, at: Vector2, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> VtFlatText:
	var label := VtFlatText.new()
	label.text = words
	label.style = style
	label.position = at
	label.align = align
	parent.add_child(label)
	return label


func _rect(parent: Node, rect: Rect2, ink: Color) -> ColorRect:
	var block := ColorRect.new()
	block.position = rect.position
	block.size = rect.size
	block.color = ink
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(block)
	return block


## 描边框：VtCornerMarks 只有角，这里四条边
func _outline(parent: Node, rect: Rect2, ink: Color, width: float) -> Control:
	var frame_root := Control.new()
	frame_root.position = rect.position
	parent.add_child(frame_root)
	_rect(frame_root, Rect2(0.0, 0.0, rect.size.x, width), ink)
	_rect(frame_root, Rect2(0.0, rect.size.y - width, rect.size.x, width), ink)
	_rect(frame_root, Rect2(0.0, 0.0, width, rect.size.y), ink)
	_rect(frame_root, Rect2(rect.size.x - width, 0.0, width, rect.size.y), ink)
	return frame_root


func _slot(file_name: String, at: Vector2, size_px: Vector2) -> VtImageSlot:
	var slot := VtImageSlot.new()
	slot.position = at
	slot.image_size = size_px
	slot.pivot_ratio = Vector2.ZERO
	var path := asset_root.path_join(file_name)
	if FileAccess.file_exists(ProjectSettings.globalize_path(path)):
		slot.texture = VtImageSlot.load_texture(path)
	else:
		push_warning("暗色幕缺素材（占位框代替）：%s" % path)
	add_child(slot)
	return slot


func _sequence(folder: String) -> VtImageSequence:
	var slot := VtImageSequence.new()
	slot.position = BAND_POSITION
	slot.image_size = BAND_SIZE
	slot.pivot_ratio = Vector2.ZERO
	add_child(slot)
	slot.directory = asset_root.path_join(folder)
	return slot


# ---- 编排 ----


func _choreograph(motion: VtChoreography) -> void:
	_show_spans(motion, _backdrop, [[239.92, 259.36], [300.44, 306.96]])
	_choreograph_brand(motion)
	_choreograph_ring(motion)
	_choreograph_process(motion)
	_choreograph_file(motion)
	_choreograph_photos(motion)
	_choreograph_micro(motion)
	_choreograph_collage(motion)
	_choreograph_rings_overlay(motion)
	_choreograph_warning(motion)
	for i in CAPTIONS.size():
		var entry: Array = CAPTIONS[i]
		_show_spans(motion, _captions.get_child(i), [[entry[1], entry[2]]])
	_choreograph_fx(motion)


## 节点只在这几段里看得到
func _show_spans(motion: VtChoreography, node: CanvasItem, spans: Array) -> void:
	node.visible = false
	for span: Array in spans:
		motion.set_at(node, span[0], {"visible": true})
		motion.set_at(node, span[1], {"visible": false})


func _choreograph_brand(motion: VtChoreography) -> void:
	for line in _brand_lines:
		_show_spans(motion, line, BRAND_SPANS)
	_show_spans(motion, _footer, BRAND_SPANS)
	for slide: Array in BRAND_SLIDES:
		for i in _brand_lines.size():
			var start: float = slide[0] + i * float(slide[3])
			motion.ramp(_brand_lines[i], ^"position", start, slide[2], PvLayout.WORDMARK_ORIGIN + Vector2(slide[1] * (1.0 + i * 0.12), 0.0), PvLayout.WORDMARK_ORIGIN, VtChoreography.Ease.OUT_QUART)
			motion.fade(_brand_lines[i], start, FRAME, 0.0, 1.0)
	for typing: Array in FOOTER_TYPES:
		motion.ramp(_footer, ^"reveal", typing[0], typing[1], 0.0, 1.0)
	for line in _brand_lines:
		motion.flicker(line, T_OUT_FLICKER, OUT_FLICKER)
		motion.flicker(line, T_FILE_FLICKER, OUT_FLICKER_FILE)
	motion.flicker(_footer, T_OUT_FLICKER, OUT_FLICKER)
	motion.flicker(_footer, T_FILE_FLICKER, OUT_FLICKER_FILE)
	# 闪走之后下一段要亮回来
	for line in _brand_lines:
		motion.set_at(line, 249.52, {"modulate:a": 1.0})
		motion.set_at(line, 300.40, {"modulate:a": 0.0})
	motion.set_at(_footer, 249.52, {"modulate:a": 1.0})
	motion.set_at(_footer, 300.40, {"modulate:a": 1.0})


func _choreograph_ring(motion: VtChoreography) -> void:
	_show_spans(motion, _ring_group, [[T_RING_ON, T_RING_OFF]])
	motion.keys(_outer, ^"radius", OUTER_RADIUS_KEYS)
	motion.keys(_outer, ^"head_angle", OUTER_HEAD_KEYS)
	motion.keys(_outer, ^"tail_angle", OUTER_TAIL_KEYS)
	motion.keys(_outer, ^"thickness", OUTER_THICK_KEYS)
	motion.keys(_outer, ^"head_radius", OUTER_BALL_KEYS)
	motion.keys(_top_dot, ^"head_radius", TOP_DOT_KEYS)
	motion.keys(self, ^"_inner_center", INNER_CENTER_KEYS, VtChoreography.Ease.LINEAR)
	motion.keys(self, ^"_inner_half", INNER_HALF_SPAN_KEYS, VtChoreography.Ease.LINEAR)
	_show_spans(motion, _select, [[SELECT_SPAN.x, SELECT_SPAN.y]])
	motion.type_on(_select, SELECT_SPAN.x, SELECT_CHARS_PER_SEC)
	_show_spans(motion, _lab, [[LAB_START, T_RING_OFF]])
	motion.type_on(_lab, LAB_START, LAB_CHARS_PER_SEC)
	motion.keys(_ring_root, ^"scale", RING_OUT_SCALE_KEYS)
	motion.keys(_ring_group, ^"blur", RING_OUT_BLUR_KEYS)


func _choreograph_process(motion: VtChoreography) -> void:
	_show_spans(motion, _process_group, [[T_PROCESS_ON, T_PROCESS_OFF]])
	motion.keys(_process_bar_fill, ^"open_x", PROCESS_KEYS)
	motion.keys(_process_group, ^"blur", PROCESS_BLUR_KEYS)
	motion.flicker(_process_group, T_OUT_FLICKER, OUT_FLICKER)


func _choreograph_file(motion: VtChoreography) -> void:
	_show_spans(motion, _file_root, [[T_FILE_ON, T_FILE_OFF]])
	motion.fade(_back_group, BACK_FADE.x, BACK_FADE.y, 0.0, 1.0)
	motion.keys(_lead, ^"head", LEAD_KEYS)
	_show_spans(motion, _lead_dot, [[T_LEAD_DOT, T_FILE_OFF]])
	_show_spans(motion, _box, [[T_BOX_ON, T_FILE_OFF]])
	motion.keys(_box, ^"bar_height", BOX_BAR_KEYS)
	motion.keys(_box, ^"open", BOX_OPEN_KEYS)
	motion.keys(_ghost, ^"position:x", _offset_keys(GHOST_OFFSET_KEYS, GHOST_POSITION.x))
	motion.keys(_tiles_right, ^"position:x", TILE_OFFSET_KEYS)
	for i in FILE_LINES.size():
		var line: Array = FILE_LINES[i]
		_file_texts[i].reveal = 0.0
		motion.type_on(_file_texts[i], line[2], line[3])
	motion.flicker(_file_root, T_FILE_FLICKER, OUT_FLICKER_FILE)


func _offset_keys(keys_list: Array, base: float) -> Array:
	var out: Array = []
	for key: Array in keys_list:
		out.append([key[0], base + float(key[1])])
	return out


func _choreograph_photos(motion: VtChoreography) -> void:
	_show_spans(motion, _tubes, [[T_TUBES, T_BOTTLES]])
	_show_spans(motion, _tube_text, [[T_TUBES, T_BOTTLES]])
	motion.fade(_tube_text, TUBE_TEXT_FADE.x, TUBE_TEXT_FADE.y, 0.0, 1.0)
	_show_spans(motion, _bottles, [[T_BOTTLES, T_MICRO]])
	_show_spans(motion, _note_root, [[T_BOTTLES, T_MICRO]])
	_note_text.reveal = 0.0
	motion.type_on(_note_text, NOTE_START, NOTE_CHARS_PER_SEC)


func _choreograph_micro(motion: VtChoreography) -> void:
	_show_spans(motion, _micro, [[T_MICRO, SPAN_A.x]])
	_show_spans(motion, _micro_root, [[T_MICRO, SPAN_A.x]])
	_micro_lead.head = 0.0
	motion.keys(_micro_lead, ^"head", MICRO_LEAD_KEYS)
	_show_spans(motion, _micro_root.get_node("Tip"), [[MICRO_LEAD_KEYS[-1][0], SPAN_A.x]])
	_show_spans(motion, _micro_root.get_node("Dot"), [[T_MICRO_DOT, SPAN_A.x]])
	_show_spans(motion, _micro_root.get_node("Lab"), [[T_MICRO_LAB, SPAN_A.x]])
	motion.flicker(_micro_root.get_node("Lab"), T_MICRO_LAB, VtTokens.FLICKER_IN)
	var note := _micro_root.get_node("Note") as VtFlatText
	note.reveal = 0.0
	motion.type_on(note, T_MICRO_NOTE, MICRO_NOTE_CPS)
	var rule := _micro_root.get_node("Rule") as VtLeadLine
	rule.head = 0.0
	motion.grow_line(rule, MICRO_RULE_SPAN.x, MICRO_RULE_SPAN.y, VtChoreography.Ease.LINEAR)
	_show_spans(motion, _micro_root.get_node("Scale"), [[T_SCALE_BOX, SPAN_A.x]])


func _choreograph_collage(motion: VtChoreography) -> void:
	_show_spans(motion, _board_a, [[SPAN_A.x, SPAN_A.y]])
	_show_spans(motion, _board_b, [[SPAN_B.x, SPAN_B.y]])
	_show_spans(motion, _board_c, [[SPAN_C.x, SPAN_C.y]])
	_board_c_poly.visible = false
	for flip: Array in POSTER_FLIPS:
		motion.set_at(_board_c_poly, flip[0], {"visible": flip[1]})
	motion.set_at(_board_c_poly, SPAN_C.y, {"visible": false})
	motion.keys(self, ^"_board_a_x", PAN_A)
	motion.keys(self, ^"_board_b_x", PAN_B)
	motion.keys(self, ^"_board_c_x", PAN_C)
	_show_spans(motion, _ink_a, [[SPAN_INK_A.x, SPAN_INK_A.y]])
	_show_spans(motion, _ink_b, [[SPAN_INK_B.x, SPAN_INK_B.y]])

	_show_spans(motion, _a_root, [[T_A_TEXT, SPAN_A.y]])
	var no := _a_root.get_node("No")
	var number := _a_root.get_node("Number")
	no.modulate.a = 0.0
	number.modulate.a = 0.0
	motion.flicker(no, T_NO_A, NO_FLICKER)
	motion.flicker(number, T_NO_A, NO_FLICKER)
	_show_spans(motion, _a_root.get_node("Tag"), [[T_TAG_A, SPAN_A.y]])
	motion.flicker(_a_root.get_node("Tag"), T_TAG_A, VtTokens.FLICKER_IN)
	_show_spans(motion, _a_root.get_node("Diagonal"), [[T_A_DIAGONAL, SPAN_A.y]])
	for whole in ["WholeDiabolic", "WholeCrisis"]:
		motion.flicker(_a_root.get_node(whole), T_A_TEXT, A_TEXT_FLICKER)
	for child in _a_root.get_children():
		if child is VtNoiseBar:
			_show_spans(motion, child, [[T_A_NOISE, SPAN_A.y]])

	_show_spans(motion, _c_root, [[SPAN_C.x, SPAN_C.y]])
	var no_c := _c_root.get_node("No")
	var number_c := _c_root.get_node("Number")
	no_c.modulate.a = 0.0
	number_c.modulate.a = 0.0
	motion.flicker(no_c, T_NO_C, NO_FLICKER)
	motion.flicker(number_c, T_NO_C, NO_FLICKER)
	var head := _c_root.get_node("Head")
	head.modulate.a = 0.0
	motion.flicker(head, T_HEAD_C, HEAD_C_FLICKER)


func _choreograph_rings_overlay(motion: VtChoreography) -> void:
	_show_spans(motion, _letterbox, [[SPAN_LETTERBOX.x, SPAN_LETTERBOX.y]])
	_show_spans(motion, _overlay_root, [[T_CHIP, T_OVERLAY_OFF]])
	motion.keys(self, ^"_bar_left", BAR_LEFT_KEYS)
	var chip_text := _overlay_root.get_node("ChipText") as VtFlatText
	chip_text.reveal = 0.0
	motion.ramp(chip_text, VtChoreography.TEXT_REVEAL, CHIP_TYPE.x, CHIP_TYPE.y, 0.0, 1.0)
	var circle := _overlay_root.get_node("Circle") as VtStrokeMark
	circle.head = 0.0
	motion.ramp(circle, ^"head", SUBJECT_CIRCLE_SPAN.x, SUBJECT_CIRCLE_SPAN.y, 0.0, 1.0, VtChoreography.Ease.OUT_CUBIC)
	for y in STRIPES:
		var stripe := _overlay_root.get_node("Stripe%d" % int(y)) as VtLeadLine
		stripe.head = 0.0
		motion.grow_line(stripe, STRIPE_SPAN.x, STRIPE_SPAN.y)


func _choreograph_warning(motion: VtChoreography) -> void:
	_show_spans(motion, _warn_root, [[T_WARN_ON, T_WARN_OFF]])
	motion.keys(_warn, ^"box_width", WARN_WIDTH_KEYS)
	motion.keys(_warn, ^"position:x", WARN_X_KEYS)
	_warn.reveal = WARN_REVEAL_KEYS[0][1]
	for i in range(1, WARN_REVEAL_KEYS.size()):
		motion.set_at(_warn, WARN_REVEAL_KEYS[i][0], {"reveal": WARN_REVEAL_KEYS[i][1]})
	for entry: Array in WARN_ICON_TABLE:
		motion.set_at(_warn, entry[0], {"icon_opacity": entry[1]})
	for i in LOG_LINES.size():
		var line: Array = LOG_LINES[i]
		_log_texts[i].reveal = 0.0
		motion.type_on(_log_texts[i], line[2], line[3])
		_show_spans(motion, _warn_root.get_node("Box%d" % (i + 1)), [[line[4], T_WARN_OFF]])
	var last_fill := _rect(_warn_root, Rect2(LOG_BOX_X, float(LOG_LINES[2][1]) - LOG_BOX_SIZE, LOG_BOX_SIZE, LOG_BOX_SIZE), LOG_LAST_BOX_FILL)
	last_fill.visible = false
	for i in LOG_LAST_BLINKS.size():
		motion.set_at(last_fill, LOG_LAST_BLINKS[i], {"visible": i % 2 == 0})


func _choreograph_fx(motion: VtChoreography) -> void:
	for flash: Array in FLASHES:
		_flash(motion, flash[0], flash[1])
	_frames(motion, _fx, FX_FRAMES)
	_frames(motion, _rings_fx, RINGS_FX_FRAMES)
	for entry: Array in BAND_KEYS:
		motion.set_at(_fx, entry[0], {"band": entry[1]})
	motion.set_at(_fx, BAR_FRAMES[-1][0], {"band": 1.0})
	for entry: Array in BAR_FRAMES:
		motion.set_at(_crt, entry[0], {"visible": entry[3] > 0.0, "position": Vector2(entry[1], entry[2]), "size": Vector2(entry[3], entry[4]), "modulate:a": entry[5]})


func _flash(motion: VtChoreography, start: float, is_long: bool) -> void:
	var table: Array = FLASH_LONG if is_long else FLASH_SHORT
	for i in table.size():
		var frame_props: Dictionary = FX_REST.duplicate()
		frame_props.merge(table[i], true)
		motion.set_at(_fx, start + i * FRAME, frame_props)
	motion.set_at(_fx, start + table.size() * FRAME, FX_REST)


## 一串单格的故障：每格写全部属性（没写到的回默认），下一格没接上时这一格之后回默认
func _frames(motion: VtChoreography, target: VtScreenGlitch, table: Array) -> void:
	for i in table.size():
		var entry: Array = table[i]
		var start: float = entry[0]
		var frame_props: Dictionary = FX_REST.duplicate()
		frame_props.merge(entry[1], true)
		motion.set_at(target, start, frame_props)
		var joined := i + 1 < table.size() and absf(float(table[i + 1][0]) - start - FRAME) < VtChoreography.TIME_EPSILON
		if not joined:
			motion.set_at(target, start + FRAME, FX_REST)
