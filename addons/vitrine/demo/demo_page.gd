class_name VtDemoPage
extends VtFlatLayer
## 展示场景的一页。入口（gallery.gd）只管四件事：装哪一页、亮暗、节奏、时钟。接口说明在 demo/README.md。
## 一页就是一个平面层（VtFlatLayer）：_compose 里摆元件，_choreograph 里写时间表，画面只由 seek 给的时间决定。
## 有 3D 内容的页再覆盖 _compose_3d，返回的节点由这里放进舞台的 3D 视口，换页时跟着一起清掉。
## 这个文件里还有各页共用的东西：展示场景自己的版面位置、亮暗两套墨色、类名小字。

# ---- 入口在进树之前设好，进树以后不再改（切亮暗、切节奏都是重装这一页）----
## 所在的舞台。3D 页从这里拿 view_3d、film、graded
var stage: VtStage
var dark: bool = false
## 第几页、一共几页、页名（大写的英文占位词）
var page_number: int = 1
var page_count: int = 1
var page_title: String = ""
var page_note: String = ""

# ---- 展示场景自己的版面（库不带"元件摆在舞台哪里"，使用方自己定；这里照 1080p 的习惯位置给一套）----
const WORDMARK_ORIGIN := Vector2(60.0, 120.0)
## 字标三行的基线（相对块顶）
const WORDMARK_BASELINES: Array[float] = [36.0, 60.0, 97.0]
const FOOTER_ANCHOR := Vector2(1861.0, 967.0)
const RAIL_X := 430.0
## 内容区：竖轨右边、页脚上面
const CONTENT := Rect2(500.0, 120.0, 1361.0, 780.0)
## 类名小字的基线在展品顶上多远
const LABEL_RISE := 16.0
## 类名小字的不透明度
const LABEL_OPACITY := 0.62
## 参数说明这类更次要的小字，再淡一档
const NOTE_OPACITY := 0.45
## 竖轨指示块：第一页的位置、每页往下走多少
const RAIL_INDICATOR_TOP := 138.0
const RAIL_INDICATOR_STEP := 38.0
## 暗色页的竖轨线：白压到多淡
const RAIL_DARK_OPACITY := 0.4

const BRAND_TITLE := "VITRINE"
const BRAND_LINE := "DESIGN LANGUAGE LIBRARY"
const BRAND_SUB := "GALLERY"
const FOOTER_MARK := "VITRINE DEMO"

## 这一轮走到哪的那条线：左端、线顶的 y，底线的不透明度
const LOOP_LINE_AT := Vector2(500.0, 214.0)
const LOOP_LINE_REST_OPACITY := 0.16
const TEMPO_NAMES: Array[String] = ["ORIGINAL TEMPO", "INTERACTIVE TEMPO"]

var _content_3d: Node3D
var _loop_line: VtLeadLine


func _ready() -> void:
	super()
	# 时钟归入口：不自己走
	set_process(false)
	# 节奏在 super 里才定下来，一轮多长这时才准
	_add_loop_readout()
	_content_3d = _compose_3d()
	if _content_3d != null:
		stage.view_3d.add_child(_content_3d)


func _exit_tree() -> void:
	if _content_3d != null:
		_content_3d.queue_free()
		_content_3d = null


## 子类（3D 页）：建 3D 内容，返回根节点（自带相机和 WorldEnvironment）。平面页不用管
func _compose_3d() -> Node3D:
	return null


## 一轮多长（秒，按当前节奏）。0 表示这一页不动。默认是时间表从 0 到最后一条轨道结束
func loop_length() -> float:
	return maxf(choreography.end_time(), 0.0)


## 入口给的是从这一页开始算的秒数，这里折回一轮之内
func seek(time: float) -> void:
	var looped := wrapped_time(time)
	super(looped)
	if _loop_line != null:
		_loop_line.head = looped / loop_length()


func wrapped_time(time: float) -> float:
	var length := loop_length()
	return fposmod(time, length) if length > 0.0 else time


## 在时间表上标出一轮到哪结束：最后一步做完以后停到 end 秒再重来。一轮从 0 秒算起，第一条轨道之前的那段等待两种节奏一样长。
## 标记是一条不改任何东西的硬切轨道，有了它交互节奏才会按库的规则把最后这段停顿压到 INTERACTIVE_MAX_HOLD_SEC 以内
func mark_loop(motion: VtChoreography, end: float) -> void:
	motion.set_at(self, end, {"visible": true})


# ---- 亮暗两套 ----


## 主墨色：亮底深墨，暗底白
func ink() -> Color:
	return VtTokens.COLOR_DARK_INK if dark else VtTokens.COLOR_INK_DEEP


## 次一档的墨色：线、框
func ink_soft() -> Color:
	return VtTokens.COLOR_DARK_DIM if dark else VtTokens.COLOR_INK_CONSOLE


## 压在实心墨色块上的反白字：亮底是白字；暗底的实心块是白的，字用底色
func inverse() -> Color:
	return VtTokens.COLOR_DARK_BG_EDGE if dark else VtTokens.COLOR_CAPTION


## 亮暗各取一个字样
func pick(light_style: StringName, dark_style: StringName) -> StringName:
	return dark_style if dark else light_style


# ---- 各页共用的搭法 ----


