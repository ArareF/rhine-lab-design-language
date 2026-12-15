extends VtFlatLayer
## 53.48–88.4s 卡片下面的那层平面（docs/lab-notes/R3-index-founder.md）：科室索引的全部版面、创始人的底、剪影、竖轨、左栏、字标、页脚。
## 画在一张 2D 视口里，经 VtScreenPlate 铺到 3D 最后面，所以卡片能挡住它们。文案、位置、时间表都是这段原片量出来的，时间是原片的秒数。
## 字标、剪影等原片衍生素材只在本地（assets/local/index_founder/，tools/r3_assets.py 生成），读不到时图像槽画占位框。

const ASSETS := "res://assets/local/index_founder/"
const BRAND_TITLE := "RHINE LAB"
const BRAND_LINE := "SYNTHESIZE INFORMATION"
const BRAND_SUB := "ANALYSIS"
const BRAND_SUB_MARK := "OS"
const FOOTER_PREFIX := "POWERED BY"
const FOOTER_MARK := "RHINE LAB"

# ---- 总的时刻 ----
const T_INDEX_IN := 53.48
const T_FOUNDER_CUT := 66.64

# ---- 科室索引：整张版面绕这一点被镜头拉着走 ----
const INDEX_CENTER := Vector2(960.0, 558.0)
## 版面的缩放：砸进来（快）、然后匀速拉远。中心方块宽 / 336.5（62s 的宽）
const INDEX_SCALE_KEYS := [[53.48, 1.5], [53.56, 1.34], [53.64, 1.2], [53.72, 1.18], [53.8, 1.16], [53.96, 1.135], [54.12, 1.09], [54.28, 1.07], [54.6, 1.0535]]
const INDEX_SCALE_SETTLED := 1.0535
const INDEX_SCALE_END := 0.966
const T_INDEX_SETTLED := 54.6
## 版面的转角（度，屏幕上顺时针为正）：53.48 约 -70，指数收敛到 0
const INDEX_ROTATION_FROM_DEG := -72.0
const INDEX_ROTATION_SEC := 1.0
## 底色（62s 量的 8 列 5 行）
const INDEX_BACKDROP := [
	[Color("#E4DFDC"), Color("#E6E2DF"), Color("#E7E5E1"), Color("#E9E7E3"), Color("#E9E7E3"), Color("#E9E7E3"), Color("#E8E6E2"), Color("#E8E5E1")],
	[Color("#E3DEDB"), Color("#E5E3DF"), Color("#E8E6E2"), Color("#E9E7E3"), Color("#EBE9E5"), Color("#E9E7E3"), Color("#E8E6E2"), Color("#E7E5E1")],
	[Color("#E3DEDB"), Color("#E4E2DE"), Color("#E8E6E2"), Color("#E9E7E3"), Color("#EBE9E5"), Color("#E9E7E3"), Color("#E8E6E2"), Color("#E6E4E0")],
	[Color("#E2DDDA"), Color("#E3E0DC"), Color("#E6E4E0"), Color("#E7E5E1"), Color("#E8E6E2"), Color("#E8E6E2"), Color("#E7E5E1"), Color("#E6E3DF")],
	[Color("#E2DDD8"), Color("#E3DEDB"), Color("#E4E1DE"), Color("#E6E3DF"), Color("#E6E3DF"), Color("#E5E3DF"), Color("#E5E2DE"), Color("#E6E1DE")],
]
## 网格：有一条线穿过的点（相对中心），周期量的
const GRID_ORIGIN := Vector2(-47.0, 25.8)
const CROSSES: Array[Vector3] = [Vector3(-430.0, -330.0, 58.0), Vector3(-243.0, 382.0, 58.0), Vector3(827.0, 89.0, 100.0), Vector3(320.0, -420.0, 48.0)]
## 大 ∞：左环圆心在屏幕 (1735, -50)，整个标宽 772，白色半透
const GHOST_MARK_POSITION := Vector2(775.0, -608.0)
const GHOST_MARK_SIZE := Vector2(917.0, 458.0)
const GHOST_MARK_PIVOT := Vector2(0.273, 0.5)
const GHOST_MARK_TINT := Color(1.0, 1.0, 1.0, 0.45)
## 大 ∞ 下面拉开的字母
const GHOST_LETTERS := ["R", "H", "I", "N", "E"]
const GHOST_LETTER_X: Array[float] = [650.0, 728.0, 810.0, 873.0, 955.0]
const GHOST_LETTER_BASELINE := -347.0
const GHOST_LETTER_OPACITY := 0.85
## 虚的字标、页脚：比锐利的版本大一点，模糊，发灰
const FAR_WORDMARK_POSITION := Vector2(-933.0, -453.0)
const FAR_WORDMARK_SCALE := 1.05
const FAR_FOOTER_POSITION := Vector2(930.0, 422.0)
## 虚的字标、页脚会被镜头推出屏幕一部分：给足 size，不然节点原点一出屏幕就被整个裁掉
const FAR_WORDMARK_SIZE := Vector2(267.0, 110.0)
const FAR_FOOTER_SIZE := Vector2(330.0, 24.0)
const FAR_FOOTER_SCALE := 1.03
const FAR_BLUR_PX := 5.0
const FAR_OPACITY := 0.62
## 页脚是往左画的（Control 的 size 是 0），边距要盖住它
const FAR_FIT_MARGIN := 420.0
## X 形线：起点（相对中心）、转角（度）、长度、线宽
const DIAGONALS := [
	[Vector2(155.0, -173.0), -45.0], [Vector2(-154.0, -173.0), -135.0],
	[Vector2(-173.0, 155.0), 135.0], [Vector2(175.0, 155.0), 45.0],
]
const DIAGONAL_LENGTH := 640.0
const DIAGONAL_WIDTH := 2.0
const T_DIAGONAL := 55.3
const DIAGONAL_SEC := 1.15
## SEARCHING 标签
const CHIP_TEXT := "SEARCHING"
const CHIP_POSITION := Vector2(-175.0, -355.0)
const T_CHIP_IN := 53.72
const T_CHIP_TYPE := 53.92
const CHIP_GROW_SEC := 0.26
const CHIP_BODY_FROM := Vector2(14.0, 26.0)
const CHIP_TYPE_SEC := 0.3

