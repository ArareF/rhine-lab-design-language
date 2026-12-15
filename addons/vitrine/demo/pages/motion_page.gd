extends VtDemoPage
## 动效 · 原语：VtChoreography 的每个造轨道方法各演一遍，格子顶上的小字是方法名，一轮播完从头再来。
## 每格一份自己的时间表（一个 VtChoreography），都按原片节奏写：T0 开始，LOOP_END 算一轮结束。
## 切到交互节奏时每格各自按库的规则重排，整页一轮取最长的那格。

## 四列四行：每格的左上角、格子的宽
const COLUMNS: Array[float] = [500.0, 850.0, 1200.0, 1550.0]
const ROWS: Array[float] = [294.0, 458.0, 622.0, 786.0]
const CELL_WIDTH := 300.0
## 原片节奏的时间表：第一步什么时候开始、一轮到什么时候结束
const T0 := 0.4
const LOOP_END := 3.4

const WORDS_A := "SELECTING FILES..."
const WORDS_B := "FILE NUMBER: X-000"
const WORDS_FADE := "CLEARANCE: STANDARD"
const WORDS_SWEEP := "SECTION A"
const WORDS_POP := "SECT."
const WORDS_BLINK := "SECTION A"
const RETYPE_LINES: Array[String] = ["ACCESS LOG: 0041", "STATUS: STANDBY", "CHANNEL: OPEN"]

## 一行字的基线（相对格子顶）
const TEXT_BASELINE := 44.0
## 小方块：边长、轨道线在格子里的 y
const PUCK_SIDE := 16.0
const PUCK_TRACK_Y := 44.0
const TRACK_OPACITY := 0.18
## 圆弧的圆心（相对格子）
const ARC_CENTER := Vector2(48.0, 44.0)
const ARC_HEAD_DOT := 4.0
## 黑条：高、顶
const SWEEP_BAR_HEIGHT := 46.0
const SWEEP_BAR_TOP := 10.0
const SWEEP_TEXT_INSET := 12.0
const SWEEP_TEXT_BASELINE := 46.0
## 解密线：一条斜线，从格子左下到右上
const DIAGONAL: Array[Vector2] = [Vector2(0.0, 84.0), Vector2(300.0, 8.0)]
const DIAGONAL_WIDTH := 2.0
## 方块：边长、中心
const TILE_SIDE := 72.0
const TILE_CENTER := Vector2(48.0, 46.0)
const TILE_DARK_BORDER := 2.0
const POP_CENTER := Vector2(70.0, 46.0)
const POP_BASELINE := 13.0
## 角标框、连闪的标签条
const FRAME := Rect2(0.0, 8.0, 220.0, 76.0)
const FRAME_STAGGER := 0.08
const BLINK_BAR := Rect2(0.0, 24.0, 190.0, 38.0)
const BLINK_TEXT_ORIGIN := Vector2(14.0, 27.0)
const RETYPE_BASELINE := 22.0
const RETYPE_STEP := 28.0

var _cells: Array[VtChoreography] = []
var _loop: float = 0.0


func _compose() -> void:
	add_backdrop()
	add_chrome()
	_cell_ramp(_at(0, 0))
	_cell_set_at(_at(1, 0))
	_cell_keys(_at(2, 0))
	_cell_fade(_at(3, 0))
	_cell_type_on(_at(0, 1))
	_cell_switch_text(_at(1, 1))
	_cell_wipe_retype(_at(2, 1))
	_cell_sweep(_at(3, 1))
	_cell_grow_line(_at(0, 2))
	_cell_retract_line(_at(1, 2))
	_cell_converge_line(_at(2, 2))
	_cell_collapse_line(_at(3, 2))
	_cell_settle(_at(0, 3))
	_cell_pop_in(_at(1, 3))
	_cell_flicker(_at(2, 3))
	_cell_blink(_at(3, 3))


func _choreograph(_motion: VtChoreography) -> void:
	for motion in _cells:
		motion.set_tempo(tempo)
		_loop = maxf(_loop, motion.end_time())


func loop_length() -> float:
	return _loop


func seek(time: float) -> void:
	super(time)
	var looped := wrapped_time(time)
	for motion in _cells:
		motion.apply(looped)


func _at(column: int, row: int) -> Vector2:
	return Vector2(COLUMNS[column], ROWS[row])


## 开一格：标上方法名，给一份新的时间表（已经标好一轮到哪结束）
func _open_cell(at: Vector2, method: String) -> VtChoreography:
	label_above(method, Rect2(at, Vector2.ZERO))
	var motion := VtChoreography.new()
	mark_loop(motion, LOOP_END)
	_cells.append(motion)
	return motion


