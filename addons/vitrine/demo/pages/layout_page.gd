extends VtDemoPage
## 平面元件 · 固定版面：每一屏都在同一个位置的那几样（字标、页脚、竖轨、左栏、角标框、引线、字幕），加一张字样表。
## 字标、页脚、竖轨就是每页都有的那一套（add_chrome），这一页只是给它们标上类名。

## 字样表：[字样, 样张]。亮暗各一组：暗色那组是库里现成的暗色字样，字号是另一套。
## 亮色的字样要原样放到暗底上，用 VtFlatText.color_override（这一页角标框里那行字就是）
const SPECIMEN_LIGHT: Array[Array] = [
	[VtTokens.STYLE_HEADLINE, "STYLE_HEADLINE", "SECTION A"],
	[VtTokens.STYLE_HEADLINE_SUB, "STYLE_HEADLINE_SUB", "INTERNAL INDEX"],
	[VtTokens.STYLE_CONSOLE, "STYLE_CONSOLE", "SELECTING FILES..."],
	[VtTokens.STYLE_CONSOLE_NARROW, "STYLE_CONSOLE_NARROW", "CLEARANCE: STANDARD USE"],
	[VtTokens.STYLE_CONSOLE_LIGHT, "STYLE_CONSOLE_LIGHT", "ACCESS PERMISSION REQUIRED"],
	[VtTokens.STYLE_STATUS, "STYLE_STATUS", "STATUS: READY"],
]
const SPECIMEN_DARK: Array[Array] = [
	[VtTokens.STYLE_DARK_HEADLINE_MID, "STYLE_DARK_HEADLINE_MID", "SECTION A"],
	[VtTokens.STYLE_DARK_NO, "STYLE_DARK_NO", "NO. X-000"],
	[VtTokens.STYLE_DARK_CALLOUT, "STYLE_DARK_CALLOUT", "SELECTING FILES..."],
	[VtTokens.STYLE_DARK_TAG_SUB, "STYLE_DARK_TAG_SUB", "CLEARANCE: STANDARD USE"],
	[VtTokens.STYLE_DARK_LABEL, "STYLE_DARK_LABEL", "ACCESS PERMISSION REQUIRED"],
	[VtTokens.STYLE_DARK_FILE, "STYLE_DARK_FILE", "STATUS: READY"],
]
## 字样表：类名小字的基线、第一行样张的顶、字样名那一列和样张那一列的 x、行与行之间的空
const SPECIMEN_LABEL := Vector2(500.0, 268.0)
const SPECIMEN_TOP := 296.0
const SPECIMEN_NAME_X := 500.0
const SPECIMEN_SAMPLE_X := 820.0
const SPECIMEN_ROW_GAP := 22.0
## 大写字母的高度大约是字号的这么多：一行占多高按它算
const CAP_HEIGHT_RATIO := 0.72

## 角标框（方块外沿）、框里的控制台字（基线）、框下面的引线
const FRAME := Rect2(1010.0, 706.0, 370.0, 104.0)
const FRAME_TEXT := Vector2(1039.0, 770.0)
const FRAME_WORDS := "FILE NUMBER: X-000"
const LEAD_Y := 833.0
const LEAD_LABEL := Vector2(1440.0, 817.0)
## 底色和这一页自己的说明
const NOTE_AT := Vector2(500.0, 728.0)
const NOTE_STEP := 28.0
const NOTES: Array[String] = [
	"VtGradientBackdrop    THE PAGE BACKDROP",
	"VtFlatLayer    THE ROOT OF THIS PAGE",
]
## 字幕：位置和原片一样，贴底居中
const CAPTION_AT := Vector2(961.0, 1047.0)
const CAPTION_WORDS := "字幕在此"
const CAPTION_LABEL_GAP := 28.0
## 左栏两个小标签的文案
const COLUMN_TAGS: Array[String] = ["SECTION INDEX", "DATA STREAM"]
## 固定版面几样的类名小字
const WORDMARK_LABEL := Vector2(60.0, 256.0)
const COLUMN_LABEL := Vector2(45.0, 852.0)
const RAIL_LABEL := Vector2(450.0, 852.0)
const FOOTER_LABEL := Vector2(1861.0, 934.0)


func _compose() -> void:
	add_backdrop()
	_compose_column()
	add_chrome()
	label("VtWordmark", WORDMARK_LABEL)
	label("VtFooterMark", FOOTER_LABEL, self, HORIZONTAL_ALIGNMENT_RIGHT)
	label("VtSideRail", RAIL_LABEL)
	_compose_specimen()
	_compose_frame()
	for i in NOTES.size():
		label(NOTES[i], NOTE_AT + Vector2(0.0, NOTE_STEP * i))
	text(CAPTION_WORDS, VtTokens.STYLE_CAPTION, CAPTION_AT, self, HORIZONTAL_ALIGNMENT_CENTER)
	var caption_width := text_width(CAPTION_WORDS, VtTokens.STYLE_CAPTION)
	label("VtFlatText    STYLE_CAPTION", CAPTION_AT + Vector2(caption_width * 0.5 + CAPTION_LABEL_GAP, 0.0))


## 左栏：位置是它自己「版面」属性的默认值（整个舞台上的绝对位置）
func _compose_column() -> void:
	var column := VtConsoleColumn.new()
	column.tag_texts = PackedStringArray(COLUMN_TAGS)
	if dark:
		column.ink_color = ink()
		column.tag_color = ink()
		column.tag_text_color_override = inverse()
	add_child(column)
	label("VtConsoleColumn", COLUMN_LABEL)


func _compose_specimen() -> void:
	label("VtFlatText", SPECIMEN_LABEL)
	var top := SPECIMEN_TOP
	for row: Array in SPECIMEN_DARK if dark else SPECIMEN_LIGHT:
		var style: StringName = row[0]
		var cap := VtTokens.text_size(style) * CAP_HEIGHT_RATIO
		var baseline := top + cap
		label(row[1], Vector2(SPECIMEN_NAME_X, baseline))
		text(row[2], style, Vector2(SPECIMEN_SAMPLE_X, baseline))
		top = baseline + SPECIMEN_ROW_GAP


func _compose_frame() -> void:
	var frame := VtCornerMarks.new()
	frame.position = FRAME.position
	frame.size = FRAME.size
	add_child(frame)
	var words := text(FRAME_WORDS, VtTokens.STYLE_CONSOLE_WIDE, FRAME_TEXT)
	if dark:
		frame.color = ink()
		words.color_override = ink()
	label_above("VtCornerMarks", FRAME)
	var lead := VtLeadLine.new()
	lead.position = Vector2(FRAME.position.x, LEAD_Y)
	lead.length = VtTokens.STAGE_SIZE.x - FRAME.position.x
	lead.color = ink_soft()
	add_child(lead)
	label("VtLeadLine", LEAD_LABEL)
