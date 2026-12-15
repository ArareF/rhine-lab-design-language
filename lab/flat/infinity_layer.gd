class_name InfinityLayer
extends VtFlatLayer
## 202.84–239.52s 的平面层（docs/lab-notes/R5-infinity.md）：字标、页脚、四个引线标注、长条、字幕、结尾的故障和全黑。文案、位置、时间表都是这段原片量出来的，时间是原片的秒数。

const BRAND_TITLE := "RHINE LAB"
const BRAND_LINE := "SYNTHESIZE INFORMATION"
const BRAND_SUB := "ANALYSIS"
const BRAND_SUB_MARK := "OS"
const FOOTER_PREFIX := "POWERED BY"
const FOOTER_MARK := "RHINE LAB"

## 字幕：[文案, 进, 出]，都是硬切。最后一条延续到下一幕
const CAPTIONS := [
	["除以上五大科研科", 200.6, 204.0],  # 200.6 是这条字幕真正的开始，单独播从 202.84 起看不出；串全片时叠化期间就靠这一条
	["萊茵生命還設有商務科", 204.0, 206.48],
	["防衛科", 206.8, 207.88],
	["工程科", 208.36, 209.68],
	["人力資源考察科四大事務科", 209.96, 212.68],
	["分別負責對接與公關", 213.56, 217.4],
	["研發設施安保、科研人員保全", 217.64, 220.28],
	["內部保密工作以及異常事態處理", 220.52, 223.56],
	["萊茵生命科研設施的設計建造和機械領域的相關研究", 224.0, 227.4],
	["以及人力資源管理", 227.56, 230.08],
	["萊茵生命鼓勵科研人員自主立項", 230.6, 233.76],
	["自由研究", 233.8, 237.44],
	["因此機構中開展的各類項目數不勝數", 237.48, 300.0],
]

# ---- 字标、页脚（和开场同一套入场，整体晚 207.36s）----
const WORDMARK_STARTS: Array[float] = [212.4, 212.48, 212.56]
const WORDMARK_SLIDE := 300.0
const WORDMARK_SLIDE_SEC := 1.15
const WORDMARK_FADE_SEC := 0.12
const T_FOOTER_TYPE := 212.44
const FOOTER_TYPE_SEC := 0.64

# ---- 引线标注：[黑条字, 标题, 副文字, 圆点, 拐点, 横线另一端, 黑条左上角, 开始时刻] ----
const CHIP_TEXT := "SERVICES SECT."
const CALLOUTS := [
	[["BUSINESS SECTION"], ["PUBLIC AFFAIRS AND COMMUNICATIONS"],
		Vector2(525.0, 636.0), Vector2(381.0, 530.0), Vector2(115.0, 530.0), Vector2(115.0, 475.0), 212.4],
	[["DEFENSE SECTION"], ["R&D AND RELATED PERSONNEL SECURITY,", "INFORMATION DISCLOSURE, EMERGENCIES HANDLING"],
		Vector2(955.0, 503.0), Vector2(807.0, 612.0), Vector2(549.0, 612.0), Vector2(549.0, 554.0), 213.2],
	[["ENGINEERING SECTION"], ["MECHANICAL DESIGN AND ROBOTICS OF R&D EQUIPMENT"],
		Vector2(1201.0, 369.0), Vector2(1344.0, 263.0), Vector2(1671.0, 263.0), Vector2(1346.0, 205.0), 215.0],
	[["HUMAN RESOURCES", "INVESTIGATION SECTION"], ["HUMAN RESOURCES MANAGEMENT"],
		Vector2(1318.0, 634.0), Vector2(1463.0, 745.0), Vector2(1813.0, 745.0), Vector2(1464.0, 658.0), 215.76],
]
## 引线：指数收敛（0.2s 走 66%，0.4s 走 88%）
const LINE_SEC := 1.28
## 角标、黑条、字相对开始时刻
const BRACKET_SEC := 0.3
const CHIP_DELAY := 0.5
const CHIP_GROW_SEC := 0.3
const CHIP_TYPE_DELAY := 0.56
const CHIP_CHARS_PER_SEC := 28.0
const TITLE_DELAY := 0.84
const TITLE_CHARS_PER_SEC := 19.0
const BODY_DELAY := 1.5
const BODY_CHARS_PER_SEC := 44.0
## 全部标注一起淡出（量的不透明度：标题最深的像素从 1 升到 236）
const CALLOUT_OUT_KEYS := [[230.8, 1.0], [231.0, 0.94], [231.2, 0.91], [231.28, 0.81], [231.44, 0.73], [231.5, 0.67], [231.56, 0.55], [231.68, 0.5], [231.76, 0.41], [231.84, 0.37], [231.92, 0.28], [232.0, 0.25], [232.2, 0.14], [232.4, 0.06], [232.6, 0.0]]

