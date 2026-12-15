extends VtDemoPage
## 动效 · 组合编排：十来个元件按一份错开的时间表入场、停一会儿、退场，循环播。内容是编的，中性。
## 时间表按原片节奏写（下面 T_ 开头的常量，秒）。切到交互节奏不改时间表，由 VtChoreography 重排：
## 开始时刻压到 0.2 倍、每步时长压到 0.5 倍、停顿最多留 0.3 秒。这一页就是拿来看交互节奏够不够快的。

# ---- 文案 ----
const WORDS_SELECTING := "SELECTING FILES.."
const WORDS_FILE := "FILE NUMBER: X-000"
const WORDS_BAR := "SECTION A"
const WORDS_STATUS := "INDEX 01 / 03"
const WORDS_PROCESS := "PROCESSING"
const FILE_LINES: Array[String] = ["FILE NUMBER: X-000", "CLEARANCE: STANDARD USE", "RELATED ARCHIVE: NONE"]
const CAPTION_WORDS := "正在查找文件"

# ---- 版面 ----
## 角标框、框里的控制台字（基线）、框下面一直伸到舞台右边的引线
const FRAME := Rect2(500.0, 400.0, 370.0, 104.0)
const CONSOLE_AT := Vector2(529.0, 464.0)
const LEAD_AT := Vector2(500.0, 527.0)
## 标签条、它下面的一行状态字
const BAR := Rect2(1010.0, 400.0, 190.0, 38.0)
const BAR_TEXT_ORIGIN := Vector2(14.0, 27.0)
const STATUS_AT := Vector2(1010.0, 482.0)
## 三个方块：边长、中心
const TILE_SIDE := 104.0
const TILE_CENTERS: Array[Vector2] = [Vector2(1330.0, 452.0), Vector2(1456.0, 452.0), Vector2(1582.0, 452.0)]
## 方块的晕、内块占边长的比例、暗色时的描边
const TILE_HALO := 10.0
const TILE_INNER_RATIO := 0.4
const TILE_DARK_BORDER := 2.0
## 文件框和里面三行字
const FILE_BOX := Rect2(500.0, 600.0, 400.0, 110.0)
const FILE_TEXT_ORIGIN := Vector2(42.0, 36.0)
const FILE_LINE_STEP := 27.0
## 进度条、上面的字、下面的点列
const PROCESS_AT := Vector2(1010.0, 622.0)
const PROGRESS := Rect2(1010.0, 644.0, 312.0, 12.0)
const PROGRESS_OUTLINE := 2.0
const PAGER_AT := Vector2(1018.0, 694.0)
## 圆环：圆心、外弧落定的半径、内弧
const RING_CENTER := Vector2(1456.0, 655.0)
const RING_RADIUS := 54.0
const RING_INNER := 38.0
const RING_INNER_THICKNESS := 5.0
const RING_DOT := 5.0
## 橙点的轨道比外弧大多少
const ORBIT_MARGIN := 16.0
const CAPTION_AT := Vector2(961.0, 1047.0)

# ---- 时间表（原片节奏，秒）----
const T_LEAD := 0.2
const LEAD_SEC := 0.9
const T_CONSOLE := 0.3
const T_FRAME := 0.5
const FRAME_STAGGER := 0.08
const T_BAR := 1.0
const BAR_SEC := 0.36
const T_TILES := 1.2
const TILE_STAGGER := 0.12
const TILE_SEC := 0.9
const TILE_FROM_SCALE := 2.2
const TILE_FROM_DEGREES := -22.0
const TILE_FADE_SEC := 0.3
const T_STATUS := 1.5
const T_SWITCH := 1.6
const T_CAPTION_IN := 1.6
const T_CAPTION_OUT := 5.3
const T_FILE_BAR := 1.9
const FILE_BAR_SEC := 0.3
## 框打开：略开过头再收回来
const FILE_OPEN_KEYS: Array[Array] = [[2.1, 0.0], [2.5, 1.06], [2.7, 1.0]]
## 三行字越打越慢：[开始时刻, 每秒几个字]
const FILE_TYPING: Array[Array] = [[2.4, 24.0], [2.9, 18.0], [3.5, 14.0]]
const T_PROCESS := 2.2
const PROCESS_FADE_SEC := 0.2
## 进度不匀速
const PROGRESS_KEYS: Array[Array] = [[2.3, 0.0], [2.7, 0.13], [3.3, 0.42], [3.6, 0.5], [4.2, 1.0]]
const T_PAGER := 3.0
const T_RING := 2.6
## 外弧：半径从外面收进来，线头逆着钟点转过来合上
const RING_RADIUS_KEYS: Array[Array] = [[2.6, 96.0], [2.76, 72.0], [3.0, 60.0], [3.8, 54.0]]
const RING_HEAD_KEYS: Array[Array] = [[2.6, -90.0], [2.9, 30.0], [3.4, 170.0], [3.9, 262.0]]
const T_RING_INNER := 3.0
const RING_INNER_SEC := 0.9
const RING_INNER_ANGLES := Vector2(95.0, 250.0)
## 橙点匀速绕圈（度每秒）
const T_ORBIT := 3.0
const ORBIT_SPEED := -107.0
## 退场：全部同时开始
const T_EXIT := 5.6
const EXIT_FADE_SEC := 0.3
const EXIT_STAGGER := 0.06
const EXIT_CLOSE_SEC := 0.4
## 这一刻算一轮结束
const T_LOOP_END := 7.0

