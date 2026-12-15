class_name VtWordmark
extends Control
## 字标组：多行字标，每行一段左对齐的字，可选再加一段贴右边的字。文案全部外部传入。节点位置是块的左上角。

## 每行一个字典，用 VtWordmark.line() 造
var lines: Array[Dictionary] = []:
	set(value):
		lines = value
		queue_redraw()
## 块宽，右边那段字贴着这个宽度（默认值是 1:38 和 24–28s 量的）
@export var block_width: float = 267.0:
	set(value):
		block_width = value
		queue_redraw()


## baseline 基线（相对块顶）。right 留空时这行只有左边一段。left_nudge 是左边那段字的水平微调（px）
static func line(baseline: float, left: String, left_style: StringName, right: String = "", right_style: StringName = &"", left_nudge: float = 0.0) -> Dictionary:
	return {"baseline": baseline, "left": left, "left_style": left_style, "right": right, "right_style": right_style, "left_nudge": left_nudge}


func _draw() -> void:
	for row: Dictionary in lines:
		var baseline: float = row["baseline"]
		_draw_span(row["left"], row["left_style"], row["left_nudge"], baseline)
		var right: String = row["right"]
		if not right.is_empty():
			var right_style: StringName = row["right_style"]
			var width := VtTokens.text_font(right_style).get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1.0, VtTokens.text_size(right_style)).x
			_draw_span(right, right_style, block_width - width, baseline)


func _draw_span(span: String, style: StringName, x: float, baseline: float) -> void:
	draw_string(VtTokens.text_font(style), Vector2(x, baseline), span, HORIZONTAL_ALIGNMENT_LEFT, -1.0, VtTokens.text_size(style), VtTokens.text_color(style))
