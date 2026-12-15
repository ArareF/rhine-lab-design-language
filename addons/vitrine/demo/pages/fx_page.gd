extends VtDemoPage
## 平面元件 · 故障与虚焦：整块虚焦（VtDefocusGroup）、整块跟着故障走（VtGlitchGroup）、噪点条（VtNoiseBar）、读屏幕的故障层（VtScreenGlitch）。
## 同一份样张摆几遍，每遍给不同的参数，参数写在样张下面。这一页是定格的：参数只看时间，动起来的样子在时间表里逐格给。

# ---- 第一行：整块虚焦，四个状态 ----
const DEFOCUS_TOP := 284.0
const DEFOCUS_COLUMNS: Array[float] = [500.0, 845.0, 1190.0, 1535.0]
## [说明, 模糊, 拖影, 偏色量]
const DEFOCUS_STATES: Array[Array] = [
	["blur 0", 0.0, Vector2.ZERO, 0.0],
	["blur 6", 6.0, Vector2.ZERO, 0.0],
	["streak 70, 0", 0.0, Vector2(70.0, 0.0), 0.0],
	["blur 5    tint_amount 0.7", 5.0, Vector2.ZERO, 0.7],
]
const DEFOCUS_TINT := Color8(90, 175, 200)
## 文字的范围算不进 CanvasGroup，边距要给够
const DEFOCUS_MARGIN := 340.0
## 样张：一行字、一条线、一个小方块（相对样张左上角）
const SAMPLE_TEXT := "SECTION A"
const SAMPLE_BASELINE := 40.0
const SAMPLE_LINE_Y := 60.0
const SAMPLE_LINE_LENGTH := 280.0
const SAMPLE_BLOCK := Rect2(0.0, 76.0, 44.0, 14.0)
const SAMPLE_HEIGHT := 90.0
## 参数说明的基线在样张下面多远
const STATE_NOTE_DROP := 30.0

# ---- 第二行：跟着故障走的一块（两个状态）、噪点条 ----
const GLITCH_TOP := 490.0
const GLITCH_COLUMNS: Array[float] = [500.0, 960.0]
## [说明, 种子, 行错位, 三通道错开, 拖影, 竖向糊]
const GLITCH_STATES: Array[Array] = [
	["apply( 1, 0, 5, 0 )", 1.0, 0.0, 5.0, 0.0, 0.0],
	["apply( 4, 36, 3, 50, 6 )", 4.0, 36.0, 3.0, 50.0, 6.0],
]
const GLITCH_TITLE := "SECTION A"
const GLITCH_LINE := "INTERNAL INDEX OF THE ARCHIVE"
const GLITCH_TITLE_BASELINE := 44.0
const GLITCH_LINE_BASELINE := 76.0
const GLITCH_HEIGHT := 84.0
## 暗底上的墨和纸：VtGlitchGroup 默认的是亮底深墨
const GLITCH_DARK_PAPER := 0.02
const NOISE_COLUMN := 1420.0
const NOISE_TEXT := "SECTION A"
const NOISE_BASELINE := 52.0
## 噪点条盖住字的下半截
const NOISE_RECT := Rect2(-8.0, 30.0, 400.0, 34.0)

# ---- 第三行：读屏幕的故障层，三个窗口 ----
const SCREEN_TOP := 690.0
const SCREEN_COLUMNS: Array[float] = [500.0, 960.0, 1420.0]
const SCREEN_SIZE := Vector2(400.0, 170.0)
const WINDOW_LIGHT: Array[Array] = [["#DAD5D0", "#D5CFC9"], ["#D3CDC6", "#CCC5BD"]]
const WINDOW_DARK: Array[Array] = [["#151514", "#111110"], ["#0F0F0E", "#0B0B0A"]]
const WINDOW_TEXT := "X-000"
const WINDOW_TEXT_AT := Vector2(28.0, 78.0)
const WINDOW_HATCH := Rect2(268.0, 28.0, 104.0, 64.0)
const WINDOW_LINE_AT := Vector2(28.0, 112.0)
const WINDOW_LINE_LENGTH := 344.0
const WINDOW_NOTE := "FILE NUMBER: X-000"
const WINDOW_NOTE_BASELINE := 142.0
## [说明, 属性表]
const SCREEN_STATES: Array[Array] = [
	["slice_px 44    rgb_px 5", {"slice_px": 44.0, "slice_seed": 3.0, "rgb_px": 5.0}],
	["smear 90, 0    warp 16", {"smear": Vector2(90.0, 0.0), "warp": 16.0, "slice_seed": 1.0}],
	["invert 1    gain 0.85", {"invert": 1.0, "gain": 0.85}],
]


func _compose() -> void:
	add_backdrop()
	add_chrome()
	_compose_defocus()
	_compose_glitch_groups()
	_compose_noise_bar(Vector2(NOISE_COLUMN, GLITCH_TOP))
	_compose_screen_glitch()


func _compose_defocus() -> void:
	label("VtDefocusGroup", Vector2(DEFOCUS_COLUMNS[0], DEFOCUS_TOP - LABEL_RISE))
	for i in DEFOCUS_STATES.size():
		var state: Array = DEFOCUS_STATES[i]
		var at := Vector2(DEFOCUS_COLUMNS[i], DEFOCUS_TOP)
		var group := VtDefocusGroup.new()
		group.fit_margin = DEFOCUS_MARGIN
		group.clear_margin = DEFOCUS_MARGIN
		group.position = at
		add_child(group)
		_add_sample(group)
		group.blur = state[1]
		group.streak = state[2]
		group.tint = DEFOCUS_TINT
		group.tint_amount = state[3]
		_state_note(state[0], at + Vector2(0.0, SAMPLE_HEIGHT + STATE_NOTE_DROP))