var _lead: VtLeadLine
var _console: VtFlatText
var _frame: VtCornerMarks
var _bar: VtPrintBox
var _status: VtFlatText
var _tiles: Array[VtFloatTile] = []
var _file_box: VtFileBox
var _file_lines: Array[VtFlatText] = []
var _process_text: VtFlatText
var _progress_frame: VtPrintBox
var _progress_fill: VtPrintBox
var _pager: VtDotPager
var _ring: VtRingArc
var _ring_inner: VtRingArc
var _orbit: VtRingArc
var _caption: VtFlatText


func _compose() -> void:
	add_backdrop()
	add_chrome()
	_compose_selection()
	_compose_section()
	_compose_file()
	_compose_process()
	_compose_ring()
	_caption = text(CAPTION_WORDS, VtTokens.STYLE_CAPTION, CAPTION_AT, self, HORIZONTAL_ALIGNMENT_CENTER)
	_caption.modulate.a = 0.0


func _compose_selection() -> void:
	_lead = VtLeadLine.new()
	_lead.position = LEAD_AT
	_lead.length = VtTokens.STAGE_SIZE.x - LEAD_AT.x
	_lead.color = ink_soft()
	_lead.head = 0.0
	add_child(_lead)
	_frame = VtCornerMarks.new()
	_frame.position = FRAME.position
	_frame.size = FRAME.size
	if dark:
		_frame.color = ink()
	for corner: NodePath in _corners():
		_frame.set_indexed(corner, 0.0)
	add_child(_frame)
	_console = text(WORDS_SELECTING, pick(VtTokens.STYLE_CONSOLE, VtTokens.STYLE_DARK_CALLOUT), CONSOLE_AT)
	_console.reveal = 0.0


func _compose_section() -> void:
	_bar = VtPrintBox.new()
	_bar.box_size = BAR.size
	_bar.fill = ink() if dark else VtTokens.COLOR_TILE_INK
	_bar.text = WORDS_BAR
	_bar.text_color = inverse()
	_bar.text_origin = BAR_TEXT_ORIGIN
	_bar.open_x = 0.0
	_bar.position = BAR.position
	add_child(_bar)
	_status = text(WORDS_STATUS, pick(VtTokens.STYLE_STATUS, VtTokens.STYLE_DARK_STATUS), STATUS_AT)
	_status.reveal = 0.0
	for i in TILE_CENTERS.size():
		var tile := VtFloatTile.new()
		tile.tile_size = Vector2.ONE * TILE_SIDE
		tile.position = TILE_CENTERS[i]
		tile.modulate.a = 0.0
		add_child(tile)
		_tiles.append(tile)
	# 三个方块：浅色带晕和内块、深色、强调色
	if dark:
		_tiles[0].fill_color = VtTokens.COLOR_DARK_TILE
		_tiles[0].border_width = TILE_DARK_BORDER
		_tiles[1].fill_color = VtTokens.COLOR_DARK_TILE
		_tiles[1].border_width = TILE_DARK_BORDER
		_tiles[1].inner_size = Vector2.ONE * TILE_SIDE * TILE_INNER_RATIO
		_tiles[1].inner_color = VtTokens.COLOR_DARK_DIM
		_tiles[2].fill_color = VtTokens.COLOR_DARK_ORANGE
	else:
		_tiles[0].halo_width = TILE_HALO
		_tiles[0].inner_size = Vector2.ONE * TILE_SIDE * TILE_INNER_RATIO
		_tiles[1].fill_color = VtTokens.COLOR_TILE_INK
		_tiles[2].fill_color = VtTokens.COLOR_SIGNAL_ORANGE