# ---- RHINE LAB.LLC. 长条 ----
const BAR_TEXT := "RHINE LAB.LLC."
const BAR_RECT := Rect2(1016.0, 541.0, 350.0, 22.0)
const BAR_TEXT_AT := Vector2(1037.0, 557.0)
const BAR_RING_CENTER := Vector2(1391.0, 553.0)
const BAR_RING_RADIUS := 9.0
const BAR_RING_WIDTH := 4.0
const BAR_RING_DOT := 4.5
const T_BAR_IN := 214.0
const BAR_GROW_SEC := 1.5
const BAR_TYPE_SEC := 0.4
const T_BAR_RING := 215.6

# ---- 结尾的故障：一帧一格（0.04s）。[洗的颜色 r g b, 洗的比例, 拖影, 三通道错开, 行错位, 扫描线, 噪点]，第一格是 238.60。洗色和扫描线按帧量的（整屏底色、横线幅度、Logo 和底的对比），其余看帧定的 ----
const T_GLITCH := 238.6
const GLITCH_TABLE := [
	[1.000, 1.000, 1.000, 0.35, 6.0, 2.0, 0.0, 0.122, 0],
	[0.999, 0.986, 1.000, 0.79, 40.0, 3.0, 4.0, 0.231, 0],
	[0.964, 0.952, 0.977, 0.96, 40.0, 4.0, 8.0, 0.169, 0],
	[0.953, 0.945, 0.962, 0.98, 40.0, 8.0, 14.0, 0.110, 0.005],
	[0.956, 0.948, 0.945, 0.94, 30.0, 10.0, 12.0, 0.075, 0.005],
	[0.946, 0.938, 0.936, 0.88, 24.0, 10.0, 10.0, 0.024, 0.01],
	[0.948, 0.940, 0.941, 0.73, 10.0, 4.0, 5.0, 0.024, 0.005],
	[0.947, 0.940, 0.939, 0.77, 8.0, 3.0, 3.0, 0.024, 0],
	[0.966, 0.958, 0.992, 0.47, 6.0, 2.0, 3.0, 0.098, 0],
	[1.000, 1.000, 1.000, 0.64, 30.0, 2.0, 2.0, 0.255, 0],
	[0.999, 0.996, 1.000, 0.73, 44.0, 2.0, 2.0, 0.192, 0],
	[0.956, 0.944, 0.970, 0.95, 40.0, 8.0, 10.0, 0.114, 0.005],
	[0.937, 0.929, 0.934, 0.98, 40.0, 6.0, 12.0, 0.031, 0.005],
	[0.935, 0.927, 0.937, 0.77, 12.0, 10.0, 6.0, 0.027, 0.015],
	[0.935, 0.927, 0.937, 0.76, 12.0, 10.0, 8.0, 0.027, 0.015],
	[0.934, 0.926, 0.946, 0.54, 6.0, 6.0, 3.0, 0.027, 0.02],
	[0.971, 0.963, 0.980, 0.71, 8.0, 3.0, 2.0, 0.118, 0.005],
	[0.961, 0.958, 1.000, 0.74, 12.0, 2.0, 2.0, 0.192, 0],
	[1.000, 1.000, 1.000, 0.47, 10.0, 2.0, 2.0, 0.200, 0.005],
	[0.997, 1.000, 1.000, 0.46, 20.0, 2.0, 2.0, 0.000, 0.005],
	[0.977, 0.969, 0.979, 0.45, 30.0, 2.0, 2.0, 0.004, 0.015],
	[0.944, 0.936, 0.934, 0.59, 40.0, 2.0, 3.0, 0.008, 0.02],
	[0.940, 0.932, 0.926, 0.81, 40.0, 2.0, 3.0, 0.012, 0.02],
]
## 字标拖开的时候竖向也糊（读成模糊条），是拖影的这个比例
const BRAND_SOFT_RATIO := 0.14
## 故障之前两边的竖条慢慢亮起来
const T_SIDE_IN := 237.9
const SIDE_IN_SEC := 0.7
const SIDE_MAX := 0.05
## 239.52 硬切全黑（字幕还在）
const T_BLACK := 239.52