func _line_style() -> StringName:
	return pick(VtTokens.STYLE_CONSOLE_NARROW, VtTokens.STYLE_DARK_TAG_SUB)


func _puck(at: Vector2) -> VtPrintBox:
	var track := VtLeadLine.new()
	track.position = at + Vector2(0.0, PUCK_TRACK_Y)
	track.length = CELL_WIDTH
	track.color = Color(ink_soft(), TRACK_OPACITY)
	add_child(track)
	var puck := VtPrintBox.new()
	puck.box_size = Vector2.ONE * PUCK_SIDE
	puck.fill = ink()
	# 轨道线宽 2，小方块的中线压在线的中线上
	puck.position = at + Vector2(0.0, PUCK_TRACK_Y + (VtTokens.LINE_WIDTH_LEAD - PUCK_SIDE) * 0.5)
	add_child(puck)
	return puck


func _lead(at: Vector2, y: float) -> VtLeadLine:
	var line := VtLeadLine.new()
	line.position = at + Vector2(0.0, y)
	line.length = CELL_WIDTH
	line.color = ink_soft()
	add_child(line)
	return line


func _diagonal(at: Vector2) -> VtStrokeMark:
	var mark := VtStrokeMark.new()
	mark.path = PackedVector2Array(DIAGONAL)
	mark.width = DIAGONAL_WIDTH
	mark.color = ink_soft()
	mark.position = at
	add_child(mark)
	return mark


# ---- 第一行：任意属性 ----


func _cell_ramp(at: Vector2) -> void:
	var motion := _open_cell(at, "ramp")
	var puck := _puck(at)
	var x := puck.position.x
	motion.ramp(puck, ^"position:x", T0, 1.2, x, x + CELL_WIDTH - PUCK_SIDE, VtChoreography.Ease.IN_OUT_CUBIC)


func _cell_set_at(at: Vector2) -> void:
	var motion := _open_cell(at, "set_at")
	var puck := _puck(at)
	var x := puck.position.x
	var far := CELL_WIDTH - PUCK_SIDE
	motion.set_at(puck, T0, {"position:x": x + far * 0.5})
	motion.set_at(puck, T0 + 0.5, {"position:x": x + far})
	motion.set_at(puck, T0 + 1.0, {"position:x": x + far * 0.25})
	motion.set_at(puck, T0 + 1.5, {"position:x": x + far * 0.75})


func _cell_keys(at: Vector2) -> void:
	var motion := _open_cell(at, "keys")
	var arc := VtRingArc.new()
	arc.color = ink()
	arc.tail_angle = -90.0
	arc.head_radius = ARC_HEAD_DOT
	arc.position = at + ARC_CENTER
	# 开始之前看不见
	arc.modulate.a = 0.0
	add_child(arc)
	# 量出来的不规则曲线就是这样写的：一串 [时刻, 值]
	motion.keys(arc, ^"radius", [[T0, 76.0], [T0 + 0.16, 58.0], [T0 + 0.4, 44.0], [T0 + 0.9, 38.0], [T0 + 1.6, 36.0]])
	motion.keys(arc, ^"head_angle", [[T0, -90.0], [T0 + 0.3, 20.0], [T0 + 0.9, 170.0], [T0 + 1.6, 262.0]])
	motion.set_at(arc, T0, {"modulate:a": 1.0})


func _cell_fade(at: Vector2) -> void:
	var motion := _open_cell(at, "fade")
	var words := text(WORDS_FADE, _line_style(), at + Vector2(0.0, TEXT_BASELINE))
	words.modulate.a = 0.0
	motion.fade(words, T0, 0.4, 0.0, 1.0)
	motion.fade(words, T0 + 1.5, VtTokens.TEXT_FADE_OUT_SEC, 1.0, 0.0, VtChoreography.Ease.IN_QUART)


# ---- 第二行：字 ----


func _cell_type_on(at: Vector2) -> void:
	var motion := _open_cell(at, "type_on")
	var words := text(WORDS_B, _line_style(), at + Vector2(0.0, TEXT_BASELINE))
	words.reveal = 0.0
	motion.type_on(words, T0)


func _cell_switch_text(at: Vector2) -> void:
	var motion := _open_cell(at, "switch_text")
	var words := text(WORDS_A, _line_style(), at + Vector2(0.0, TEXT_BASELINE))
	words.reveal = 0.0
	motion.type_on(words, T0)
	motion.switch_text(words, T0 + 1.3, WORDS_B)