## 中心方块
const CENTER_TILE_SIZE := Vector2(338.0, 338.0)
const CENTER_TILE_BORDER := 4.0
const CENTER_MARK_SIZE := Vector2(291.0, 184.0)
const CENTER_MARK_OFFSET := Vector2(0.0, 3.0)
const CENTER_PHOTO_TINT := Color(0.85, 0.85, 0.85)

## 方块（62s 量的，相对中心算）：kind 是底的种类；in 方块进场；from 进场时转多少度；scale 进场时放大多少；mark 字标贴图；mark_at 字标弹出；mark_size、mark_offset 字标 1 倍时的尺寸、偏移
const TILE_LIGHT := &"light"
const TILE_DARK := &"dark"
const TILE_BAND := &"band"
const TILE_ORANGE := &"orange"
const TILE_NONE := &"none"
const TILES := [
	{"kind": TILE_DARK, "center": Vector2(367, 715), "size": Vector2(190, 190), "rotation": -4.5, "in": 54.52, "from": -22.0, "scale": 2.2, "mark": "mark_eng.png", "mark_at": 59.36, "mark_size": Vector2(169, 100), "mark_offset": Vector2(0.5, 5.0), "under": Color("#3A403C")},
	{"kind": TILE_LIGHT, "center": Vector2(1405, 662), "size": Vector2(175, 175), "rotation": 0.0, "in": 54.56, "from": 0.0, "scale": 2.0, "mark": "mark_nrg.png", "mark_at": 59.84, "mark_size": Vector2(137, 66), "mark_offset": Vector2(1.5, 3.0), "inner": Vector2(80, 80)},
	{"kind": TILE_BAND, "center": Vector2(1351, 410), "size": Vector2(185, 190), "rotation": 3.5, "in": 54.68, "from": -25.0, "scale": 2.0, "mark": "mark_stru.png", "mark_at": 58.96, "mark_size": Vector2(162, 75), "mark_offset": Vector2(0.0, -0.5)},
	{"kind": TILE_LIGHT, "center": Vector2(501, 458), "size": Vector2(150, 145), "rotation": 0.0, "in": 54.72, "from": 0.0, "scale": 1.8, "mark": "mark_hri.png", "mark_at": 58.6, "mark_size": Vector2(121, 76), "mark_offset": Vector2(0.5, 4.0), "inner": Vector2(68, 68)},
	{"kind": TILE_LIGHT, "center": Vector2(252, 420), "size": Vector2(175, 173), "rotation": 0.0, "in": 54.84, "from": 0.0, "scale": 1.9, "mark": "mark_def.png", "mark_at": 57.6, "mark_size": Vector2(128, 74), "mark_offset": Vector2(0.0, 5.0), "inner": Vector2(82, 76)},
	{"kind": TILE_DARK, "center": Vector2(1640, 758), "size": Vector2(166, 166), "rotation": 0.0, "in": 54.88, "from": 6.0, "scale": 2.0, "mark": "mark_eco.png", "mark_at": 57.16, "mark_size": Vector2(134, 66), "mark_offset": Vector2(0.0, -1.0), "under": Color("#454B47")},
	{"kind": TILE_LIGHT, "center": Vector2(1737, 418), "size": Vector2(215, 133), "rotation": 0.0, "in": 54.96, "from": 0.0, "scale": 1.7, "mark": "mark_scien.png", "mark_at": 58.04, "mark_size": Vector2(185, 67), "mark_offset": Vector2(-4.5, 0.5)},
	{"kind": TILE_ORANGE, "center": Vector2(668, 530), "size": Vector2(58, 58), "rotation": 0.0, "in": 54.92, "from": 0.0, "scale": 1.5, "drift": Vector2(60, -45)},
	{"kind": TILE_NONE, "center": Vector2(595, 565), "size": Vector2(180, 97), "rotation": 0.0, "mark": "mark_bsn.png", "mark_at": 56.72, "mark_size": Vector2(180, 97), "mark_offset": Vector2.ZERO},
	{"kind": TILE_NONE, "center": Vector2(1547, 556), "size": Vector2(223, 97), "rotation": 0.0, "mark": "mark_orig.png", "mark_at": 56.28, "mark_size": Vector2(223, 97), "mark_offset": Vector2.ZERO},
]
## 方块的底：白方块外圈的晕、深色方块内块的不透明度、白底两条带的高度和亮度、橙方块的内块
const TILE_HALO_WIDTH := 10.0
const TILE_HALO_OPACITY := 0.45
const TILE_DARK_PHOTO := Color(1.5, 1.5, 1.5, 0.5)
const TILE_DARK_INNER := Color(1.0, 1.0, 1.0, 0.14)
const TILE_DARK_INNER_SIZE := Vector2(78.0, 78.0)
const TILE_BAND_HEIGHT := 46.0
const TILE_BAND_TINT := Color(0.9, 0.9, 0.9)
const TILE_ORANGE_INNER := Color("#F3E4D2")
const TILE_ORANGE_INNER_SIZE := Vector2(22.0, 22.0)
## 方块进场的时长（落定）、淡入、起始不透明度
const SETTLE_SEC := 1.25
const SETTLE_FADE_SEC := 0.24
const SETTLE_FROM_OPACITY := 0.3
## 字标弹出：从 2 倍缩回来
const MARK_POP_FROM := 2.0
const MARK_POP_SEC := 1.3
## 字标出来以后，深色方块的内块退掉
const DARK_INNER_FADE_SEC := 0.3