func _add_sample(parent: Node) -> void:
	text(SAMPLE_TEXT, pick(VtTokens.STYLE_HEADLINE_SUB, VtTokens.STYLE_DARK_NO), Vector2(0.0, SAMPLE_BASELINE), parent)
	var line := VtLeadLine.new()
	line.position = Vector2(0.0, SAMPLE_LINE_Y)
	line.length = SAMPLE_LINE_LENGTH
	line.color = ink_soft()
	parent.add_child(line)
	var block := VtPrintBox.new()
	block.box_size = SAMPLE_BLOCK.size
	block.fill = ink()
	block.position = SAMPLE_BLOCK.position
	parent.add_child(block)


func _compose_glitch_groups() -> void:
	label("VtGlitchGroup", Vector2(GLITCH_COLUMNS[0], GLITCH_TOP - LABEL_RISE))
	for i in GLITCH_STATES.size():
		var state: Array = GLITCH_STATES[i]
		var at := Vector2(GLITCH_COLUMNS[i], GLITCH_TOP)
		var group := VtGlitchGroup.new()
		if dark:
			group.ink = VtTokens.COLOR_DARK_INK
			group.paper = GLITCH_DARK_PAPER
		add_child(group)
		text(GLITCH_TITLE, pick(VtTokens.STYLE_WORDMARK_TITLE, VtTokens.STYLE_DARK_WORDMARK_TITLE), at + Vector2(0.0, GLITCH_TITLE_BASELINE), group)
		text(GLITCH_LINE, pick(VtTokens.STYLE_WORDMARK_LINE, VtTokens.STYLE_DARK_WORDMARK_LINE), at + Vector2(0.0, GLITCH_LINE_BASELINE), group)
		group.apply(state[1], state[2], state[3], state[4], state[5])
		_state_note(state[0], at + Vector2(0.0, GLITCH_HEIGHT + STATE_NOTE_DROP))


func _compose_noise_bar(at: Vector2) -> void:
	text(NOISE_TEXT, pick(VtTokens.STYLE_HEADLINE, VtTokens.STYLE_DARK_NUMBER), at + Vector2(0.0, NOISE_BASELINE))
	var bar := VtNoiseBar.new()
	bar.position = at + NOISE_RECT.position
	bar.size = NOISE_RECT.size
	add_child(bar)
	label("VtNoiseBar", at - Vector2(0.0, LABEL_RISE))
	_state_note("seed_value 0", at + Vector2(0.0, GLITCH_HEIGHT + STATE_NOTE_DROP))


func _compose_screen_glitch() -> void:
	label("VtScreenGlitch", Vector2(SCREEN_COLUMNS[0], SCREEN_TOP - LABEL_RISE))
	for i in SCREEN_STATES.size():
		var state: Array = SCREEN_STATES[i]
		var at := Vector2(SCREEN_COLUMNS[i], SCREEN_TOP)
		_add_window(at)
		# 故障层读它前面已经画好的画面：只铺在这一个窗口上，就只动这一块
		var glitch := VtScreenGlitch.add_to(self)
		glitch.position = at
		glitch.size = SCREEN_SIZE
		var values: Dictionary = state[1]
		for property: String in values:
			glitch.set(property, values[property])
		_state_note(state[0], at + Vector2(0.0, SCREEN_SIZE.y + STATE_NOTE_DROP))


## 给故障层看的一小块画面：底色样张、一行大字、斜线块、一条线、一行小字
func _add_window(at: Vector2) -> void:
	var swatch := VtGradientBackdrop.new()
	swatch.size = SCREEN_SIZE
	var grid: Array[PackedColorArray] = []
	for row: Array in WINDOW_DARK if dark else WINDOW_LIGHT:
		grid.append(PackedColorArray([Color(row[0] as String), Color(row[1] as String)]))
	swatch.grid = grid
	swatch.position = at
	add_child(swatch)
	text(WINDOW_TEXT, pick(VtTokens.STYLE_HEADLINE, VtTokens.STYLE_DARK_NUMBER), at + WINDOW_TEXT_AT)
	var hatch := VtHatchBlock.new()
	hatch.box_size = WINDOW_HATCH.size
	hatch.color = VtTokens.COLOR_DARK_ORANGE if dark else VtTokens.COLOR_SIGNAL_ORANGE
	hatch.position = at + WINDOW_HATCH.position
	add_child(hatch)
	var line := VtLeadLine.new()
	line.position = at + WINDOW_LINE_AT
	line.length = WINDOW_LINE_LENGTH
	line.color = ink_soft()
	add_child(line)
	text(WINDOW_NOTE, pick(VtTokens.STYLE_FOOTER, VtTokens.STYLE_DARK_FILE), at + Vector2(WINDOW_TEXT_AT.x, WINDOW_NOTE_BASELINE))


## 样张下面的参数说明：比类名小字再淡一档
func _state_note(words: String, at: Vector2) -> void:
	label(words, at).modulate.a = NOTE_OPACITY