var _captions: Array[VtFlatText] = []
var _callouts: Array[VtLeadCallout] = []
var _bar_group: Control
var _bar: VtLeadLine
var _bar_text: VtFlatText
var _bar_ring: VtRingArc
var _bar_dot: VtRingArc
var _brand: VtGlitchGroup
var _word_lines: Array[VtWordmark] = []
var _footer: VtFooterMark
var _black: ColorRect


func _compose() -> void:
	for spec: Array in CALLOUTS:
		var callout := VtLeadCallout.new()
		callout.chip_text = CHIP_TEXT
		callout.title_lines = PackedStringArray(spec[0])
		callout.body_lines = PackedStringArray(spec[1])
		callout.anchor = spec[2]
		callout.elbow = spec[3]
		callout.line_end = spec[4]
		callout.chip_at = spec[5]
		add_child(callout)
		_callouts.append(callout)
	_compose_bar()
	_black = ColorRect.new()
	_black.size = VtTokens.STAGE_SIZE
	_black.color = Color.BLACK
	_black.visible = false
	_compose_brand()
	add_child(_black)
	for entry: Array in CAPTIONS:
		var caption := VtFlatText.new()
		caption.text = entry[0]
		caption.style = VtTokens.STYLE_CAPTION
		caption.align = HORIZONTAL_ALIGNMENT_CENTER
		caption.position = PvLayout.CAPTION_ANCHOR
		caption.modulate.a = 0.0
		add_child(caption)
		_captions.append(caption)


func _compose_bar() -> void:
	_bar_group = Control.new()
	add_child(_bar_group)
	_bar = VtLeadLine.new()
	_bar.position = BAR_RECT.position
	_bar.length = BAR_RECT.size.x
	_bar.thickness = BAR_RECT.size.y
	_bar.color = VtTokens.COLOR_VALUE_BAR
	_bar.head = 0.0
	_bar_group.add_child(_bar)
	_bar_text = VtFlatText.new()
	_bar_text.text = BAR_TEXT
	_bar_text.style = VtTokens.STYLE_VALUE_BAR
	_bar_text.position = BAR_TEXT_AT
	_bar_text.reveal = 0.0
	_bar_group.add_child(_bar_text)
	_bar_ring = VtRingArc.new()
	_bar_ring.position = BAR_RING_CENTER
	_bar_ring.radius = BAR_RING_RADIUS
	_bar_ring.thickness = BAR_RING_WIDTH
	_bar_ring.tail_angle = 0.0
	_bar_ring.head_angle = 360.0
	_bar_ring.color = VtTokens.COLOR_RING_WHITE
	_bar_ring.modulate.a = 0.0
	_bar_group.add_child(_bar_ring)
	_bar_dot = VtRingArc.new()
	_bar_dot.position = BAR_RING_CENTER
	_bar_dot.radius = 0.0
	_bar_dot.head_radius = BAR_RING_DOT
	_bar_dot.color = VtTokens.COLOR_RING_WHITE
	_bar_dot.modulate.a = 0.0
	_bar_group.add_child(_bar_dot)


func _compose_brand() -> void:
	_brand = VtGlitchGroup.new()
	add_child(_brand)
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
		_brand.add_child(line)
		_word_lines.append(line)
	_footer = VtFooterMark.new()
	_footer.position = PvLayout.FOOTER_ANCHOR
	_footer.prefix = FOOTER_PREFIX
	_footer.mark = FOOTER_MARK
	_footer.reveal = 0.0
	_footer.modulate.a = 0.0
	_brand.add_child(_footer)