## 小方块：[进, 出, 中心 x, y, 边长, 深的(true)还是灰的(false)]，屏幕坐标（没有除版面缩放，差得很少）
const SPECKS := [
	[54.84, 56.4, 452, 880, 26, true],
	[55.36, 56.92, 1596, 58, 32, true],
	[56.0, 57.72, 1200, 1052, 56, false],
	[57.0, 58.6, 1418, 890, 28, true],
	[57.4, 59.0, 640, 290, 32, false],
	[59.2, 60.9, 42, 922, 32, false],
	[59.4, 61.0, 1240, 72, 40, true],
	[60.2, 61.4, 342, 888, 54, false],
	[61.0, 62.7, 1660, 918, 60, false],
	[61.6, 62.8, 1293, 123, 32, true],
	[61.8, 63.3, 568, 844, 68, false],
	[62.9, 63.5, 664, 684, 16, true],
	[63.8, 65.2, 1344, 232, 44, false],
	[64.0, 65.4, 772, 976, 54, false],
	[64.5, 65.3, 668, 680, 12, true],
	[65.6, 67.0, 510, 208, 24, true],
	[65.6, 67.0, 1218, 640, 18, true],
]
const SPECK_DARK := Color("#4C4E4C")
const SPECK_INNER := Color("#D8D7D3")
const SPECK_INNER_RATIO := 0.34

# ---- 创始人 ----
## 底色（67.3s 量的，剪影挡住的那两格用邻格）
const FOUNDER_BACKDROP := [
	[Color("#E1DCD8"), Color("#E4DFDC"), Color("#E8E5E1"), Color("#EBE9E5"), Color("#EBE9E5"), Color("#EBE9E5"), Color("#EEEDE7"), Color("#F1ECE5")],
	[Color("#DFDAD5"), Color("#E2DFDB"), Color("#E8E6E2"), Color("#ECEAE6"), Color("#EDEBE7"), Color("#EBE9E5"), Color("#EDEBE7"), Color("#F1ECE5")],
	[Color("#DDD8D3"), Color("#E1DEDB"), Color("#E7E5E1"), Color("#EBE9E5"), Color("#EBE9E5"), Color("#EBE9E4"), Color("#ECEAE6"), Color("#F0EDE5")],
	[Color("#DDD8D3"), Color("#E1DCD7"), Color("#E4E2DE"), Color("#E7E4E2"), Color("#E8E6E2"), Color("#E8E6E2"), Color("#E8E6E2"), Color("#F0ECE4")],
	[Color("#DCD7D2"), Color("#DFDAD5"), Color("#E2DDD8"), Color("#E4E2DE"), Color("#E3DED9"), Color("#E3DED9"), Color("#E7E4DF"), Color("#EFEBE3")],
]
## 退场时底色变灰（88.4 量的，约 0.94 倍）
const T_BACKDROP_DIM := 87.9
const BACKDROP_DIM_SEC := 0.5
const BACKDROP_DIM := Color(0.94, 0.94, 0.93)
## 剪影：贴图 1920×1320（下面多补了 240），(960, 540) 对准节点位置
const SILHOUETTE_SIZE := Vector2(1920.0, 1320.0)
const SILHOUETTE_PIVOT := Vector2(0.5, 540.0 / 1320.0)
## 扫进来：从左边 1300 px，指数收敛
const SILHOUETTE_SWEEP_FROM := -1500.0
const SILHOUETTE_SWEEP_SEC := 1.1
const SILHOUETTE_MOTION_KEYS := [[66.64, 240.0], [66.8, 130.0], [66.96, 60.0], [67.12, 24.0], [67.3, 8.0], [67.5, 0.0]]
const SILHOUETTE_SLICE_KEYS := [[66.64, 20.0], [66.88, 14.0], [66.96, 5.0], [67.0, 0.0]]
## 慢慢漂（镜头缓慢推近）：67.0 起，时长 32s 的指数收敛，时间常数约 4.6s
const T_DRIFT := 67.0
const DRIFT_SEC := 32.0
const SILHOUETTE_DRIFT_POSITION := [Vector2(957.9, 543.3), Vector2(968.5, 526.3)]
const SILHOUETTE_DRIFT_SCALE := [0.99, 1.048]
const SILHOUETTE_ROTATION_KEYS_DEG := [[69.0, 0.0], [70.0, 0.14], [72.0, 0.48], [74.0, 0.84], [76.0, 1.13], [78.0, 1.32], [80.0, 1.45], [84.0, 1.59], [87.5, 1.62]]
## 退场：越来越快地推近
const T_SILHOUETTE_OUT := 87.5
const SILHOUETTE_OUT_SEC := 0.8
const SILHOUETTE_OUT_SCALE := 1.47
const SILHOUETTE_OUT_POSITION := Vector2(1000.0, 430.0)
const SILHOUETTE_OUT_ROTATION_DEG := 5.5
## 最后 0.06s 冲到撑满全屏（88.36 全屏都是暗的），88.4 硬切没了
const SILHOUETTE_RUSH_SEC := 0.06
const SILHOUETTE_RUSH_SCALE := 3.4
const SILHOUETTE_RUSH_POSITION := Vector2(980.0, 260.0)
const SILHOUETTE_OUT_BLUR_KEYS := [[87.8, 0.0], [88.0, 3.0], [88.2, 16.0], [88.36, 34.0]]
const T_SILHOUETTE_GONE := 88.4
## 网点
const HALFTONE_PITCH := 12.0
const HALFTONE_STRENGTH := 0.035

