class_name VtFooterMark
extends Control
## 页脚小字：细字 + 粗字 + 一条短横，右对齐。文案外部传入。节点位置是右端、基线。

@export var prefix: String = "":
	set(value):
		prefix = value
		queue_redraw()
@export var mark: String = "":
	set(value):
		mark = value
		queue_redraw()
## 逐字输入的进度（可选，默认全显示）：字从 prefix 第一个字开始多，块贴着右端往左长，短横一直在
@export_range(0.0, 1.0) var reveal: float = 1.0:
	set(value):
		reveal = value
		queue_redraw()


## 右端画在节点里的什么地方（可选，默认 0：节点位置就是右端）。节点会被镜头推到屏幕外时用：Control 的可见范围是 size，右端放在 size 内才不会被整个裁掉
@export var right_end: float = 0.0:
	set(value):
		right_end = value
		queue_redraw()


## 字样和短横的颜色（可选，默认亮底的深墨）：暗色模式换白
@export var prefix_style: StringName = VtTokens.STYLE_FOOTER:
	set(value):
		prefix_style = value
		queue_redraw()
@export var mark_style: StringName = VtTokens.STYLE_FOOTER_BOLD:
	set(value):
		mark_style = value
		queue_redraw()
@export var dash_color: Color = VtTokens.COLOR_INK_DEEP:
	set(value):
		dash_color = value
		queue_redraw()

# 默认值是 1:38 和 24–28s 量的
@export_group("版面")
## 短横：尺寸、上边相对基线的位置
@export var dash_size: Vector2 = Vector2(25.0, 6.0):
	set(value):
		dash_size = value
		queue_redraw()
@export var dash_top: float = -11.0:
	set(value):
		dash_top = value
		queue_redraw()
## 短横和粗字之间、粗字和细字之间的间隔
@export var dash_gap: float = 15.0:
	set(value):
		dash_gap = value
		queue_redraw()
@export var span_gap: float = 8.0:
	set(value):
		span_gap = value
		queue_redraw()

## 浮点误差：进度正好落在字的边界上时不多出一个字
const REVEAL_EPSILON := 0.0001


func _draw() -> void:
	var dash := dash_size
	draw_rect(Rect2(Vector2(right_end - dash.x, dash_top), dash), dash_color)
	var right := right_end - dash.x - dash_gap
	var shown := ceili((prefix.length() + mark.length()) * reveal - REVEAL_EPSILON)
	var shown_mark := mark.left(maxi(shown - prefix.length(), 0))
	if not shown_mark.is_empty():
		right = _draw_span(shown_mark, mark_style, right) - span_gap
	_draw_span(prefix.left(mini(shown, prefix.length())), prefix_style, right)


## 右端贴着 right 画一段字，返回这段字的左端
func _draw_span(span: String, style: StringName, right: float) -> float:
	var font := VtTokens.text_font(style)
	var font_size := VtTokens.text_size(style)
	var left := right - font.get_string_size(span, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	draw_string(font, Vector2(left, 0.0), span, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, VtTokens.text_color(style))
	return left