func _compose_file() -> void:
	_file_box = VtFileBox.new()
	_file_box.box_size = FILE_BOX.size
	_file_box.color = ink()
	_file_box.bar_height = 0.0
	_file_box.open = 0.0
	_file_box.position = FILE_BOX.position
	add_child(_file_box)
	var style := pick(VtTokens.STYLE_FOOTER, VtTokens.STYLE_DARK_FILE)
	for i in FILE_LINES.size():
		var line := text(FILE_LINES[i], style, FILE_BOX.position + FILE_TEXT_ORIGIN + Vector2(0.0, FILE_LINE_STEP * i))
		line.reveal = 0.0
		_file_lines.append(line)


func _compose_process() -> void:
	_process_text = text(WORDS_PROCESS, pick(VtTokens.STYLE_STATUS, VtTokens.STYLE_DARK_STATUS), PROCESS_AT)
	_process_text.reveal = 0.0
	# 描边框外扩半个线宽，线才压在条的边上
	_progress_frame = VtPrintBox.new()
	_progress_frame.box_size = PROGRESS.size + Vector2.ONE * PROGRESS_OUTLINE
	_progress_frame.fill = ink()
	_progress_frame.outline_width = PROGRESS_OUTLINE
	_progress_frame.position = PROGRESS.position - Vector2.ONE * PROGRESS_OUTLINE * 0.5
	_progress_frame.modulate.a = 0.0
	add_child(_progress_frame)
	_progress_fill = VtPrintBox.new()
	_progress_fill.box_size = PROGRESS.size
	_progress_fill.fill = ink()
	_progress_fill.open_x = 0.0
	_progress_fill.position = PROGRESS.position
	add_child(_progress_fill)
	_pager = VtDotPager.new()
	_pager.position = PAGER_AT
	_pager.modulate.a = 0.0
	add_child(_pager)


func _compose_ring() -> void:
	_ring = _arc(ink())
	_ring.tail_angle = -90.0
	_ring.head_angle = -90.0
	_ring.radius = RING_RADIUS
	_ring.head_radius = RING_DOT
	_ring_inner = _arc(ink())
	_ring_inner.radius = RING_INNER
	_ring_inner.thickness = RING_INNER_THICKNESS
	_ring_inner.tail_angle = RING_INNER_ANGLES.x
	_ring_inner.head_angle = RING_INNER_ANGLES.x
	_orbit = _arc(VtTokens.COLOR_ORBIT_ORANGE)
	_orbit.radius = RING_RADIUS + ORBIT_MARGIN
	_orbit.head_radius = RING_DOT


func _arc(color: Color) -> VtRingArc:
	var arc := VtRingArc.new()
	arc.color = color
	arc.position = RING_CENTER
	arc.modulate.a = 0.0
	add_child(arc)
	return arc


func _corners() -> Array[NodePath]:
	return [^"opacity_top_left", ^"opacity_bottom_right", ^"opacity_top_right", ^"opacity_bottom_left"]


func _choreograph(motion: VtChoreography) -> void:
	_choreograph_entrance(motion)
	_choreograph_exit(motion)
	mark_loop(motion, T_LOOP_END)