## 竖轨和指示块：y 的来回（量的）
const INDICATOR_APPROACH_KEYS := [[66.64, 100.0], [67.04, 155.0], [67.44, 204.0], [67.9, 206.0]]
const INDICATOR_SWING_KEYS := [[67.9, 206.0], [72.0, 717.0], [78.8, 205.0], [85.8, 717.0], [92.6, 205.0]]

## 左栏：滑进来，退场一起淡掉
const LEFT_SLIDE_FROM := -240.0
const LEFT_SLIDE_SEC := 0.45
const T_LEFT_OUT := 87.92
const LEFT_OUT_SEC := 0.24
const LEFT_DASH_TOP := Rect2(45.0, 369.0, 15.0, 3.0)
const LEFT_BAR := Rect2(0.0, 408.0, 13.0, 290.0)
const LEFT_DASH_BOTTOM := Rect2(45.0, 814.0, 13.0, 2.0)
const LEFT_LINE := Rect2(69.0, 814.0, 190.0, 1.0)
const STATUS_BAR := Rect2(0.0, 956.0, 46.0, 13.0)
const LEFT_TAG_TEXTS := ["RHINE LAB LLC DATABASE", "COMMAND ENTERED"]
const LEFT_TAG_POSITIONS: Array[Vector2] = [Vector2(45.0, 406.0), Vector2(45.0, 718.0)]
const LEFT_TAG_LEAD := Vector2(3.0, 8.0)
const LEFT_TAG_BODY := Vector2(113.0, 8.0)
const LEFT_TAG_GAP := 2.0
const LEFT_TAG_TEXT_INSET := 7.0
## 竖着的一列小点
const LEFT_DOTS_X := 45.0
const LEFT_DOTS_FROM := 741.0
const LEFT_DOTS_STEP := 10.0
const LEFT_DOTS_COUNT := 7
const LEFT_DOT_SIZE := 2.0
## 状态字
const STATUS_POSITION := Vector2(69.0, 969.0)
const STATUS_SECOND_LINE := Vector2(69.0, 988.0)
const STATUS_FIRST := "SELECTING FILES"
const STATUS_AFTER := "COMPONENTS CONTROL SECTION"
const STATUS_AFTER_SECOND := "[LIMITED ACCESS]"
const T_STATUS_SWITCH := 70.02
## 小字段落：[文案, x, 基线, 开始打字的时刻]。粗版只打字，不滚动。
## 前 MICRO_TOP_COUNT 行是黑条下面那段：原片 75.96 第一个字就出来了（F5 逐帧量的），整段比原来提前 2.08s
const MICRO_LINES := [
	["COLOMBIA'S LARGEST DIGITAL COLLECTION OF CLINICAL", 63.0, 431.0, 75.92],
	["BIOLOGICAL INFORMATION AND UP-TO-DATE RESEARCH", 63.0, 438.0, 77.32],
	["ALL VISUALIZED THROUGH INTERACTIVE TOOLS", 63.0, 445.0, 78.72],
	["COLOMBIA'S LARGEST DIGITAL COLLECTION OF CLINICAL", 63.0, 500.0, 79.92],
	["BIOLOGICAL INFORMATION", 63.0, 507.0, 81.32],
	["SEARCHING", 63.0, 742.0, 80.0],
	["READING [RHINE LAB SCIENTIFIC RESEARCH SECTIONS]", 63.0, 749.0, 81.0],
	["VISUALIZING  PLEASE WAIT", 63.0, 756.0, 83.0],
	["WELCOME TO [COMPONENTS CONTROL SECTION]", 63.0, 763.0, 84.2],
]
const MICRO_CHARS_PER_SEC := 30.0
const MICRO_TOP_COUNT := 5
## 上面那个黑条连闪两下的时刻（逐帧量的，灭 亮 灭 亮、每 0.12s 翻一次，和五科相同），同时黑条下面那段小字清掉、闪完重打
const LEFT_BLINKS: Array[float] = [73.36, 77.32, 78.44, 83.8]
## 重打时一行比一行晚这么多
const MICRO_RETYPE_STAGGER := 0.4

