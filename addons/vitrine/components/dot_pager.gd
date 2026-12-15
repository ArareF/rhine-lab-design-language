class_name VtDotPager
extends Node2D
## 点列：一排小点，某一个点是空心环，并且和前一个点连一条线（第几页）。节点位置是第一个点。

@export var count: int = 5:
	set(value):
		count = value
		queue_redraw()
## 第几个点是空心环（从 0 数）
@export var active: int = 2:
	set(value):
		active = value
		queue_redraw()
## 相邻两点的中心距（默认值是 1:08 量的）
@export var spacing: float = 30.0:
	set(value):
		spacing = value
		queue_redraw()
@export var color: Color = VtTokens.COLOR_PAGER:
	set(value):
		color = value
		queue_redraw()

# 默认值是 1:08 量的
@export_group("版面")
## 实心点的半径
@export var dot_radius: float = 4.0:
	set(value):
		dot_radius = value
		queue_redraw()
## 空心环：半径、线宽（连到前一个点的线也是这个宽）、画成几段
@export var ring_radius: float = 6.5:
	set(value):
		ring_radius = value
		queue_redraw()
@export var ring_width: float = 2.0:
	set(value):
		ring_width = value
		queue_redraw()
@export var ring_segments: int = 32:
	set(value):
		ring_segments = value
		queue_redraw()


func _draw() -> void:
	for i in count:
		var at := Vector2(i * spacing, 0.0)
		if i == active:
			draw_arc(at, ring_radius, 0.0, TAU, ring_segments, color, ring_width, true)
			draw_rect(Rect2(at.x - spacing, -ring_width * 0.5, spacing - ring_radius, ring_width), color)
		else:
			draw_circle(at, dot_radius, color)
