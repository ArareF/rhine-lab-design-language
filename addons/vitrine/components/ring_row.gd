class_name VtRingRow
extends Node2D
## 一排小圆环（INFO 下面的黄绿圈）：节点位置是第一个圆环的中心。每个环一段亮色、一小段灰。

@export var count: int = 3:
	set(value):
		count = value
		queue_redraw()
@export var radius: float = 16.0:
	set(value):
		radius = value
		queue_redraw()
@export var spacing: float = 58.0:
	set(value):
		spacing = value
		queue_redraw()
@export var line_width: float = 4.0:
	set(value):
		line_width = value
		queue_redraw()
@export var color: Color = VtTokens.COLOR_ACCENT:
	set(value):
		color = value
		queue_redraw()
@export var dim_color: Color = VtTokens.COLOR_TILE_GRAY:
	set(value):
		dim_color = value
		queue_redraw()

const SEGMENTS := 48
## 灰的那一段占多少、每个环转开多少（弧度）
const DIM_SPAN := 0.9
const DIM_STEP := 2.1


func _draw() -> void:
	for i in count:
		var center := Vector2(spacing * i, 0.0)
		var start := DIM_STEP * i
		draw_arc(center, radius, start, start + DIM_SPAN, SEGMENTS / 4, dim_color, line_width, true)
		draw_arc(center, radius, start + DIM_SPAN, start + TAU, SEGMENTS, color, line_width, true)