var _index_root: Control
var _index_stage: Control
var _founder_root: Control
var _silhouette_rig: Control
var _silhouette: VtImageSlot
var _left: Control
var _rail: VtSideRail
var _backdrop: VtGradientBackdrop
var _status: VtFlatText
var _status_second: VtFlatText
var _chip: VtTagChip
var _diagonals: Array[VtLeadLine] = []
var _tiles: Array[VtFloatTile] = []
var _specks: Array[VtFloatTile] = []
var _micro: Array[VtFlatText] = []
var _left_head_tag: VtTagChip
var _photo: Texture2D


func _compose() -> void:
	_photo = VtImageSlot.load_texture(ASSETS + "dark_photo.png")
	_compose_index()
	_compose_founder()


func _compose_index() -> void:
	_index_root = Control.new()
	add_child(_index_root)
	var base := VtGradientBackdrop.new()
	base.size = VtTokens.STAGE_SIZE
	base.grid = _color_grid(INDEX_BACKDROP)
	_index_root.add_child(base)
	# 整张版面都挂在这个节点下，坐标相对 INDEX_CENTER
	_index_stage = Control.new()
	_index_stage.position = INDEX_CENTER
	_index_root.add_child(_index_stage)
	var grid := VtGridField.new()
	grid.position = GRID_ORIGIN
	grid.crosses = _crosses_from_grid()
	_index_stage.add_child(grid)
	var ghost := VtImageSlot.new()
	ghost.texture = VtImageSlot.load_texture(ASSETS + "infinity.png")
	ghost.position = GHOST_MARK_POSITION
	ghost.image_size = GHOST_MARK_SIZE
	ghost.pivot_ratio = GHOST_MARK_PIVOT
	ghost.tint = GHOST_MARK_TINT
	_index_stage.add_child(ghost)
	for i in GHOST_LETTERS.size():
		var letter := VtFlatText.new()
		letter.text = GHOST_LETTERS[i]
		letter.style = VtTokens.STYLE_GHOST_LETTER
		letter.position = Vector2(GHOST_LETTER_X[i], GHOST_LETTER_BASELINE)
		letter.modulate.a = GHOST_LETTER_OPACITY
		_index_stage.add_child(letter)
	# 虚的字标、页脚
	var far := VtDefocusGroup.new()
	far.blur = FAR_BLUR_PX
	far.modulate.a = FAR_OPACITY
	far.fit_margin = FAR_FIT_MARGIN
	far.clear_margin = FAR_FIT_MARGIN
	_index_stage.add_child(far)
	var far_wordmark := _make_wordmark()
	far_wordmark.position = FAR_WORDMARK_POSITION
	far_wordmark.scale = Vector2.ONE * FAR_WORDMARK_SCALE
	far_wordmark.size = FAR_WORDMARK_SIZE
	far.add_child(far_wordmark)
	var far_footer := _make_footer()
	far_footer.scale = Vector2.ONE * FAR_FOOTER_SCALE
	far_footer.size = FAR_FOOTER_SIZE
	far_footer.right_end = FAR_FOOTER_SIZE.x
	far_footer.position = FAR_FOOTER_POSITION - Vector2(FAR_FOOTER_SIZE.x * FAR_FOOTER_SCALE, 0.0)
	far.add_child(far_footer)
	# X 形线
	for entry: Array in DIAGONALS:
		var line := VtLeadLine.new()
		line.position = entry[0]
		line.rotation = deg_to_rad(entry[1])
		line.length = DIAGONAL_LENGTH
		line.thickness = DIAGONAL_WIDTH
		line.color = VtTokens.COLOR_DIAGONAL
		line.head = 0.0
		_index_stage.add_child(line)
		_diagonals.append(line)
	_chip = VtTagChip.new()
	_chip.text = CHIP_TEXT
	_chip.position = CHIP_POSITION
	_chip.modulate.a = 0.0
	_chip.reveal = 0.0
	_index_stage.add_child(_chip)
	for entry: Array in SPECKS:
		_specks.append(_make_speck(entry))
	for spec: Dictionary in TILES:
		_tiles.append(_make_tile(spec))
	var center_tile := VtFloatTile.new()
	center_tile.tile_size = CENTER_TILE_SIZE
	center_tile.border_width = CENTER_TILE_BORDER
	center_tile.fill_texture = _photo
	center_tile.fill_color = CENTER_PHOTO_TINT
	center_tile.mark_texture = VtImageSlot.load_texture(ASSETS + "mark_cmpt.png")
	center_tile.mark_size = CENTER_MARK_SIZE
	center_tile.mark_offset = CENTER_MARK_OFFSET
	_index_stage.add_child(center_tile)


func _color_grid(table: Array) -> Array[PackedColorArray]:
	var grid: Array[PackedColorArray] = []
	for row: Array in table:
		grid.append(PackedColorArray(row))
	return grid


## 十字星的坐标写的是相对中心，节点在 GRID_ORIGIN，这里换算
func _crosses_from_grid() -> Array[Vector3]:
	var result: Array[Vector3] = []
	for cross in CROSSES:
		result.append(Vector3(cross.x - GRID_ORIGIN.x, cross.y - GRID_ORIGIN.y, cross.z))
	return result


