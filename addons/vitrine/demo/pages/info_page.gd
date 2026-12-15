extends VtDemoPage
## 平面元件 · 信息组件：标签、方框条、进度条、文件框、警告框、名牌、引线标注、扫过的字、字距动画的字、点列、小圆环。
## 三列四行。每格的类名小字在展品顶上，文案都是中性的占位词。

## 三列的左边、四行展品的顶
const COLUMNS: Array[float] = [500.0, 960.0, 1420.0]
const ROWS: Array[float] = [284.0, 420.0, 652.0, 880.0]

# ---- 第一行 ----
const CHIP_OUTLINE_TEXT := "SEARCHING"
const CHIP_FILL_TEXT := "SECTION A"
const CHIP_FILL_OFFSET := 190.0
const CHIP_FILL_BODY := Vector2(118.0, 16.0)
const CHIP_FILL_LEAD := Vector2(6.0, 16.0)
const CHIP_FILL_GAP := 4.0
const CHIP_FILL_INSET := 10.0
## 标签条：实心的、描边的
const BAR_SIZE := Vector2(190.0, 38.0)
const BAR_TEXT := "SECTION A"
const BAR_TEXT_ORIGIN := Vector2(14.0, 27.0)
const BAR_OUTLINE_OFFSET := 210.0
const BAR_OUTLINE_TEXT := "INDEX 01"
const BAR_OUTLINE_WIDTH := 2.0
## 进度条：描边框外扩半个线宽，线才压在条的边上
const PROGRESS_SIZE := Vector2(312.0, 12.0)
const PROGRESS_OUTLINE := 2.0
const PROGRESS_FILLED := 0.62
const PROGRESS_TOP := 14.0
const PROGRESS_NOTE := "TWO VtPrintBox, ONE DRIVEN BY open_x"
## 说明那行字的基线在进度条下面多远
const PROGRESS_NOTE_DROP := 30.0

# ---- 第二行 ----
const FILE_BOX_SIZE := Vector2(400.0, 110.0)
const FILE_LINES: Array[String] = ["FILE NUMBER: X-000", "CLEARANCE: STANDARD USE", "RELATED ARCHIVE: NONE"]
const FILE_TEXT_ORIGIN := Vector2(42.0, 36.0)
const FILE_LINE_STEP := 27.0
const WARNING_TEXT := "WARNING"
const WARNING_WIDTH := 400.0
## 警告框的节点位置是框的中心：框上面还有三角
const WARNING_CENTER := Vector2(200.0, 132.0)
const NAME_ROLE := "SECTION DIRECTOR"
const NAME_PERSON := "NAME HERE"
const NAME_DEGREE_BOLD := "PH.D."
const NAME_DEGREE := "FIELD OF STUDY"
const NAME_MARK_CAPTION := "MARK"
const NAME_RULE_LENGTH := 436.0
const NAME_EXTENT := Vector2(436.0, 110.0)

# ---- 第三行 ----
## 引线标注：位置都相对这一格的左上角
const CALLOUT_CHIP_AT := Vector2(21.0, 20.0)
const CALLOUT_LINE_Y := 75.0
const CALLOUT_ELBOW_X := 287.0
const CALLOUT_ANCHOR := Vector2(392.0, 150.0)
const CALLOUT_CHIP_TEXT := "SECTION A"
const CALLOUT_TITLE: Array[String] = ["SAMPLE SECTION"]
const CALLOUT_BODY: Array[String] = ["A SHORT DESCRIPTION OF WHAT THE DOT", "POINTS AT, IN ONE OR TWO LINES"]
const CALLOUT_EXTENT := Vector2(400.0, 156.0)
## 暗色页的角标：亮色页是比底亮一点的白，暗色页也只比底亮一点。两条边是叠着画的，颜色要不透明
const CALLOUT_DARK_BRACKET := Color("#343433")
## 扫过的字：字的基线、黑条全开时的范围、盖到哪
const SWEEP_TEXT := "SECTION A"
const SWEEP_TEXT_AT := Vector2(14.0, 48.0)
const SWEEP_BAR := Rect2(0.0, 0.0, 336.0, 62.0)
const SWEEP_HEAD := 0.56
const TRACKED_TEXT := "PERMISSION AUTHORIZED"
const TRACKED_TRACKING := 5.0
const TRACKED_BASELINE := 38.0

