extends VtFlatLayer
## 23.84–28.2s 的平面层（docs/lab-notes/R0-foundation.md）：文案、位置、时间表都是这段原片量出来的，时间是原片的秒数。
## 原片一帧 0.04s，f001 = 23.84s。

const BRAND_TITLE := "RHINE LAB"
const BRAND_LINE := "SYNTHESIZE INFORMATION"
const BRAND_SUB := "ANALYSIS"
const BRAND_SUB_MARK := "OS"
const FOOTER_PREFIX := "POWERED BY"
const FOOTER_MARK := "RHINE LAB"
const SELECTING_TEXT := "SELECTING FILES.."
const SELECTING_TEXT_DONE := "SELECTING FILES..."
const FILE_TEXT := "FILE NUMBER: X–001"
const CAPTION_TEXT := "編號:X-001"

## 控制台字的位置（基线）：两段字的左端不同
const SELECTING_POSITION := Vector2(1008.0, 536.0)
const FILE_POSITION := Vector2(971.0, 536.0)
## 两组角标框（方块外沿）
const FILE_FRAME := Rect2(942.0, 472.0, 370.0, 104.0)
const SIDE_FRAME := Rect2(80.0, 472.0, 370.0, 104.0)
## 横向引线：从框的左边缘一直到舞台右边
const LEAD_POSITION := Vector2(942.0, 599.0)

## 省略号打完第三个点
const T_DOTS_DONE := 23.96
## SELECTING 硬切，FILE NUMBER 开始打字
const T_SWITCH := 24.48
## 字幕切入、切出
const T_CAPTION_IN := 24.84
const T_CAPTION_OUT := 27.80
## 角标退场闪烁、引线退场、文字淡出，同时开始
const T_EXIT := 26.64
## 角标偶尔闪一下：[哪组, 哪个角, 开始时刻]
const CORNER_FLICKERS := [
	[&"file", ^"opacity_top_right", 23.72],
	[&"side", ^"opacity_bottom_left", 23.92],
	[&"side", ^"opacity_bottom_right", 24.44],
	[&"side", ^"opacity_top_left", 24.72],
	[&"side", ^"opacity_bottom_left", 25.08],
	[&"file", ^"opacity_bottom_right", 25.40],
	[&"file", ^"opacity_top_right", 25.80],
	[&"side", ^"opacity_bottom_right", 26.04],
]

var _console: VtFlatText
var _file_frame: VtCornerMarks
var _side_frame: VtCornerMarks
var _lead: VtLeadLine
var _caption: VtFlatText


func _compose() -> void:
	var wordmark := VtWordmark.new()
	wordmark.position = PvLayout.WORDMARK_ORIGIN
	wordmark.lines = [
		VtWordmark.line(PvLayout.WORDMARK_BASELINES[0], BRAND_TITLE, VtTokens.STYLE_WORDMARK_TITLE, "", &"", PvLayout.WORDMARK_TITLE_NUDGE),
		VtWordmark.line(PvLayout.WORDMARK_BASELINES[1], BRAND_LINE, VtTokens.STYLE_WORDMARK_LINE),
		VtWordmark.line(PvLayout.WORDMARK_BASELINES[2], BRAND_SUB, VtTokens.STYLE_WORDMARK_SUB, BRAND_SUB_MARK, VtTokens.STYLE_WORDMARK_SUB_BOLD),
	]
	add_child(wordmark)

	var footer := VtFooterMark.new()
	footer.position = PvLayout.FOOTER_ANCHOR
	footer.prefix = FOOTER_PREFIX
	footer.mark = FOOTER_MARK
	add_child(footer)

	_side_frame = _add_frame(SIDE_FRAME)
	# 左边这组原片只有三个角
	_side_frame.opacity_top_right = 0.0
	_file_frame = _add_frame(FILE_FRAME)

	_lead = VtLeadLine.new()
	_lead.position = LEAD_POSITION
	_lead.length = VtTokens.STAGE_SIZE.x - LEAD_POSITION.x
	add_child(_lead)

	_console = VtFlatText.new()
	_console.text = SELECTING_TEXT
	_console.style = VtTokens.STYLE_CONSOLE
	_console.position = SELECTING_POSITION
	add_child(_console)

	_caption = VtFlatText.new()
	_caption.text = CAPTION_TEXT
	_caption.style = VtTokens.STYLE_CAPTION
	_caption.align = HORIZONTAL_ALIGNMENT_CENTER
	_caption.position = PvLayout.CAPTION_ANCHOR
	_caption.modulate.a = 0.0
	add_child(_caption)


func _choreograph(motion: VtChoreography) -> void:
	motion.set_at(_console, T_DOTS_DONE, {"text": SELECTING_TEXT_DONE})
	motion.switch_text(_console, T_SWITCH, FILE_TEXT, {"position": FILE_POSITION, "style": VtTokens.STYLE_CONSOLE_WIDE})

	var frames := {&"file": _file_frame, &"side": _side_frame}
	for entry: Array in CORNER_FLICKERS:
		motion.flicker(frames[entry[0]], entry[2], VtTokens.FLICKER_IN, entry[1], true)

	motion.set_at(_caption, T_CAPTION_IN, {"modulate:a": 1.0})
	motion.set_at(_caption, T_CAPTION_OUT, {"modulate:a": 0.0})

	motion.flicker(_file_frame, T_EXIT, VtTokens.FLICKER_OUT)
	motion.flicker(_side_frame, T_EXIT, VtTokens.FLICKER_OUT)
	motion.retract_line(_lead, T_EXIT)
	motion.fade(_console, T_EXIT, VtTokens.TEXT_FADE_OUT_SEC, 1.0, 0.0, VtChoreography.Ease.IN_QUART)


func _add_frame(rect: Rect2) -> VtCornerMarks:
	var frame := VtCornerMarks.new()
	frame.position = rect.position
	frame.size = rect.size
	add_child(frame)
	return frame