func _make_tile(spec: Dictionary) -> VtFloatTile:
	var tile := VtFloatTile.new()
	var kind: StringName = spec["kind"]
	tile.position = (spec["center"] as Vector2) - INDEX_CENTER
	tile.rotation = deg_to_rad(spec["rotation"])
	tile.tile_size = spec["size"]
	tile.modulate.a = 0.0 if kind != TILE_NONE else 1.0
	match kind:
		TILE_LIGHT:
			tile.halo_width = TILE_HALO_WIDTH
			tile.halo_opacity = TILE_HALO_OPACITY
			tile.inner_size = spec.get("inner", Vector2.ZERO)
		TILE_DARK:
			tile.under_color = spec["under"]
			tile.fill_texture = _photo
			tile.fill_color = TILE_DARK_PHOTO
			tile.inner_size = TILE_DARK_INNER_SIZE
			tile.inner_color = TILE_DARK_INNER
		TILE_BAND:
			tile.band_height = TILE_BAND_HEIGHT
			tile.band_texture = _photo
			tile.band_color = TILE_BAND_TINT
		TILE_ORANGE:
			tile.fill_color = VtTokens.COLOR_SIGNAL_ORANGE
			tile.inner_size = TILE_ORANGE_INNER_SIZE
			tile.inner_color = TILE_ORANGE_INNER
		TILE_NONE:
			tile.fill_color = Color(1.0, 1.0, 1.0, 0.0)
	if spec.has("mark"):
		tile.mark_texture = VtImageSlot.load_texture(ASSETS + String(spec["mark"]))
		tile.mark_size = spec["mark_size"]
		tile.mark_offset = spec["mark_offset"]
		tile.mark_opacity = 0.0
	_index_stage.add_child(tile)
	return tile


func _make_speck(entry: Array) -> VtFloatTile:
	var tile := VtFloatTile.new()
	var side := float(entry[4])
	tile.position = Vector2(float(entry[2]), float(entry[3])) - INDEX_CENTER
	tile.tile_size = Vector2(side, side)
	tile.fill_color = SPECK_DARK if entry[5] else VtTokens.COLOR_TILE_GRAY
	tile.inner_size = Vector2.ONE * side * SPECK_INNER_RATIO
	tile.inner_color = SPECK_INNER
	tile.modulate.a = 0.0
	_index_stage.add_child(tile)
	return tile


func _make_wordmark() -> VtWordmark:
	var wordmark := VtWordmark.new()
	wordmark.lines = [
		VtWordmark.line(PvLayout.WORDMARK_BASELINES[0], BRAND_TITLE, VtTokens.STYLE_WORDMARK_TITLE, "", &"", PvLayout.WORDMARK_TITLE_NUDGE),
		VtWordmark.line(PvLayout.WORDMARK_BASELINES[1], BRAND_LINE, VtTokens.STYLE_WORDMARK_LINE),
		VtWordmark.line(PvLayout.WORDMARK_BASELINES[2], BRAND_SUB, VtTokens.STYLE_WORDMARK_SUB, BRAND_SUB_MARK, VtTokens.STYLE_WORDMARK_SUB_BOLD),
	]
	return wordmark


func _make_footer() -> VtFooterMark:
	var footer := VtFooterMark.new()
	footer.prefix = FOOTER_PREFIX
	footer.mark = FOOTER_MARK
	return footer


func _compose_founder() -> void:
	_founder_root = Control.new()
	_founder_root.visible = false
	add_child(_founder_root)
	_backdrop = VtGradientBackdrop.new()
	_backdrop.size = VtTokens.STAGE_SIZE
	_backdrop.grid = _color_grid(FOUNDER_BACKDROP)
	_founder_root.add_child(_backdrop)

	_rail = VtSideRail.new()
	_rail.position = Vector2(PvLayout.RAIL_X, 0.0)
	_founder_root.add_child(_rail)
	_compose_left()

	_silhouette_rig = Control.new()
	_silhouette_rig.position = SILHOUETTE_DRIFT_POSITION[0]
	_founder_root.add_child(_silhouette_rig)
	_silhouette = VtImageSlot.new()
	_silhouette.texture = VtImageSlot.load_texture(ASSETS + "silhouette.png")
	_silhouette.image_size = SILHOUETTE_SIZE
	_silhouette.pivot_ratio = SILHOUETTE_PIVOT
	var recipe := ShaderMaterial.new()
	recipe.shader = preload("res://addons/vitrine/shaders/cutout_halftone.gdshader")
	recipe.set_shader_parameter(&"image_px", SILHOUETTE_SIZE)
	recipe.set_shader_parameter(&"dot_pitch", HALFTONE_PITCH)
	recipe.set_shader_parameter(&"dot_strength", HALFTONE_STRENGTH)
	recipe.set_shader_parameter(&"motion_px", Vector2.ZERO)
	recipe.set_shader_parameter(&"blur_px", 0.0)
	recipe.set_shader_parameter(&"slice_px", 0.0)
	_silhouette.material = recipe
	_silhouette_rig.add_child(_silhouette)

	var wordmark := _make_wordmark()
	wordmark.position = PvLayout.WORDMARK_ORIGIN
	_founder_root.add_child(wordmark)
	var footer := _make_footer()
	footer.position = PvLayout.FOOTER_ANCHOR
	_founder_root.add_child(footer)