func _choreograph_entrance(motion: VtChoreography) -> void:
	# 引线长出来，控制台字逐字，角标错开闪进来
	motion.grow_line(_lead, T_LEAD, LEAD_SEC)
	motion.type_on(_console, T_CONSOLE)
	var corners := _corners()
	for i in corners.size():
		motion.flicker(_frame, T_FRAME + FRAME_STAGGER * i, VtTokens.FLICKER_IN, corners[i])
	# 标签条展开，方块一个个落定，状态字逐字
	motion.ramp(_bar, ^"open_x", T_BAR, BAR_SEC, 0.0, 1.0, VtChoreography.Ease.OUT_QUART)
	for i in _tiles.size():
		motion.settle(_tiles[i], T_TILES + TILE_STAGGER * i, TILE_SEC, TILE_FROM_SCALE, deg_to_rad(TILE_FROM_DEGREES), TILE_FADE_SEC, 0.0)
	motion.type_on(_status, T_STATUS)
	# 控制台字硬切换一段，字幕硬切进来
	motion.switch_text(_console, T_SWITCH, WORDS_FILE, {"style": pick(VtTokens.STYLE_CONSOLE_WIDE, VtTokens.STYLE_DARK_CALLOUT)})
	motion.set_at(_caption, T_CAPTION_IN, {"modulate:a": 1.0})
	motion.set_at(_caption, T_CAPTION_OUT, {"modulate:a": 0.0})
	# 文件框：竖条长出来，框打开，三行字越打越慢
	motion.ramp(_file_box, ^"bar_height", T_FILE_BAR, FILE_BAR_SEC, 0.0, 1.0, VtChoreography.Ease.OUT_CUBIC)
	motion.keys(_file_box, ^"open", FILE_OPEN_KEYS, VtChoreography.Ease.OUT_CUBIC)
	for i in _file_lines.size():
		motion.type_on(_file_lines[i], FILE_TYPING[i][0], FILE_TYPING[i][1])
	# 进度条：字逐字，框淡入，实心条不匀速填满；点列闪进来
	motion.type_on(_process_text, T_PROCESS)
	motion.fade(_progress_frame, T_PROCESS, PROCESS_FADE_SEC, 0.0, 1.0)
	motion.keys(_progress_fill, ^"open_x", PROGRESS_KEYS)
	motion.flicker(_pager, T_PAGER, VtTokens.FLICKER_ICON_IN)
	# 圆环：外弧收进来合上，内弧长出来，橙点绕圈
	motion.set_at(_ring, T_RING, {"modulate:a": 1.0})
	motion.keys(_ring, ^"radius", RING_RADIUS_KEYS)
	motion.keys(_ring, ^"head_angle", RING_HEAD_KEYS)
	motion.set_at(_ring_inner, T_RING_INNER, {"modulate:a": 1.0})
	motion.ramp(_ring_inner, ^"head_angle", T_RING_INNER, RING_INNER_SEC, RING_INNER_ANGLES.x, RING_INNER_ANGLES.y, VtChoreography.Ease.OUT_CUBIC)
	motion.flicker(_orbit, T_ORBIT, VtTokens.FLICKER_IN)
	var turned := ORBIT_SPEED * (T_EXIT - T_ORBIT)
	motion.ramp(_orbit, ^"head_angle", T_ORBIT, T_EXIT - T_ORBIT, 0.0, turned)
	motion.ramp(_orbit, ^"tail_angle", T_ORBIT, T_EXIT - T_ORBIT, 0.0, turned)


func _choreograph_exit(motion: VtChoreography) -> void:
	# 和原片 26.64s 那一下一样：角标闪走、引线缩走、控制台字淡出，同时开始
	motion.flicker(_frame, T_EXIT, VtTokens.FLICKER_OUT)
	motion.retract_line(_lead, T_EXIT)
	motion.fade(_console, T_EXIT, VtTokens.TEXT_FADE_OUT_SEC, 1.0, 0.0, VtChoreography.Ease.IN_QUART)
	motion.ramp(_bar, ^"open_x", T_EXIT, EXIT_FADE_SEC, 1.0, 0.0, VtChoreography.Ease.IN_QUART)
	motion.fade(_status, T_EXIT, EXIT_FADE_SEC, 1.0, 0.0)
	for i in _tiles.size():
		motion.fade(_tiles[i], T_EXIT + EXIT_STAGGER * i, EXIT_FADE_SEC, 1.0, 0.0)
	for line in _file_lines:
		motion.fade(line, T_EXIT, EXIT_FADE_SEC, 1.0, 0.0)
	motion.ramp(_file_box, ^"open", T_EXIT + EXIT_STAGGER, EXIT_CLOSE_SEC, 1.0, 0.0, VtChoreography.Ease.IN_CUBIC)
	motion.ramp(_file_box, ^"bar_height", T_EXIT + EXIT_STAGGER + EXIT_CLOSE_SEC, EXIT_FADE_SEC, 1.0, 0.0, VtChoreography.Ease.IN_CUBIC)
	motion.fade(_process_text, T_EXIT, EXIT_FADE_SEC, 1.0, 0.0)
	motion.fade(_progress_frame, T_EXIT, EXIT_FADE_SEC, 1.0, 0.0)
	motion.fade(_progress_fill, T_EXIT, EXIT_FADE_SEC, 1.0, 0.0)
	motion.flicker(_pager, T_EXIT, VtTokens.FLICKER_OUT)
	for arc: VtRingArc in [_ring, _ring_inner, _orbit]:
		motion.fade(arc, T_EXIT + EXIT_STAGGER * 2, EXIT_FADE_SEC, 1.0, 0.0)
