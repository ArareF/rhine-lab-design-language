class_name VtTagChip
extends Control
## 小标签：前面一小块墨色，后面是描边框（SEARCHING）或实心条（反白小字）。节点位置是整个标签的左上角。文案外部传入。

enum Kind {
	OUTLINE, ## 细描边，墨色字
	FILL, ## 实心墨色条，反白字
}

@export var kind: Kind = Kind.OUTLINE:
	set(value):
		kind = value
		queue_redraw()
@export var text: String = "":
	set(value):
		text = value
		queue_redraw()
@export var style: StringName = VtTokens.STYLE_CHIP:
	set(value):
		style = value
		queue_redraw()
## 标签主体的尺寸（px），不含前面那一小块
@export var body_size: Vector2 = Vector2(128.0, 26.0):
	set(value):
		body_size = value
		queue_redraw()
## 前面那一小块的尺寸（px）和它离主体多远
@export var lead_size: Vector2 = Vector2(15.0, 13.0):
	set(value):
		lead_size = value
		queue_redraw()
@export var lead_gap: float = 0.0:
	set(value):
		lead_gap = value
		queue_redraw()
## 字离主体左边多远（px）
@export var text_inset: float = 18.0:
	set(value):
		text_inset = value
		queue_redraw()
## 逐字输入的进度
@export_range(0.0, 1.0) var reveal: float = 1.0:
	set(value):
		reveal = value
		queue_redraw()
## 主体（实心条或描边框，连同里面的字）的不透明度，前面那一小块不受影响。左栏黑条连闪时只闪主体
@export_range(0.0, 1.0) var body_opacity: float = 1.0:
	set(value):
		body_opacity = value
		queue_redraw()
## 前面那一小块、描边框或实心条的颜色（可选，默认亮底的墨色）：暗色模式换白
@export var color: Color = VtTokens.COLOR_INK_CONSOLE:
	set(value):
		color = value
		queue_redraw()
## 字的颜色覆盖（可选，默认没设：颜色跟字样走）。暗色模式的实心条是白的，字要换成深色
@export var text_color_override: Color = VtTokens.COLOR_FROM_STYLE:
	set(value):
		text_color_override = value
		queue_redraw()

## 描边线宽
const OUTLINE_WIDTH := 2.0
## 字的基线在主体高度的哪里
const BASELINE_RATIO := 0.85


func _draw() -> void:
	var ink := color
	draw_rect(Rect2(0.0, (body_size.y - lead_size.y) * 0.5, lead_size.x, lead_size.y), ink)
	if body_opacity <= 0.0:
		return
	var body := Rect2(lead_size.x + lead_gap, 0.0, body_size.x, body_size.y)
	ink.a *= body_opacity
	if kind == Kind.OUTLINE:
		draw_rect(body, ink, false, OUTLINE_WIDTH)
	else:
		draw_rect(body, ink)
	var shown := text.left(ceili(text.length() * reveal))
	if not shown.is_empty():
		var at := Vector2(body.position.x + text_inset, body_size.y * BASELINE_RATIO)
		var text_color := VtTokens.text_color_or(style, text_color_override)
		text_color.a *= body_opacity
		draw_string(VtTokens.text_font(style), at, shown, HORIZONTAL_ALIGNMENT_LEFT, -1.0, VtTokens.text_size(style), text_color)
