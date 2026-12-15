class_name VtFlatText
extends Control
## 平面层的一段文字：控制台小字、字幕都用它，字样从 VtTokens 取。节点位置是基线上的对齐点（左对齐是左端，居中是中点，右对齐是右端）。
## reveal 是逐字输入的进度（0–1），字数向上取整；对齐按全文宽度算，打字时字不会跳。
## 用 _draw 直接画字：基线就是量到的位置，不经过 Label 的版面。

## 文案，外部传入
@export_multiline var text: String = "":
	set(value):
		text = value
		queue_redraw()
## 字样名，VtTokens.STYLE_*
@export var style: StringName = VtTokens.STYLE_CONSOLE:
	set(value):
		style = value
		queue_redraw()
@export var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT:
	set(value):
		align = value
		queue_redraw()
## 逐字输入的进度
@export_range(0.0, 1.0) var reveal: float = 1.0:
	set(value):
		reveal = value
		queue_redraw()
## 字的颜色覆盖（可选，默认没设：颜色跟字样走）。同一个字样要放到暗底上、或者要换一种颜色时用
@export var color_override: Color = VtTokens.COLOR_FROM_STYLE:
	set(value):
		color_override = value
		queue_redraw()

## 浮点误差：进度正好落在字的边界上时不多出一个字
const REVEAL_EPSILON := 0.0001


func _draw() -> void:
	var count := ceili(text.length() * reveal - REVEAL_EPSILON)
	if count <= 0:
		return
	var font := VtTokens.text_font(style)
	var font_size := VtTokens.text_size(style)
	var origin := Vector2(_align_offset(font, font_size), 0.0)
	var shown := text.left(count)
	for layer: Array in VtTokens.text_halo(style):
		var halo := VtTokens.COLOR_CAPTION_HALO
		halo.a = layer[1]
		draw_string_outline(font, origin, shown, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, layer[0], halo)
	draw_string(font, origin, shown, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, VtTokens.text_color_or(style, color_override))


func _align_offset(font: Font, font_size: int) -> float:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	match align:
		HORIZONTAL_ALIGNMENT_CENTER:
			return -width * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT:
			return -width
	return 0.0