## 铺满舞台的底色。平面页最先调；3D 页不调（底是 3D 的环境）
func add_backdrop() -> VtGradientBackdrop:
	var backdrop := VtGradientBackdrop.new()
	backdrop.size = VtTokens.STAGE_SIZE
	if dark:
		var edge := VtTokens.COLOR_DARK_BG_EDGE
		var mid := VtTokens.COLOR_DARK_BG_CENTER
		backdrop.grid = [PackedColorArray([edge, edge, edge]), PackedColorArray([edge, mid, edge]), PackedColorArray([edge, edge, edge])]
	add_child(backdrop)
	return backdrop


## 每页都有的固定版面：字标、页脚、竖轨、内容区的页名
func add_chrome() -> void:
	var wordmark := VtWordmark.new()
	wordmark.position = WORDMARK_ORIGIN
	# 块宽取第二行的宽度：第三行右边那段字贴着它
	wordmark.block_width = text_width(BRAND_LINE, VtTokens.STYLE_WORDMARK_LINE)
	wordmark.lines = [
		VtWordmark.line(WORDMARK_BASELINES[0], BRAND_TITLE, pick(VtTokens.STYLE_WORDMARK_TITLE, VtTokens.STYLE_DARK_WORDMARK_TITLE)),
		VtWordmark.line(WORDMARK_BASELINES[1], BRAND_LINE, pick(VtTokens.STYLE_WORDMARK_LINE, VtTokens.STYLE_DARK_WORDMARK_LINE)),
		VtWordmark.line(WORDMARK_BASELINES[2], BRAND_SUB, pick(VtTokens.STYLE_WORDMARK_SUB, VtTokens.STYLE_DARK_WORDMARK_SUB),
			"%02d" % page_number, pick(VtTokens.STYLE_WORDMARK_SUB_BOLD, VtTokens.STYLE_DARK_WORDMARK_SUB_BOLD)),
	]
	add_child(wordmark)

	var footer := VtFooterMark.new()
	footer.position = FOOTER_ANCHOR
	footer.prefix = "PAGE %02d / %02d" % [page_number, page_count]
	footer.mark = FOOTER_MARK
	footer.prefix_style = pick(VtTokens.STYLE_FOOTER, VtTokens.STYLE_DARK_FOOTER)
	footer.mark_style = pick(VtTokens.STYLE_FOOTER_BOLD, VtTokens.STYLE_DARK_FOOTER_BOLD)
	footer.dash_color = ink()
	add_child(footer)

	var rail := VtSideRail.new()
	rail.position = Vector2(RAIL_X, 0.0)
	rail.indicator_y = RAIL_INDICATOR_TOP + RAIL_INDICATOR_STEP * (page_number - 1)
	if dark:
		# 暗色那一组没有黄绿：线是压淡的白，指示块换橙
		rail.line_color = Color(VtTokens.COLOR_DARK_DIM, RAIL_DARK_OPACITY)
		rail.indicator_color = VtTokens.COLOR_DARK_ORANGE
	add_child(rail)

	# 页名和一行说明，基线对着字标的第一、二行
	text(page_title, pick(VtTokens.STYLE_WORDMARK_SUB, VtTokens.STYLE_DARK_WORDMARK_SUB), Vector2(CONTENT.position.x, WORDMARK_ORIGIN.y + WORDMARK_BASELINES[0]))
	if not page_note.is_empty():
		var note := text(page_note, pick(VtTokens.STYLE_WORDMARK_LINE, VtTokens.STYLE_DARK_WORDMARK_LINE), Vector2(CONTENT.position.x, WORDMARK_ORIGIN.y + WORDMARK_BASELINES[1] + 8.0))
		note.modulate.a = LABEL_OPACITY


## 会动的页（loop_length 大于 0）：页名右边写现在是哪种节奏、一轮多少秒，下面一条线走这一轮的进度
func _add_loop_readout() -> void:
	var length := loop_length()
	if length <= 0.0:
		return
	label("%s    LOOP %.2f S" % [TEMPO_NAMES[tempo], length], Vector2(CONTENT.end.x, WORDMARK_ORIGIN.y + WORDMARK_BASELINES[0]), self, HORIZONTAL_ALIGNMENT_RIGHT)
	var rest := VtLeadLine.new()
	rest.position = LOOP_LINE_AT
	rest.length = CONTENT.end.x - LOOP_LINE_AT.x
	rest.color = Color(ink_soft(), LOOP_LINE_REST_OPACITY)
	add_child(rest)
	_loop_line = VtLeadLine.new()
	_loop_line.position = LOOP_LINE_AT
	_loop_line.length = rest.length
	_loop_line.color = ink_soft()
	_loop_line.head = 0.0
	add_child(_loop_line)


## 一段字。at 是基线上的对齐点
func text(words: String, style: StringName, at: Vector2, parent: Node = self, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> VtFlatText:
	var node := VtFlatText.new()
	node.text = words
	node.style = style
	node.align = align
	node.position = at
	parent.add_child(node)
	return node


## 类名小字
func label(words: String, at: Vector2, parent: Node = self, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> VtFlatText:
	var node := text(words, pick(VtTokens.STYLE_FOOTER, VtTokens.STYLE_DARK_FOOTER), at, parent, align)
	node.modulate.a = LABEL_OPACITY
	return node


## 展品顶上的类名小字：rect 是展品的范围
func label_above(words: String, rect: Rect2, parent: Node = self) -> VtFlatText:
	return label(words, rect.position - Vector2(0.0, LABEL_RISE), parent)


func text_width(words: String, style: StringName) -> float:
	return VtTokens.text_font(style).get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, VtTokens.text_size(style)).x
