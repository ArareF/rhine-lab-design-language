extends VtFlatLayer
## 28.2–46.36s 的平面层（docs/lab-notes/R1-archive.md）：文案、位置、时间表都是这段原片量出来的，时间是原片的秒数。

const BRAND_TITLE := "RHINE LAB"
const BRAND_LINE := "SYNTHESIZE INFORMATION"
const BRAND_SUB := "ANALYSIS"
const BRAND_SUB_MARK := "OS"
const FOOTER_PREFIX := "POWERED BY"
const FOOTER_MARK := "RHINE LAB"
const CONSOLE_LABEL := "CONFIDENTIALITY:"
const CONSOLE_VALUE := "BUSINESS USE"

## 控制台字的基线、左端
const CONSOLE_LABEL_POSITION := Vector2(1203.0, 521.0)
const CONSOLE_VALUE_POSITION := Vector2(1423.0, 521.0)

## 控制台字：标签 28.16 开始打，值 29.64 开始打，一起淡出
const T_LABEL_TYPE := 28.18
const T_VALUE_TYPE := 29.64
const CONSOLE_VALUE_CHARS_PER_SEC := 30.0
const T_CONSOLE_FADE := 30.9
## 最后一条字幕接到下一幕，切出时刻串联时再定，先给一个到不了的时刻
const CAPTION_OPEN_END := 99.0
## 字幕：[文案, 切入, 切出, 字样]。硬切，没有淡入淡出
const CAPTIONS := [
	["保密性:一般商業用途", 28.52, 30.96, VtTokens.STYLE_CAPTION],
	["載入中", 32.04, 32.76, VtTokens.STYLE_CAPTION_ITALIC],
	["載入成功", 33.48, 34.96, VtTokens.STYLE_CAPTION_ITALIC],
	["萊茵生命有限公司", 36.12, 38.08, VtTokens.STYLE_CAPTION],
	["扎根於哥倫比亞", 38.08, 39.52, VtTokens.STYLE_CAPTION],
	["總部位於移動城市特里蒙", 39.52, 42.76, VtTokens.STYLE_CAPTION],
	["是一家廣泛涉及了臨床醫療", 42.76, CAPTION_OPEN_END, VtTokens.STYLE_CAPTION],
]

var _label: VtFlatText
var _value: VtFlatText
var _captions: Array[VtFlatText] = []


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

	_label = _add_console(CONSOLE_LABEL, CONSOLE_LABEL_POSITION)
	_value = _add_console(CONSOLE_VALUE, CONSOLE_VALUE_POSITION)

	for entry: Array in CAPTIONS:
		var caption := VtFlatText.new()
		caption.text = entry[0]
		caption.style = entry[3]
		caption.align = HORIZONTAL_ALIGNMENT_CENTER
		caption.position = PvLayout.CAPTION_ANCHOR
		caption.modulate.a = 0.0
		add_child(caption)
		_captions.append(caption)


func _choreograph(motion: VtChoreography) -> void:
	motion.type_on(_label, T_LABEL_TYPE)
	motion.type_on(_value, T_VALUE_TYPE, CONSOLE_VALUE_CHARS_PER_SEC)
	motion.fade(_label, T_CONSOLE_FADE, VtTokens.TEXT_FADE_OUT_SEC, 1.0, 0.0, VtChoreography.Ease.IN_QUART)
	motion.fade(_value, T_CONSOLE_FADE, VtTokens.TEXT_FADE_OUT_SEC, 1.0, 0.0, VtChoreography.Ease.IN_QUART)
	for i in CAPTIONS.size():
		var entry: Array = CAPTIONS[i]
		motion.set_at(_captions[i], entry[1], {"modulate:a": 1.0})
		motion.set_at(_captions[i], entry[2], {"modulate:a": 0.0})


func _add_console(text_value: String, at: Vector2) -> VtFlatText:
	var text_node := VtFlatText.new()
	text_node.text = text_value
	text_node.style = VtTokens.STYLE_CONSOLE_NARROW
	text_node.position = at
	text_node.reveal = 0.0
	add_child(text_node)
	return text_node
