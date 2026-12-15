class_name VtCornerMarks
extends Control
## 角标框：矩形四角各一个小方块，矩形就是这个 Control 的 position、size（方块外沿算）。四角的不透明度分开，可以各自闪烁、隐藏。

@export_range(0.0, 1.0) var opacity_top_left: float = 1.0:
	set(value):
		opacity_top_left = value
		queue_redraw()
@export_range(0.0, 1.0) var opacity_top_right: float = 1.0:
	set(value):
		opacity_top_right = value
		queue_redraw()
@export_range(0.0, 1.0) var opacity_bottom_left: float = 1.0:
	set(value):
		opacity_bottom_left = value
		queue_redraw()
@export_range(0.0, 1.0) var opacity_bottom_right: float = 1.0:
	set(value):
		opacity_bottom_right = value
		queue_redraw()
## 小方块边长（px）
@export var mark_size: float = 10.0:
	set(value):
		mark_size = value
		queue_redraw()
## 小方块的颜色（可选，默认亮底的墨色）：暗色模式换白
@export var color: Color = VtTokens.COLOR_INK_CONSOLE:
	set(value):
		color = value
		queue_redraw()


func _draw() -> void:
	var far := size - Vector2(mark_size, mark_size)
	_draw_mark(Vector2.ZERO, opacity_top_left)
	_draw_mark(Vector2(far.x, 0.0), opacity_top_right)
	_draw_mark(Vector2(0.0, far.y), opacity_bottom_left)
	_draw_mark(far, opacity_bottom_right)


func _draw_mark(at: Vector2, opacity: float) -> void:
	var mark_color := color
	mark_color.a *= opacity
	draw_rect(Rect2(at, Vector2(mark_size, mark_size)), mark_color)