# ---- 第四行 ----
const PAGER_OFFSET := Vector2(8.0, 12.0)
const RING_OFFSET := Vector2(20.0, 12.0)
const RING_RADIUS := 12.0
const RING_SPACING := 44.0
const RING_LINE := 3.0


func _compose() -> void:
	add_backdrop()
	add_chrome()
	_compose_chips(_cell(0, 0))
	_compose_bars(_cell(1, 0))
	_compose_progress(_cell(2, 0))
	_compose_file_box(_cell(0, 1))
	_compose_warning(_cell(1, 1))
	_compose_name_tag(_cell(2, 1))
	_compose_callout(_cell(0, 2))
	_compose_sweep(_cell(1, 2))
	_compose_tracked(_cell(2, 2))
	_compose_small(_cell(0, 3), _cell(1, 3))


func _cell(column: int, row: int) -> Vector2:
	return Vector2(COLUMNS[column], ROWS[row])


func _compose_chips(at: Vector2) -> void:
	var outline := VtTagChip.new()
	var extent := Vector2(CHIP_FILL_OFFSET + CHIP_FILL_LEAD.x + CHIP_FILL_GAP + CHIP_FILL_BODY.x, outline.body_size.y)
	outline.text = CHIP_OUTLINE_TEXT
	outline.position = at
	add_child(outline)
	var filled := VtTagChip.new()
	filled.kind = VtTagChip.Kind.FILL
	filled.text = CHIP_FILL_TEXT
	filled.style = VtTokens.STYLE_CALLOUT_CHIP
	filled.body_size = CHIP_FILL_BODY
	filled.lead_size = CHIP_FILL_LEAD
	filled.lead_gap = CHIP_FILL_GAP
	filled.text_inset = CHIP_FILL_INSET
	filled.position = at + Vector2(CHIP_FILL_OFFSET, (outline.body_size.y - CHIP_FILL_BODY.y) * 0.5)
	add_child(filled)
	if dark:
		# 描边的：框和字都换白。实心的：条换白，字换成底色
		outline.color = ink()
		outline.text_color_override = ink()
		filled.color = ink()
		filled.text_color_override = inverse()
	label_above("VtTagChip", Rect2(at, extent))


func _compose_bars(at: Vector2) -> void:
	var solid := VtPrintBox.new()
	solid.box_size = BAR_SIZE
	solid.fill = ink() if dark else VtTokens.COLOR_TILE_INK
	solid.text = BAR_TEXT
	solid.text_color = inverse()
	solid.text_origin = BAR_TEXT_ORIGIN
	solid.position = at
	add_child(solid)
	var outlined := VtPrintBox.new()
	outlined.box_size = BAR_SIZE
	outlined.fill = ink_soft()
	outlined.outline_width = BAR_OUTLINE_WIDTH
	outlined.text = BAR_OUTLINE_TEXT
	outlined.text_color = ink_soft()
	outlined.text_origin = BAR_TEXT_ORIGIN
	outlined.position = at + Vector2(BAR_OUTLINE_OFFSET, 0.0)
	add_child(outlined)
	label_above("VtPrintBox", Rect2(at, BAR_SIZE))


func _compose_progress(at: Vector2) -> void:
	var top := at + Vector2(0.0, PROGRESS_TOP)
	var frame := VtPrintBox.new()
	frame.box_size = PROGRESS_SIZE + Vector2.ONE * PROGRESS_OUTLINE
	frame.fill = ink()
	frame.outline_width = PROGRESS_OUTLINE
	frame.position = top - Vector2.ONE * PROGRESS_OUTLINE * 0.5
	add_child(frame)
	var solid := VtPrintBox.new()
	solid.box_size = PROGRESS_SIZE
	solid.fill = ink()
	solid.open_x = PROGRESS_FILLED
	solid.position = top
	add_child(solid)
	label_above("PROGRESS BAR", Rect2(at, PROGRESS_SIZE))
	label(PROGRESS_NOTE, top + Vector2(0.0, PROGRESS_SIZE.y + PROGRESS_NOTE_DROP)).modulate.a = NOTE_OPACITY


func _compose_file_box(at: Vector2) -> void:
	var box := VtFileBox.new()
	box.box_size = FILE_BOX_SIZE
	box.color = ink()
	box.position = at
	add_child(box)
	var style := pick(VtTokens.STYLE_FOOTER, VtTokens.STYLE_DARK_FILE)
	for i in FILE_LINES.size():
		text(FILE_LINES[i], style, at + FILE_TEXT_ORIGIN + Vector2(0.0, FILE_LINE_STEP * i))
	label_above("VtFileBox", Rect2(at, FILE_BOX_SIZE))