func _compose_left() -> void:
	_left = Control.new()
	_left.size = VtTokens.STAGE_SIZE
	_left.draw.connect(_draw_left)
	_founder_root.add_child(_left)
	for i in LEFT_TAG_TEXTS.size():
		var tag := VtTagChip.new()
		tag.kind = VtTagChip.Kind.FILL
		tag.text = LEFT_TAG_TEXTS[i]
		tag.style = VtTokens.STYLE_CHIP_MICRO
		tag.position = LEFT_TAG_POSITIONS[i]
		tag.lead_size = LEFT_TAG_LEAD
		tag.lead_gap = LEFT_TAG_GAP
		tag.body_size = LEFT_TAG_BODY
		tag.text_inset = LEFT_TAG_TEXT_INSET
		_left.add_child(tag)
		if i == 0:
			_left_head_tag = tag
	_status = VtFlatText.new()
	_status.text = STATUS_FIRST
	_status.style = VtTokens.STYLE_STATUS
	_status.position = STATUS_POSITION
	_left.add_child(_status)
	_status_second = VtFlatText.new()
	_status_second.text = STATUS_AFTER_SECOND
	_status_second.style = VtTokens.STYLE_STATUS
	_status_second.position = STATUS_SECOND_LINE
	_status_second.reveal = 0.0
	_left.add_child(_status_second)
	for entry: Array in MICRO_LINES:
		var line := VtFlatText.new()
		line.text = entry[0]
		line.style = VtTokens.STYLE_MICRO
		line.position = Vector2(entry[1], entry[2])
		line.reveal = 0.0
		_left.add_child(line)
		_micro.append(line)


## 左栏的短线、黑条、小点，都是纯方块，画在一起
func _draw_left() -> void:
	var ink := VtTokens.COLOR_INK_DEEP
	_left.draw_rect(LEFT_DASH_TOP, ink)
	_left.draw_rect(LEFT_BAR, ink)
	_left.draw_rect(LEFT_DASH_BOTTOM, ink)
	_left.draw_rect(LEFT_LINE, ink)
	_left.draw_rect(STATUS_BAR, ink)
	for i in LEFT_DOTS_COUNT:
		_left.draw_rect(Rect2(LEFT_DOTS_X, LEFT_DOTS_FROM + i * LEFT_DOTS_STEP, LEFT_DOT_SIZE, LEFT_DOT_SIZE), ink)


func _choreograph(motion: VtChoreography) -> void:
	_choreograph_index(motion)
	_choreograph_founder(motion)


func _choreograph_index(motion: VtChoreography) -> void:
	# 版面缩放、转角：砸进来，然后匀速拉远
	var scale_keys: Array = []
	for key: Array in INDEX_SCALE_KEYS:
		scale_keys.append([key[0], Vector2.ONE * float(key[1])])
	motion.keys(_index_stage, ^"scale", scale_keys)
	motion.ramp(_index_stage, ^"scale", T_INDEX_SETTLED, T_FOUNDER_CUT - T_INDEX_SETTLED, Vector2.ONE * INDEX_SCALE_SETTLED, Vector2.ONE * INDEX_SCALE_END)
	motion.ramp(_index_stage, ^"rotation", T_INDEX_IN, INDEX_ROTATION_SEC, deg_to_rad(INDEX_ROTATION_FROM_DEG), 0.0, VtChoreography.Ease.OUT_EXPO)
	motion.set_at(_index_root, T_FOUNDER_CUT, {"visible": false})
	# SEARCHING
	motion.flicker(_chip, T_CHIP_IN, VtTokens.FLICKER_POP)
	motion.ramp(_chip, ^"body_size", T_CHIP_IN, CHIP_GROW_SEC, CHIP_BODY_FROM, _chip.body_size, VtChoreography.Ease.OUT_CUBIC)
	motion.ramp(_chip, ^"reveal", T_CHIP_TYPE, CHIP_TYPE_SEC, 0.0, 1.0)
	# X 形线
	for line in _diagonals:
		motion.grow_line(line, T_DIAGONAL, DIAGONAL_SEC, VtChoreography.Ease.LINEAR)
	# 方块、字标
	for i in TILES.size():
		var spec: Dictionary = TILES[i]
		var tile := _tiles[i]
		if spec.has("in"):
			motion.settle(tile, spec["in"], SETTLE_SEC, spec["scale"], deg_to_rad(spec["from"]), SETTLE_FADE_SEC, SETTLE_FROM_OPACITY)
			if spec.has("drift"):
				motion.ramp(tile, ^"position", spec["in"], SETTLE_SEC, tile.position + (spec["drift"] as Vector2), tile.position, VtChoreography.Ease.OUT_EXPO)
		if spec.has("mark_at"):
			motion.pop_in(tile, spec["mark_at"], MARK_POP_SEC, MARK_POP_FROM, ^"mark_scale", ^"mark_opacity")
			if spec["kind"] == TILE_DARK:
				motion.ramp(tile, ^"inner_opacity", spec["mark_at"], DARK_INNER_FADE_SEC, 1.0, 0.0)
	# 小方块：闪进来，到时间闪走
	for i in SPECKS.size():
		var entry: Array = SPECKS[i]
		motion.flicker(_specks[i], entry[0], VtTokens.FLICKER_IN, VtChoreography.MODULATE_ALPHA, true)
		motion.flicker(_specks[i], entry[1], VtTokens.FLICKER_OUT, VtChoreography.MODULATE_ALPHA, true)


