class_name VtLeadLine
extends Control
## 引线，加粗以后也是黑条：一段从 position 出发、长度 length 的实线。只画 tail 到 head 这一段（0–1），
## head 从 0 到 1 是伸长，tail 从 0 到 1 是从起点一侧缩走，两个错开就是扫过。

## 长度（px）
@export var length: float = 0.0:
	set(value):
		length = maxf(value, 0.0)
		queue_redraw()
## 竖着画（默认横着）
@export var vertical: bool = false:
	set(value):
		vertical = value
		queue_redraw()
@export var thickness: float = VtTokens.LINE_WIDTH_LEAD:
	set(value):
		thickness = maxf(value, 0.0)
		queue_redraw()
@export var color: Color = VtTokens.COLOR_INK_CONSOLE:
	set(value):
		color = value
		queue_redraw()
## 线头的位置（0–1）
@export_range(0.0, 1.0) var head: float = 1.0:
	set(value):
		head = value
		queue_redraw()
## 线尾的位置（0–1）
@export_range(0.0, 1.0) var tail: float = 0.0:
	set(value):
		tail = value
		queue_redraw()


func _draw() -> void:
	var from := tail * length
	var span := (head - tail) * length
	if span <= 0.0:
		return
	var rect := Rect2(0.0, from, thickness, span) if vertical else Rect2(from, 0.0, span, thickness)
	draw_rect(rect, color)