func _cell_wipe_retype(at: Vector2) -> void:
	var motion := _open_cell(at, "wipe_retype")
	var style := pick(VtTokens.STYLE_STATUS, VtTokens.STYLE_DARK_FILE)
	var lines: Array[VtFlatText] = []
	for i in RETYPE_LINES.size():
		var line := text(RETYPE_LINES[i], style, at + Vector2(0.0, RETYPE_BASELINE + RETYPE_STEP * i))
		line.reveal = 0.0
		motion.type_on(line, T0 + 0.12 * i)
		lines.append(line)
	# 要在这几行别的轨道都加完以后调
	motion.wipe_retype(lines, T0 + 1.3, T0 + 1.7, 0.2)


func _cell_sweep(at: Vector2) -> void:
	var motion := _open_cell(at, "sweep")
	text(WORDS_SWEEP, pick(VtTokens.STYLE_HEADLINE_SUB, VtTokens.STYLE_DARK_NO), at + Vector2(SWEEP_TEXT_INSET, SWEEP_TEXT_BASELINE))
	var bar := _lead(at, SWEEP_BAR_TOP)
	bar.thickness = SWEEP_BAR_HEIGHT
	bar.color = ink()
	bar.head = 0.0
	motion.sweep(bar, T0, 0.7, 0.45)


# ---- 第三行：线 ----


func _cell_grow_line(at: Vector2) -> void:
	var motion := _open_cell(at, "grow_line")
	var line := _lead(at, PUCK_TRACK_Y)
	line.head = 0.0
	motion.grow_line(line, T0, 0.9)


func _cell_retract_line(at: Vector2) -> void:
	var motion := _open_cell(at, "retract_line")
	var line := _lead(at, PUCK_TRACK_Y)
	motion.retract_line(line, T0 + 0.5)


func _cell_converge_line(at: Vector2) -> void:
	var motion := _open_cell(at, "converge_line")
	var mark := _diagonal(at)
	# 缺口先占满整条线（什么都看不见），再收到中点
	mark.gap_from = 0.0
	mark.gap_to = 1.0
	motion.converge_line(mark, T0, 1.4, ^"gap_from", ^"gap_to", 0.0, 1.0, 0.5)


func _cell_collapse_line(at: Vector2) -> void:
	var motion := _open_cell(at, "collapse_line")
	var mark := _diagonal(at)
	motion.collapse_line(mark, T0 + 0.5, 1.26, ^"tail", ^"head", 0.0, 1.0, 0.5)


# ---- 第四行：方块、闪 ----


func _cell_settle(at: Vector2) -> void:
	var motion := _open_cell(at, "settle")
	var tile := VtFloatTile.new()
	tile.tile_size = Vector2.ONE * TILE_SIDE
	tile.fill_color = VtTokens.COLOR_DARK_TILE if dark else VtTokens.COLOR_TILE_INK
	tile.border_width = TILE_DARK_BORDER if dark else 0.0
	tile.position = at + TILE_CENTER
	# 开始之前看不见
	tile.modulate.a = 0.0
	add_child(tile)
	motion.settle(tile, T0, 0.9, 2.2, deg_to_rad(-22.0), 0.3, 0.0)


func _cell_pop_in(at: Vector2) -> void:
	var motion := _open_cell(at, "pop_in")
	var holder := Node2D.new()
	holder.position = at + POP_CENTER
	holder.modulate.a = 0.0
	add_child(holder)
	text(WORDS_POP, pick(VtTokens.STYLE_HEADLINE_SUB, VtTokens.STYLE_DARK_NO), Vector2(0.0, POP_BASELINE), holder, HORIZONTAL_ALIGNMENT_CENTER)
	motion.pop_in(holder, T0, 0.6, 2.0, ^"scale", ^"modulate:a")


func _cell_flicker(at: Vector2) -> void:
	var motion := _open_cell(at, "flicker")
	var frame := VtCornerMarks.new()
	frame.position = at + FRAME.position
	frame.size = FRAME.size
	if dark:
		frame.color = ink()
	add_child(frame)
	var corners: Array[NodePath] = [^"opacity_top_left", ^"opacity_bottom_right", ^"opacity_top_right", ^"opacity_bottom_left"]
	for i in corners.size():
		frame.set_indexed(corners[i], 0.0)
		motion.flicker(frame, T0 + FRAME_STAGGER * i, VtTokens.FLICKER_IN, corners[i])
	motion.flicker(frame, T0 + 1.7, VtTokens.FLICKER_OUT)


func _cell_blink(at: Vector2) -> void:
	var motion := _open_cell(at, "blink")
	var bar := VtPrintBox.new()
	bar.box_size = BLINK_BAR.size
	bar.fill = ink() if dark else VtTokens.COLOR_TILE_INK
	bar.text = WORDS_BLINK
	bar.text_color = inverse()
	bar.text_origin = BLINK_TEXT_ORIGIN
	bar.position = at + BLINK_BAR.position
	add_child(bar)
	motion.blink(bar, T0 + 0.6)
	motion.blink(bar, T0 + 1.9)