func _choreograph_founder(motion: VtChoreography) -> void:
	motion.set_at(_founder_root, T_FOUNDER_CUT, {"visible": true})
	motion.ramp(_backdrop, ^"modulate", T_BACKDROP_DIM, BACKDROP_DIM_SEC, Color.WHITE, BACKDROP_DIM)
	# 剪影：扫进来
	var material_motion := ^"material:shader_parameter/motion_px"
	motion.ramp(_silhouette, ^"position:x", T_FOUNDER_CUT, SILHOUETTE_SWEEP_SEC, SILHOUETTE_SWEEP_FROM, 0.0, VtChoreography.Ease.OUT_EXPO)
	var motion_keys: Array = []
	for key: Array in SILHOUETTE_MOTION_KEYS:
		motion_keys.append([key[0], Vector2(key[1], 0.0)])
	motion.keys(_silhouette, material_motion, motion_keys)
	motion.keys(_silhouette, ^"material:shader_parameter/slice_px", SILHOUETTE_SLICE_KEYS)
	# 剪影：漂，然后退场
	motion.ramp(_silhouette_rig, ^"position", T_DRIFT, DRIFT_SEC, SILHOUETTE_DRIFT_POSITION[0], SILHOUETTE_DRIFT_POSITION[1], VtChoreography.Ease.OUT_EXPO)
	motion.ramp(_silhouette_rig, ^"scale", T_DRIFT, DRIFT_SEC, Vector2.ONE * SILHOUETTE_DRIFT_SCALE[0], Vector2.ONE * SILHOUETTE_DRIFT_SCALE[1], VtChoreography.Ease.OUT_EXPO)
	var rotation_keys: Array = []
	for key: Array in SILHOUETTE_ROTATION_KEYS_DEG:
		rotation_keys.append([key[0], deg_to_rad(key[1])])
	motion.keys(_silhouette_rig, ^"rotation", rotation_keys)
	var last_rotation := deg_to_rad(SILHOUETTE_ROTATION_KEYS_DEG[SILHOUETTE_ROTATION_KEYS_DEG.size() - 1][1])
	var settled_scale: float = SILHOUETTE_DRIFT_SCALE[1]
	var settled_position: Vector2 = SILHOUETTE_DRIFT_POSITION[1]
	motion.ramp(_silhouette_rig, ^"position", T_SILHOUETTE_OUT, SILHOUETTE_OUT_SEC, settled_position, SILHOUETTE_OUT_POSITION, VtChoreography.Ease.IN_CUBIC)
	motion.ramp(_silhouette_rig, ^"scale", T_SILHOUETTE_OUT, SILHOUETTE_OUT_SEC, Vector2.ONE * settled_scale, Vector2.ONE * SILHOUETTE_OUT_SCALE, VtChoreography.Ease.IN_CUBIC)
	motion.ramp(_silhouette_rig, ^"rotation", T_SILHOUETTE_OUT, SILHOUETTE_OUT_SEC, last_rotation, deg_to_rad(SILHOUETTE_OUT_ROTATION_DEG), VtChoreography.Ease.IN_CUBIC)
	var rush_start := T_SILHOUETTE_OUT + SILHOUETTE_OUT_SEC
	motion.ramp(_silhouette_rig, ^"position", rush_start, SILHOUETTE_RUSH_SEC, SILHOUETTE_OUT_POSITION, SILHOUETTE_RUSH_POSITION)
	motion.ramp(_silhouette_rig, ^"scale", rush_start, SILHOUETTE_RUSH_SEC, Vector2.ONE * SILHOUETTE_OUT_SCALE, Vector2.ONE * SILHOUETTE_RUSH_SCALE)
	motion.keys(_silhouette, ^"material:shader_parameter/blur_px", SILHOUETTE_OUT_BLUR_KEYS)
	motion.set_at(_silhouette, T_SILHOUETTE_GONE, {"visible": false})
	# 竖轨
	motion.keys(_rail, ^"indicator_y", INDICATOR_APPROACH_KEYS)
	for i in range(1, INDICATOR_SWING_KEYS.size()):
		var from: Array = INDICATOR_SWING_KEYS[i - 1]
		var to: Array = INDICATOR_SWING_KEYS[i]
		motion.ramp(_rail, ^"indicator_y", from[0], to[0] - from[0], from[1], to[1], VtChoreography.Ease.IN_OUT_SINE)
	motion.fade(_rail, T_LEFT_OUT, LEFT_OUT_SEC, 1.0, 0.0)
	# 左栏
	motion.ramp(_left, ^"position:x", T_FOUNDER_CUT, LEFT_SLIDE_SEC, LEFT_SLIDE_FROM, 0.0, VtChoreography.Ease.OUT_EXPO)
	motion.fade(_left, T_LEFT_OUT, LEFT_OUT_SEC, 1.0, 0.0)
	motion.switch_text(_status, T_STATUS_SWITCH, STATUS_AFTER)
	motion.type_on(_status_second, T_STATUS_SWITCH)
	for i in MICRO_LINES.size():
		motion.type_on(_micro[i], MICRO_LINES[i][3], MICRO_CHARS_PER_SEC)
	# 黑条连闪两下，黑条下面那段小字清掉重打
	var top_lines: Array[VtFlatText] = []
	var top_durations := PackedFloat32Array()
	for i in MICRO_TOP_COUNT:
		top_lines.append(_micro[i])
		top_durations.append(_micro[i].text.length() / MICRO_CHARS_PER_SEC)
	var blink_sec := VtTokens.FLICKER_BLINK_TWICE.size() * VtTokens.BLINK_FLIP_SEC
	for start in LEFT_BLINKS:
		motion.blink(_left_head_tag, start, ^"body_opacity")
		motion.wipe_retype(top_lines, start, start + blink_sec, MICRO_RETYPE_STAGGER, top_durations)