func _choreograph(motion: VtChoreography) -> void:
	for i in CAPTIONS.size():
		motion.set_at(_captions[i], CAPTIONS[i][1], {"modulate:a": 1.0})
		motion.set_at(_captions[i], CAPTIONS[i][2], {"modulate:a": 0.0})
	for i in _word_lines.size():
		var line := _word_lines[i]
		motion.fade(line, WORDMARK_STARTS[i], WORDMARK_FADE_SEC, 0.0, 1.0)
		motion.ramp(line, ^"position", WORDMARK_STARTS[i], WORDMARK_SLIDE_SEC, PvLayout.WORDMARK_ORIGIN + Vector2(WORDMARK_SLIDE, 0.0), PvLayout.WORDMARK_ORIGIN, VtChoreography.Ease.OUT_QUART)
	motion.set_at(_footer, T_FOOTER_TYPE, {"modulate:a": 1.0})
	motion.ramp(_footer, ^"reveal", T_FOOTER_TYPE, FOOTER_TYPE_SEC, 0.0, 1.0)
	for i in _callouts.size():
		_choreograph_callout(motion, _callouts[i], CALLOUTS[i][6])
	# 长条
	motion.ramp(_bar, ^"head", T_BAR_IN, BAR_GROW_SEC, 0.0, 1.0, VtChoreography.Ease.OUT_CUBIC)
	motion.ramp(_bar_text, ^"reveal", T_BAR_IN, BAR_TYPE_SEC, 0.0, 1.0)
	motion.flicker(_bar_ring, T_BAR_RING, VtTokens.FLICKER_IN)
	motion.flicker(_bar_dot, T_BAR_RING, VtTokens.FLICKER_IN)
	motion.keys(_bar_group, ^"modulate:a", CALLOUT_OUT_KEYS)
	motion.set_at(_black, T_BLACK, {"visible": true})
	_black.visible = false


func _choreograph_callout(motion: VtChoreography, callout: VtLeadCallout, start: float) -> void:
	callout.line_head = 0.0
	callout.dot_opacity = 0.0
	callout.bracket_open = 0.0
	callout.chip_grow = 0.0
	callout.chip_reveal = 0.0
	callout.title_reveal = 0.0
	callout.body_reveal = 0.0
	motion.flicker(callout, start, VtTokens.FLICKER_IN, ^"dot_opacity")
	motion.ramp(callout, ^"line_head", start, LINE_SEC, 0.0, 1.0, VtChoreography.Ease.OUT_EXPO)
	motion.ramp(callout, ^"bracket_open", start + VtTokens.FRAME_SEC, BRACKET_SEC, 0.0, 1.0, VtChoreography.Ease.OUT_CUBIC)
	motion.ramp(callout, ^"chip_grow", start + CHIP_DELAY, CHIP_GROW_SEC, 0.0, 1.0, VtChoreography.Ease.OUT_CUBIC)
	motion.ramp(callout, ^"chip_reveal", start + CHIP_TYPE_DELAY, CHIP_TEXT.length() / CHIP_CHARS_PER_SEC, 0.0, 1.0)
	var title_chars := 0
	for line: String in callout.title_lines:
		title_chars += line.length()
	motion.ramp(callout, ^"title_reveal", start + TITLE_DELAY, title_chars / TITLE_CHARS_PER_SEC, 0.0, 1.0)
	var body_chars := 0
	for line: String in callout.body_lines:
		body_chars += line.length()
	motion.ramp(callout, ^"body_reveal", start + BODY_DELAY, body_chars / BODY_CHARS_PER_SEC, 0.0, 1.0)
	motion.keys(callout, ^"modulate:a", CALLOUT_OUT_KEYS)


func seek(time: float) -> void:
	super.seek(time)
	var row := glitch_row(time)
	if row.is_empty():
		_brand.apply(0.0, 0.0, 0.0, 0.0, 0.0)
	else:
		_brand.apply(glitch_seed(time), row[6], row[5], row[4], row[4] * BRAND_SOFT_RATIO)


## 这一刻故障表的那一行，没有故障时是空的
static func glitch_row(time: float) -> Array:
	if time < T_GLITCH - VtChoreography.TIME_EPSILON or time >= T_BLACK - VtChoreography.TIME_EPSILON:
		return []
	var cell := int((time - T_GLITCH + VtChoreography.TIME_EPSILON) / VtTokens.FRAME_SEC)
	return GLITCH_TABLE[mini(cell, GLITCH_TABLE.size() - 1)]


## 每格换一次
static func glitch_seed(time: float) -> float:
	return floorf((time - T_GLITCH + VtChoreography.TIME_EPSILON) / VtTokens.FRAME_SEC) + 1.0
