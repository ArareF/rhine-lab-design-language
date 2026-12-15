class_name VtTrackedText
extends Control
## 字距会动的一行字：字母逐个画，居中在节点位置（基线）。tracking 是每个字之间多加的宽度（px）。
## 字母乱序闪进来：reveal_time 是进场开始后的秒数，每个字在 0 到 reveal_spread 之间有自己的开始时刻，按 VtTokens.FLICKER_IN 逐格跳。文案外部传入。

@export var text: String = "":
	set(value):
		text = value
		queue_redraw()
@export var style: StringName = VtTokens.STYLE_CONSOLE:
	set(value):
		style = value
		queue_redraw()
@export var tracking: float = 0.0:
	set(value):
		tracking = value
		queue_redraw()
## 进场开始后的秒数。小于 0 时一个字都没有
@export var reveal_time: float = 1000.0:
	set(value):
		reveal_time = value
		queue_redraw()
## 最后一个字开始闪的时刻（秒）
@export var reveal_spread: float = 0.0:
	set(value):
		reveal_spread = value
		queue_redraw()

## 每个字的开始时刻用这个伪随机：同一个序号每次都一样，时间才能往回跳
const HASH_A := 12.9898
const HASH_B := 43758.5453


func _draw() -> void:
	var font := VtTokens.text_font(style)
	var font_size := VtTokens.text_size(style)
	var ink := VtTokens.text_color(style)
	var widths := PackedFloat32Array()
	var total := 0.0
	for i in text.length():
		widths.append(font.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x)
		total += widths[i]
	total += tracking * maxi(text.length() - 1, 0)
	var x := -total * 0.5
	for i in text.length():
		var opacity := _opacity_of(i)
		if opacity > 0.0:
			draw_string(font, Vector2(x, 0.0), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color(ink, ink.a * opacity))
		x += widths[i] + tracking


func _opacity_of(index: int) -> float:
	var start := reveal_spread * fposmod(sin((index + 1.0) * HASH_A) * HASH_B, 1.0)
	var cell := floori((reveal_time - start) / VtTokens.FRAME_SEC)
	if cell < 0:
		return 0.0
	return VtTokens.FLICKER_IN[cell] if cell < VtTokens.FLICKER_IN.size() else 1.0