func _compose_warning(at: Vector2) -> void:
	var warning := VtWarningBox.new()
	warning.text = WARNING_TEXT
	warning.box_width = WARNING_WIDTH
	warning.position = at + WARNING_CENTER
	add_child(warning)
	label_above("VtWarningBox", Rect2(at, Vector2.ZERO))


func _compose_name_tag(at: Vector2) -> void:
	var tag := VtNameTag.new()
	tag.role = NAME_ROLE
	tag.person = NAME_PERSON
	tag.degree_bold = NAME_DEGREE_BOLD
	tag.degree = NAME_DEGREE
	tag.mark_caption = NAME_MARK_CAPTION
	tag.rule_length = NAME_RULE_LENGTH
	tag.position = at
	if dark:
		# 方块只比底亮一点，长线和大名字是白的，身份和学位暗一档
		tag.box_color = VtTokens.COLOR_DARK_TILE
		tag.rule_color = ink()
		tag.person_color_override = ink()
		tag.role_color_override = ink_soft()
		tag.degree_color_override = ink_soft()
	add_child(tag)
	label_above("VtNameTag", Rect2(at, NAME_EXTENT))


func _compose_callout(at: Vector2) -> void:
	var callout := VtLeadCallout.new()
	callout.chip_text = CALLOUT_CHIP_TEXT
	callout.title_lines = PackedStringArray(CALLOUT_TITLE)
	callout.body_lines = PackedStringArray(CALLOUT_BODY)
	callout.chip_at = at + CALLOUT_CHIP_AT
	callout.line_end = at + Vector2(CALLOUT_CHIP_AT.x, CALLOUT_LINE_Y)
	callout.elbow = at + Vector2(CALLOUT_ELBOW_X, CALLOUT_LINE_Y)
	callout.anchor = at + CALLOUT_ANCHOR
	if dark:
		callout.line_color = ink_soft()
		callout.dot_color = ink()
		callout.bracket_color = CALLOUT_DARK_BRACKET
		callout.chip_color = ink()
		callout.chip_text_color_override = inverse()
		callout.title_color_override = ink()
		callout.body_color_override = ink_soft()
	add_child(callout)
	label_above("VtLeadCallout", Rect2(at, CALLOUT_EXTENT))


func _compose_sweep(at: Vector2) -> void:
	var sweep := VtSweepLabel.new()
	sweep.text = SWEEP_TEXT
	sweep.style = pick(VtTokens.STYLE_HEADLINE_LIGHT, VtTokens.STYLE_DARK_NUMBER)
	sweep.text_position = SWEEP_TEXT_AT
	sweep.bar_rect = SWEEP_BAR
	sweep.bar_color = ink()
	sweep.inverse_color = inverse()
	sweep.head = SWEEP_HEAD
	sweep.position = at
	add_child(sweep)
	label_above("VtSweepLabel", Rect2(at, SWEEP_BAR.size))


func _compose_tracked(at: Vector2) -> void:
	var tracked := VtTrackedText.new()
	tracked.text = TRACKED_TEXT
	tracked.style = pick(VtTokens.STYLE_CONSOLE_LIGHT_LARGE, VtTokens.STYLE_DARK_LABEL)
	tracked.tracking = TRACKED_TRACKING
	# 节点位置是这行字的中点：按全文宽度加上字距算出来，左端才对得上这一列
	var width := text_width(TRACKED_TEXT, tracked.style) + TRACKED_TRACKING * (TRACKED_TEXT.length() - 1)
	tracked.position = at + Vector2(width * 0.5, TRACKED_BASELINE)
	add_child(tracked)
	label_above("VtTrackedText", Rect2(at, Vector2.ZERO))


func _compose_small(pager_at: Vector2, ring_at: Vector2) -> void:
	var pager := VtDotPager.new()
	pager.position = pager_at + PAGER_OFFSET
	add_child(pager)
	label_above("VtDotPager", Rect2(pager_at, Vector2.ZERO))
	var rings := VtRingRow.new()
	rings.radius = RING_RADIUS
	rings.spacing = RING_SPACING
	rings.line_width = RING_LINE
	if dark:
		# 暗色那一组没有黄绿
		rings.color = ink()
	rings.position = ring_at + RING_OFFSET
	add_child(rings)
	label_above("VtRingRow", Rect2(ring_at, Vector2.ZERO))
